"""Voyager guides: a channel that holds one message with menus, and a private guide per player.

The files live on the mailbox repo's "guides" branch, which the bot copies to its own folder. The
clips come to hundreds of MB, so they stay out of the clone that every other post waits for.

The board lists every Voyager in index.json. Picking one answers with a
message only that player sees: a looping clip of one ability in the game's guide design, with
buttons for the passive, Q, W, E and R. Nothing is kept in memory: the menu and button ids say
what to show, so old guides keep working after a restart.

index.json (clips and the banner are files beside it):
  {"banner": "banner.png",
   "voyagers": [{"id": "bloom", "name": "Bloom", "class": "Enchanter", "color": "#94D961",
                 "abilities": [{"key": "Q", "name": "Graft", "text": "Heal an ally or yourself.",
                                "clip": "bloom-q.webp"}, ...]}]}
"""
from __future__ import annotations

import json
import logging
import pathlib
import subprocess

import discord
from discord import ui

from .mailbox import MAX_ATTACH, Mailbox

log = logging.getLogger("relay_bot.guides")
BOARD_KEY = "guides:board"
MISSING = "That guide isn't available right now."
MENU_MAX = 25  # Discord's limit for one menu
# Two classes share a menu, so four menus cover the roster. A Voyager with two classes goes by the first.
MENUS = (("Tanks and Engage", ("Tank", "Engage")),
         ("Fighters and Assassins", ("Fighter", "Assassin")),
         ("Mages and Marksmen", ("Mage", "Marksman")),
         ("Enchanters and Wardens", ("Enchanter", "Warden")))


class GuideFiles(Mailbox):
    """A read-only copy of the guide files, newest commit only."""
    BRANCH = "guides"
    TIMEOUT = 1800  # the first download holds every clip

    def __init__(self, path, remote: str, ssh_key: str | None = None):
        super().__init__(path, remote, ssh_key, branch=self.BRANCH)
        if "GIT_SSH_COMMAND" in self.env:  # drop a dead connection after a minute, not at the timeout
            self.env["GIT_SSH_COMMAND"] += " -o ServerAliveInterval=15 -o ServerAliveCountMax=4"

    def pull(self) -> None:
        if not (self.path / ".git").is_dir():
            subprocess.run(["git", "init", "-q", str(self.path)], env=self.env, check=True,
                           capture_output=True, text=True, timeout=60)
        # Only this method writes here, so a lock is left over from a git that was killed.
        for lock in ("shallow.lock", "index.lock"):
            (self.path / ".git" / lock).unlink(missing_ok=True)
        subprocess.run(["git", "-C", str(self.path), "fetch", "-q", "--depth", "1", self.remote, self.branch],
                       env=self.env, check=True, capture_output=True, text=True, timeout=self.TIMEOUT)
        self._git("reset", "-q", "--hard", "FETCH_HEAD")

    def current(self) -> bool:
        """Whether the copy is the newest commit."""
        newest = self._git("ls-remote", self.remote, f"refs/heads/{self.branch}").stdout.split()
        return bool(newest) and self._git("rev-parse", "HEAD", check=False).stdout.strip() == newest[0]


class Guides:
    """The guide list and its files, read from the folder each time so new ones show at once."""

    def __init__(self, folder: pathlib.Path):
        self.folder = pathlib.Path(folder)

    def load(self) -> dict:
        return json.loads((self.folder / "index.json").read_text(encoding="utf-8"))

    def check(self) -> dict:
        """The guide list, once every file is there and every guide can be drawn. Clicks skip this,
        so one bad guide never stops the others."""
        data = self.load()
        for v in data["voyagers"]:
            for a in v["abilities"]:
                self.path(a["clip"])
                GuideView(v, a)
        return data

    def path(self, name: str) -> pathlib.Path:
        p = (self.folder / name).resolve()
        if p.parent != self.folder.resolve() or not p.is_file():
            raise ValueError(f"no guide file {name!r}")
        if p.stat().st_size > MAX_ATTACH:
            raise ValueError(f"guide file {name!r} is over Discord's 9.5 MB upload limit")
        return p

    def file(self, name: str) -> discord.File:
        return discord.File(self.path(name), filename=name)

    def find(self, vid: str, key: str | None = None) -> tuple[dict, dict] | None:
        """The Voyager and one ability (Q when no key is given), or None if it isn't in the list."""
        v = next((v for v in self.load()["voyagers"] if v["id"] == vid), None)
        if v is None:
            return None
        a = next((a for a in v["abilities"] if a["key"] == (key or "Q")), None)
        return (v, a) if a else None

    def open(self, vid: str, key: str | None = None) -> tuple[ui.LayoutView, discord.File] | None:
        """The message and clip for one ability, or None (with a log line) if they can't be shown."""
        try:
            found = self.find(vid, key)
            return (GuideView(*found), self.file(found[1]["clip"])) if found else None
        except (OSError, ValueError, KeyError) as e:
            log.warning("guide %s %s: %s: %s", vid, key or "Q", type(e).__name__, e)
            return None


def menu_groups(voyagers: list[dict]) -> list[tuple[int, str, list[dict]]]:
    """(menu number, label, Voyagers by name) for each menu that has any."""
    known = {c for _, classes in MENUS for c in classes}
    out = []
    for n, (label, classes) in enumerate(MENUS):
        group = sorted((v for v in voyagers if v["class"].split(" / ")[0] in classes), key=lambda v: v["name"])
        if len(group) > MENU_MAX:
            raise ValueError(f"{label} has {len(group)} Voyagers; a menu holds {MENU_MAX}")
        if group:
            out.append((n, label, group))
    lost = [v["name"] for v in voyagers if v["class"].split(" / ")[0] not in known]
    if lost:
        raise ValueError(f"no menu for {', '.join(lost)}")
    return out


class VoyagerMenu(ui.DynamicItem[ui.Select], template=r"guide:menu:(?P<n>\d)"):
    def __init__(self, n: int, label: str = "", group: list[dict] | None = None, select: ui.Select | None = None):
        super().__init__(select or ui.Select(
            custom_id=f"guide:menu:{n}", placeholder=label,
            options=[discord.SelectOption(label=v["name"], value=v["id"], description=v["class"])
                     for v in group or []]))

    @classmethod
    async def from_custom_id(cls, inter, item, match):
        return cls(int(match["n"]), select=item)

    async def callback(self, inter: discord.Interaction) -> None:
        guides = inter.client.guides
        vid = inter.data["values"][0]
        # Redrawing the board clears the pick, so the same Voyager can be picked again.
        try:
            await inter.response.edit_message(view=BoardView(guides.load()))
        except (discord.HTTPException, OSError, ValueError, KeyError) as e:
            log.warning("board redraw failed: %s", e)
            if not inter.response.is_done():
                await inter.response.defer()
        guide = guides.open(vid)
        if guide is None:
            await inter.followup.send(MISSING, ephemeral=True)
            return
        await inter.followup.send(view=guide[0], file=guide[1], ephemeral=True)


class AbilityButton(ui.DynamicItem[ui.Button], template=r"guide:show:(?P<vid>[a-z0-9_]+):(?P<key>Passive|[QWER])"):
    def __init__(self, vid: str, key: str, current: bool = False):
        self.vid, self.key = vid, key
        super().__init__(ui.Button(label=key, custom_id=f"guide:show:{vid}:{key}", style=(
            discord.ButtonStyle.primary if current else discord.ButtonStyle.secondary)))

    @classmethod
    async def from_custom_id(cls, inter, item, match):
        return cls(match["vid"], match["key"])

    async def callback(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        guide = inter.client.guides.open(self.vid, self.key)
        if guide is None:
            await inter.followup.send(MISSING, ephemeral=True)
            return
        await inter.edit_original_response(view=guide[0], attachments=[guide[1]])


class BoardView(ui.LayoutView):
    """The channel's one message: the banner and the Voyager menus."""

    def __init__(self, data: dict):
        super().__init__(timeout=None)
        box = ui.Container(accent_colour=discord.Colour(0xB99CFF))
        if data.get("banner"):
            box.add_item(ui.MediaGallery(discord.MediaGalleryItem(
                f"attachment://{data['banner']}", description="The Relay")))
        box.add_item(ui.TextDisplay("## Voyager Guides\nPick a Voyager to see what each ability does. "
                                    "Only you see the guide you open."))
        for n, label, group in menu_groups(data["voyagers"]):
            box.add_item(ui.ActionRow(VoyagerMenu(n, label, group)))
        self.add_item(box)


class GuideView(ui.LayoutView):
    """One Voyager's guide, showing one ability."""

    def __init__(self, v: dict, a: dict):
        super().__init__(timeout=None)
        alt = f"{v['name']}, {a['key']}, {a['name']}: {a['text']}"
        self.add_item(ui.Container(
            ui.MediaGallery(discord.MediaGalleryItem(f"attachment://{a['clip']}", description=alt[:1024])),
            ui.ActionRow(*(AbilityButton(v["id"], x["key"], x is a) for x in v["abilities"])),
            accent_colour=discord.Colour(int(v["color"].lstrip("#"), 16))))


async def post_board(bot, ch: discord.TextChannel) -> str:
    """Post the board in a channel, or update the one already there. One board per channel."""
    data = bot.guides.check()
    view = BoardView(data)
    files = [bot.guides.file(data["banner"])] if data.get("banner") else []
    key = f"{BOARD_KEY}:{ch.id}"
    mid = bot.store.get(key)
    if mid:
        try:
            await ch.get_partial_message(int(mid)).edit(view=view, attachments=files)
            return f"guide board updated in #{ch.name}: {len(data['voyagers'])} Voyagers"
        except discord.NotFound:
            files = [bot.guides.file(data["banner"])] if data.get("banner") else []
    msg = await ch.send(view=view, files=files)
    bot.store.set(key, msg.id)
    return f"guide board posted in #{ch.name}: {len(data['voyagers'])} Voyagers {msg.jump_url}"
