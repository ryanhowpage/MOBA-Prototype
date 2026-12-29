"""Integration tests for Part C. Run with python3 -m unittest discover -s deploy/events."""
import importlib.util
import errno
import json
import socket
import os
import subprocess
import sys
import tempfile
import threading
import unittest
import time
from http.client import HTTPConnection
from unittest.mock import patch
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import delta_cup

spec = importlib.util.spec_from_file_location("relay_bracket", HERE / "relay-bracket.py")
app = importlib.util.module_from_spec(spec)
spec.loader.exec_module(app)


class Lobby(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        rows = [dict(port=7901+i, name="Tournament", event_match=b["event_match"], started_at=i)
                for i, (_, _, b) in enumerate(self.server.calls)]
        self.wfile.write(json.dumps({"matches":rows}).encode())

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.server.calls.append((self.path, self.headers.get("Authorization"), body))
        status = self.server.status
        if status == 0:  # Accepted, but the HTTP reply was lost.
            return
        self.send_response(status)
        self.end_headers()
        reply = {"port": 7900 + len(self.server.calls), "name": "Tournament"} if status == 201 else {"error": "Server Full"}
        self.wfile.write(json.dumps(reply).encode())
    def log_message(self, *_): pass


class ServiceTest(unittest.TestCase):
    def server(self, handler):
        server_type = app.LimitedHTTPServer if handler is app.Handler else ThreadingHTTPServer
        server = server_type(("127.0.0.1", 0), handler)
        server.daemon_threads = True
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return server

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.lobby = self.server(Lobby)
        self.lobby.calls, self.lobby.status = [], 201
        self.results = self.root / "results"
        self.results.mkdir()
        self.env = dict(BRACKET_DATA=str(self.root/"state"), BRACKET_ADMIN_KEY="test-admin",
                        RESULTS_DIR=str(self.results), EVENT_HOST="test.invalid", SPECTATOR_DELAY="12",
                        BRACKET_ORIGINS="https://stream.invalid", LOBBY_EVENT_KEY="test-lobby",
                        LOBBY_URL=f"http://127.0.0.1:{self.lobby.server_port}")
        self.http = self.server(app.Handler)
        self.http.app = app.Bracket(self.env)
        self.base = f"http://127.0.0.1:{self.http.server_port}"
        self.teams = [dict(id=f"T{i}", name=f"Team {i}", tricode=f"N{i}", color="#123456",
                           stage1_draw=i+1, signup_order=i+1) for i in range(12)]
        self.export = dict(event="cup", name="Delta Cup", final=True, teams=self.teams)

    def req(self, path, data=None, key="test-admin", status=200, raw=False, via=None):
        headers = {"Origin": "https://stream.invalid"}
        if key: headers["Authorization"] = "Bearer "+key
        if via: headers["X-Forwarded-For"] = via
        if data is not None: headers["Content-Type"] = "application/json"
        request = Request(self.base+path, None if data is None else json.dumps(data).encode(), headers)
        try:
            response = urlopen(request, timeout=5)
        except HTTPError as exc:
            response = exc
        with response:
            body = response.read().decode()
            self.assertEqual(response.status, status, body)
            if path in ("/v1/event", "/v1/voyagers", "/v1/health"):
                self.assertEqual(response.headers.get("Access-Control-Allow-Origin"), headers["Origin"])
            elif "/admin/" in path:
                self.assertIsNone(response.headers.get("Access-Control-Allow-Origin"))
            return body if raw else json.loads(body)

    def post(self, path, data, status=200):
        return self.req("/v1/admin/"+path, data, status=status)

    def game(self, m, idx=0):
        sides = m["teams"][::-1]  # The lobby's slots can change between games.
        names = {t["id"]:t["name"] for t in self.teams}
        rows = [dict(team=i, name=names[t], reactor_captures=0, cores_credited=0,
                     eliminated_at=None if i==idx else 90+i) for i,t in enumerate(sides)]
        return dict(event_match="cup:"+m["id"], duration_seconds=100, teams=rows, winner=idx,
                    winner_name=rows[idx]["name"], placement=[idx]+[i for i in range(len(rows)) if i!=idx])

    def score_game(self, filename):
        self.post("import", self.export)
        self.post("start", {"round": 1})
        match = next(m for m in self.req("/v1/admin/event")["matches"] if m["id"] == "S1R1A")
        (self.results / filename).write_text(json.dumps(self.game(match)))
        self.http.app.scan()

    def test_private_integrity(self):
        key = "match_a.json"
        path = "/v1/admin/integrity/" + key
        self.req(path, key=None, status=401)
        self.req(path, key="wrong", status=401)
        self.req(path, status=404)
        self.score_game(key)
        self.req(path, status=404)
        seat = dict(team=0, seat=1, player="Private Name", findings={
            "fast_target": dict(count=14, examples=[dict(order="attack", match_s=67, visible_ms=23)])})
        report = dict(version=1, event_match="cup:S1R1A", seats=[seat], replay="private.rrep")
        file = self.results / ("integrity_" + key)
        file.write_text(json.dumps(report))
        self.http.app.scan()
        self.assertEqual(self.req(path), dict(seats=[seat], skipped_rows=0))
        self.req(path, key=None, status=401)
        self.req("/v1/admin/integrity/../" + key, status=404)
        self.req("/v1/integrity/" + key, key=None, status=404)
        self.req("/" + file.name, key=None, status=404)
        self.assertEqual(self.req("/v1/admin/event")["results"], [])
        for url in ["/v1/event", "/", "/v1/admin/event"]:
            body = self.req(url, key=None if "admin" not in url else "test-admin", raw=True)
            self.assertNotIn("Private Name", body)
            self.assertNotIn("fast_target", body)
        file.write_text(json.dumps(dict(report, event_match="cup:S1R1B")))
        self.req(path, status=404)
        file.write_text("{")
        self.req(path, status=503)
        file.write_text(json.dumps(report))
        self.post("void", {"match":"S1R1A", "game":key})
        self.req(path, status=404)

    def test_voyager_totals(self):
        url = "/v1/voyagers"
        self.assertEqual(self.req(url, key=None), dict(event="", games=0, voyagers=[]))
        self.post("import", self.export)
        self.post("start", {"round": 1})
        matches = {m["id"]: m for m in self.req("/v1/admin/event")["matches"]}
        def player(name, k, d, a, damage):
            return dict(name=name, player_name="Private Name", kills=k, deaths=d, assists=a, damage_to_champions=damage)
        for mid, winner in (("S1R1A", 0), ("S1R1B", 1)):
            game = self.game(matches[mid], winner)
            game["teams"][0]["players"] = [player("Lumen", 5, 2, 7, [100, 200.0, 0])]
            game["teams"][1]["players"] = [player("Keel", 1, 3, 4, [50, 0, 0])]
            game["draft"] = dict(format="tournament", bans=[["Null", ""], ["Kite"], []], picks=[["Lumen"], ["Keel"], []])
            (self.results / f"match_{mid}.json").write_text(json.dumps(game))
        # A game with nothing about its players is no game for these numbers.
        (self.results / "match_c.json").write_text(json.dumps(self.game(matches["S1R1C"])))
        self.http.app.scan()
        # A file that can't be read for a moment counts again once it can.
        path = self.results / "match_S1R1B.json"
        path.rename(self.results / "away")
        self.assertEqual(self.req(url, key=None)["games"], 1)
        (self.results / "away").rename(path)
        page = self.req(url, key=None)
        rows = {r.pop("name"): r for r in page["voyagers"]}
        self.assertEqual((page["event"], page["games"], sorted(rows)), ("cup", 2, ["Keel", "Kite", "Lumen", "Null"]))
        self.assertEqual(rows["Lumen"], dict(picks=2, wins=1, bans=0, kills=10, deaths=4, assists=14, damage=600))
        self.assertEqual(rows["Null"], dict(picks=0, wins=0, bans=2, kills=0, deaths=0, assists=0, damage=0))
        self.assertNotIn("Private Name", self.req(url, key=None, raw=True))
        self.post("void", {"match": "S1R1A", "game": "match_S1R1A.json"})
        page = self.req(url, key=None)
        self.assertEqual((page["games"], next(r["picks"] for r in page["voyagers"] if r["name"] == "Lumen")), (1, 1))

    @unittest.skipUnless(os.environ.get("GODOT"), "Set GODOT to run the game-server copy test")
    def test_server_integrity_copy(self):
        run = subprocess.run([os.environ["GODOT"], "--headless", "--audio-driver", "Dummy", "--path", str(HERE.parents[1]),
                              "res://tests/competition_smoke.tscn", "--", "--emit-test-integrity"],
                             capture_output=True, text=True, timeout=120)
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
        copies = [json.loads(line.split(" ", 1)[1]) for line in run.stdout.splitlines()
                  if line.startswith("TEST_INTEGRITY ")]
        self.assertEqual(len(copies), 1, run.stdout + run.stderr)
        copy = copies[0]
        self.score_game(copy["game"])
        (self.results / copy["file"]).write_text(json.dumps(copy["report"]))
        seat = self.req("/v1/admin/integrity/" + copy["game"])["seats"][0]
        self.assertEqual((seat["team"], seat["seat"], seat["player"]), (0, 0, "Test Ref Seat"))
        self.assertAlmostEqual(seat["findings"]["fogged_target"]["examples"][0]["match_s"], 123.4)

    def test_event_day_and_reload(self):
        self.post("import", self.export)
        self.lobby.status = 429
        self.assertEqual(self.post("start", {"round":1}, 429)["error"], "Server Full")
        self.lobby.calls.clear()
        self.lobby.status = 201
        self.post("start", {"round":1})
        self.assertEqual(len(self.lobby.calls), 4)
        for i,(path, key, body) in enumerate(self.lobby.calls):
            self.assertEqual((path,key), ("/v1/matches","Bearer test-lobby"))
            self.assertEqual(body["map"], "delta")
            self.assertTrue(body["tournament"] and body["official"])
            self.assertFalse(body["fearless"])
            self.assertEqual((body["team_size"],body["series"],body["spectator_delay"]), (3,1,12))
            self.assertEqual(body["team_names"], [f"Team {j}" for j in range(i*3,i*3+3)])
            self.assertEqual(body["event_match"],"cup:S1R1"+"ABCD"[i])
            self.assertNotIn("first_team",body)
            self.assertTrue({"series_wins", "start_wins", "used_voyagers"}.isdisjoint(body))
            for k in ("password","admin_password"): self.assertRegex(body[k], "^["+app.ALPHABET+"]{8}$")
        state = self.req("/v1/admin/event")
        m = next(m for m in state["matches"] if m["id"]=="S1R1A")
        game = self.game(m)
        for filename, doc in [("match_a.json",game),("remake_a.json",game),
                              ("match_bad.json",dict(game,event_match="cup:wrong"))]:
            (self.results/filename).write_text(json.dumps(doc))
        self.http.app.scan()
        self.http.app.scan()
        self.http.app = app.Bracket(self.env)
        state = self.req("/v1/admin/event")
        m = next(m for m in state["matches"] if m["id"]=="S1R1A")
        self.assertEqual(m["winner"], m["teams"][-1])
        self.assertEqual(m["games"], ["match_a.json"])
        self.assertEqual([i["file"] for i in state["results"]], ["match_bad.json"])
        self.post("unmatched",dict(file="match_bad.json",action="ignore"))
        for path in ("/v1/event","/v1/health"):
            raw = self.req(path,key=None,raw=True)
            for private in ("password", '"port"', "admin_password", "match_a.json", "test.invalid",
                            self.lobby.calls[0][2]["password"], self.lobby.calls[0][2]["admin_password"]):
                self.assertNotIn(private,raw)
        feed = self.req("/v1/event")
        self.assertEqual(len(feed["standings"]),12)
        self.assertIn("PI",feed["bracket"])
        self.post("import",self.export,409)
        self.post("recreate", {"match":"S1R1B"})
        self.assertNotEqual(self.lobby.calls[1][2]["password"],self.lobby.calls[-1][2]["password"])

    def test_recovers_lost_lobby_reply_after_restart(self):
        self.post("import", self.export)
        self.lobby.status = 0
        self.post("start", {"match":"S1R1A"}, 502)
        self.http.app = app.Bracket(self.env)
        self.lobby.status = 201
        self.post("start", {"match":"S1R1A"})
        self.assertEqual(len(self.lobby.calls), 1)
        m = next(m for m in self.req("/v1/admin/event")["matches"] if m["id"] == "S1R1A")
        self.assertEqual(m["status"], "live")
        self.assertEqual(m["password"], self.lobby.calls[0][2]["password"])

    def test_import_requires_lobby_names(self):
        for invalid in ("a" * 21, "Blue,Red"):
            self.teams[0]["name"] = invalid
            self.post("import", self.export, status=400)
        self.teams[0]["name"] = "O'Brien & Co."
        self.post("import", self.export)

    def test_pending_start_allows_reads_only(self):
        self.post("import", self.export)
        entered, resume = threading.Event(), threading.Event()
        def wait_for_reply(*args, **kwargs):
            entered.set()
            if not resume.wait(5):
                raise TimeoutError()
            return urlopen(*args, **kwargs)
        with patch.object(app, "urlopen", wait_for_reply):
            worker = threading.Thread(target=self.http.app.action, args=("start", {"match":"S1R1A"}))
            worker.start()
            try:
                self.assertTrue(entered.wait(2))
                self.req("/v1/event")
                self.post("start", {"match":"S1R1A"}, status=409)
            finally:
                resume.set()
                worker.join(5)
        self.assertEqual(len(self.lobby.calls), 1)
        self.assertIn("S1R1A", self.http.app.state["lobbies"])

    def test_assign_void_and_audit_recovery(self):
        self.post("import", self.export)
        self.post("start", {"round": 1})
        state = self.req("/v1/admin/event")
        match = next(m for m in state["matches"] if m["id"] == "S1R1A")
        result = self.game(match)
        result["event_match"] = "cup:S1R1B"
        key = "match_misseated.json"
        (self.results/key).write_text(json.dumps(result))
        self.http.app.scan()
        self.assertEqual(self.req("/v1/admin/event")["results"][0]["status"], "Unmatched result")
        self.post("unmatched", {"file":key, "action":"assign", "match":"S1R1A"})
        self.post("void", {"game":key, "match":"S1R1A"})
        self.http.app.scan()
        state = self.req("/v1/admin/event")
        m = next(m for m in state["matches"] if m["id"]=="S1R1A")
        self.assertEqual(m["games"], [])
        self.assertFalse(state["results"])
        self.assertEqual(state["audit"][-1]["action"], "void")
        for fields in self.lobby.calls:
            for name in ("password", "admin_password"):
                self.assertNotIn(fields[2][name], json.dumps(state["audit"]))
        # Simulate a process exit between the atomic state replacement and audit append.
        audit = self.http.app.audit_path
        audit.write_text("\n".join(audit.read_text().splitlines()[:-1])+"\n")
        self.http.app = app.Bracket(self.env)
        self.assertEqual(self.req("/v1/admin/event")["audit"], state["audit"])

    def test_proxy_identity(self):
        self.assertEqual(app.auth_address("::1", "192.0.2.3, 192.0.2.4"), "192.0.2.4")
        self.assertEqual(app.auth_address("192.0.2.1", "192.0.2.4"), "192.0.2.1")
        self.assertEqual(app.auth_address("127.0.0.1", "bad"), "127.0.0.1")

    def test_auth_and_input(self):
        self.post("import",dict(self.export,final=False),409)
        self.post("import",dict(self.export,final=False,allow_draft=True))
        self.post("step",{"padding":"x"*4096},413)
        for i in range(10):
            self.req("/v1/admin/event",key=None if i%2 else "wrong",status=401)
        self.req("/v1/admin/event",key="wrong",status=429)
        self.req("/v1/admin/event")
        self.req("/v1/health",key=None)
        self.req("/static/../relay-bracket.py",key=None,status=404)

    def test_caster_feed(self):
        self.req("/v1/caster/event", key="", status=401)  # Off until a code is set.
        with self.assertRaises(ValueError):
            app.Bracket(dict(self.env, CASTER_KEY="test-admin"))
        self.http.app = app.Bracket(dict(self.env, CASTER_KEY="cast"))
        self.post("import", dict(self.export, times={"S1R1A": "2027-03-12T18:00:00-05:00"}))
        self.post("times", {"round": 1, "time": "2027-03-12"}, status=400)
        self.post("times", {"match": "S1R1B", "time": "0027-03-13T15:30:00.000Z"}, status=400)
        self.post("import", self.export)  # Importing again keeps the planned starts.
        self.post("times", {"match": "S1R1B", "time": "2027-03-13T01:00:00Z"})
        self.post("start", {"match": "S1R1A"})
        page = self.req("/v1/caster/event", key="cast")
        password = self.lobby.calls[0][2]["password"]
        self.assertEqual(page["connect"], {"S1R1A": dict(host="test.invalid", port=7901, password=password)})
        self.assertNotIn(self.lobby.calls[0][2]["admin_password"], json.dumps(page))
        public = self.req("/v1/event", key="")
        self.assertNotIn(password, json.dumps(public))
        self.assertNotIn("connect", public)
        rows = {m["id"]: m for m in public["schedule"]}
        self.assertEqual(rows["S1R1A"]["time"], "2027-03-12T23:00:00Z")
        self.assertEqual(rows["S1R1B"]["time"], "2027-03-13T01:00:00Z")
        self.assertEqual([rows["S1R1A"]["day"], rows["S1R1A"]["clock"]], ["Friday, March 12", "6:00 PM EST"])
        self.post("times", {"match": "PI", "time": "2027-03-14T16:00:00Z"})  # Clocks changed that night.
        self.assertIn("12:00 PM EDT", [m["clock"] for m in self.req("/v1/event", key="")["schedule"]])
        self.assertEqual(rows["S1R1A"]["teams"], ["Team 0", "Team 1", "Team 2"])
        self.post("times", {"round": 1, "time": ""})
        self.assertIsNone(self.req("/v1/event", key="")["schedule"][0]["time"])
        # The caster code opens nothing of the referee's, and its mistakes don't lock them out.
        self.req("/v1/admin/event", key="cast", status=401)
        for _ in range(10):
            self.req("/v1/caster/event", key="wrong", status=401)
        self.req("/v1/caster/event", key="wrong", status=429)
        self.req("/v1/caster/event", key="cast")  # The right code still gets in.
        self.req("/v1/caster/event", key="wrong", status=401, via="192.0.2.4")  # Each caster counts alone behind a proxy.
        self.req("/v1/admin/event")

    def test_unreadable_retry_and_corrupt_state(self):
        self.post("import",self.export)
        (self.results/"match_partial.json").write_text("{")
        service = self.http.app
        service.scan()
        self.assertFalse(self.req("/v1/admin/event")["results"])
        service.retry["match_partial.json"] -= 61
        service.scan()
        self.assertEqual(self.req("/v1/admin/event")["results"][0]["status"], "Unreadable result")
        service.path.write_text("{")
        with self.assertRaisesRegex(ValueError, "Corrupt bracket"):
            app.Bracket(self.env)
        self.assertEqual(service.path.read_text(),"{")

    def test_full_event_via_api(self):
        self.post("import", self.export)
        recreated_between_games = False
        bo3 = None
        played = []
        checked_recovery = False
        checked_final = False
        for i in range(350):
            state = self.req("/v1/admin/event")
            if state["phase"] == "done": break
            if state["pending_steps"]:
                step = state["pending_steps"][0]
                if step["kind"] == "first_selection" and not recreated_between_games:
                    m = next(m for m in state["matches"] if m["id"] == step["match"])
                    if m["status"] == "live" and m["games"]:
                        self.post("recreate", {"match":m["id"]})
                        self.assertIn(self.lobby.calls[-1][2]["first_team"], (0,1))
                        recreated_between_games = True
                opts = step["options"]
                choice = list(opts) if step["kind"] in ("tiebreak","forfeit_order") else opts[0]
                self.post("step", {k:step[k] for k in ("kind","match","team")} | {"choice":choice})
                continue
            m = next((m for m in state["matches"] if m["status"]=="ready" and not m["wait"]),None)
            if m:
                self.post("start", {"match":m["id"]})
                if m["map"] != "delta":
                    sent = self.lobby.calls[-1][2]
                    self.assertEqual(sent["first_team"],m["first_team"])
                    if m["series"] == 3 and bo3 is None:
                        bo3 = m["id"]
                    if m["id"] == "GF":
                        self.assertEqual(sorted(sent["series_wins"]), [0, 1])
                        self.assertEqual(sent["series_wins"], m["start_wins"])
                        self.assertEqual(sent["start_wins"], m["start_wins"])
                        self.assertNotIn("used_voyagers", sent)
                        checked_final = True
                continue
            m = next(m for m in state["matches"] if m["status"]=="live")
            teams = m["teams"]
            if m["id"] == bo3 and len(played) < 3:
                # Record a void, then split two games across a side swap.
                n = len(played)
                result = self.game(m, idx=1)
                picks = {}
                for row in result["teams"]:
                    pick = "pick_%d_%d" % (n, row["team"])
                    picks[row["name"]] = pick
                    row["players"] = [{"champion":"res://data/" + pick + ".tres"}]
                result["used_voyagers"] = [["res://data/void.tres"], [], []]
                key = "match_test%d.json" % n
                (self.results / key).write_text(json.dumps(result))
                (self.results / "match_remade.json").write_text(json.dumps(dict(result, decided_by="remake")))
                self.http.app.scan()
                played.append(picks)
                if n == 0:
                    self.post("void", {"match":bo3, "game":key})
                    self.assertEqual(self.http.app.state["selections"][bo3]["1"], m["first_selection"]["1"])
                if n == 2:
                    self.http.app = app.Bracket(self.env)
                    self.post("recreate", {"match":bo3})
                    sent = self.lobby.calls[-1][2]
                    self.assertEqual(sent["team_names"], [row["name"] for row in reversed(result["teams"])])
                    self.assertEqual(sent["series_wins"], [1, 1])
                    self.assertNotIn("start_wins", sent)
                    self.assertEqual(sent["used_voyagers"], [[p[name] for p in played[1:]] for name in sent["team_names"]])
                    checked_recovery = True
                continue
            if m["id"] == bo3 and len(played) == 3:
                # Now the new selection is complete. Simulate a pre-upgrade
                # state file with no index and recover from the result files.
                self.http.app.state.pop("picks", None)
                self.post("recreate", {"match":bo3})
                sent = self.lobby.calls[-1][2]
                self.assertEqual(sent["series_wins"], [1, 1])
                self.assertEqual(sent["team_names"], [next(t["name"] for t in self.teams if t["id"] == team) for team in teams])
                self.assertEqual(sent["used_voyagers"], [[p[name] for p in played[1:]] for name in sent["team_names"]])
            game = dict(winner=teams[0], duration=120, decided_by=None, reactor_captures=dict.fromkeys(teams,0),
                        cores_credited=dict.fromkeys(teams,0), eliminated_at=dict.fromkeys(teams,None))
            if m["map"]=="delta": game["placement"]=teams
            self.post("result", {"match":m["id"],"game":game})
        event = self.req("/v1/event")
        self.assertEqual(event["phase"], "done")
        if "GF" in event["bracket"]:
            self.assertTrue(recreated_between_games)
            self.assertTrue(checked_recovery and checked_final)
            self.assertEqual(event["bracket"]["GF"]["status"], "done")
            self.assertEqual(sorted(r["final_place"] for r in event["final_places"] if r["final_place"] <= 8),
                             list(range(1, 9)))

    def to_stage_two(self):
        """Play Stage 1 and answer every step, until the play-in and both upper semifinals are ready."""
        self.post("import", self.export)
        for _ in range(100):
            state = self.req("/v1/admin/event")
            by_id = {m["id"]: m for m in state["matches"]}
            if state["pending_steps"]:
                step = state["pending_steps"][0]
                choice = list(step["options"]) if step["kind"] in ("tiebreak", "forfeit_order") else step["options"][0]
                self.post("step", {k: step[k] for k in ("kind", "match", "team")} | {"choice": choice})
                continue
            if all(by_id[mid]["status"] == "ready" for mid in ("PI", "US1", "US2")):
                return by_id
            m = next(m for m in state["matches"] if m["stage"] == "stage1" and m["status"] in ("ready", "live"))
            if m["status"] == "ready":
                self.post("start", {"match": m["id"]})
            teams = m["teams"]
            self.post("result", {"match": m["id"], "game": dict(winner=teams[0], placement=teams, duration=120,
                decided_by=None, reactor_captures=dict.fromkeys(teams, 0), cores_credited=dict.fromkeys(teams, 0),
                eliminated_at=dict.fromkeys(teams, None))})
        self.fail("Stage 2 never became ready")

    def waits(self):
        return {m["id"]: m["wait"] for m in self.req("/v1/admin/event")["matches"] if m["wait"] and m["status"] == "ready"}

    @unittest.skipUnless(hasattr(delta_cup, "BRACKET"), "needs the real engine")
    def test_play_in_never_overlaps_upper_semifinals(self):
        matches = self.to_stage_two()
        self.assertEqual(sorted(self.waits()), ["US1", "US2"])
        calls = len(self.lobby.calls)
        for body in ({}, {"override": ""}, {"override": "   "}, {"override": None}):
            self.post("start", {"match": "US1"} | body, status=409)
        for bad in (True, "x" * 201):
            self.post("start", {"match": "US1", "override": bad}, status=400)
        # Recreate Lobby is no way round it, and nothing reached the lobby service.
        self.post("recreate", {"match": "US1"}, status=409)
        self.assertEqual(len(self.lobby.calls), calls)

        # The semifinals still wait while the play-in is live, and open once it is over.
        self.post("start", {"match": "PI"})
        self.assertEqual(sorted(self.waits()), ["US1", "US2"])
        self.post("result", {"match": "PI", "winner": matches["PI"]["teams"][0], "reason": "forfeit"})
        self.assertEqual(self.waits(), {})
        self.post("start", {"match": "US1"})
        self.post("start", {"match": "US2"})
        self.assertNotIn("override", self.req("/v1/admin/event")["audit"][-1])

    @unittest.skipUnless(hasattr(delta_cup, "BRACKET"), "needs the real engine")
    def test_referee_can_override_the_overlap(self):
        self.to_stage_two()
        self.post("start", {"match": "US1", "override": " Running late, both teams agreed "})
        entry = self.req("/v1/admin/event")["audit"][-1]
        self.assertEqual((entry["action"], entry["match"], entry["override"]), ("start", "US1", "Running late, both teams agreed"))
        # With a semifinal live, the play-in has to wait too, but a crashed lobby can be replaced.
        self.assertEqual(sorted(self.waits()), ["PI", "US2"])
        self.post("start", {"match": "PI"}, status=409)
        self.post("recreate", {"match": "US1"})
        self.post("start", {"match": "PI", "override": "Both casters are free"})
        self.assertEqual(self.req("/v1/admin/event")["audit"][-1]["match"], "PI")

    def play(self, mid):
        """Win a best of three for its first team; returns the last game's key."""
        for _ in range(20):
            state = self.req("/v1/admin/event")
            m = next(m for m in state["matches"] if m["id"] == mid)
            if m["status"] == "done":
                return m["games"][-1]
            step = next((s for s in state["pending_steps"] if s["match"] == mid), None)
            if step:
                self.post("step", {k: step[k] for k in ("kind", "match", "team")} | {"choice": step["options"][0]})
                continue
            teams = sorted(m["teams"])
            self.post("result", {"match": mid, "game": dict(winner=teams[0], duration=120, decided_by=None,
                reactor_captures=dict.fromkeys(teams, 0), cores_credited=dict.fromkeys(teams, 0),
                eliminated_at=dict.fromkeys(teams, None))})
        self.fail(mid + " never finished")

    def status(self, mid):
        return next(m["status"] for m in self.req("/v1/admin/event")["matches"] if m["id"] == mid)

    @unittest.skipUnless(hasattr(delta_cup, "BRACKET"), "needs the real engine")
    def test_void_cannot_reopen_an_overlap(self):
        self.to_stage_two()
        self.post("start", {"match": "PI"})
        key = self.play("PI")
        self.post("start", {"match": "US1"})
        # Voiding the play-in's last game would put it back in play beside the semifinal.
        self.post("void", {"match": "PI", "game": key}, status=409)
        self.assertEqual(self.status("PI"), "done")
        self.post("recreate", {"match": "PI"}, status=409)
        self.post("void", {"match": "PI", "game": key, "override": "Wrong team list"})
        self.assertEqual(self.req("/v1/admin/event")["audit"][-1]["override"], "Wrong team list")
        self.assertEqual(self.status("PI"), "live")
        # The other way round: a finished semifinal stays finished while the play-in is live.
        key = self.play("US1")
        self.post("void", {"match": "US1", "game": key}, status=409)
        self.assertEqual(self.status("US1"), "done")
        # With nothing in the way, a void needs no reason.
        self.play("PI")
        self.post("void", {"match": "US1", "game": key})
        self.assertNotIn("override", self.req("/v1/admin/event")["audit"][-1])


class RequestLimits(unittest.TestCase):
    def wait_released(self, server):
        # EOF may reach the client before the worker finishes shutdown_request.
        until = time.monotonic() + 2
        while time.monotonic() < until:
            with server.guard:
                if not server.active:
                    return
            time.sleep(0.01)
        self.fail("connection slot was not released")

    def test_proxy_capacity(self):
        with app.LimitedHTTPServer(("127.0.0.1", 0), app.Handler) as server:
            for _ in range(20):
                self.assertTrue(server.verify_request(object(), ("192.0.2.1", 1)))
            self.assertFalse(server.verify_request(object(), ("192.0.2.1", 1)))
            for _ in range(180):
                self.assertTrue(server.verify_request(object(), ("127.0.0.1", 1)))
            self.assertFalse(server.verify_request(object(), ("::1", 1)))
            self.assertFalse(server.verify_request(object(), ("192.0.2.2", 1)))

    def test_limits(self):
        handler = app.Handler
        self.assertEqual(handler.timeout, 5)
        server_type = app.LimitedHTTPServer
        self.assertEqual(server_type.read_limit, 10)
        self.assertEqual(server_type.per_address, 20)
        with server_type(("127.0.0.1", 0), handler) as server:
            server.app = None
            server.total_limit = 1
            server.read_limit = 0.25
            thread = threading.Thread(target=server.serve_forever, args=(0.02,), daemon=True)
            thread.start()
            try:
                with socket.create_connection(server.server_address, 2) as first:
                    with socket.create_connection(server.server_address, 2) as extra:
                        self.assertEqual(extra.recv(1), b"")
                    # A partial header must end well before the 5 s idle limit.
                    first.sendall(b"GET /v1/health HTTP/1.0\r\nX-Test: ")
                    self.assertEqual(first.recv(1), b"")
                self.wait_released(server)
                with patch.object(handler, "timeout", 0.1):
                    server.read_limit = 10
                    with socket.create_connection(server.server_address, 2) as idle:
                        self.assertEqual(idle.recv(1), b"")
                self.wait_released(server)
                conn = HTTPConnection(*server.server_address, timeout=2)
                try:
                    conn.request("GET", "/v1/health")
                    self.assertEqual(conn.getresponse().status, 200)
                finally:
                    conn.close()
            finally:
                server.shutdown()
                thread.join()

    def test_accept_backoff(self):
        with app.LimitedHTTPServer(("127.0.0.1", 0), app.Handler) as server:
            for code in (errno.EMFILE, errno.ENFILE):
                with patch.object(socket.socket, "accept", side_effect=OSError(code, "limit")), \
                        patch("time.sleep") as sleep, self.assertRaises(OSError):
                    server.get_request()
                sleep.assert_called_once()
                self.assertGreater(sleep.call_args.args[0], 0)


if __name__ == "__main__":
    unittest.main()
