"""Server layout operations for Relay Keeper, requested through mailbox ops/*.json.

A "layout" op holds a list of steps, run in order; each step's result is
reported, and a failing step doesn't stop the rest. Prefer "archive" (move to
a read-only Archive category); "delete_channel" removes a text or voice channel for good.

Steps (channels and categories are matched by id, or by exact name, case-insensitive):
  {"do": "snapshot"}                                   write status/guild.json
  {"do": "set_purpose", "purpose": "updates", "channel": "project-updates"}
  {"do": "ensure_category", "name": "News", "position": 1}
  {"do": "create_channel", "name": "patch-notes", "category": "News", "topic": "...", "read_only": true}
  {"do": "move", "channel": "general", "category": "Community", "position": 0, "sync": false}
  {"do": "rename", "channel": "old-name", "to": "new-name"}
  {"do": "topic", "channel": "general", "topic": "..."}
  {"do": "read_only", "target": "announcements"}       everyone can read, only the bot and admins post
  {"do": "private", "target": "DEV Lab", "roles": ["Tester"]}   hidden except for these roles
  {"do": "archive", "channel": "old-channel"}          move to Archive, read-only
  {"do": "order_categories", "order": ["Start Here", "News", ...]}
  {"do": "ensure_role", "name": "Tester", "color": "#45e680", "hoist": true}   hoist = shown separately
  {"do": "delete_channel", "channel": "old-channel"}    text or voice; Ryan allowed removals (2026-11-30)
  {"do": "voice", "name": "Match 1 · Team 1", "category": "5v5 Test Matches", "user_limit": 5, "position": 2}
                                                       create (or update) a voice channel in that category
"""
from __future__ import annotations

import discord

from .config import PURPOSES

ARCHIVE = "Archive"
KEY_PERMS = ("view_channel", "send_messages", "read_message_history", "manage_messages", "connect")


def _find(items, ref):
    if ref is None:
        return None
    s = str(ref).strip()
    if s.isdigit():
        for it in items:
            if it.id == int(s):
                return it
    s = s.lower().lstrip("#")
    for it in items:
        if it.name.lower() == s:
            return it
    return None


def channel(g: discord.Guild, ref):
    ch = _find([c for c in g.channels if not isinstance(c, discord.CategoryChannel)], ref)
    if ch is None:
        raise LookupError(f"no channel {ref!r}")
    return ch


def category(g: discord.Guild, ref):
    return _find(g.categories, ref)


def target(g: discord.Guild, ref):
    t = _find(g.channels, ref)  # channels and categories
    if t is None:
        raise LookupError(f"no channel or category {ref!r}")
    return t


def role(g: discord.Guild, ref):
    r = _find(g.roles, ref)
    if r is None:
        raise LookupError(f"no role {ref!r}")
    return r


def snapshot(g: discord.Guild) -> dict:
    def ow(c):
        out = {}
        for tgt, o in c.overwrites.items():
            allow, deny = o.pair()
            a = [p for p in KEY_PERMS if getattr(allow, p)]
            d = [p for p in KEY_PERMS if getattr(deny, p)]
            if a or d:
                out[getattr(tgt, "name", str(tgt.id))] = {"allow": a, "deny": d}
        return out

    def ch(c):
        return {"id": str(c.id), "name": c.name, "type": str(c.type), "position": c.position,
                "topic": getattr(c, "topic", None), "synced": c.permissions_synced, "overwrites": ow(c)}

    cats = [{"id": str(cat.id), "name": cat.name, "position": cat.position, "overwrites": ow(cat),
             "channels": [ch(c) for c in sorted(cat.channels, key=lambda c: c.position)]}
            for cat in sorted(g.categories, key=lambda c: c.position)]
    loose = [ch(c) for c in sorted(g.channels, key=lambda c: c.position)
             if c.category is None and not isinstance(c, discord.CategoryChannel)]
    roles = [{"id": str(r.id), "name": r.name, "position": r.position, "members": len(r.members),
              "managed": r.managed, "admin": r.permissions.administrator}
             for r in sorted(g.roles, key=lambda r: -r.position)]
    return {"guild": g.name, "members": g.member_count, "bot_top_role": g.me.top_role.name,
            "uncategorized": loose, "categories": cats, "roles": roles}


async def ensure_category(g: discord.Guild, name: str, position=None) -> discord.CategoryChannel:
    cat = category(g, name)
    if cat is None:
        cat = await g.create_category(name, reason="Relay Keeper layout")
    if position is not None and cat.position != int(position):
        await cat.edit(position=int(position))
    return cat


async def make_read_only(g: discord.Guild, t) -> None:
    ow = t.overwrites_for(g.default_role)
    ow.update(send_messages=False, create_public_threads=False, create_private_threads=False,
              send_messages_in_threads=False)
    await t.set_permissions(g.default_role, overwrite=ow, reason="Relay Keeper layout")
    await t.set_permissions(g.me, view_channel=True, send_messages=True, reason="Relay Keeper layout")


async def make_private(g: discord.Guild, t, roles: list) -> None:
    await t.set_permissions(g.me, view_channel=True, send_messages=True, read_message_history=True,
                            reason="Relay Keeper layout")
    for r in roles:
        await t.set_permissions(role(g, r), view_channel=True, read_message_history=True,
                                reason="Relay Keeper layout")
    ow = t.overwrites_for(g.default_role)
    ow.update(view_channel=False)
    await t.set_permissions(g.default_role, overwrite=ow, reason="Relay Keeper layout")


async def run_step(bot, g: discord.Guild, step: dict) -> str:
    do = step.get("do")
    if do == "snapshot":
        bot.mailbox.write_json("status/guild.json", snapshot(g))
        return "wrote status/guild.json"
    if do == "set_purpose":
        if step["purpose"] not in PURPOSES:
            raise ValueError(f"unknown purpose {step['purpose']!r}")
        ch = channel(g, step["channel"])
        bot.store.set(f"channel:{step['purpose']}", ch.id)
        bot._last_heartbeat = 0
        return f"{step['purpose']} -> #{ch.name}"
    if do == "ensure_category":
        cat = await ensure_category(g, step["name"], step.get("position"))
        return f"category {cat.name} at {cat.position}"
    if do == "create_channel":
        return await bot.op_create_channel(g, step)
    if do == "move":
        ch = channel(g, step["channel"])
        cat = await ensure_category(g, step["category"]) if step.get("category") else None
        kw = {"category": cat, "reason": "Relay Keeper layout"}
        if step.get("position") is not None:
            kw["position"] = int(step["position"])
        if step.get("sync"):
            kw["sync_permissions"] = True
        await ch.edit(**kw)
        return f"#{ch.name} -> {cat.name if cat else 'no category'}"
    if do == "rename":
        ch = target(g, step["channel"])
        old = ch.name
        await ch.edit(name=step["to"], reason="Relay Keeper layout")
        return f"{old} -> {step['to']}"
    if do == "topic":
        ch = channel(g, step["channel"])
        await ch.edit(topic=str(step["topic"])[:1024], reason="Relay Keeper layout")
        return f"topic set on #{ch.name}"
    if do == "read_only":
        t = target(g, step["target"])
        await make_read_only(g, t)
        return f"{t.name} read-only"
    if do == "private":
        t = target(g, step["target"])
        await make_private(g, t, step.get("roles", []))
        return f"{t.name} visible to {', '.join(step.get('roles', [])) or 'admins only'}"
    if do == "archive":
        ch = channel(g, step["channel"])
        cat = await ensure_category(g, ARCHIVE)
        await ch.edit(category=cat, sync_permissions=False, reason="Relay Keeper layout: archived")
        await make_read_only(g, ch)
        return f"#{ch.name} archived"
    if do == "order_categories":
        names = step["order"]
        for i, n in enumerate(names):
            cat = category(g, n)
            if cat is not None and cat.position != i:
                await cat.edit(position=i, reason="Relay Keeper layout")
        return "categories ordered"
    if do == "delete_channel":
        ch = channel(g, step["channel"])
        # Only current purposes count: the store can still hold a retired one ("matches"), which nobody can change.
        if any(str(ch.id) == str(bot.store.get(f"channel:{p}")) for p in PURPOSES):
            raise ValueError(f"#{ch.name} is one of the bot's channels; point that purpose elsewhere first")
        name = ch.name
        await ch.delete(reason="Relay Keeper layout")
        return f"#{name} deleted"
    if do == "voice":
        cat = await ensure_category(g, step["category"]) if step.get("category") else None
        name = str(step["name"]).strip()[:100]
        vc = discord.utils.find(lambda c: c.name.lower() == name.lower() and c.category == cat, g.voice_channels)
        kw = {"user_limit": max(0, min(99, int(step.get("user_limit", 0))))}
        if step.get("position") is not None:
            kw["position"] = int(step["position"])
        if vc is None:
            vc = await g.create_voice_channel(name, category=cat, reason="Relay Keeper layout", **kw)
            return f"voice {vc.name} created"
        await vc.edit(reason="Relay Keeper layout", **kw)
        return f"voice {vc.name} updated"
    if do == "ensure_role":
        r = _find(g.roles, step["name"])
        color = discord.Colour(int(str(step.get("color", "#99aab5")).lstrip("#"), 16))
        kw = {"colour": color, "mentionable": bool(step.get("mentionable")), "hoist": bool(step.get("hoist"))}
        if r is None:
            r = await g.create_role(name=step["name"], reason="Relay Keeper layout", **kw)
            return f"role {r.name} created"
        if "color" in step or "hoist" in step or "mentionable" in step:
            changes = {k: v for k, v in kw.items() if ("color" if k == "colour" else k) in step}
            await r.edit(reason="Relay Keeper layout", **changes)
            return f"role {r.name} updated"
        return f"role {r.name} exists"
    raise ValueError(f"unknown step {do!r}")


async def run_layout(bot, g: discord.Guild, op: dict) -> str:
    lines = []
    for i, step in enumerate(op.get("steps", []), 1):
        try:
            lines.append(f"{i}. ok: {await run_step(bot, g, step)}")
        except Exception as e:  # keep going; report every step
            lines.append(f"{i}. FAILED {step.get('do')}: {type(e).__name__}: {e}")
    return "\n".join(lines) or "no steps"
