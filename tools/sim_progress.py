"""Small progress file for long bot-sim runs, so nobody has to poll a session to see them.

bot_sim_batch.py and bot_tune.py call this after every finished game. It:
  1. writes sim-progress/<run id>.json in the project folder (gitignored), every game;
  2. publishes the same JSON to the relay mailbox repo (agents/sim-progress/<run id>.json)
     at most every 5 minutes and once at the end, so the relay dashboard
     (http://localhost:8787/sims.html on Ryan's PC) shows runs from every machine.

Publishing tries the GitHub contents API first (`gh api` when gh is installed, else a token
from GH_TOKEN / GITHUB_TOKEN or the one git stores for github.com). If that is refused (cloud
sessions only allow git push), it commits and pushes from a small sparse clone of the mailbox
in ~/.sim-progress-mailbox. If nothing works it warns once and keeps writing the local file.
Environment knobs:
  SIM_PROGRESS_PUBLISH=0     local file only
  SIM_PROGRESS_REPO=o/r      mailbox repo (default ryanhowpage/relay-mailbox)
  SIM_PROGRESS_EVERY=300     seconds between publishes
  SIM_PROGRESS_CLONE=path    where the sparse mailbox clone lives
  SIM_HOST_LABEL=name        machine name shown on the dashboard (default: computer name)
"""
import base64
import json
import os
import platform
import shutil
import subprocess
import sys
import threading
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

REPO = os.environ.get("SIM_PROGRESS_REPO", "ryanhowpage/relay-mailbox")
EVERY = float(os.environ.get("SIM_PROGRESS_EVERY", "300"))


def _now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


class SimProgress:
    def __init__(self, kind, label, total=None, jobs=None, deadline_hours=None, settings=None):
        host = os.environ.get("SIM_HOST_LABEL") or platform.node() or "unknown"
        stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
        safe = "".join(c if c.isalnum() or c in "-_" else "-" for c in host)
        self.run_id = f"{stamp}-{safe}-{kind}"
        self.started = time.time()
        self.data = {
            "id": self.run_id, "kind": kind, "label": label, "host": host,
            "started_at": _now(), "updated_at": _now(), "state": "running",
            "total": total, "done": 0, "errors": 0, "time_capped": 0,
            "jobs": jobs, "side_wins": [0, 0], "last": "", "game_wall_s": None,
            "settings": settings or {},
        }
        if deadline_hours:
            self.data["deadline_at"] = datetime.fromtimestamp(
                self.started + deadline_hours * 3600, timezone.utc).isoformat(timespec="seconds")
        self.local = Path("sim-progress") / f"{self.run_id}.json"
        self.publish = os.environ.get("SIM_PROGRESS_PUBLISH", "1") != "0"
        self._sha = None
        self._last_push = 0.0
        self._warned = False
        self._method = None  # "api" or "git" once one has worked
        self._lock = threading.Lock()
        self._game_start = time.time()
        self._write(force_push=True)

    # -- updates ---------------------------------------------------------------
    def game(self, result, note=""):
        """Record one finished sim (a bot_sim SIM_JSON dict, or {"error": ...})."""
        with self._lock:
            d = self.data
            d["done"] += 1
            if "error" in result:
                d["errors"] += 1
            elif result.get("winner", -1) < 0:
                d["time_capped"] += 1
            elif result.get("winner") in (0, 1, 2):
                if result["winner"] == 2 and len(d["side_wins"]) == 2:
                    d["side_wins"].append(0)  # green, on The Delta
                d["side_wins"][result["winner"]] += 1
            d["last"] = note
            now = time.time()
            # Average wall time per finished game across all parallel jobs.
            d["game_wall_s"] = round((now - self.started) / d["done"], 1)
            if d["total"]:
                left = max(0, d["total"] - d["done"])
                d["eta_at"] = datetime.fromtimestamp(now + left * d["game_wall_s"], timezone.utc).isoformat(timespec="seconds")
        self._write()

    def set(self, **fields):
        with self._lock:
            self.data.update(fields)
        self._write()

    def finish(self, state="finished", **fields):
        with self._lock:
            self.data.update(fields, state=state, finished_at=_now())
            self.data.pop("eta_at", None)
        self._write(force_push=True)

    # -- output ----------------------------------------------------------------
    def _write(self, force_push=False):
        with self._lock:
            self.data["updated_at"] = _now()
            payload = json.dumps(self.data, indent=1)
        try:
            self.local.parent.mkdir(exist_ok=True)
            tmp = self.local.with_suffix(".tmp")
            tmp.write_text(payload)
            os.replace(tmp, self.local)
        except OSError:
            pass
        if self.publish and (force_push or time.time() - self._last_push >= EVERY):
            self._last_push = time.time()
            try:
                self._push(payload)
            except Exception as exc:  # never let the dashboard break a sim run
                if not self._warned:
                    self._warned = True
                    print(f"sim_progress: could not publish to {REPO} ({exc}); local file only: {self.local}",
                          file=sys.stderr, flush=True)

    def _push(self, payload):
        if self._method == "git":
            return self._push_git(payload)
        try:
            self._push_api(payload)
            self._method = "api"
        except Exception as api_exc:
            if self._method == "api":
                raise
            try:
                self._push_git(payload)
            except Exception as git_exc:
                raise RuntimeError(f"API: {api_exc}; git: {git_exc}")
            self._method = "git"

    def _push_git(self, payload):
        clone = Path(os.environ.get("SIM_PROGRESS_CLONE") or Path.home() / ".sim-progress-mailbox")
        quiet = {**os.environ, "GIT_TERMINAL_PROMPT": "0", "GCM_INTERACTIVE": "never"}

        def git(*args, check=True):
            r = subprocess.run(["git", "-C", str(clone), *args], capture_output=True, text=True,
                               timeout=120, env=quiet)
            if check and r.returncode != 0:
                raise RuntimeError(f"git {args[0]}: " + (r.stderr or r.stdout).strip()[-200:])
            return r

        if not (clone / ".git").exists():
            clone.parent.mkdir(parents=True, exist_ok=True)
            r = subprocess.run(["git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--sparse",
                                f"https://github.com/{REPO}", str(clone)],
                               capture_output=True, text=True, timeout=300, env=quiet)
            if r.returncode != 0:
                raise RuntimeError("git clone: " + r.stderr.strip()[-200:])
            git("sparse-checkout", "set", "agents/sim-progress")
            git("config", "user.name", "sim-progress")
            git("config", "user.email", "sim-progress@users.noreply.github.com")
        target = clone / "agents" / "sim-progress" / f"{self.run_id}.json"
        for attempt in range(3):
            git("fetch", "-q", "--depth", "1", "origin", "main")
            git("reset", "-q", "--hard", "origin/main")
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(payload)
            git("add", "--", str(target.relative_to(clone)))
            if git("diff", "--cached", "--quiet", check=False).returncode == 0:
                return
            git("commit", "-q", "-m", f"sim progress: {self.run_id} {self.data['done']}/{self.data['total'] or '?'}")
            if git("-c", "push.negotiate=true", "push", "-q", "origin", "HEAD:main", check=False).returncode == 0:
                return
        raise RuntimeError("git push kept being rejected")

    def _push_api(self, payload):
        path = f"agents/sim-progress/{self.run_id}.json"
        body = {"message": f"sim progress: {self.run_id} {self.data['done']}/{self.data['total'] or '?'}",
                "content": base64.b64encode(payload.encode()).decode()}
        if self._sha:
            body["sha"] = self._sha
        if shutil.which("gh"):
            r = subprocess.run(["gh", "api", "-X", "PUT", f"repos/{REPO}/contents/{path}", "--input", "-"],
                               input=json.dumps(body), capture_output=True, text=True, timeout=60)
            if r.returncode != 0:
                raise RuntimeError((r.stderr or r.stdout).strip()[-200:])
            out = json.loads(r.stdout)
        else:
            token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN") or _git_token()
            if not token:
                raise RuntimeError("no GitHub token (gh, GH_TOKEN or git credentials)")
            req = urllib.request.Request(f"https://api.github.com/repos/{REPO}/contents/{path}",
                                         data=json.dumps(body).encode(), method="PUT",
                                         headers={"Authorization": f"Bearer {token}",
                                                  "Accept": "application/vnd.github+json",
                                                  "User-Agent": "sim-progress"})
            with urllib.request.urlopen(req, timeout=60) as resp:
                out = json.loads(resp.read())
        self._sha = out["content"]["sha"]


def _git_token():
    try:
        r = subprocess.run(["git", "credential", "fill"], input="protocol=https\nhost=github.com\n\n",
                           capture_output=True, text=True, timeout=20,
                           env={**os.environ, "GIT_TERMINAL_PROMPT": "0", "GCM_INTERACTIVE": "never"})
    except (OSError, subprocess.TimeoutExpired):
        return None
    for line in r.stdout.splitlines():
        if line.startswith("password="):
            return line[len("password="):]
    return None
