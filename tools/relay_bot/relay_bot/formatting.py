"""Text formatting for Relay Keeper posts.

Pure functions (no Discord or network), so they are unit tested. The update
format matches the old PC poster (tools/discord_feedback/post_updates.ps1):
items start with "LIVE:" or "DEV:" ("BETA:" still works) and are grouped under
bold headers. Posts always say DEV.
"""
from __future__ import annotations

import re

MAX_POST = 1990
LIVE_HEADER = "**\U0001F680 LIVE**"
DEV_HEADER = "**\U0001F9EA DEV**"
OTHER_HEADER = "**Other**"

_MARKER = re.compile(r"(?:\U0001F680|\U0001F9EA)?\s*\b(LIVE|DEV|BETA)\b\s*:")
_ITEM = re.compile(r"^(LIVE|DEV|BETA):\s*(.*)$")
# Never let a thread's text ping people: neutralise @everyone/@here and raw mentions.
_MENTION = re.compile(r"@(everyone|here)|<@[!&]?\d+>")


def scrub_mentions(text: str) -> str:
    return _MENTION.sub(lambda m: m.group(0).replace("@", "@​"), text)


def format_items(texts: list[str]) -> str:
    """Merge update items from several files into one grouped post body."""
    groups: dict[str, list[str]] = {LIVE_HEADER: [], DEV_HEADER: [], OTHER_HEADER: []}
    for t in texts:
        marked = _MARKER.sub(lambda m: "\n" + m.group(1) + ":", t)
        for raw in marked.splitlines():
            line = raw.strip().lstrip("-•* ").strip()
            if not line:
                continue
            m = _ITEM.match(line)
            if m:
                item = m.group(2).strip()
                if item:
                    groups[LIVE_HEADER if m.group(1) == "LIVE" else DEV_HEADER].append("- " + item)
            else:
                groups[OTHER_HEADER].append("- " + line)
    out: list[str] = []
    for header, items in groups.items():
        if items:
            out.append(header)
            out.extend(items)
    return scrub_mentions("\n".join(out))


def split_post(text: str, limit: int = MAX_POST) -> list[str]:
    """Split a long post at line breaks into chunks Discord accepts."""
    text = text.strip()
    if len(text) <= limit:
        return [text] if text else []
    chunks: list[str] = []
    cur = ""
    for line in text.splitlines():
        while len(line) > limit:
            if cur:
                chunks.append(cur)
                cur = ""
            chunks.append(line[: limit - 1] + "…")
            line = line[limit - 1:]
        candidate = (cur + "\n" + line) if cur else line
        if len(candidate) > limit:
            chunks.append(cur)
            cur = line
        else:
            cur = candidate
    if cur:
        chunks.append(cur)
    return chunks


def with_ping(text: str, user_id: int | None) -> str:
    return (f"<@{user_id}>\n{text}" if user_id else text).strip()


def entry_key(entry: dict) -> str:
    return f"{entry.get('date', '')}|{entry.get('title', '')}"


def note_keys(entries: list[dict]) -> set[str]:
    """One key per patch note line. A day's entry keeps growing and its title can
    change, so lines, not entries, tell what has been announced."""
    return {f"{e.get('date', '')}|{n}" for e in entries for n in e.get("notes", [])}


def new_entries(notes: list[dict], seen: set[str]) -> list[dict]:
    """Patch note entries with only the lines not announced yet (note_keys), in the
    order given (newest first in a manifest)."""
    fresh = [{**e, "notes": [n for n in e.get("notes", []) if f"{e.get('date', '')}|{n}" not in seen]} for e in notes]
    return [e for e in fresh if e["notes"]]


def patch_notes_text(entries: list[dict], heading: str) -> str:
    """Patch note entries as Markdown, newest first, for a post or /patchnotes."""
    lines = [f"## {heading}"]
    for e in entries:
        title = e.get("title", "").strip() or "Update"
        date = e.get("date", "").strip()
        lines.append(f"**{title}**" + (f" ({date})" if date else ""))
        for n in e.get("notes", []):
            lines.append(f"- {n}")
    return scrub_mentions("\n".join(lines))


def build_announcement(channel: str, manifest: dict, notes: list[dict], download: str) -> str:
    version = manifest.get("version", "?")
    name = "LIVE" if channel == "main" else "DEV"
    head = f"## {name} build {version} is out"
    body = [head, f"Open the launcher to update, or get it here: <{download}>"]
    if notes:
        body.append(patch_notes_text(notes, "What's new").split("\n", 1)[1])
    return scrub_mentions("\n".join(body))


# Embed fields from the in-game report form worth keeping in the archive line.
REPORT_FIELDS = ("From", "Game version", "OS", "Screen open")


def report_text(embeds: list[dict]) -> str:
    """One archive line's text for an in-game Bug report / Feedback embed
    (ui/feedback_report.gd posts them through a webhook): title, message and the
    key system info. Takes embeds as dicts (discord.Embed.to_dict())."""
    parts = []
    for e in embeds:
        title = str(e.get("title") or "Report").strip()
        desc = str(e.get("description") or "").replace("\n", " / ").strip()
        fields = {str(f.get("name")): str(f.get("value")) for f in e.get("fields") or []}
        extra = "; ".join(f"{k}: {fields[k]}" for k in REPORT_FIELDS if fields.get(k))
        text = f"[in-game {title}] {desc}".strip()
        if extra:
            text += f" ({extra})"
        parts.append(text)
    return scrub_mentions(" | ".join(parts))
