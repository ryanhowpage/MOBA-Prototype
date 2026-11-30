"""Settings, read from the environment (/etc/relay-bot/env on the server, written
by the deploy workflow from GitHub secrets). Nothing secret is ever in the repo."""
from __future__ import annotations

import os
from dataclasses import dataclass

# Channel purposes Ryan can point at a Discord channel with /bot channel.
PURPOSES = {
    "updates": "Project updates from threads (the old PC poster's posts)",
    "builds": "New LIVE builds and launcher versions, with their patch notes",
    "beta_builds": "New BETA builds and their patch notes (should be a testers-only channel)",
    "feedback": "Channel archived to the mailbox for threads to read",
    "bot_log": "Errors and health warnings",
}
DEFAULT_FEEDBACK_CHANNEL = 1576311198834626783  # #reviews-and-suggestions


@dataclass
class Config:
    token: str
    guild_id: int | None
    mailbox_remote: str
    mailbox_path: str
    ssh_key: str | None
    data_dir: str
    update_base: str
    beta_code: str
    repo: str
    version: str

    @property
    def download_url(self) -> str:
        return self.update_base + "launcher/RelayLauncher.exe"


def load() -> Config:
    env = os.environ
    token = env.get("DISCORD_BOT_TOKEN", "").strip()
    if not token:
        raise SystemExit("DISCORD_BOT_TOKEN is not set")
    data_dir = env.get("RELAY_BOT_DATA", "/var/lib/relay-bot")
    base = env.get("RELAY_UPDATE_BASE", "https://ewr1.vultrobjects.com/relay-updates/")
    return Config(
        token=token,
        guild_id=int(env["RELAY_GUILD_ID"]) if env.get("RELAY_GUILD_ID", "").strip().isdigit() else None,
        mailbox_remote=env.get("MAILBOX_REMOTE", "git@github.com:ryanhowpage/relay-mailbox.git"),
        mailbox_path=env.get("MAILBOX_PATH", os.path.join(data_dir, "mailbox")),
        ssh_key=env.get("MAILBOX_SSH_KEY_FILE") or None,
        data_dir=data_dir,
        update_base=base if base.endswith("/") else base + "/",
        beta_code=env.get("RELAY_BETA_CODE", "").strip(),
        repo=env.get("RELAY_REPO", "ryanhowpage/MOBA-Prototype"),
        version=env.get("RELAY_BOT_VERSION", "dev"),
    )
