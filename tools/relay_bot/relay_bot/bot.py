"""Relay Keeper: the Discord manager bot for The Relay (Phase 1).

Runs 24/7 on its own server. Every minute it pulls the relay-mailbox repo and
posts what threads left in outbox/; every few minutes it checks the launcher's
update server for new LIVE/DEV builds and launcher versions and announces
them; it archives the feedback channel to the mailbox; and it answers
/download, /patchnotes, /status, /bot and the owner's private /todo.
"""
from __future__ import annotations

import asyncio
import datetime as dt
import logging
import shutil
import time
import traceback

import aiohttp
import discord
from discord import app_commands
from discord.ext import tasks

from . import config as cfgmod
from . import guides as gd
from . import holds
from . import layout
from . import matches as mx
from . import todo as td
from .match_board import LobbyView, MatchBoard, MatchView
from .formatting import (build_announcement, entry_key, format_items, new_entries, note_keys, patch_notes_text, report_text,
                         scrub_mentions, split_post, with_ping)
from .mailbox import MAX_ATTACH, Mailbox, routed_purpose, scan_ops, scan_outbox
from .store import Store

log = logging.getLogger("relay_bot")
UA = {"User-Agent": "RelayKeeper (discord bot, 1.0)"}
DEFAULT_DIGEST_HOURS = 24.0  # Ryan, 2026-12-15: build updates at most once a day


def utcnow() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


class RelayKeeper(discord.Client):
    def __init__(self, cfg: cfgmod.Config):
        intents = discord.Intents.default()
        intents.message_content = True  # feedback archive reads message text
        super().__init__(intents=intents, allowed_mentions=discord.AllowedMentions.none())
        self.cfg = cfg
        self.store = Store(f"{cfg.data_dir}/relay-bot.sqlite3")
        self.mailbox = Mailbox(cfg.mailbox_path, cfg.mailbox_remote, cfg.ssh_key)
        self.tree = app_commands.CommandTree(self)
        self.http_session: aiohttp.ClientSession | None = None
        self.started = time.time()
        self.health: dict[str, str] = {}
        self._last_heartbeat = 0.0
        self._mail_lock = asyncio.Lock()
        self._last_sent: list = []
        self.matchboard = MatchBoard(self)
        self.guide_files = gd.GuideFiles(f"{cfg.data_dir}/guides", cfg.mailbox_remote, cfg.ssh_key)
        self.guides = gd.Guides(self.guide_files.path)
        self.todo = td.Todo(self, td.TodoFiles(f"{cfg.data_dir}/todo", cfg.mailbox_remote, cfg.ssh_key))
        register_commands(self)
        td.register(self, self.tree, self.todo)

    # -- lifecycle ----------------------------------------------------------
    async def setup_hook(self) -> None:
        self.http_session = aiohttp.ClientSession(headers=UA, timeout=aiohttp.ClientTimeout(total=30))
        # Persistent buttons: the sign-up board and match cards keep working across restarts.
        self.add_view(LobbyView(self.matchboard))
        self.add_view(MatchView(self.matchboard))
        self.add_dynamic_items(gd.VoyagerMenu, gd.AbilityButton)  # Voyager guides

    async def on_ready(self) -> None:
        guild = self.guild
        log.info("Logged in as %s in %s", self.user, guild)
        if guild is not None:
            self.tree.copy_global_to(guild=guild)
            await self.tree.sync(guild=guild)
        await self.adopt_old_posts()
        for loop in (self.mailbox_loop, self.builds_loop, self.feedback_loop, self.match_loop, self.guides_loop,
                     self.todo_loop):
            if not loop.is_running():
                loop.start()

    async def close(self) -> None:
        if self.http_session:
            await self.http_session.close()
        await super().close()

    @property
    def guild(self) -> discord.Guild | None:
        if self.cfg.guild_id:
            return self.get_guild(self.cfg.guild_id)
        return self.guilds[0] if self.guilds else None

    def channel_for(self, purpose: str) -> discord.abc.Messageable | None:
        cid = self.store.get(f"channel:{purpose}")
        if cid is None and purpose == "feedback":
            cid = cfgmod.DEFAULT_FEEDBACK_CHANNEL
        return self.get_channel(int(cid)) if cid else None

    def ping_id(self) -> int | None:
        g = self.guild
        return g.owner_id if g else None

    async def report(self, where: str, err: BaseException) -> None:
        self.health[where] = f"{utcnow():%H:%M} UTC: {type(err).__name__}: {err}"[:300]
        log.error("%s failed: %s", where, "".join(traceback.format_exception(err)))
        ch = self.channel_for("bot_log")
        if ch:
            try:
                await ch.send(scrub_mentions(f"⚠️ {where}: `{type(err).__name__}: {str(err)[:300]}`"))
            except discord.HTTPException:
                pass

    def ok(self, where: str) -> None:
        self.health[where] = f"ok at {utcnow():%H:%M} UTC"

    # -- sending ------------------------------------------------------------
    async def send_text(self, ch: discord.abc.Messageable, text: str, ping: bool = True) -> list[str]:
        uid = self.ping_id() if ping else None
        mentions = discord.AllowedMentions(everyone=False, roles=False, users=[discord.Object(uid)] if uid else False)
        links = []
        self._last_sent = []
        for i, chunk in enumerate(split_post(text, 1990 - 25)):
            msg = await ch.send(with_ping(chunk, uid) if i == 0 else chunk, allowed_mentions=mentions)
            links.append(msg.jump_url)
            self._last_sent.append(msg)
        return links

    async def post_replacing(self, key: str, ch: discord.abc.Messageable, text: str) -> list[str]:
        """Post a version announcement and delete the bot's previous post about the same item
        (Ryan: each channel shows only the latest post per game version / launcher)."""
        links = await self.send_text(ch, text, ping=False)
        new = [[m.channel.id, m.id] for m in self._last_sent]
        for cid, mid in self.store.get(f"lastpost:{key}", []):
            try:
                old_ch = self.get_channel(int(cid)) or await self.fetch_channel(int(cid))
                await old_ch.get_partial_message(int(mid)).delete()
            except (discord.NotFound, discord.Forbidden):
                pass  # already gone, or no longer reachable
        self.store.set(f"lastpost:{key}", new)
        return links

    # Version posts made before the bot tracked them: (store key, channel purpose, first line).
    ADOPT = (("launcher", "builds", "## A new launcher is out"),
             ("build:main", "builds", "## LIVE build "),
             ("build:beta", "beta_builds", "## DEV build "),
             ("build:beta", "beta_builds", "## BETA build "))

    async def adopt_old_posts(self) -> None:
        """Remember the bot's newest existing version post per item, so the next
        announcement replaces it even if it was posted before replacing existed."""
        for key, purpose, prefix in self.ADOPT:
            if self.store.get(f"lastpost:{key}") is not None:
                continue
            ch = self.channel_for(purpose)
            if ch is None:
                continue
            try:
                async for msg in ch.history(limit=100):
                    if msg.author.id == self.user.id and msg.content.startswith(prefix):
                        self.store.set(f"lastpost:{key}", [[ch.id, msg.id]])
                        log.info("Adopted %s post %s", key, msg.id)
                        break
            except discord.HTTPException as e:
                await self.report(f"adopt {key}", e)

    # -- mailbox: thread updates -> Discord --------------------------------
    @tasks.loop(seconds=60)
    async def mailbox_loop(self) -> None:
        async with self._mail_lock:
            try:
                await asyncio.to_thread(self.mailbox.pull)
                posted = await self.process_outbox()
                posted += await self.process_ops()
                if time.time() - self._last_heartbeat > 1800:
                    self._last_heartbeat = time.time()
                    await asyncio.to_thread(self.mailbox.heartbeat, self.health_info())
                    await asyncio.to_thread(self.mailbox.write_json, "status/channels.json", self.channel_map())
                msg = f"Relay Keeper: posted {posted} outbox file(s)" if posted else "Relay Keeper: heartbeat"
                await asyncio.to_thread(self.mailbox.push, msg)
                self.ok("mailbox")
            except Exception as e:  # keep the loop alive
                await self.report("mailbox", e)

    async def process_outbox(self) -> int:
        ch = self.channel_for("updates")
        batch = scan_outbox(self.mailbox.outbox, utcnow())
        done = 0
        for post, sidecar in batch.routed:
            try:
                purpose = routed_purpose(sidecar)
                target = self.channel_for(purpose)
                if target is None:
                    continue  # wait until this purpose has a channel
                body = post.read_text(encoding="utf-8-sig")
                links = await self.send_text(target, body, ping=False)
                dest, note = "sent", " ".join(links) or "empty"
            except (OSError, ValueError, discord.HTTPException) as e:
                dest, note = "failed", f"{type(e).__name__}: {e}"
            self.mailbox.move(post, dest, note)
            self.mailbox.move(sidecar, dest)
            done += 1
        if holds.hold_until(self.store, "main", utcnow()):
            # LIVE news waits in outbox/ until the go-live time (holds.py).
            batch.items = [p for p in batch.items if not holds.has_live_line(p.read_text(encoding="utf-8"))]
        if ch is None:
            return done  # unrouted files wait for the updates channel
        # Text updates go out as a digest at most once per interval (Ryan, 12-15: once a day).
        # Attachments (like the daily roadmap PDF) still post as soon as they arrive.
        hours = float(self.store.get("digest_hours", DEFAULT_DIGEST_HOURS))
        last = float(self.store.get("updates:last_post", 0))
        if batch.statuses and holds.away_until(self.store, utcnow()):
            # Away mode (holds.py): the newest status checklist posts right away with
            # Ryan's ping; LIVE:/BETA: items still wait for their digest window.
            for old in batch.statuses[:-1]:
                self.mailbox.move(old, "sent", "superseded by a newer status")
                done += 1
            batch.statuses = batch.statuses[-1:]
            if batch.items and time.time() - last >= hours * 3600:
                self.store.set("updates:last_post", time.time())
            else:
                batch.items = []
        elif (batch.items or batch.statuses) and time.time() - last >= hours * 3600:
            self.store.set("updates:last_post", time.time())
            # Only the newest status checklist matters; older ones are superseded.
            for old in batch.statuses[:-1]:
                self.mailbox.move(old, "sent", "superseded by a newer status")
                done += 1
            batch.statuses = batch.statuses[-1:]
        else:
            batch.items, batch.statuses = [], []
        for f, cap in batch.attachments:
            try:
                if f.stat().st_size > MAX_ATTACH:
                    raise ValueError("over Discord's 9.5 MB upload limit")
                text = cap.read_text(encoding="utf-8").strip() if cap else f"\U0001F4C4 {f.name}"
                uid = self.ping_id()
                msg = await ch.send(with_ping(scrub_mentions(text), uid)[:1990], file=discord.File(str(f)),
                                    allowed_mentions=discord.AllowedMentions(
                                        everyone=False, roles=False, users=[discord.Object(uid)] if uid else False))
                self.mailbox.move(f, "sent", msg.jump_url)
                if cap:
                    self.mailbox.move(cap, "sent")
            except Exception as e:
                self.mailbox.move(f, "failed", f"{type(e).__name__}: {e}")
                if cap:
                    self.mailbox.move(cap, "failed")
            done += 1
        if batch.items:
            texts = [p.read_text(encoding="utf-8") for p in batch.items]
            body = format_items(texts)
            try:
                links = await self.send_text(ch, body) if body else []
                for p in batch.items:
                    self.mailbox.move(p, "sent", " ".join(links) or "empty")
            except discord.HTTPException as e:
                for p in batch.items:
                    self.mailbox.move(p, "failed", f"{type(e).__name__}: {e}")
            done += len(batch.items)
        for p in batch.statuses:
            text = scrub_mentions(p.read_text(encoding="utf-8")).strip()
            try:
                links = await self.send_text(ch, text) if text else []
                self.mailbox.move(p, "sent", " ".join(links) or "empty")
            except discord.HTTPException as e:
                self.mailbox.move(p, "failed", f"{type(e).__name__}: {e}")
            done += 1
        return done

    # -- Voyager guide clips: their own branch and loop, so a big download never holds up posts ---
    @tasks.loop(seconds=60)
    async def guides_loop(self) -> None:
        try:
            await asyncio.to_thread(self.guide_files.pull)
            free = shutil.disk_usage(self.guide_files.path).free / 1e9
            self.health["guides"] = f"ok at {utcnow():%H:%M} UTC, {free:.1f} GB disk free"
        except Exception as e:  # keep the loop alive; report a repeating problem only once
            if self.health.get("guides", "ok").startswith("ok"):
                await self.report("guides", e)

    # -- the owner's private checklist (todo.py) ----------------------------
    @tasks.loop(seconds=60)
    async def todo_loop(self) -> None:
        failed = None
        for step in (lambda: self.todo.sync(asyncio.to_thread), lambda: self.todo.morning(utcnow()),
                     lambda: self.todo.reminders(utcnow())):
            try:  # one by one: with GitHub down, the DMs still go out from the last copy
                await step()
            except Exception as e:  # keep the loop alive; report a repeating problem only once
                failed = failed or e
        if failed is None:
            self.ok("todo")
        elif self.health.get("todo", "ok").startswith("ok"):
            await self.report("todo", failed)

    # -- mailbox: server actions requested by threads -----------------------
    async def process_ops(self) -> int:
        """Run ops/*.json requests (see README). Each file moves to sent/ or failed/ with the result."""
        g = self.guild
        if g is None:
            return 0
        done = 0
        for f, op in scan_ops(self.mailbox.path / "ops"):
            try:
                if isinstance(op, Exception):
                    raise op
                kind = op.get("op")
                if kind == "create_channel":
                    result = await self.op_create_channel(g, op)
                elif kind == "layout":
                    result = await layout.run_layout(self, g, op)
                elif kind == "away":
                    result = holds.set_away(self.store, op, utcnow())
                elif kind == "digest":
                    hours = float(op.get("hours", DEFAULT_DIGEST_HOURS))
                    if not 0 <= hours <= 48:
                        raise ValueError("digest hours must be 0-48")
                    self.store.set("digest_hours", hours)
                    result = f"digest every {hours:g} h"
                elif kind == "hold":
                    result = holds.set_hold(self.store, op)
                elif kind == "post":
                    # A version post for any channel; "key" (e.g. "main", "beta", "launcher") replaces
                    # the bot's previous post with the same key, wherever it was.
                    ch = layout.channel(g, op["channel"])
                    text = scrub_mentions(str(op.get("text", "")).strip())
                    if op.get("key"):
                        links = await self.post_replacing(f"post:{op['key']}", ch, text)
                    else:
                        links = await self.send_text(ch, text, ping=False)
                    result = " ".join(links)
                elif kind == "delete":
                    # Remove the bot's own earlier posts by message id (only messages Relay Keeper wrote).
                    ch = layout.channel(g, op["channel"])
                    gone = 0
                    for mid in op.get("messages", []):
                        try:
                            msg = await ch.fetch_message(int(mid))
                        except discord.NotFound:
                            continue
                        if msg.author.id != self.user.id:
                            raise ValueError(f"message {mid} was not posted by Relay Keeper")
                        await msg.delete()
                        gone += 1
                    result = f"deleted {gone} message(s) in #{ch.name}"
                elif kind == "match_board":
                    # Point the matches purpose at a channel and (re)post the sign-up board there.
                    ch = layout.channel(g, op["channel"])
                    self.store.set("channel:matches", ch.id)
                    if op.get("build") in ("live", "dev"):
                        self.store.set("match:build", op["build"])
                    async with self.matchboard.lock:
                        await self.matchboard.refresh(self.matchboard.state(), repost=True)
                    result = f"board posted in #{ch.name}"
                elif kind == "guide_board":
                    # Post or update the Voyager guide board (guides.py) from the newest guide files.
                    if not await asyncio.to_thread(self.guide_files.current):
                        raise ValueError("the newest guide files are still downloading; try again in a few minutes")
                    result = await gd.post_board(self, layout.channel(g, op["channel"]))
                elif kind == "set_avatar":
                    img = (self.mailbox.path / op["file"]).resolve()
                    if self.mailbox.path.resolve() not in img.parents:
                        raise ValueError("avatar file must be inside the mailbox")
                    await self.user.edit(avatar=img.read_bytes())
                    result = f"avatar set from {op['file']}"
                else:
                    raise ValueError(f"unknown op {kind!r}")
                self.mailbox.move(f, "sent", result)
            except Exception as e:
                self.mailbox.move(f, "failed", f"{type(e).__name__}: {e}")
            done += 1
        return done

    async def op_create_channel(self, g: discord.Guild, op: dict) -> str:
        """Create (or reuse) a text channel, optionally read-only, and post or update a pinned message."""
        name = str(op["name"]).strip().lower().replace(" ", "-")[:90]
        category = None
        if op.get("category"):
            category = discord.utils.find(lambda c: c.name.lower() == str(op["category"]).lower(), g.categories)
        ch = discord.utils.get(g.text_channels, name=name)
        if ch is None:
            overwrites = {}
            if op.get("read_only"):
                overwrites = {
                    g.default_role: discord.PermissionOverwrite(send_messages=False, add_reactions=True,
                                                                create_public_threads=False),
                    g.me: discord.PermissionOverwrite(send_messages=True, view_channel=True),
                }
            extra = {"position": int(op["position"])} if op.get("position") is not None else {}
            ch = await g.create_text_channel(name, topic=str(op.get("topic", ""))[:1024] or None,
                                             category=category, overwrites=overwrites,
                                             reason="Relay Keeper: requested via relay-mailbox", **extra)
        elif op.get("topic") is not None:
            await ch.edit(topic=str(op["topic"])[:1024])
        text = scrub_mentions(str(op.get("message", "")).strip())
        if text:
            key = f"op_msg:{ch.id}"
            mid = self.store.get(key)
            msg = None
            if mid:
                try:
                    msg = await ch.fetch_message(int(mid))
                    await msg.edit(content=text[:1990])
                except discord.NotFound:
                    msg = None
            if msg is None:
                msg = await ch.send(text[:1990])
                self.store.set(key, msg.id)
                if op.get("pin"):
                    try:
                        await msg.pin(reason="Relay Keeper")
                    except discord.Forbidden:
                        log.warning("No permission to pin in #%s; message left unpinned", ch.name)
            return msg.jump_url
        return ch.jump_url

    # -- builds and launcher -----------------------------------------------
    async def fetch_json(self, url: str):
        assert self.http_session
        async with self.http_session.get(url, headers={"Cache-Control": "no-cache"}) as r:
            if r.status == 404:
                return None
            r.raise_for_status()
            return await r.json(content_type=None)

    def manifest_url(self, channel: str) -> str | None:
        if channel == "main":
            return self.cfg.update_base + "channels/main/manifest.json"
        if self.cfg.beta_code:
            return self.cfg.update_base + f"channels/beta-{self.cfg.beta_code}/manifest.json"
        return None

    async def current_builds(self) -> dict:
        out = {}
        for ch in ("main", "beta"):
            url = self.manifest_url(ch)
            out[ch] = await self.fetch_json(url) if url else None
        out["launcher"] = await self.fetch_json(self.cfg.update_base + "launcher/latest.json")
        return out

    @tasks.loop(minutes=3)
    async def builds_loop(self) -> None:
        try:
            builds = await self.current_builds()
            for ch, purpose in (("main", "builds"), ("beta", "beta_builds")):
                m = builds.get(ch)
                if not m:
                    continue
                version = m.get("version")
                last = self.store.get(f"build:{ch}")
                notes = m.get("notes", [])
                seen = self.store.get(f"note_lines_seen:{ch}")
                if seen is None:
                    # Before 2026-12-22 whole entries were remembered: count their lines as announced.
                    old = set(self.store.get(f"notes_seen:{ch}", []))
                    seen = sorted(note_keys([e for e in notes if entry_key(e) in old]))
                    self.store.set(f"note_lines_seen:{ch}", seen)
                seen = set(seen)
                if last is None:  # first run: remember, don't announce old builds
                    self.store.set(f"build:{ch}", version)
                    self.store.set(f"note_lines_seen:{ch}", sorted(seen | note_keys(notes)))
                    continue
                if version == last:
                    continue
                if holds.hold_until(self.store, ch, utcnow()):
                    continue  # held until go-live: announce on the first pass after it
                if ch == "beta":
                    # DEV publishes after every merge; its post goes out at most once per digest
                    # interval, for the newest build, with every patch note since the last post.
                    hours = float(self.store.get("digest_hours", DEFAULT_DIGEST_HOURS))
                    if time.time() - float(self.store.get("build:beta:posted", 0)) < hours * 3600:
                        continue
                target = self.channel_for(purpose)
                if target is None:
                    continue  # not set up yet: keep it pending until a channel is picked
                fresh = new_entries(notes, seen)
                await self.post_replacing(f"build:{ch}", target, build_announcement(ch, m, fresh, self.cfg.download_url))
                self.store.set(f"build:{ch}", version)
                self.store.set(f"build:{ch}:posted", time.time())
                self.store.set(f"note_lines_seen:{ch}", sorted(seen | note_keys(notes)))
            lv = builds.get("launcher")
            if lv:
                last = self.store.get("build:launcher")
                if last is None:
                    self.store.set("build:launcher", lv.get("sha256"))
                elif (lv.get("sha256") != last and not holds.hold_until(self.store, "launcher", utcnow())
                      and (target := self.channel_for("builds"))):
                    await self.post_replacing("launcher", target, f"## A new launcher is out\nIt updates itself the next time you "
                                                 f"open it. New players: <{self.cfg.download_url}>")
                    self.store.set("build:launcher", lv.get("sha256"))
            self.ok("builds")
        except Exception as e:
            await self.report("builds", e)

    # -- 5v5 test-match sign-ups -------------------------------------------
    @tasks.loop(seconds=30)
    async def match_loop(self) -> None:
        try:
            await self.matchboard.tick()
            self.ok("matches")
        except Exception as e:
            await self.report("matches", e)

    # -- feedback archive -> mailbox ---------------------------------------
    @tasks.loop(minutes=10)
    async def feedback_loop(self) -> None:
        ch = self.channel_for("feedback")
        if not isinstance(ch, discord.TextChannel):
            return
        try:
            after_id = self.store.get("feedback:last_id")
            after = discord.Object(int(after_id)) if after_id else discord.Object(
                discord.utils.time_snowflake(utcnow() - dt.timedelta(days=7)))
            sources = [ch] + list(ch.threads)
            lines: dict[str, list[str]] = {}
            newest = int(after.id)
            for src in sources:
                async for m in src.history(after=after, limit=500, oldest_first=True):
                    # In-game Bug report / Feedback posts come through a webhook
                    # (author.bot is set on those too), so keep them; skip other bots.
                    from_game = m.webhook_id is not None and bool(m.embeds)
                    if m.author.bot and not from_game:
                        continue
                    newest = max(newest, m.id)
                    where = f" (thread: {src.name})" if src is not ch else ""
                    text = m.content.replace("\n", " / ").strip()
                    if from_game:
                        text = (text + " " + report_text([e.to_dict() for e in m.embeds])).strip()
                    files = " ".join(a.url for a in m.attachments)
                    day = m.created_at.strftime("%Y-%m-%d")
                    lines.setdefault(day, []).append(
                        f"- {m.created_at:%H:%M} UTC **{m.author.display_name}**{where}: {text} {files} [link]({m.jump_url})".rstrip())
            if lines:
                async with self._mail_lock:
                    await asyncio.to_thread(self.mailbox.pull)
                    for day, ls in sorted(lines.items()):
                        await asyncio.to_thread(self.mailbox.write, f"feedback/{day}.md", "\n".join(ls) + "\n", True)
                    await asyncio.to_thread(self.mailbox.push, f"Relay Keeper: archive {sum(map(len, lines.values()))} feedback message(s)")
                self.store.set("feedback:last_id", str(newest))
            self.ok("feedback")
        except Exception as e:
            await self.report("feedback", e)

    # -- info ---------------------------------------------------------------
    def channel_map(self) -> dict:
        out = {}
        for p in cfgmod.PURPOSES:
            ch = self.channel_for(p)
            out[p] = {"id": str(ch.id), "name": getattr(ch, "name", "?")} if ch else None
        return out

    def health_info(self) -> dict:
        up = int(time.time() - self.started)
        return {"version": self.cfg.version, "uptime_s": up, "loops": dict(self.health),
                "channels": {k: (v["name"] if v else None) for k, v in self.channel_map().items()},
                "holds": {i: t.strftime("%Y-%m-%dT%H:%M:%SZ") for i in holds.ITEMS
                          if (t := holds.hold_until(self.store, i, utcnow()))},
                "away_until": (t.strftime("%Y-%m-%dT%H:%M:%SZ") if (t := holds.away_until(self.store, utcnow()))
                               else None)}


# ---------------------------------------------------------------- commands

def is_tester(member) -> bool:
    perms = getattr(member, "guild_permissions", None)
    if perms and perms.manage_guild:
        return True
    return any(r.name.lower() in ("tester", "beta tester", "dev tester") for r in getattr(member, "roles", []))


def register_commands(bot: RelayKeeper) -> None:
    tree = bot.tree

    @tree.command(name="download", description="Get The Relay's launcher")
    async def download(inter: discord.Interaction):
        await inter.response.send_message(
            f"**The Relay Launcher**: <{bot.cfg.download_url}>\n"
            "It installs the game and keeps it up to date. The first time, Windows may say "
            "\"Windows protected your PC\": press **More info**, then **Run anyway**.", ephemeral=True)

    @tree.command(name="patchnotes", description="Latest patch notes")
    @app_commands.describe(version="LIVE (default) or DEV")
    @app_commands.choices(version=[app_commands.Choice(name="LIVE", value="main"),
                                   app_commands.Choice(name="DEV", value="beta")])
    async def patchnotes(inter: discord.Interaction, version: app_commands.Choice[str] | None = None):
        ch = version.value if version else "main"
        if ch == "beta" and not is_tester(inter.user):
            await inter.response.send_message("DEV notes are for testers.", ephemeral=True)
            return
        await inter.response.defer(ephemeral=True)
        notes, label = [], "LIVE" if ch == "main" else "DEV"
        url = bot.manifest_url(ch)
        m = await bot.fetch_json(url) if url else None
        if m:
            notes = m.get("notes", [])
            label += f" {m.get('version', '')}"
        text = patch_notes_text(notes[:3], f"Patch notes ({label.strip()})") if notes else "No patch notes found."
        chunks = split_post(text)
        await inter.followup.send(chunks[0], ephemeral=True)
        for c in chunks[1:3]:
            await inter.followup.send(c, ephemeral=True)

    @tree.command(name="status", description="Current game versions")
    async def status(inter: discord.Interaction):
        await inter.response.defer(ephemeral=True)
        b = await bot.current_builds()
        lines = ["**The Relay status**"]
        main = b.get("main")
        lines.append(f"LIVE build: **{main.get('version')}** (published {main.get('published', '?')})" if main
                     else "LIVE build: not published yet")
        if is_tester(inter.user):
            beta = b.get("beta")
            lines.append(f"DEV build: **{beta.get('version')}**" if beta else "DEV build: unknown")
        lv = b.get("launcher")
        if lv:
            lines.append(f"Launcher: published {lv.get('published', '?')}")
        await inter.followup.send("\n".join(lines), ephemeral=True)

    botgrp = app_commands.Group(name="bot", description="Relay Keeper settings",
                                default_permissions=discord.Permissions(manage_guild=True))

    @botgrp.command(name="channel", description="Choose where a kind of post goes")
    @app_commands.describe(purpose="What to post there", channel="The channel")
    @app_commands.choices(purpose=[app_commands.Choice(name=f"{k}: {v}"[:100], value=k)
                                   for k, v in cfgmod.PURPOSES.items()])
    async def set_channel(inter: discord.Interaction, purpose: app_commands.Choice[str], channel: discord.TextChannel):
        perms = channel.permissions_for(channel.guild.me)
        if not (perms.send_messages and perms.view_channel):
            await inter.response.send_message(f"I can't post in {channel.mention}. Give me View and Send there first.",
                                              ephemeral=True)
            return
        bot.store.set(f"channel:{purpose.value}", channel.id)
        bot._last_heartbeat = 0  # publish the new map to the mailbox on the next pass
        await inter.response.send_message(f"{purpose.value} posts now go to {channel.mention}.", ephemeral=True)

    @botgrp.command(name="health", description="Bot version, uptime and loop status")
    async def health(inter: discord.Interaction):
        info = bot.health_info()
        up = dt.timedelta(seconds=info["uptime_s"])
        lines = [f"**Relay Keeper** {info['version']}, up {up}"]
        lines += [f"- {k}: {v}" for k, v in sorted(info["loops"].items())] or ["- loops starting"]
        hours = float(bot.store.get("digest_hours", DEFAULT_DIGEST_HOURS))
        nxt = float(bot.store.get("updates:last_post", 0)) + hours * 3600
        lines.append(f"Update digest: every {hours:g} h, next window " +
                     (f"<t:{int(nxt)}:R>" if nxt > time.time() else "open now"))
        for item, until in info["holds"].items():
            lines.append(f"Held until go-live: {item} posts wait until <t:{int(holds.parse_time(until).timestamp())}:f>")
        if info.get("away_until"):
            lines.append(f"Away mode: status checklists post right away until "
                         f"<t:{int(holds.parse_time(info['away_until']).timestamp())}:f>")
        lines.append("Channels: " + ", ".join(f"{k} = {('#' + v) if v else 'not set'}"
                                               for k, v in info["channels"].items()))
        await inter.response.send_message("\n".join(lines)[:1990], ephemeral=True)

    @botgrp.command(name="digest", description="How often thread updates are posted (hours)")
    @app_commands.describe(hours="Hours between update posts, e.g. 4 (0 posts as soon as they arrive)")
    async def digest(inter: discord.Interaction, hours: app_commands.Range[float, 0, 48]):
        bot.store.set("digest_hours", hours)
        await inter.response.send_message(f"Thread updates now post at most every {hours:g} hours.", ephemeral=True)

    @botgrp.command(name="test", description="Post a test message to the updates channel")
    async def test(inter: discord.Interaction):
        ch = bot.channel_for("updates")
        if ch is None:
            await inter.response.send_message("Pick the updates channel first with /bot channel.", ephemeral=True)
            return
        await bot.send_text(ch, format_items(["DEV: Relay Keeper test post"]))
        await inter.response.send_message("Posted.", ephemeral=True)

    tree.add_command(botgrp)

    matchgrp = app_commands.Group(name="match", description="5v5 test-match sign-ups",
                                  default_permissions=discord.Permissions(manage_guild=True))
    board = bot.matchboard

    @matchgrp.command(name="setup", description="Post the 5v5 sign-up board in a channel")
    async def match_setup(inter: discord.Interaction, channel: discord.TextChannel):
        bot.store.set("channel:matches", channel.id)
        bot._last_heartbeat = 0
        await inter.response.defer(ephemeral=True)
        async with board.lock:
            await board.refresh(board.state(), repost=True)
        await inter.followup.send(f"Sign-up board posted in {channel.mention}.", ephemeral=True)

    @matchgrp.command(name="start", description="Start the lobby now, even with fewer than 10 players")
    async def match_start(inter: discord.Interaction):
        await inter.response.defer(ephemeral=True)
        async with board.lock:
            st = board.state()
            if len(st["lobby"]["players"]) < 2:
                await inter.followup.send("A match needs at least 2 players.", ephemeral=True)
                return
            m = await board.start(inter.guild, st)
        await inter.followup.send(f"Match {m['n']} started.", ephemeral=True)

    @matchgrp.command(name="end", description="End a running match and free its voice channels")
    async def match_end(inter: discord.Interaction, number: int):
        await inter.response.defer(ephemeral=True)
        async with board.lock:
            st = board.state()
            m = mx.end_match(st, number)
            if m is None:
                await inter.followup.send(f"No running Match {number}.", ephemeral=True)
                return
            board.save(st)
            await board.close_match(m, "is over")
            await board.refresh(st)
        await inter.followup.send(f"Match {number} ended.", ephemeral=True)

    @matchgrp.command(name="reset", description="Empty the current lobby (running matches stay)")
    async def match_reset(inter: discord.Interaction):
        await inter.response.defer(ephemeral=True)
        async with board.lock:
            st = board.state()
            st["lobby"] = mx.new_lobby(st["lobby"]["n"])
            board.save(st)
            await board.refresh(st)
        await inter.followup.send("Lobby emptied.", ephemeral=True)

    @matchgrp.command(name="build", description="Which build sign-ups say to play")
    @app_commands.choices(build=[app_commands.Choice(name="LIVE", value="live"),
                                 app_commands.Choice(name="DEV", value="dev")])
    async def match_build(inter: discord.Interaction, build: app_commands.Choice[str]):
        bot.store.set("match:build", build.value)
        await inter.response.defer(ephemeral=True)
        async with board.lock:
            await board.refresh(board.state())
        await inter.followup.send(f"Sign-ups now say to play the {build.name} build.", ephemeral=True)

    tree.add_command(matchgrp)


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    cfg = cfgmod.load()
    RelayKeeper(cfg).run(cfg.token, log_handler=None)
