"""Writes the /v1/event and /v1/voyagers pages that tests/stats_graphics_smoke.gd and tests/cup_page_smoke.gd read, by
playing a whole made-up cup through the real event service and format engine
(deploy/events). Run it again when those pages change:
    python3 tests/fixtures/event_pages/make.py
"""
import importlib.util
import json
import random
import re
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
EVENTS = HERE.parents[2] / "deploy/events"
sys.path.insert(0, str(EVENTS))
spec = importlib.util.spec_from_file_location("relay_bracket", EVENTS / "relay-bracket.py")
bracket = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bracket)

NAMES = ["Deep Field", "Red Shift", "Green Static", "Comet Tail", "Drift Kings", "Iron Comets",
         "Helix", "Orbit Six", "Zero G", "Vanta", "Nova Nine", "Pulse"]
VOYAGERS = [re.search(r'^display_name = "(.+)"$', text.split("[resource]")[1], re.M)[1]
            for text in (path.read_text(encoding="utf-8") for path in sorted((HERE.parents[2] / "data").glob("*.tres")))
            if 'script_class="ChampionData"' in text]
random.Random(3).shuffle(VOYAGERS)
rng = random.Random(7)
draft_rng = random.Random(11)
pages = {}

with tempfile.TemporaryDirectory() as tmp:
    app = bracket.Bracket(dict(BRACKET_DATA=tmp, BRACKET_ADMIN_KEY="x", RESULTS_DIR=tmp, EVENT_HOST="127.0.0.1"))
    app.import_event(dict(event="sample", name="Delta Cup", final=True, teams=[
        dict(id=f"T{i + 1}", name=n, tricode=f"T{i + 1}", color="#336699", stage1_draw=i + 1) for i, n in enumerate(NAMES)],
        times={"UF": "2027-03-13T22:45:00Z", "LR2a": "2027-03-14T17:00:00Z"}))
    cup = app.cup

    def save(name):
        app.save(name)
        pages[name] = json.loads(json.dumps(app.view()))

    def decide():
        while cup.pending_steps():
            step = cup.pending_steps()[0]
            many = step["kind"] in ("tiebreak", "forfeit_order")
            cup.apply_step(step["kind"], step["match"], step["team"], step["options"] if many else step["options"][0])

    def play(mid, games=None, done=True):
        decide()
        m = next(x for x in cup.matches() if x["id"] == mid)
        if m["status"] == "ready":
            cup.mark_started(mid)
        for n in range(games or 9):
            decide()
            m = next(x for x in cup.matches() if x["id"] == mid)
            if m["status"] == "done":
                return
            teams = m["teams"][:]
            rng.shuffle(teams)
            game = dict(key=f"{mid}-{n}", winner=teams[0], duration=1800 + 60 * n, teams=m["teams"])
            if len(teams) == 3:
                game.update(placement=teams, cores_credited={teams[0]: rng.choice([1, 2])},
                            reactor_captures={rng.choice(teams): 1}, eliminated_at={teams[1]: 1700, teams[2]: 1200})
            cup.record_game(mid, game)
            write_result(mid, game)

    def write_result(mid, game):
        """What the game server would have written, as far as the Voyager stats read it."""
        size, bans = (3, 2) if len(game["teams"]) == 3 else (5, 5)
        drafted = weighted((size + bans) * len(game["teams"]))
        teams, banned = [], []
        for t, team in enumerate(game["teams"]):
            banned.append([drafted.pop(0) for _ in range(bans)])
            won = team == game["winner"]
            teams.append(dict(team=t, players=[dict(name=drafted.pop(), kills=draft_rng.randint(1, 9 if won else 5),
                deaths=draft_rng.randint(0, 4 if won else 8), assists=draft_rng.randint(2, 14 if won else 8),
                damage_to_champions=[draft_rng.randint(4000, 16000), draft_rng.randint(0, 9000), 0]) for _ in range(size)]))
        Path(tmp, game["key"]).write_text(json.dumps(dict(teams=teams, winner=game["teams"].index(game["winner"]), draft=dict(bans=banned))))
        app.state["processed"][game["key"]] = mid

    def weighted(n):
        """`n` different Voyagers, the first in VOYAGERS most likely."""
        left, out = VOYAGERS[:], []
        while len(out) < n:
            out.append(left.pop(min(int(draft_rng.expovariate(0.09)), len(left) - 1)))
        return out

    save("start")
    for r in range(1, 4):
        for lobby in "ABCD":
            play(f"S1R{r}{lobby}")
            if (r, lobby) == (3, "B"):
                save("round3_half")
    decide()
    save("round3_done")
    cup.mark_started("S1R4A")
    save("round4_live")
    for lobby in "ABCD":
        play(f"S1R4{lobby}")
    decide()
    save("stage1_done")
    for mid in ("PI", "US1", "US2", "LR1a", "LR1b"):
        play(mid)
    decide()
    cup.mark_started("UF")
    decide()
    play("UF", games=1)
    save("upper_final_live")
    app.state["lobbies"]["UF"] = dict(port=7801, password="pw", admin_password="ref", name="UF", live=False, created_at="")
    pages["upper_final_caster"] = json.loads(json.dumps(app.view(caster=True)))
    play("UF")
    decide()
    save("upper_final_done")
    for mid in ("LR2a", "LR2b", "LS", "LF", "GF"):
        play(mid)
    save("over")
    voyagers = app.voyagers()

(HERE / "pages.json").write_text(json.dumps(pages, sort_keys=True, separators=(",", ":")) + "\n", encoding="utf-8")
(HERE / "voyagers.json").write_text(json.dumps(voyagers, sort_keys=True, separators=(",", ":")) + "\n", encoding="utf-8")
print({k: (v["phase"], len(json.dumps(v))) for k, v in pages.items()})
