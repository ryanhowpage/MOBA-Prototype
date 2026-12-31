"""The relay-mailbox: a private GitHub repo that project threads and the bot share.

Threads commit files to outbox/ (with the GitHub contents API); the bot pulls
the repo, posts what it finds, and moves each file to sent/ or failed/. The bot
also writes feedback archives and a heartbeat there. All git work is blocking,
so the bot calls these methods through asyncio.to_thread.
"""
from __future__ import annotations

import datetime as dt
import json
import logging
import os
import pathlib
import re
import shutil
import subprocess
from dataclasses import dataclass, field

log = logging.getLogger("relay_bot.mailbox")

ATTACH_EXT = {".pdf", ".png", ".jpg", ".jpeg", ".gif", ".zip", ".mp4", ".webm", ".mov"}
MAX_ATTACH = int(9.5 * 1024 * 1024)
# The folders the bot reads or writes. The rest of the repo (agents/, gigabytes of pictures and
# movies) stays off the bot's small disk.
FOLDERS = ("config", "failed", "feedback", "ops", "outbox", "sent", "status")
_STAMP = re.compile(r"^(\d{8}-\d{6})-")


def post_time(name: str) -> dt.datetime | None:
    """The UTC time in an outbox name like 20261205-220000-trailer.mp4, or None if it has none."""
    m = _STAMP.match(name)
    if not m:
        return None
    try:
        return dt.datetime.strptime(m.group(1), "%Y%m%d-%H%M%S").replace(tzinfo=dt.timezone.utc)
    except ValueError:
        return None


@dataclass
class OutboxBatch:
    """What one pass over outbox/ found."""
    items: list[pathlib.Path] = field(default_factory=list)      # LIVE:/DEV: (or BETA:) item files
    statuses: list[pathlib.Path] = field(default_factory=list)   # *-status.txt checklists
    routed: list[tuple[pathlib.Path, pathlib.Path]] = field(default_factory=list)  # (text, channel sidecar)
    attachments: list[tuple[pathlib.Path, pathlib.Path | None]] = field(default_factory=list)  # (file, caption)


def scan_outbox(outbox: pathlib.Path, now: dt.datetime | None = None) -> OutboxBatch:
    """Sort outbox/ files by kind. Scheduled posts: an attachment whose name starts with a
    UTC time still in the future (e.g. 20261205-220000-trailer.mp4) waits until that time."""
    batch = OutboxBatch()
    now = now or dt.datetime.now(dt.timezone.utc)
    if not outbox.is_dir():
        return batch
    files = sorted(p for p in outbox.iterdir() if p.is_file() and not p.name.startswith("."))
    names = {p.name for p in files}
    for p in files:
        ext = p.suffix.lower()
        if ext in ATTACH_EXT:
            when = post_time(p.name)
            if when and when > now:
                continue
            cap = outbox / (p.name + ".caption")
            batch.attachments.append((p, cap if cap.name in names else None))
        elif ext == ".txt" and p.name + ".channel" in names:
            batch.routed.append((p, outbox / (p.name + ".channel")))
        elif ext == ".txt":
            (batch.statuses if p.name.endswith("-status.txt") else batch.items).append(p)
    return batch


def routed_purpose(sidecar: pathlib.Path) -> str:
    purpose = sidecar.read_text(encoding="utf-8-sig").strip()
    if purpose not in {"updates", "beta_builds"}:
        raise ValueError("channel sidecar must contain updates or beta_builds")
    return purpose


def scan_ops(folder: pathlib.Path) -> list[tuple[pathlib.Path, dict | Exception]]:
    """ops/*.json requests, oldest first; a file that isn't valid JSON comes back as its error."""
    out: list = []
    if not folder.is_dir():
        return out
    for p in sorted(folder.glob("*.json")):
        try:
            data = json.loads(p.read_text(encoding="utf-8"))
            if not isinstance(data, dict):
                raise ValueError("an op file must hold a JSON object")
            out.append((p, data))
        except Exception as e:  # report it instead of retrying forever
            out.append((p, e))
    return out


class Mailbox:
    def __init__(self, path: str | os.PathLike, remote: str, ssh_key: str | None = None, branch: str = "main"):
        self.path = pathlib.Path(path)
        self.remote = remote
        self.branch = branch
        self.env = dict(os.environ)
        if ssh_key:
            known = self.path.parent / "known_hosts"
            self.env["GIT_SSH_COMMAND"] = (
                f"ssh -i {ssh_key} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new "
                f"-o UserKnownHostsFile={known}")
        self.env.setdefault("GIT_AUTHOR_NAME", "Relay Keeper")
        self.env.setdefault("GIT_AUTHOR_EMAIL", "relay-keeper@users.noreply.github.com")
        self.env["GIT_COMMITTER_NAME"] = self.env["GIT_AUTHOR_NAME"]
        self.env["GIT_COMMITTER_EMAIL"] = self.env["GIT_AUTHOR_EMAIL"]

    # -- git plumbing -------------------------------------------------------
    def _git(self, *args: str, check: bool = True) -> subprocess.CompletedProcess:
        return subprocess.run(["git", "-C", str(self.path), *args], env=self.env, check=check,
                              capture_output=True, text=True, timeout=120)

    def _clone(self, path: pathlib.Path) -> None:
        """A copy with only FOLDERS and none of the other files' contents."""
        shutil.rmtree(path, ignore_errors=True)  # left over from a clone that was cut short
        subprocess.run(["git", "clone", "-q", "--depth", "50", "--filter=blob:none", "--sparse",
                        "-b", self.branch, self.remote, str(path)], env=self.env,
                       check=True, capture_output=True, text=True, timeout=300)
        subprocess.run(["git", "-C", str(path), "sparse-checkout", "set", *FOLDERS], env=self.env,
                       check=True, capture_output=True, text=True, timeout=300)
        # Guessing at renames can download the contents this copy leaves out. It also makes git take
        # "the last outbox file was posted" for "outbox/ is now called sent/" and stop with a conflict
        # when a thread adds a file at that moment, which lost the bot's move and posted the file twice.
        for key in ("merge.renames", "merge.directoryRenames"):
            subprocess.run(["git", "-C", str(path), "config", key, "false"], check=True, timeout=60)

    def ensure_clone(self) -> None:
        old = self.path.with_name(self.path.name + ".old")
        shutil.rmtree(old, ignore_errors=True)
        if (self.path / ".git").is_dir():
            if self._git("config", "core.sparseCheckout", check=False).stdout.strip() == "true":
                return
            # A full copy from before FOLDERS. Swap it once nothing in it still has to be pushed.
            if (self._git("status", "--porcelain").stdout.strip()
                    or self._git("rev-list", f"origin/{self.branch}..HEAD").stdout.strip()):
                return
        self.path.parent.mkdir(parents=True, exist_ok=True)
        new = self.path.with_name(self.path.name + ".new")
        self._clone(new)
        if self.path.exists():
            self.path.rename(old)
        new.rename(self.path)
        shutil.rmtree(old, ignore_errors=True)

    def pull(self) -> None:
        self.ensure_clone()
        # A restart can stop the bot after a post and before its commit. Keep that move.
        self._commit("Relay Keeper: kept from before a restart")
        self._git("fetch", "origin", self.branch)
        self._rebase()

    def _commit(self, message: str) -> None:
        if (self.path / ".git" / "rebase-merge").is_dir():
            self._git("rebase", "--abort")  # stopped halfway by a restart
        self._git("add", "-A")
        if self._git("diff", "--cached", "--quiet", check=False).returncode:
            self._git("commit", "-q", "-m", message)

    def _rebase(self) -> None:
        """Put the bot's own moves and archives on top of the threads' commits. Where both changed
        the same file the bot's side wins, because its post is already out. The other version stays
        in the history."""
        r = self._git("rebase", "-X", "theirs", f"origin/{self.branch}", check=False)
        while r.returncode:
            # Left over: files one side changed and the other moved or deleted.
            paths = self._git("diff", "--name-only", "--diff-filter=U", "-z").stdout.split("\0")[:-1]
            if not paths:
                self._git("rebase", "--abort", check=False)
                r.check_returncode()
            log.warning("Mailbox conflict, the bot's side was kept: %s", ", ".join(paths))
            for path in paths:
                if self._git("checkout", "--theirs", "--", path, check=False).returncode:
                    self._git("rm", "-q", "--", path)
            self._git("add", "-A")
            r = self._git("-c", "core.editor=true", "rebase", "--continue", check=False)

    def push(self, message: str) -> bool:
        """Commit changes and retry pending commits even on a quiet poll."""
        self._commit(message)
        return self.push_pending()

    def push_pending(self) -> bool:
        if not self._git("rev-list", "-1", f"origin/{self.branch}..HEAD").stdout.strip():
            return False
        for _ in range(3):
            if self._git("push", "-q", "origin", f"HEAD:{self.branch}", check=False).returncode == 0:
                return True
            self._git("fetch", "origin", self.branch)
            self._rebase()
        raise RuntimeError("could not push to the mailbox")

    # -- folders ------------------------------------------------------------
    @property
    def outbox(self) -> pathlib.Path:
        return self.path / "outbox"

    def move(self, f: pathlib.Path, dest: str, note: str | None = None) -> None:
        """Move an outbox file to sent/ or failed/, with an optional .result note."""
        target = self.path / dest
        target.mkdir(exist_ok=True)
        shutil.move(str(f), str(target / f.name))
        if note:
            (target / (f.name + ".result")).write_text(note + "\n", encoding="utf-8")

    def write(self, rel: str, text: str, append: bool = False) -> None:
        p = self.path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        with open(p, "a" if append else "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)

    def write_json(self, rel: str, data) -> None:
        self.write(rel, json.dumps(data, indent=1, ensure_ascii=False) + "\n")

    def heartbeat(self, info: dict) -> None:
        info = dict(info, at=dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
        self.write_json("status/heartbeat.json", info)
