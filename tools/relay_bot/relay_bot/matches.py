"""5v5 test-match sign-ups for Relay Keeper (pure logic, no Discord calls).

One lobby board lives in the matches channel. Players press Join to take one
of 10 slots (extra players go on a waitlist). When the lobby is full, the bot
runs a ready check: everyone presses Ready within READY_SECONDS, players who
don't are dropped and the waitlist moves up. When all 10 are ready, the
players are shuffled into Team 1 and Team 2, given a free pair of match voice
channels ("Match 1 · Team 1" / "Match 1 · Team 2", ...) and a fresh lobby
opens for the next match. Several matches can run at once, one per voice pair.

The whole state is one JSON-friendly dict kept in the bot's Store, so it
survives restarts. Players are stored as [user_id, display_name] so the board
never needs to look members up (and never pings anyone).
"""
from __future__ import annotations

import random
import re
import time

TEAM_SIZE = 5
LOBBY_SIZE = TEAM_SIZE * 2
READY_SECONDS = 180
MATCH_MAX_SECONDS = 3 * 3600  # matches nobody ended free their voice channels after this
MAX_SLOTS = 6

LOBBY_VOICE = "Lobby"
SPECTATOR_VOICE = "Spectators"


def team_voice(slot: int, team: int) -> str:
    return f"Match {slot} · Team {team}"


_TEAM_VOICE = re.compile(r"^match (\d+) · team ([12])$", re.I)


def voice_slots(voice_names) -> list[int]:
    """Match slots that have both team voice channels on the server."""
    seen: dict[int, set] = {}
    for n in voice_names:
        m = _TEAM_VOICE.match(n.strip())
        if m:
            seen.setdefault(int(m.group(1)), set()).add(m.group(2))
    return sorted(k for k, t in seen.items() if t == {"1", "2"})[:MAX_SLOTS]


def new_state() -> dict:
    return {"lobby": new_lobby(1), "matches": [], "next": 2}


def new_lobby(n: int, players=None) -> dict:
    return {"n": n, "players": list(players or []), "wait": [], "ready": [], "deadline": None}


def _ids(lst) -> list[int]:
    return [int(p[0]) for p in lst]


def in_match(state: dict, uid: int):
    for m in state["matches"]:
        if uid in _ids(m["team1"]) + _ids(m["team2"]):
            return m
    return None


def join(state: dict, uid: int, name: str, now: float | None = None) -> str:
    """Add a player; returns what happened: joined, waitlist, already, in_match."""
    lob = state["lobby"]
    if uid in _ids(lob["players"]) or uid in _ids(lob["wait"]):
        return "already"
    if in_match(state, uid):
        return "in_match"
    entry = [uid, str(name)[:32]]
    if len(lob["players"]) < LOBBY_SIZE:
        lob["players"].append(entry)
        if len(lob["players"]) == LOBBY_SIZE:
            start_ready_check(state, now)
        return "joined"
    lob["wait"].append(entry)
    return "waitlist"


def leave(state: dict, uid: int) -> bool:
    lob = state["lobby"]
    before = len(lob["players"]) + len(lob["wait"])
    lob["players"] = [p for p in lob["players"] if int(p[0]) != uid]
    lob["wait"] = [p for p in lob["wait"] if int(p[0]) != uid]
    lob["ready"] = [r for r in lob["ready"] if r != uid]
    if before == len(lob["players"]) + len(lob["wait"]):
        return False
    _fill_from_waitlist(state)
    return True


def _fill_from_waitlist(state: dict, now: float | None = None) -> None:
    lob = state["lobby"]
    promoted = False
    while len(lob["players"]) < LOBBY_SIZE and lob["wait"]:
        promoted = True
        lob["players"].append(lob["wait"].pop(0))
    if len(lob["players"]) < LOBBY_SIZE:
        lob["deadline"], lob["ready"] = None, []
    elif promoted or lob["deadline"] is None:
        start_ready_check(state, now)


def start_ready_check(state: dict, now: float | None = None) -> None:
    lob = state["lobby"]
    lob["ready"] = [r for r in lob["ready"] if r in _ids(lob["players"])]
    lob["deadline"] = (now if now is not None else time.time()) + READY_SECONDS


def ready(state: dict, uid: int) -> str:
    """Mark a player ready; returns not_checking, not_in_lobby, already, ready or all_ready."""
    lob = state["lobby"]
    if lob["deadline"] is None:
        return "not_checking"
    if uid not in _ids(lob["players"]):
        return "not_in_lobby"
    if uid in lob["ready"]:
        # A failed card post leaves the saved lobby full and ready. Retry the start.
        return "all_ready" if set(lob["ready"]) >= set(_ids(lob["players"])) else "already"
    lob["ready"].append(uid)
    return "all_ready" if set(lob["ready"]) >= set(_ids(lob["players"])) else "ready"


def expire_ready_check(state: dict, now: float | None = None) -> list:
    """Drop players who missed the ready check; returns the dropped players."""
    lob = state["lobby"]
    now = now if now is not None else time.time()
    if lob["deadline"] is None or now < lob["deadline"]:
        return []
    dropped = [p for p in lob["players"] if int(p[0]) not in lob["ready"]]
    lob["players"] = [p for p in lob["players"] if int(p[0]) in lob["ready"]]
    lob["deadline"] = None
    _fill_from_waitlist(state, now)
    return dropped


def free_slot(state: dict, slots: list[int]):
    busy = {m.get("slot") for m in state["matches"]}
    return next((s for s in slots if s not in busy), None)


def start_match(state: dict, slots: list[int], rng: random.Random | None = None,
                now: float | None = None) -> dict:
    """Shuffle the lobby into two teams, take a free voice slot (or None) and open the next lobby.
    Works with any number of players of 2 or more (an early start); teams differ by at most one."""
    lob = state["lobby"]
    players = list(lob["players"])
    if len(players) < 2:
        raise ValueError("a match needs at least 2 players")
    (rng or random).shuffle(players)
    half = (len(players) + 1) // 2
    match = {"n": lob["n"], "team1": players[:half], "team2": players[half:],
             "slot": free_slot(state, slots), "started": now if now is not None else time.time(),
             "message": None, "channel": None}
    state["matches"].append(match)
    n = state.get("next", lob["n"] + 1)
    state["next"] = n + 1
    state["lobby"] = new_lobby(n)
    for p in lob["wait"]:
        join(state, int(p[0]), p[1], now)
    return match


def end_match(state: dict, n: int):
    for m in state["matches"]:
        if int(m["n"]) == int(n):
            state["matches"].remove(m)
            return m
    return None


def stale_matches(state: dict, now: float | None = None) -> list:
    now = now if now is not None else time.time()
    return [m for m in state["matches"] if now - float(m["started"]) > MATCH_MAX_SECONDS]


# ---------------------------------------------------------------- text

def _names(lst) -> list[str]:
    return [str(p[1]) for p in lst]


def board_text(state: dict, build_line: str) -> str:
    lob = state["lobby"]
    lines = [f"## 5v5 Test Match: Lobby {lob['n']}", build_line, ""]
    checking = lob["deadline"] is not None
    lines.append(f"**Players ({len(lob['players'])}/{LOBBY_SIZE})**")
    for i in range(LOBBY_SIZE):
        if i < len(lob["players"]):
            uid, name = lob["players"][i]
            mark = (" ✅" if int(uid) in lob["ready"] else " ⏳") if checking else ""
            lines.append(f"{i + 1}. {name}{mark}")
        else:
            lines.append(f"{i + 1}. *open*")
    if lob["wait"]:
        lines.append("**Waitlist:** " + ", ".join(_names(lob["wait"])))
    lines.append("")
    if checking:
        lines.append(f"**Ready check!** Press **Ready** before <t:{int(lob['deadline'])}:T>. "
                     "Anyone not ready by then is dropped and the waitlist moves up.")
    else:
        lines.append("Press **Join** to take a slot. At 10 players everyone gets a ready check, "
                     f"then the bot posts the teams and voice channels. Wait in **{LOBBY_VOICE}** voice.")
    if state["matches"]:
        lines.append("")
        lines.append("**Running:** " + ", ".join(
            f"Match {m['n']}" + (f" (voice pair {m['slot']})" if m.get("slot") else "") for m in state["matches"]))
    return "\n".join(lines)[:1990]


def match_text(match: dict, build_line: str) -> str:
    slot = match.get("slot")
    t1 = team_voice(slot, 1) if slot else LOBBY_VOICE
    t2 = team_voice(slot, 2) if slot else LOBBY_VOICE
    lines = [f"## Match {match['n']} is on!", build_line, "",
             f"**Team 1** (voice: {t1})", *[f"- {n}" for n in _names(match["team1"])], "",
             f"**Team 2** (voice: {t2})", *[f"- {n}" for n in _names(match["team2"])], ""]
    if not slot:
        lines.append("All match voice channels are busy, so use the Lobby for now.")
    lines.append("Open the launcher, start the game and join the online match from the multiplayer menu "
                 "(see #directions-for-multiplayer). Watchers can sit in **Spectators**. "
                 "Press **Match Over** when you're done so the voice channels free up.")
    return "\n".join(lines)[:1990]


def finished_text(match: dict, why: str = "is over") -> str:
    return "\n".join([f"## Match {match['n']} {why}",
                      "**Team 1:** " + ", ".join(_names(match["team1"])),
                      "**Team 2:** " + ", ".join(_names(match["team2"]))])[:1990]


def build_line(build: str, version: str | None) -> str:
    if build == "dev":
        return f"Build: **DEV**{(' ' + version) if version else ''} (testers only, pick DEV in the launcher)"
    return f"Build: **LIVE**{(' ' + version) if version else ''} (the launcher updates it for you)"
