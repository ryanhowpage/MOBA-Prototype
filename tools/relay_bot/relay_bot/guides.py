"""Voyager guides: a channel that holds one message with menus, and a private guide per player.

The board lists every Voyager in guides/index.json of the mailbox. Picking one answers with a
message only that player sees: a looping clip of one ability in the game's guide design, with
buttons for the passive, Q, W, E and R. Nothing is kept in memory: the menu and button ids say
what to show, so old guides keep working after a restart.

guides/index.json (clips and the banner are files beside it):
  {"banner": "banner.png",
   "voyagers": [{"id": "bloom", "name": "Bloom", "class": "Enchanter", "color": "#94D961",
                 "abilities": [{"key": "Q", "name": "Graft", "text": "Heal an ally or yourself.",
                                "clip": "bloom-q.webp"}, ...]}]}
"""
from __future__ import annotations

import json
import logging
import pathlib

import discord
from discord import ui

from .mailbox import MAX_ATTACH

log = logging.getLogger("relay_bot.guides")
BOARD_KEY = "guides:board"
MENU_MAX = 25  # Discord's limit for one menu
# Two classes share a menu, so four menus cover the roster. A Voyager with two classes goes by the first.
MENUS = (("Tanks and Engage", ("Tank", "Engage")),
         ("Fighters and Assassins", ("Fighter", "Assassin")),
         ("Mages and Marksmen", ("Mage", "Marksman")),
         ("Enchanters and Wardens", ("Enchanter", "Warden")))


class Guides:
    """The guide list and its files, read from the mailbox folder each time so new ones show at once."""

    def __init__(self, folder: pathlib.Path):
        self.folder = pathlib.Path(folder)

    def load(self) -> dict:
        data = json.loads((self.folder / "index.json").read_text(encoding="utf-8"))
        for v in data["voyagers"]:
            for a in v["abilities"]:
                self.path(a["clip"])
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
        except (discord.HTTPException, OSError, ValueError) as e:
            log.warning("board redraw failed: %s", e)
            if not inter.response.is_done():
                await inter.response.defer()
        found = guides.find(vid)
        if found is None:
            await inter.followup.send("That guide isn't available right now.", ephemeral=True)
            return
        await inter.followup.send(view=GuideView(*found), file=guides.file(found[1]["clip"]), ephemeral=True)


class AbilityButton(ui.DynamicItem[ui.Button], template=r"guide:show:(?P<vid>[a-z0-9_]+):(?P<key>Passive|[QWER])"):
    def __init__(self, vid: str, key: str, current: bool = False):
        self.vid, self.key = vid, key
        super().__init__(ui.Button(label=key, custom_id=f"guide:show:{vid}:{key}", style=(
            discord.ButtonStyle.primary if current else discord.ButtonStyle.secondary)))

    @classmethod
    async def from_custom_id(cls, inter, item, match):
        return cls(match["vid"], match["key"])

    async def callback(self, inter: discord.Interaction) -> None:
        guides = inter.client.guides
        await inter.response.defer()
        found = guides.find(self.vid, self.key)
        if found is None:
            await inter.followup.send("That guide isn't available right now.", ephemeral=True)
            return
        await inter.edit_original_response(view=GuideView(*found), attachments=[guides.file(found[1]["clip"])])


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
    data = bot.guides.load()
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
