"""Discord side of the 5v5 test-match sign-ups (logic and text live in matches.py).

The lobby board is one bot message with persistent buttons (they keep working
after restarts): Join, Leave, Ready and Playtester Role. Match cards get a
Match Over button. Managers use /match (setup, start, end, reset, build).
Nothing here pings anyone: names are plain text and the bot's allowed
mentions are off.
"""
from __future__ import annotations

import asyncio
import logging

import discord

from . import matches as mx

log = logging.getLogger("relay_bot.matches")
STATE_KEY = "match:state"
ROLE_NAME = "Playtester"


def can_manage(member) -> bool:
    perms = getattr(member, "guild_permissions", None)
    return bool(perms and perms.manage_guild)


class MatchBoard:
    """Owns the sign-up state and keeps the board message up to date."""

    def __init__(self, bot):
        self.bot = bot
        self.lock = asyncio.Lock()

    # -- state ---------------------------------------------------------------
    def state(self) -> dict:
        return self.bot.store.get(STATE_KEY) or mx.new_state()

    def save(self, st: dict) -> None:
        self.bot.store.set(STATE_KEY, st)

    def build(self) -> str:
        return self.bot.store.get("match:build", "live")

    async def build_line(self) -> str:
        version = None
        try:
            url = self.bot.manifest_url("beta" if self.build() == "dev" else "main")
            m = await self.bot.fetch_json(url) if url else None
            version = m.get("version") if m else None
        except Exception as e:  # the board still works without a version number
            log.warning("build version lookup failed: %s", e)
        return mx.build_line(self.build(), version)

    def channel(self):
        return self.bot.channel_for("matches")

    def slots(self, guild: discord.Guild) -> list[int]:
        return mx.voice_slots(c.name for c in guild.voice_channels)

    # -- board message -------------------------------------------------------
    async def refresh(self, st: dict, repost: bool = False) -> None:
        """Edit the board in place (or post it fresh at the bottom when repost is set)."""
        ch = self.channel()
        if ch is None:
            return
        text = mx.board_text(st, await self.build_line())
        mid = self.bot.store.get("match:board")
        msg = ch.get_partial_message(int(mid)) if mid else None
        if msg is not None and not repost:
            try:
                await msg.edit(content=text, view=LobbyView(self))
                return
            except discord.NotFound:
                pass
        if msg is not None:
            try:
                await msg.delete()
            except discord.HTTPException:
                pass
        new = await ch.send(text, view=LobbyView(self))
        self.bot.store.set("match:board", new.id)

    async def start(self, guild: discord.Guild, st: dict) -> dict:
        match = mx.start_match(st, self.slots(guild))
        ch = self.channel()
        if ch is not None:
            card = await ch.send(mx.match_text(match, await self.build_line()), view=MatchView(self))
            match["message"], match["channel"] = card.id, ch.id
        self.save(st)
        await self.move_to_voice(guild, match)
        await self.refresh(st, repost=True)
        return match

    async def move_to_voice(self, guild: discord.Guild, match: dict) -> None:
        """Move players who are already in a voice channel into their team's channel.
        Needs Move Members; without it players just join the channel themselves."""
        if not match.get("slot"):
            return
        where = {}
        for vc in guild.voice_channels:
            for uid in vc.voice_states:
                where[uid] = vc
        for team in (1, 2):
            dest = discord.utils.get(guild.voice_channels, name=mx.team_voice(match["slot"], team))
            if dest is None:
                continue
            for uid, _ in match[f"team{team}"]:
                if int(uid) not in where:
                    continue
                try:
                    member = guild.get_member(int(uid)) or await guild.fetch_member(int(uid))
                    await member.move_to(dest, reason=f"Relay Keeper: Match {match['n']}")
                except discord.Forbidden:
                    log.info("No Move Members permission; players move themselves")
                    return
                except discord.HTTPException as e:
                    log.warning("move %s failed: %s", uid, e)

    async def close_match(self, match: dict, why: str) -> None:
        if match.get("message") and match.get("channel"):
            ch = self.bot.get_channel(int(match["channel"]))
            if ch is not None:
                try:
                    await ch.get_partial_message(int(match["message"])).edit(
                        content=mx.finished_text(match, why), view=None)
                except discord.HTTPException:
                    pass

    async def tick(self) -> None:
        """Every 30 s: expire ready checks and free voice from matches that ran too long."""
        g = self.bot.guild
        if g is None or self.channel() is None:
            return
        async with self.lock:
            st = self.state()
            changed = bool(mx.expire_ready_check(st))
            for m in mx.stale_matches(st):
                mx.end_match(st, m["n"])
                await self.close_match(m, "ended (timed out)")
                changed = True
            if changed:
                self.save(st)
                await self.refresh(st)

    # -- button handlers -------------------------------------------------------
    async def on_join(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        async with self.lock:
            st = self.state()
            res = mx.join(st, inter.user.id, inter.user.display_name)
            if res in ("already", "in_match"):
                await inter.followup.send(
                    "You're already in this lobby." if res == "already"
                    else "You're in a running match. Press Match Over on it first.", ephemeral=True)
                return
            self.save(st)
            await inter.edit_original_response(content=mx.board_text(st, await self.build_line()), view=LobbyView(self))
            if res == "waitlist":
                await inter.followup.send("The lobby is full, so you're on the waitlist.", ephemeral=True)

    async def on_leave(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        async with self.lock:
            st = self.state()
            if not mx.leave(st, inter.user.id):
                await inter.followup.send("You weren't in this lobby.", ephemeral=True)
                return
            self.save(st)
            await inter.edit_original_response(content=mx.board_text(st, await self.build_line()), view=LobbyView(self))

    async def on_ready(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        async with self.lock:
            st = self.state()
            res = mx.ready(st, inter.user.id)
            msgs = {"not_checking": "No ready check right now. It starts when 10 players are in.",
                    "not_in_lobby": "You're not one of the 10 players in this lobby.",
                    "already": "You're already marked ready."}
            if res in msgs:
                await inter.followup.send(msgs[res], ephemeral=True)
                return
            self.save(st)
            if res == "all_ready":
                await self.start(inter.guild, st)
            else:
                await inter.edit_original_response(content=mx.board_text(st, await self.build_line()),
                                                  view=LobbyView(self))

    async def on_role(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        role = discord.utils.get(inter.guild.roles, name=ROLE_NAME)
        if role is None:
            await inter.followup.send("The Playtester role isn't set up yet.", ephemeral=True)
            return
        try:
            if role in inter.user.roles:
                await inter.user.remove_roles(role, reason="Relay Keeper: Playtester toggle")
                text = "Playtester role removed."
            else:
                await inter.user.add_roles(role, reason="Relay Keeper: Playtester toggle")
                text = "You're a Playtester now. Thanks for helping test!"
        except discord.Forbidden:
            text = "I can't hand out that role yet (it needs to sit below mine). Ryan has been told."
            await self.bot.report("matches", RuntimeError("Playtester role is above Relay Keeper's role"))
        await inter.followup.send(text, ephemeral=True)

    async def on_over(self, inter: discord.Interaction) -> None:
        await inter.response.defer()
        async with self.lock:
            st = self.state()
            match = next((m for m in st["matches"] if m.get("message") == inter.message.id), None)
            if match is None:
                await inter.edit_original_response(view=None)
                return
            players = [int(p[0]) for p in match["team1"] + match["team2"]]
            if inter.user.id not in players and not can_manage(inter.user):
                await inter.followup.send("Only this match's players can end it.", ephemeral=True)
                return
            mx.end_match(st, match["n"])
            self.save(st)
            await self.close_match(match, "is over")
            await self.refresh(st)


class LobbyView(discord.ui.View):
    def __init__(self, board: MatchBoard):
        super().__init__(timeout=None)
        self.board = board

    @discord.ui.button(label="Join", style=discord.ButtonStyle.success, custom_id="relay:match:join")
    async def join(self, inter: discord.Interaction, _):
        await self.board.on_join(inter)

    @discord.ui.button(label="Leave", style=discord.ButtonStyle.secondary, custom_id="relay:match:leave")
    async def leave(self, inter: discord.Interaction, _):
        await self.board.on_leave(inter)

    @discord.ui.button(label="Ready", style=discord.ButtonStyle.primary, custom_id="relay:match:ready")
    async def ready(self, inter: discord.Interaction, _):
        await self.board.on_ready(inter)

    @discord.ui.button(label="Playtester Role", style=discord.ButtonStyle.secondary, custom_id="relay:match:role")
    async def role(self, inter: discord.Interaction, _):
        await self.board.on_role(inter)


class MatchView(discord.ui.View):
    def __init__(self, board: MatchBoard):
        super().__init__(timeout=None)
        self.board = board

    @discord.ui.button(label="Match Over", style=discord.ButtonStyle.danger, custom_id="relay:match:over")
    async def over(self, inter: discord.Interaction, _):
        await self.board.on_over(inter)
