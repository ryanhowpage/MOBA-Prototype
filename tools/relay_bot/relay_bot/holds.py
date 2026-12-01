"""Go-live holds: keep a version announcement quiet until a set time.

A build can land on main (and even reach the update server) before it is meant
to go live. While an item is held, Relay Keeper does not announce it: the new
LIVE build post (item "main"), BETA build post ("beta") or launcher post
("launcher") waits, and outbox files with LIVE: lines stay in outbox/ when
"main" is held. Once the time passes, everything that waited posts as normal.

Holds come from DEFAULT_HOLDS below and can be changed without a deploy with a
mailbox op: {"op": "hold", "item": "main", "until": "2026-12-07T05:00:00Z"}
(an empty "until" lifts the hold now). Pure functions, so they are unit tested.
"""
from __future__ import annotations

import datetime as dt

from .formatting import LIVE_HEADER, format_items

ITEMS = ("main", "beta", "launcher")

# Ryan: the Sunday 12-06 merge to main goes live at 12 AM ET Monday 12-07
# (05:00 UTC), when he publishes the main launcher build and the LIVE server updates.
DEFAULT_HOLDS: dict[str, str] = {"main": "2026-12-07T05:00:00Z"}


def parse_time(value: str) -> dt.datetime:
    """ISO 8601 time; without a zone it is read as UTC."""
    t = dt.datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
    return t if t.tzinfo else t.replace(tzinfo=dt.timezone.utc)


def hold_until(store, item: str, now: dt.datetime) -> dt.datetime | None:
    """When the hold on `item` ends, or None if it is not held at `now`.
    A store value (set by the hold op) wins over DEFAULT_HOLDS; "" means no hold."""
    value = store.get(f"hold:{item}") if store is not None else None
    if value is None:
        value = DEFAULT_HOLDS.get(item, "")
    if not value:
        return None
    try:
        until = parse_time(value)
    except ValueError:
        return None
    return until if now < until else None


def has_live_line(text: str) -> bool:
    """True if an outbox item file announces something on LIVE."""
    return LIVE_HEADER in format_items([text])


def set_hold(store, op: dict) -> str:
    """Run a {"op": "hold"} request; returns the result line for sent/."""
    item = str(op.get("item", "main")).strip().lower()
    if item not in ITEMS:
        raise ValueError(f"unknown hold item {item!r} (use one of {', '.join(ITEMS)})")
    until = str(op.get("until") or "").strip()
    if until:
        until = parse_time(until).astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    store.set(f"hold:{item}", until)
    return f"{item} held until {until}" if until else f"{item} hold lifted"
