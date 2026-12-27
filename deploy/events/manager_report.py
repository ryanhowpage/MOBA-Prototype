"""The after-match report's text for Manager Night (docs/events/manager-night.md).

build(result, sheets, side) is pure and deterministic. Every sentence states
what the match log shows. None says that a setting caused anything.
"""
import json
import re
from pathlib import Path

from manager_night import PLAN, SKILLS

VOYAGERS = Path(__file__).resolve().parent / "static" / "managers" / "voyagers.json"
# What the service keeps of a result file.
RESULT_KEYS = ("event_match", "map", "map_name", "team_size", "duration_seconds", "finished_at", "winner",
               "winner_name", "decided_by", "teams", "managers")
MAPS = {"prime": "Relay Prime", "spire": "The Spire", "delta": "The Delta"}
LANE_NAMES = {"top": "top", "jungle": "the jungle", "mid": "mid", "bottom": "bottom"}
OBJECTIVES = {"drones": "the Salvage drones", "gate": "the Relay gate", "reactor": "the Reactor",
              "beacon": "the Spire Beacon", "koi": "a Prism Koi", "major_camp": "a major camp"}
BIG = {"drones": "the Salvage drones", "gate": "the Relay gate", "reactor": "the Reactor", "beacon": "the Spire Beacon"}
STYLES = {1: "Cautious", 2: "Fairly Cautious", 3: "Balanced Style", 4: "Fairly Bold", 5: "Bold"}
MIN_LINES, MAX_LINES = 5, 8
MIN_SWING = 500  # Gold. Less than this turns nothing.
_cache = {}


def voyager_names(path=None):
    """Voyager ID to its name, from the pages' voyagers.json. Empty without the file."""
    path = Path(path or VOYAGERS)
    try:
        stamp = path.stat().st_mtime_ns
        if _cache.get(path, (None,))[0] != stamp:
            rows = json.loads(path.read_text(encoding="utf-8"))
            _cache[path] = (stamp, {r["id"]: str(r.get("name") or title(r["id"])) for r in rows})
        return _cache[path][1]
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return {}


def title(voyager):
    return str(voyager).replace("_", " ").title()


# Words

def count(n, one, many=None):
    return f"{n:,} {one if n == 1 else many or one + 's'}"


def some(n, one):
    return count(n, one) if n else f"no {one}s"


def clock(t):
    return f"{int(t) // 60}:{int(t) % 60:02d}"


def listing(words):
    words = list(words)
    return words[0] if len(words) == 1 else ", ".join(words[:-1]) + " and " + words[-1]


def place(value, mine, everyone):
    """Where a number stands, as the end of a sentence, or "" when it is nothing special."""
    for group, where in ((everyone, "in the match"), (mine, "on the team")):
        if len(group) > 1 and group.count(value) == 1:
            if value == max(group):
                return ", the most " + where
            if value == min(group):
                return ", the fewest " + where
    return ""


# Sentences about one player. Each returns (text, how telling it is from 0 to 9).

def farming_line(name, p, mine, everyone):
    cs = p["cs"]
    if cs == 0:
        return f"{name} killed no minions or monsters.", 5
    rank = place(cs, [q["cs"] for q in mine], [q["cs"] for q in everyone])
    text = f"{name} killed {count(cs, 'minion or monster', 'minions and monsters')}"
    if rank:
        return text + rank + ".", 6 if "match" in rank else 4
    average = round(sum(q["cs"] for q in everyone) / len(everyone))
    return f"{text}. The average in the match was {average:,}.", 2


def reactions_line(name, p, mine, everyone):
    total = sum(q["damage"] for q in mine)
    record = f"{some(p['kills'], 'kill')} and {some(p['deaths'], 'death')}"
    if not p["damage"]:
        return f"{name} dealt no damage to Voyagers and finished with {record}.", 4
    share = round(100 * p["damage"] / total)
    rank = place(p["damage"], [q["damage"] for q in mine], [q["damage"] for q in everyone])
    return (f"{name} dealt {p['damage']:,} damage to Voyagers, {share}% of the team's total, "
            f"and finished with {record}."), 5 if rank else 2


def fight_line(name, p, *_):
    fights, behind, lost = p["fights"], p["fights_behind"], p["fights_behind_lost"]
    if fights == 0:
        return f"{name} joined no team fights.", 5
    if fights == 1:
        if not behind:
            return f"{name} joined 1 team fight, and the odds were not clearly against the team.", 2
        return (f"{name} joined 1 team fight. The odds were clearly against the team, and "
                + ("the team lost it." if lost else "the team did not lose it.")), 5
    if behind == 0:
        return f"{name} joined {fights} team fights, none of them with the odds clearly against the team.", 4
    them = "all of them" if behind == fights else f"{behind} of them"
    text = f"{name} joined {fights} team fights, {them} with the odds clearly against the team."
    if behind == 1:
        tail = "The team lost that one." if lost else "The team did not lose that one."
    elif lost == 0:
        tail = f"The team lost none of those {behind}."
    else:
        tail = f"The team lost {'both of those' if lost == behind == 2 else f'all {behind} of those' if lost == behind else f'{lost} of those {behind}'}."
    return f"{text} {tail}", min(7, 3 + behind)


def map_line(name, p, *_):
    wards, deaths, alone = p["wards"], p["deaths"], p["deaths_alone"]
    placed = f"{name} placed {some(wards, 'ward')}"
    if deaths == 0:
        return f"{placed} and never died.", 3
    if deaths == 1:
        return f"{placed}. The only death came with {'no' if alone else 'an'} ally nearby.", 3 + alone
    if alone == 0:
        return f"{placed}. An ally was nearby for {'both' if deaths == 2 else f'all {deaths}'} deaths.", 4
    many = "both deaths" if alone == deaths == 2 else f"all {deaths} deaths" if alone == deaths else f"{alone} of the {deaths} deaths"
    return f"{placed}, and {many} came with no ally nearby.", min(7, 3 + alone)


def style_line(name, p, mine, everyone):
    kills, deaths, assists = p["kills"], p["deaths"], p["assists"]
    died = f"{name} died {'once' if deaths == 1 else 'twice' if deaths == 2 else f'{deaths} times'}" if deaths else f"{name} never died"
    rank = place(deaths, [q["deaths"] for q in mine], [q["deaths"] for q in everyone]) if deaths else ""
    return (f"{died}{rank}{',' if rank else ''} and finished with {some(kills, 'kill')} and {some(assists, 'assist')}.",
            1 if not (kills or deaths or assists) else 6 if rank or not deaths else 3)


LINES = {"farming": farming_line, "reactions": reactions_line, "fight_sense": fight_line, "map_sense": map_line}


# Sentences about the team's plan.

def group_line(log, side):
    fights = log["fights"]
    if not fights:
        return "There were no team fights in this match.", 1
    grouped = [f for f in fights if len(f["teams"][side]) >= 4]
    if not grouped:
        return f"None of the match's {count(len(fights), 'team fight')} had 4 or more of our players in it." \
            if len(fights) > 1 else "The only team fight had fewer than 4 of our players in it.", 4
    first = f"The first team fight with 4 or more of our players in it was at {clock(grouped[0]['start'])}."
    if len(fights) == 1:
        return first + " It was the only team fight of the match.", 3
    many = "all" if len(grouped) == len(fights) else str(len(grouped))
    return f"{first} The match had {len(fights)} team fights, {many} of them with that many.", 4


def objectives_line(log, side):
    rows = [o for o in log["objectives"] if o["kind"] in BIG]
    if not rows:
        return "No big objective was fought over or taken in this match.", 1
    kinds = listing(name for kind, name in BIG.items() if any(o["kind"] == kind for o in rows))
    took = sum(o["winner"] == side for o in rows)
    near = sum(bool(o["present"][side]) for o in rows)
    if len(rows) == 1:
        o = rows[0]
        who = "Our team took" if took else "The other team took" if o["winner"] is not None else "Nobody took"
        return f"{who} the only big objective of the match, {kinds}, and " + \
            ("one of our players was nearby." if near else "none of our players was nearby."), 3
    big = f"the match's {len(rows)} big objectives ({kinds})"
    showed = "none" if not near else "all of them" if near == len(rows) else str(near)
    return f"Our team took {'all' if took == len(rows) else took or 'none'} of {big} and had a player nearby for {showed}.", 7 if took in (0, len(rows)) else 5


def towers_line(log, side):
    ours = [s for s in log["structures"] if s["kind"] == "tower" and s["owner"] != side]
    lost = sum(s["kind"] == "tower" and s["owner"] == side for s in log["structures"])
    if not ours:
        return f"Our team destroyed no towers and lost {lost or 'none'}.", 4 + min(4, lost // 2)
    at = clock(ours[0]["t"])
    when = f" at {at}" if len(ours) == 1 else f", the first at {at}"
    return f"Our team destroyed {count(len(ours), 'tower')}{when}, and lost {lost or 'none'}.", 4 + min(4, abs(len(ours) - lost) // 2)


PLAN_LINES = {"group_up": group_line, "objectives": objectives_line, "towers": towers_line}


def settings_lines(log, sheet, side, names):
    """The most telling settings: the ones furthest from average first."""
    mine, everyone = log["players"][side], log["players"][0] + log["players"][1]
    rows = []  # (distance, telling, order, player, label, text, setting)
    for p in mine:
        plan = sheet["players"][p["seat"]]
        name = plan["name"]
        said = {key: line(name, p, mine, everyone) for key, line in LINES.items()}
        said["style"] = style_line(name, p, mine, everyone)
        values = dict(plan["skills"], style=plan["style"])
        labels = {key: f"{SKILLS[key]} {values[key]}" for key in SKILLS}
        labels["style"] = STYLES[values["style"]]
        # How a player picks fights is one story when both settings are unusual.
        if values["fight_sense"] != 3 and values["style"] != 3:
            text, telling = said.pop("fight_sense")
            more, other = said.pop("style")
            rows.append((max(abs(values["fight_sense"] - 3), abs(values["style"] - 3)), max(telling, other) + 1, p["seat"],
                         name, f"{name}, {labels['fight_sense']} and {labels['style']}", f"{text} {more}", "fight_sense"))
        for key, (text, telling) in said.items():
            rows.append((abs(values[key] - 3), telling, p["seat"], name, f"{name}, {labels[key]}", text, key))
        if plan["pool"] and not p["from_pool"]:
            voyager = names.get(p["voyager"], title(p["voyager"]))
            rows.append((1, 6, p["seat"], name, f"{name}, Voyager Pool", f"{name} played {voyager}, which is not in the pool.", "pool"))
    for i, (key, line) in enumerate(PLAN_LINES.items()):
        text, telling = line(log, side)
        rows.append((abs(sheet["plan"][key] - 3), telling, 5 + i, "", f"Team Plan, {PLAN[key]} {sheet['plan'][key]}", text, key))
    rows.sort(key=lambda r: (-r[0], -r[1], r[2], r[4]))
    chosen, taken = [], {}
    # Two lines a player and two a setting at most, unless that leaves too few.
    for limit in (2, len(rows)):
        for row in rows:
            enough = MAX_LINES if row[0] == 2 else MIN_LINES + 1 if row[0] == 1 else MIN_LINES
            about = [row[6]] + ([row[3]] if row[3] else [])
            if row in chosen or len(chosen) >= enough or any(taken.get(key, 0) >= limit for key in about):
                continue
            chosen.append(row)
            for key in about:
                taken[key] = taken.get(key, 0) + 1
        if len(chosen) >= MIN_LINES:
            break
    chosen.sort(key=lambda r: (-r[0], -r[1], r[2], r[4]))
    return [{"label": r[4], "text": r[5]} for r in chosen]


# The turning point

def lead_at(gold, t):
    """Our gold lead at a time, on the line between the two samples around it."""
    before = gold[0]
    for point in gold:
        if point[0] >= t:
            span = point[0] - before[0]
            return point[1] if span <= 0 else before[1] + (point[1] - before[1]) * (t - before[0]) / span
        before = point
    return before[1]


def turning_point(log, gold, side, won, teams):
    """The fight or kill streak around which the lead moved most toward the
    winner and never came back to where it had been. None if nothing did."""
    if len(gold) < 3:
        return None
    loser = 1 - side if won else side
    # The side that fell behind must not have won the fight.
    moments = [(f["start"], f["end"], f) for f in log["fights"] if f["deaths"][loser] >= max(1, f["deaths"][1 - loser])]
    streak = []
    for kill in log["kills"] + [None]:
        same = kill and streak and kill["victim"][0] == streak[-1]["victim"][0] and kill["t"] - streak[-1]["t"] <= 45
        if not same:
            if len(streak) >= 3 and streak[0]["victim"][0] == loser:
                moments.append((streak[0]["t"], streak[-1]["t"], streak))
            streak = []
        if kill:
            streak.append(kill)
    best = None
    sign = 1 if won else -1
    for start, end, what in moments:
        # Kill and tower gold keeps coming in for a minute, and the log samples every 30 seconds.
        before, after = lead_at(gold, start), lead_at(gold, end + 60)
        swing = sign * (after - before)
        later = [point[1] for point in gold if point[0] >= end + 60] + [gold[-1][1]]
        if swing < MIN_SWING or any(sign * (lead - before) <= 0 for lead in later):
            continue
        if best is None or swing > best[0]:  # A fight comes before a streak, an earlier moment before a later one.
            best = (swing, start, end, what)
    if not best:
        return None
    _, start, end, what = best
    if isinstance(what, list):
        winners = teams[1 - what[0]["victim"][0]]
        return {"t": int(start), "text": f"{clock(start)}, {len(what)} kills in a row for {winners}"}
    parts = [clock(start)]
    got, gave = what["deaths"][1 - side], what["deaths"][side]
    loser = side if gave > got else 1 - side if got > gave else None
    first = next((k for k in log["kills"] if start - 25 <= k["t"] <= end), None)
    if first and first["alone"] and first["victim"][0] == loser:
        victim = next((p["name"] for p in log["players"][loser] if p["seat"] == first["victim"][1]), "")
        if victim:
            parts.append(f"{victim} caught alone")
    fight = ("team fight won" if loser == 1 - side else "team fight lost" if loser == side else "team fight traded")
    parts.append(f"{fight} {got} for {gave}")
    if what["objective"] in OBJECTIVES:
        parts[-1] += " near " + OBJECTIVES[what["objective"]]
    return {"t": int(start), "text": ", ".join(parts)}


# The other team

def style_words(sheet):
    styles = [p["style"] for p in sheet["players"]]
    words = []
    for word, fits in (("Bold", lambda v: v >= 4), ("Cautious", lambda v: v <= 2)):
        if all(fits(v) for v in styles):
            return word + " in every lane"
        lanes = {}
        for player in sheet["players"]:
            lanes.setdefault(player["lane"], []).append(fits(player["style"]))
        where = [LANE_NAMES.get(lane, lane) for lane, all_fit in lanes.items() if all(all_fit)]
        if where:
            words.append(f"{word} in {listing(where)}")
    if not words:
        return "Neither bold nor cautious in any lane"
    return words[0] + "".join(", " + w[0].lower() + w[1:] for w in words[1:])


def opponent_summary(sheet):
    plan = sheet["plan"]
    habits = [low if plan[key] <= 2 else high for key, low, high in (
        ("group_up", "grouping up late", "grouping up early"),
        ("objectives", "giving up objectives", "contesting objectives"),
        ("towers", "farming before pushing towers", "pushing towers before farming")) if plan[key] != 3]
    first = f"{style_words(sheet)}, {listing(habits) if habits else 'with an average team plan'}."
    levels = {name: sum(p["skills"][key] for p in sheet["players"]) for key, name in SKILLS.items()}
    top = [name for name, level in levels.items() if level == max(levels.values())]
    low = [name for name, level in levels.items() if level == min(levels.values())]
    if len(top) == 4:
        return first + " Skills even across the team."
    if len(top) > 2:
        return f"{first} Weakest in {listing(low)}."
    return f"{first} Strongest in {listing(top)}" + (f", weakest in {low[0]}." if len(low) == 1 else ".")


# The report

def read_log(result, side):
    """The managers block with whole numbers and seats filled in, or None without one."""
    raw = result.get("managers")
    if not isinstance(raw, dict) or not raw.get("players") or not all(raw["players"]):
        return None
    log = {key: list(raw.get(key) or []) for key in ("gold", "kills", "fights", "objectives", "structures")}
    log["kills"].sort(key=lambda k: k["t"])
    log["fights"].sort(key=lambda f: f["start"])
    log["structures"].sort(key=lambda s: s["t"])
    log["players"] = [[dict(p, from_pool=bool(p.get("from_pool")), **{k: int(p.get(k) or 0) for k in (
        "seat", "cs", "kills", "deaths", "assists", "gold", "damage", "wards", "deaths_alone", "fights",
        "fights_behind", "fights_behind_lost")}) for p in rows] for rows in raw["players"]]
    return log


def plain_players(row):
    """Basic rows from the normal result, when the match wrote no log."""
    out = []
    for seat, p in enumerate(row.get("players") or []):
        found = re.search(r"([a-z0-9_]+)\.tres$", str(p.get("champion")))
        damage = p.get("damage_to_champions")
        out.append({"seat": seat, "name": str(p.get("name") or ""), "voyager": found[1] if found else "",
                    "cs": int(p.get("cs") or 0) + int(p.get("monsters") or 0),
                    **{k: int(p.get(k) or 0) for k in ("kills", "deaths", "assists")},
                    "gold": int(p.get("gold_earned") or 0), "wards": int(p.get("wards_placed") or 0),
                    "damage": int(sum(damage)) if isinstance(damage, list) else 0})
    return out


def headline(us, them, won, decided_by):
    if decided_by == "award":
        return f"{us if won else them} Awarded The Win Over {them if won else us}"
    return f"{us} Beat {them}" if won else f"{us} Lost To {them}"


def summary(result, players):
    if result.get("decided_by") == "award":
        return "Decided by the tournament desk"
    ours, theirs = (sum(p["kills"] for p in rows) for rows in players)
    minutes = round((result.get("duration_seconds") or 0) / 60)
    map_id = result.get("map", "prime")
    size = result.get("team_size") or 5
    parts = [f"{count(ours, 'kill')} to {theirs}", count(minutes, "minute") if minutes else "less than a minute",
             f"{MAPS.get(map_id) or result.get('map_name') or title(map_id)} {size}v{size}"]
    parts += {"surrender": ["ended by surrender"], "referee": ["ended by the referee"]}.get(result.get("decided_by"), [])
    return ", ".join(parts)


def build(result, sheets, side, names=None):
    """One team's report.

    result  a match's result file, with or without its `managers` block
    sheets  team name -> the sheet locked for that match
    side    the team's side in the result: 0 or 1
    names   Voyager ID -> name; voyagers.json by default
    `players` in the report is our team first, and `gold` is our lead.
    """
    names = voyager_names() if names is None else names
    rows = sorted(result["teams"], key=lambda r: r["team"])
    teams = [r["name"] for r in rows]
    us, them = teams[side], teams[1 - side]
    won = result.get("winner") == side
    log = read_log(result, side)
    players = [log["players"][s] if log else plain_players(rows[s]) for s in (side, 1 - side)]
    gold = [[int(t), int(both[side] - both[1 - side])] for t, *both in log["gold"]] if log else []
    return {
        "match": ":".join(str(result.get("event_match") or "").split(":")[1:2]),
        "title": headline(us, them, won, result.get("decided_by")),
        "won": won,
        "summary": summary(result, players),
        "gold": gold,
        "turning_point": turning_point(log, gold, side, won, teams) if log else None,
        "settings": settings_lines(log, sheets[us], side, names) if log else [],
        "opponent": {"name": them, "summary": opponent_summary(sheets[them]), "sheet": sheets[them]},
        "players": [[dict(p, voyager_name=names.get(p["voyager"], title(p["voyager"]))) for p in team] for team in players],
        "replay": "",
    }
