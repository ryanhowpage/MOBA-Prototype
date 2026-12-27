#!/usr/bin/env python3
"""Manager Night on this computer, for building the pages and for checks. Never on a server.

  python3 deploy/events/dev_managers.py
  python3 deploy/events/dev_managers.py --until final --seconds 30

Runs the real relay-managers.py against a stand-in lobby service. The stand-in
"plays" each match: a few seconds after a start it writes a made-up result file,
as the game server would. Everything is in a temporary folder and gone at exit.
Listens on this computer only. The keys below are for development, so they are no secret.
"""
import argparse
import importlib.util
import json
import logging
import random
import shutil
import signal
import sys
import tempfile
import threading
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import manager_report  # noqa: E402
from manager_night import FINAL, LEAGUE, SKILLS, check_sheet, default_sheet  # noqa: E402

spec = importlib.util.spec_from_file_location("relay_managers", HERE / "relay-managers.py")
service = importlib.util.module_from_spec(spec)
spec.loader.exec_module(service)

ADMIN_KEY = "dev-desk"
CODES = {"t1": "devteam1code", "t2": "devteam2code", "t3": "devteam3code", "t4": "devteam4code"}
TEAMS = [{"name": "Nova Nine", "manager": "Ryan"}, {"name": "Iron Comets", "manager": "Sam"},
         {"name": "Quiet Orbit", "manager": "Alex"}, {"name": "Dust & Echoes", "manager": "Jo"}]
VOYAGERS = """accretor albedo ansible astronaut ballast beepis bivouac bloom breach bulkhead cadence capcom chorus cinder
coil comet cordon corona corvid coupler crucible drogue drydock epoch equinox ferrite flashpoint geyser glass goobler
gyre hawser hush ion keel kessler kite klaxon lagrange lodestar lumen magnetar meridian mirage monolith null oort
parsec payload perihelion photon quasar redshift regolith rime rivet roche sable salvor shear solstice spall strafe
summit tachyon torque truss umbra vela vesper vigil wane zerus""".split()
STAGES = ["setup", "r1live", "r1", "r2", "league", "f1", "final", "done"]


def random_sheet(rng, slot=0):
    """A legal sheet with some character."""
    sheet = default_sheet(slot)
    while True:
        for player in sheet["players"]:
            player["skills"] = {key: rng.choice([1, 2, 3, 3, 4, 5]) for key in SKILLS}
        try:
            check_sheet(sheet)
            break
        except ValueError:
            continue
    voyagers = rng.sample(VOYAGERS, 20)
    for player in sheet["players"]:
        player["style"] = rng.randint(1, 5)
        player["pool"] = [voyagers.pop() for _ in range(rng.randint(0, 3))]
    sheet["plan"] = {key: rng.randint(1, 5) for key in sheet["plan"]}
    sheet["bans"] = [voyagers.pop() for _ in range(rng.randint(0, 5))]
    return check_sheet(sheet)


def fake_draft(sheets, used, rng):
    """Picks as the contract has them: from the pool, in order, unless banned, taken or used."""
    gone = set(sheets[0]["bans"]) | set(sheets[1]["bans"])
    picks = [[], []]
    for seat in range(5):
        for side in (1, 0):
            pool = sheets[side]["players"][seat]["pool"]
            free = [v for v in pool if v not in gone and v not in used[side]]
            pick = free[0] if free else rng.choice([v for v in VOYAGERS if v not in gone and v not in used[side]])
            gone.add(pick)
            picks[side].append((pick, pick in pool))
    return picks


def fake_result(body, sheets, rng):
    """A made-up result file for one lobby request, whose numbers all fit together."""
    length = rng.randint(1500, 2700) + rng.random()
    strength = [sum(sum(p["skills"].values()) for p in s["players"]) + rng.uniform(-12, 12) for s in sheets]
    winner = int(strength[1] > strength[0])
    players = [[dict(seat=seat, name=p["name"], voyager=v, lane=p["lane"], cs=0, kills=0, deaths=0, assists=0, gold=0,
                     damage=0, wards=0, deaths_alone=0, fights=0, fights_behind=0, fights_behind_lost=0, from_pool=mine)
                for seat, (p, (v, mine)) in enumerate(zip(sheet["players"], picks))]
               for sheet, picks in zip(sheets, fake_draft(sheets, body.get("used_voyagers") or [[], []], rng))]
    kills, fights, bounty = [], [], []

    def kill(t, victim_side, seat, alone, helpers):
        victim = players[victim_side][seat]
        killer = rng.choice(helpers) if helpers else None
        kills.append(dict(t=round(t, 1), killer=None if killer is None else [1 - victim_side, killer],
                          victim=[victim_side, seat], alone=alone))
        victim["deaths"] += 1
        victim["deaths_alone"] += alone
        for helper in helpers:
            players[1 - victim_side][helper]["kills" if helper == killer else "assists"] += 1
        if killer is not None:
            bounty.append((t, 1 - victim_side, killer, 300 + rng.randint(0, 200)))

    t = rng.uniform(200, 420)
    while t < length - 60:
        late = t / length
        if rng.random() < 0.35:
            side = 1 - winner if rng.random() < 0.6 else winner
            weights = [6 - p["skills"]["map_sense"] for p in sheets[side]["players"]]
            kill(t, side, rng.choices(range(5), weights)[0], True, rng.sample(range(5), rng.randint(1, 2)))
        else:
            sizes = [rng.randint(2, 5 if late > 0.4 else 3) for _ in (0, 1)]
            if sum(sizes) < 5:
                sizes[rng.randrange(2)] += 1
            teams = [sorted(rng.sample(range(5), n)) for n in sizes]
            edge = (sizes[0] / sizes[1]) * rng.uniform(0.8, 1.25) * (1.4 if winner == 0 else 0.7)
            odds = [round(edge, 2), round(1 / edge, 2)]
            end = t + rng.uniform(6, 25)
            loser = int(rng.random() < edge / (1 + edge))
            deaths = [0, 0]
            deaths[loser] = rng.randint(0, sizes[loser])
            deaths[1 - loser] = rng.randint(0, min(sizes[1 - loser], deaths[loser]))
            falls = [(side, seat) for side in (0, 1) for seat in rng.sample(teams[side], deaths[side])]
            rng.shuffle(falls)
            for i, (side, seat) in enumerate(falls):
                helpers = rng.sample(teams[1 - side], rng.randint(1, len(teams[1 - side])))
                kill(t + (end - t) * (i + 1) / (len(falls) + 1), side, seat, False, helpers)
            objective = rng.choice(["", "", "", "drones", "koi"] + (["gate"] if t > 1080 else []))
            fights.append(dict(start=round(t, 1), end=round(end, 1), teams=teams, deaths=deaths, odds=odds,
                               objective=objective))
            for side in (0, 1):
                for seat in teams[side]:
                    row = players[side][seat]
                    row["fights"] += 1
                    if odds[side] < 0.9:
                        row["fights_behind"] += 1
                        row["fights_behind_lost"] += deaths[side] > deaths[1 - side]
            t = end
        t += rng.uniform(40, 170)

    objectives = []
    for kind, first, every in (("drones", 300, 330), ("koi", 220, 260), ("gate", 1100, 380)):
        t = first + rng.uniform(0, 90)
        while t < length:
            taker = rng.choice([winner, winner, 1 - winner, None if kind == "drones" else winner])
            present = [rng.random() < 0.5 or taker == side for side in (0, 1)]
            objectives.append(dict(t=round(t, 1), kind=kind, winner=taker, present=present))
            if taker is not None:
                bounty.append((t, taker, rng.randrange(5), 350))
            t += every + rng.uniform(0, 120)
    objectives.sort(key=lambda o: o["t"])
    structures = []
    for owner, most in ((1 - winner, 9), (winner, rng.randint(0, 6))):
        for lane, n in (("top", 3), ("mid", 3), ("bottom", 3)):
            n = 3 if owner != winner and lane == "mid" else min(n, rng.randint(0, 3), most)
            at = rng.uniform(420, 800)
            for i in range(n):
                structures.append(dict(t=round(min(at, length - 50), 1), owner=owner, kind="tower", lane=lane))
                at += rng.uniform(150, 420)
            if n == 3 and owner != winner:
                structures.append(dict(t=round(min(at, length - 40), 1), owner=owner, kind="gate", lane=lane))
    structures.append(dict(t=round(length - 25, 1), owner=1 - winner, kind="tower", lane=""))
    structures.append(dict(t=round(length, 1), owner=1 - winner, kind="core", lane=""))
    structures.sort(key=lambda s: s["t"])
    for s in structures:
        bounty.append((s["t"], 1 - s["owner"], rng.randrange(5), 500))

    income = {}
    for side in (0, 1):
        for row, p in zip(players[side], sheets[side]["players"]):
            farming = p["skills"]["farming"]
            minutes = length / 60
            row["cs"] = int(minutes * rng.uniform(1.6, 2.2) * (0.7 + 0.16 * farming))
            row["wards"] = int(minutes * 0.12 * p["skills"]["map_sense"] * rng.uniform(0.5, 1.4))
            income[side, row["seat"]] = 1.9 + row["cs"] * 22 / length
            row["damage"] = int(minutes * rng.uniform(180, 520) + 700 * (row["kills"] + row["assists"] / 2))
            row["gold"] = int(income[side, row["seat"]] * length
                              + sum(g for _, s, seat, g in bounty if (s, seat) == (side, row["seat"])))
    gold = []
    for t in [*range(0, int(length), 30), round(length)]:
        gold.append([t] + [int(sum(income[side, seat] for seat in range(5)) * min(t, length)
                               + sum(g for at, s, _, g in bounty if s == side and at <= t)) for side in (0, 1)])
    names = body["team_names"]
    rows = [dict(team=side, name=names[side], series_wins=int(side == winner), players=[
        dict(team=side, name=p["name"], champion=f"res://data/{p['voyager']}.tres", kills=p["kills"], deaths=p["deaths"],
             assists=p["assists"], cs=p["cs"], monsters=0, gold_earned=p["gold"], wards_placed=p["wards"],
             damage_to_champions=[p["damage"]]) for p in players[side]]) for side in (0, 1)]
    return dict(game="Ryan's Relay", build="dev", finished_at=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S"),
                map="prime", map_name="Relay Prime", team_size=5, duration_seconds=length, winner=winner,
                winner_name=names[winner], fearless=True, event_match=body["event_match"], teams=rows,
                managers=dict(version=1, gold=gold, kills=sorted(kills, key=lambda k: k["t"]), fights=fights,
                              objectives=objectives, structures=structures, players=players))


class FakeLobby(ThreadingHTTPServer):
    """The lobby service's two calls, and the match servers behind it."""

    def __init__(self, sheets, results, seconds=8.0, rng=None):
        super().__init__(("127.0.0.1", 0), FakeLobbyHandler)
        self.sheets, self.results = Path(sheets), Path(results)
        self.seconds, self.rng = seconds, rng or random.Random()
        self.rows, self.calls = [], []

    def start(self, body):
        port = 7781 + len(self.calls) % 16
        row = dict(port=port, name=f"Match {len(self.calls) + 2}", event_match=body["event_match"],
                   started_at=int(time.time()))
        self.calls.append(body)
        self.rows.append(row)
        if self.seconds is not None:
            timer = threading.Timer(self.seconds * self.rng.uniform(0.7, 1.3), self.finish, (body, row))
            timer.daemon = True
            timer.start()
        return row

    def finish(self, body, row=None):
        teams = json.loads((self.sheets / (body["team_sheets"] + ".json")).read_text())["teams"]
        result = fake_result(body, [teams[name] for name in body["team_names"]], self.rng)
        self.results.mkdir(parents=True, exist_ok=True)
        path = self.results / f"match_{int(time.time() * 1000)}_{row['port'] if row else 0}_g1.json"
        path.with_suffix(".tmp").write_text(json.dumps(result))
        path.with_suffix(".tmp").rename(path)
        if row in self.rows:
            self.rows.remove(row)
        return path


class FakeLobbyHandler(BaseHTTPRequestHandler):
    def reply(self, body):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

    def do_GET(self):
        self.reply({"matches": self.server.rows} if self.path == "/v1/matches" else [])

    def do_POST(self):
        row = self.server.start(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
        self.reply({"port": row["port"], "name": row["name"]})

    def log_message(self, *_):
        pass


def advance(app, lobby, until):
    """Plays the night up to a stage, so a page can be opened at any point of it."""
    if until == "setup":
        return
    ready = dict(r1live=[], r1=LEAGUE[:2], r2=LEAGUE[:4], league=LEAGUE, f1=LEAGUE + FINAL[:1], final=LEAGUE + FINAL[:2],
                 done=LEAGUE + FINAL)[until]
    seconds, lobby.seconds = lobby.seconds, None
    for mid in ready:
        if app.night.phase() != "done":
            app.action("start", {"match": mid})
            lobby.finish(lobby.calls[-1], lobby.rows[-1])
            app.scan()
    lobby.seconds = seconds
    if until == "r1live":
        app.action("start", {"round": 1})


def main():
    parser = argparse.ArgumentParser(description="Manager Night with made-up matches, for building the pages.")
    parser.add_argument("--port", type=int, default=7797)
    parser.add_argument("--seconds", type=float, default=8, help="about how long a made-up match takes")
    parser.add_argument("--until", choices=STAGES, default="setup",
                        help="play the night up to here first (final: two games of it; done: the whole night)")
    parser.add_argument("--seed", type=int, help="the same made-up numbers every time")
    parser.add_argument("--empty", action="store_true", help="don't create the night, to try the desk's setup form")
    parser.add_argument("--pages", type=Path, help="serve the pages from this folder (default: static/managers here)")
    args = parser.parse_args()
    if args.pages:
        service.STATIC = args.pages.resolve()
        manager_report.VOYAGERS = service.STATIC / "voyagers.json"
    logging.basicConfig(level=logging.INFO)
    signal.signal(signal.SIGTERM, signal.default_int_handler)  # Clean up after a plain kill too.
    root = Path(tempfile.mkdtemp(prefix="managers-dev-"))
    rng = random.Random(args.seed)
    results = root / "results"
    results.mkdir()
    lobby = FakeLobby(root / "sheets", results, args.seconds, rng)
    threading.Thread(target=lobby.serve_forever, daemon=True).start()
    app = service.Managers(dict(MANAGERS_ADMIN_KEY=ADMIN_KEY, MANAGERS_DATA=str(root / "managers"),
                                SHEETS_DIR=str(root / "sheets"), RESULTS_DIR=str(results), LOBBY_EVENT_KEY="dev",
                                LOBBY_URL=f"http://127.0.0.1:{lobby.server_port}", REPLAY_URL=""))
    if not args.empty:
        app.action("create", {"event": "dev", "name": "Manager Night", "teams": TEAMS})
        app.state["codes"] = dict(CODES)
        known = manager_report.voyager_names()
        for slot, team in enumerate(CODES):
            if team != "t4" or args.until != "setup":  # At setup, one team still has the sheet it starts with.
                sheet = random_sheet(rng, slot)
                if known:
                    for row in (*sheet["players"], sheet):
                        key = "pool" if "pool" in row else "bans"
                        row[key] = [v for v in row[key] if v in known]
                app.state["sheets"][team] = dict(sheet=sheet, saved_at=service.now())
        app.save_quietly()
        advance(app, lobby, args.until)
    stop = threading.Event()
    threading.Thread(target=service.scan_loop, args=(app, stop, 1), daemon=True).start()
    base = f"http://127.0.0.1:{args.port}"
    print(f"\nManager page  {base}/\nDesk page     {base}/desk   key: {ADMIN_KEY}")
    for team, row in zip(CODES, TEAMS):
        print(f"  {row['name']:<14} code: {CODES[team]}")
    print(f"Pages are read from {service.STATIC} on every request.\nPress Ctrl+C to stop.\n", flush=True)
    try:
        with ThreadingHTTPServer(("127.0.0.1", args.port), service.Handler) as server:
            server.app = app
            server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        shutil.rmtree(root, ignore_errors=True)


if __name__ == "__main__":
    main()
