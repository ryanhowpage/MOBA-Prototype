"""Build the Voyager Changelist page data (changelist/changes.json).

Usage: python changelist_data.py REPO OUT.json [--main-ref REF] [--fallback OLD.json]

Reads data/patch_notes.json (LIVE) and data/patch_notes_beta.json (DEV) from REPO
and files every line that names a Voyager (or one of its unique ability names)
under that Voyager, tagged Buff / Nerf / Adjustment / Rework / Bug fix / Release /
Visuals, audio & text / Bot AI / Bond / Shared / system. Git (full history, with
the main branch at --main-ref) adds the LIVE roster, release dates and each
Voyager's data-file commit trail. Without git history those fields come from
--fallback (the committed changes.json), so the page still builds.
"""
import argparse
import collections
from datetime import date
import json
from pathlib import Path
import re
import subprocess

# DEV commit that main last matched (PR 580, 6 Dec 2026). DEV notes present
# there shipped to LIVE even if the LIVE notes word them differently.
PROMOTION = "99adb6a5"

STOP = set("""Patch Feedback Broadcast Tempo Static Spin Step Drop Swap Mark Scatter Focus
Quarantine Coolant Flux Reset Lifeline Thrusters Bulwark Scorch Harmony Blink Pulse Echo
Collapse Slingshot Blur Duet Fixation Bounce Flash Slam Shield Dash Burst Overcharge Surge
Anchor Guard Rally Strike Charge Leap Pull Wave Field Beacon Orbit Shell Lens Core Relay
Signal Toll Chorus Ember Spark Glare Recall Phase Vent Brace Tether Hook Flare Sweep Pin
Lock Link Ping Ward""".split())
ALIAS = {"The Drone Druid": ["Drone Druid", "Druid"]}
NOTAFTER = r"(?!\s+(items?|Rounds|Cell|Lens|Notes|Brand|Field|Pylon|Kit|Chip|Loop|Halo|Harness|Buoy)\b)"
LOWGOOD = r"cooldown|\bCD\b|mana cost|costs? \d+ mana|\bcosts?\b|delay|wind-?up|cast time|channel|recharge|regrow|respawn|lockout|price|detonat|after \d"
# Hand corrections for lines the rules misread.
OVERRIDES = [("Hive Tending now gives him 10 gold", "Rework"),
             ("rebuild tower ruins for 25% less gold", "Buff")]


def git(repo, *args):
    r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, encoding="utf-8")
    return r.stdout if r.returncode == 0 else None


def champions(repo):
    out = {}
    for f in sorted((repo / "data").glob("*.tres")):
        text = f.read_text(encoding="utf-8")
        if "champion_data.gd" not in text:
            continue
        names = re.findall(r'display_name = "([^"]*)"', text)
        out[names[-1]] = dict(file=f.stem, abil=names[:-1])
    return out


def main_roster(repo, ref):
    listing = git(repo, "ls-tree", "--name-only", ref, "data/")
    if listing is None:
        return None
    roster = set()
    for path in listing.split():
        if not path.endswith(".tres"):
            continue
        text = git(repo, "show", f"{ref}:{path}") or ""
        if "champion_data.gd" in text:
            roster.add(re.findall(r'display_name = "([^"]*)"', text)[-1])
    return roster


def direction(note):
    t = note.lower()
    score = []
    for m in re.finditer(r"(raised|increased|up|rose|grew|lowered|reduced|down|dropped|cut|fell)\s+(from|to|by)", t):
        up = m.group(1) in ("raised", "increased", "up", "rose", "grew")
        if re.search(LOWGOOD, t[max(0, m.start() - 60):m.end()]):
            up = not up
        score.append(1 if up else -1)
    for m in re.finditer(r"(\d+(?:\.\d+)?)[^()]{0,12}\((?:was|from)\s+(\d+(?:\.\d+)?)", t):
        a, b = float(m.group(1)), float(m.group(2))
        if a == b:
            continue
        up = a > b
        if re.search(LOWGOOD, t[max(0, m.start() - 35):m.end()]):
            up = not up
        score.append(1 if up else -1)
    for m in re.finditer(r"(\d+(?:\.\d+)?)\s*(?:s|%|m)?\s*(?:->|→)\s*(\d+(?:\.\d+)?)", t):
        a, b = float(m.group(1)), float(m.group(2))
        if a == b:
            continue
        up = b > a
        if re.search(LOWGOOD, t[max(0, m.start() - 50):m.end()]):
            up = not up
        score.append(1 if up else -1)
    if not score:
        return None
    if all(x > 0 for x in score):
        return "Buff"
    if all(x < 0 for x in score):
        return "Nerf"
    return "Adjustment"


def classify(note, title, voyager):
    t, ti = note.lower(), title.lower()
    key = voyager.lower().split()[-1]
    if re.match(r"(fixed|fix:|bug fix|bugfix)", t) or "fixed:" in t[:20] or ti.startswith("fixes"):
        return "Bug fix"
    if re.search(r"\berror\b|\bcrash|\bget(s)? stuck\b|\bfreez", t):
        return "Bug fix"
    if re.search(r"look and sound|: look|visuals? and|new visuals|animation", ti):
        return "Visuals, audio & text"
    if "mana rebalance" in ti and re.search(r"mana \d", t):
        return "Buff"
    if re.search(r"\bbots?\b|bot ai", re.sub(r"bot[ -](testing|sims?|tests?)", "", t)):
        return "Bot AI"
    if re.search(r"\([A-Z][\w' ]+ \+ [A-Z][\w' ]+\)|\bfor both\b|\bbonds?\b", note):
        return "Bond"
    if "recommended build" in t:
        return "Shared / system"
    if re.search(r"new voyager|join[s ]|nine new|three new|new voyagers", ti) and key in ti:
        return "Release"
    if re.search(r"rework|reworked|refreshed voyager kits", ti) and "look and sound" not in ti and (key in ti or "refreshed" in ti):
        return "Rework"
    if re.search(r"\breworked?\b|\(replaces|is replaced by|new ultimate|new passive", t) or re.search(r"\breplaces [A-Z]", note):
        return "Rework"
    if re.search(r"\b(visuals?|sounds?|sfx|vfx|animations?|icons?|portrait|model|cue|glow|trail|effects? and sounds|backstory|lore|bonds?|tooltip|describes?|description|hud|counter above|preview|readout|gait|snaps?|poses?|overview|explains)\b", t) and not re.search(r"\d+\s*(%|s\b|m\b)", t):
        return "Visuals, audio & text"
    d = direction(note)
    if d:
        return d
    if "buff" in ti and key in ti:
        return "Buff"
    if "nerf" in ti and key in ti:
        return "Nerf"
    return "Adjustment"


def build(repo, out, main_ref, fallback):
    repo = Path(repo)
    champs = champions(repo)
    counts = collections.Counter(a for c in champs.values() for a in set(c["abil"]))
    terms = []
    for c, v in champs.items():
        for nm in [c] + ALIAS.get(c, []):
            terms.append((nm, c))
        for a in set(v["abil"]):
            if counts[a] == 1 and a not in champs and len(a) > 3 and not (" " not in a and a in STOP):
                terms.append((a, c))
    terms.sort(key=lambda x: -len(x[0]))
    pats = [(re.compile(r"\b" + re.escape(t) + r"\b" + NOTAFTER), t, c) for t, c in terms]
    names = {nm for c in champs for nm in [c] + ALIAS.get(c, [])}

    def hits(note):
        m = re.match(r"New Voyager:\s*([A-Z][\w ]+?)[,:(]", note)
        if m:
            nm = m.group(1).strip()
            for c in champs:
                if nm == c or nm in ALIAS.get(c, []):
                    return [c]
        s, found, named = note, {}, []
        for p, t, c in pats:
            if p.search(s):
                found[c] = 1
                s = p.sub("#" * len(t), s)
                if t in names:
                    named.append(c)
        if named:
            return list(dict.fromkeys(named))
        if re.search(r"\(\d[\d,]* g(old)?\b|\d+ gold\b|New item|\bitems?\b|\bbonds?\b|component|Relic", note):
            return []
        return list(found)

    live_entries = json.loads((repo / "data/patch_notes.json").read_text(encoding="utf-8"))["entries"]
    dev_entries = json.loads((repo / "data/patch_notes_beta.json").read_text(encoding="utf-8"))["entries"]
    live = {n for e in live_entries for n in e["notes"]}
    promo = git(repo, "show", f"{PROMOTION}:data/patch_notes_beta.json")
    if promo:
        live |= {n for e in json.loads(promo)["entries"] for n in e["notes"]}
    elif fallback and Path(fallback).exists():
        # No history: keep the LIVE marks the committed copy already worked out.
        live |= {r["note"] for r in json.loads(Path(fallback).read_text(encoding="utf-8"))["rows"] if r["status"] == "LIVE"}

    rows, seen = [], set()
    for entries in (live_entries, dev_entries):
        for e in entries:
            for n in e["notes"]:
                if n in seen:
                    continue
                h = hits(n)
                if not h:
                    continue
                seen.add(n)
                for c in h:
                    typ = classify(n, e["title"], c)
                    if re.search(r"\(\d[\d,]* g(old)?\)|\d+ gold\b|^New items?\b|\bitems?\b", n) and typ in ("Buff", "Nerf", "Adjustment"):
                        typ = "Shared / system"
                    if len(h) >= 4 and typ in ("Buff", "Nerf", "Adjustment", "Rework", "Release"):
                        typ = "Shared / system"
                    rows.append(dict(v=c, date=e["date"], title=e["title"], note=n,
                                     status="LIVE" if n in live else "DEV", type=typ, shared=len(h)))

    old = json.loads(Path(fallback).read_text(encoding="utf-8")) if fallback and Path(fallback).exists() else {}
    roster_main = main_roster(repo, main_ref) if main_ref else None
    if roster_main is None:
        roster_main = set(old.get("mainroster", []))
    main_commits = set((git(repo, "rev-list", main_ref) or "").split()) if main_ref else set()

    rel, trail = {}, {}
    for c, v in champs.items():
        path = f"data/{v['file']}.tres"
        log = git(repo, "log", "--format=%H|%cs|%s", "--", path)
        commits = []
        for line in (log or "").strip().split("\n"):
            if line:
                h, d, s = line.split("|", 2)
                commits.append(dict(date=d, commit=h[:8], subject=s, live=h in main_commits))
        if log and not git(repo, "rev-parse", "--is-shallow-repository").strip() == "true":
            trail[c] = commits
            added = commits[-1]["date"] if commits else None
        else:
            trail[c] = old.get("git", {}).get(c, [])
            added = old.get("rel", {}).get(c, {}).get("date")
        rel[c] = dict(date=added or "2026-11-28", live=c in roster_main, id=v["file"])

    first = {}
    for r in rows:
        if r["type"] == "Release" or r["note"].startswith("New Voyager") or re.search(r"\bjoins\b", r["note"]):
            first[r["v"]] = min(first.get(r["v"], r["date"]), r["date"])
    for c in rel:
        rel[c]["notes_date"] = first.get(c)
    for r in rows:
        if first.get(r["v"]) == r["date"] and r["type"] in ("Buff", "Nerf", "Adjustment") and not re.search(
                r"\(was|up from|down from|from \d[^ ]* to|→|->|now |no longer|instead", r["note"]):
            r["type"] = "Release"
        for k, t in OVERRIDES:
            if k in r["note"]:
                r["type"] = t
        if r["note"].startswith("Balance: ") and direction(r["note"]) == "Buff":
            r["type"] = "Buff"

    head = (git(repo, "rev-parse", "--short=8", "HEAD") or "").strip()
    data = dict(dev_head=head, rows=rows, rel=rel, git=trail, mainroster=sorted(roster_main), roster=sorted(champs))
    Path(out).write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"changelist: {len(rows)} entries, {len(champs)} Voyagers, {len(roster_main)} on LIVE")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("repo", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--main-ref")
    ap.add_argument("--fallback", type=Path)
    a = ap.parse_args()
    build(a.repo, a.out, a.main_ref, a.fallback)
