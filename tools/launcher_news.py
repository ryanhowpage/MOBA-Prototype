"""The launcher's news page for one published build, made from its patch notes.

tools/launcher_publish.py calls build_news() and puts the result in the
manifest as "news". The launcher shows it as the headline, the "What's New"
column, the row of new Voyagers and the strip of art. Nothing here is written
by hand per patch: the headline and features are the newest patch notes, the
new Voyagers are the "New Voyager: ..." notes, and the pictures are the splash
art in the same checkout.

To choose the headline yourself, add "headline": "..." to the newest entry of
the patch notes file.

Standard library only, like the publisher.
"""

import json
import os
import re

HEADLINE_MAX = 48
TEXT_MAX = 110
# Voyagers in the art strip when the patch itself names fewer than HERO_COUNT.
HERO_FILL = ("Flashpoint", "Rime", "Lodestar", "Null", "Keel")
HERO_COUNT = 5
NEW_VOYAGERS = 4

_NEW_VOYAGER = re.compile(r"^New Voyager(?: on DEV)?: ([^,(]+), ([^(.]+?) \(")
_NAMED = re.compile(r"^([A-Z][^:.]{1,30}): (.+)$", re.S)


def voyager_ids(repo):
    """Display name -> data file id, for every Voyager with splash art."""
    out = {}
    folder = os.path.join(repo, "data")
    for name in sorted(os.listdir(folder)):
        if not name.endswith(".tres"):
            continue
        vid = name[:-5]
        if not os.path.isfile(os.path.join(repo, "art", "splash", vid + ".jpg")):
            continue
        with open(os.path.join(folder, name), encoding="utf-8") as f:
            main = f.read().rpartition("\n[resource]")[2]
        m = re.search(r'^display_name = "(.+)"$', main, re.M)
        if m:
            out[m.group(1)] = vid
    return out


def shorten(text, limit):
    """The first sentence. A long one is cut where a clause ends (a colon or
    semicolon if there is one, else a comma), or at a word as a last resort."""
    text = re.split(r"(?<=[.!?])\s+(?=[A-Z])", text.strip(), maxsplit=1)[0]
    if len(text) <= limit:
        return text
    for marks in (":;", ","):
        cut = max(text.rfind(m + " ", 40, limit) for m in marks)
        if cut > 0:
            return text[:cut] + "."
    return text[:limit - 3].rsplit(" ", 1)[0].rstrip(",;:") + "..."


def headline(entry):
    if entry.get("headline"):
        return str(entry["headline"])
    if entry.get("heading"):
        return str(entry["heading"])
    # DEV titles list a whole day: keep the first item.
    title = re.split(r"[,:;.](?:\s|$)", entry.get("title", ""), maxsplit=1)[0].strip()
    return title if 0 < len(title) <= HEADLINE_MAX else "What's New"


def features(entries):
    out = []
    if entries[0].get("heading"):
        named = [(e["heading"], e["notes"][0]) for e in entries if e.get("heading") and e.get("notes")]
    else:
        labels = {"new", "fixed", "fix", "fixes", "bug fix", "bug fixes", "balance", "changed", "removed", "added", "updated"}
        named = [m.groups() for m in map(_NAMED.match, entries[0].get("notes", []))
                 if m and m.group(1).strip().lower() not in labels]
    for title, text in named:
        if text.startswith("New Voyager") or any(f["title"] == title for f in out):
            continue
        out.append({"title": title, "text": shorten(text, TEXT_MAX)})
        if len(out) == 3:
            break
    return out


def build_news(notes_path, repo):
    """Returns (news, pictures): news for the manifest, with each picture as a
    Voyager id, and the {id: jpg path} of every picture it uses."""
    with open(notes_path, encoding="utf-8") as f:
        entries = json.load(f)["entries"]
    if not entries:
        return None, {}
    ids = voyager_ids(repo)
    fresh = []
    for e in entries:
        for note in e.get("notes", []):
            m = _NEW_VOYAGER.match(note)
            if m and m.group(1) in ids and not any(v["name"] == m.group(1) for v in fresh):
                fresh.append({"name": m.group(1), "title": m.group(2), "image": ids[m.group(1)]})
    fresh = fresh[:NEW_VOYAGERS]
    # The strip shows Voyagers the newest patch changed, then the regulars.
    first = entries[0]
    day = [e for e in entries if e.get("date") == first.get("date") and e.get("patch") == first.get("patch")]
    named = [e.get("heading", "") for e in day]
    named += [m.group(1) for e in day for m in map(_NAMED.match, e.get("notes", [])) if m]
    shown = {v["name"] for v in fresh}
    hero = []
    for name in named + list(HERO_FILL):
        if name in ids and name not in hero and name not in shown:
            hero.append(name)
    hero = hero[:HERO_COUNT]
    news = {
        "headline": headline(first),
        "patch": first.get("patch", ""),
        "date": first.get("date", ""),
        "features": features(day),
        "voyagers": fresh,
        "hero": [{"name": n, "image": ids[n]} for n in hero],
    }
    used = {v["image"] for v in news["voyagers"] + news["hero"]}
    return news, {vid: os.path.join(repo, "art", "splash", vid + ".jpg") for vid in sorted(used)}
