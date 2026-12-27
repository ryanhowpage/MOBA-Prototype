"""Manager Night's service. Run with python3 -m unittest discover -s deploy/events."""
import copy
import json
import os
import random
import re
import socket
import stat
import sys
import tempfile
import threading
import time
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from unittest import mock
from urllib.error import HTTPError
from urllib.request import Request, urlopen

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import dev_managers  # noqa: E402
import manager_report  # noqa: E402
from manager_night import FINAL, LEAGUE, default_sheet  # noqa: E402

app = dev_managers.service
ADMIN = "test-admin-key"
TEAMS = ["t1", "t2", "t3", "t4"]


class Lobby(BaseHTTPRequestHandler):
    """The lobby service: remembers requests, and can refuse or lose its reply."""

    def do_GET(self):
        self.answer(200, {"matches": self.server.rows} if self.path == "/v1/matches" else self.server.replays)

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.server.calls.append((self.headers.get("Authorization"), body))
        if self.server.during:
            self.server.during(body)
        status = self.server.status
        if status in (0, 200):
            port = 7780 + len(self.server.calls)
            self.server.rows.append(dict(port=port, name="Match 2", event_match=body["event_match"]))
        if status == 0:  # Accepted, but the reply was lost.
            return
        self.answer(status, {"port": port, "name": "Match 2"} if status == 200 else
                    {"error": "Server Full for " + body["password"]})

    def answer(self, status, body):
        self.send_response(status)
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

    def log_message(self, *_):
        pass


class Crash(BaseException):
    """The process dies here."""


class ServiceTest(unittest.TestCase):
    def serve(self, handler, kind=ThreadingHTTPServer):
        server = kind(("127.0.0.1", 0), handler)
        server.daemon_threads = True
        threading.Thread(target=server.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return server

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        # These tests make up Voyager IDs, so the pages' real list stays out of it.
        names = mock.patch.object(manager_report, "VOYAGERS", self.root / "voyagers.json")
        names.start()
        self.addCleanup(names.stop)
        self.results = self.root / "results"
        self.results.mkdir()
        self.lobby = self.serve(Lobby)
        self.lobby.calls, self.lobby.rows, self.lobby.replays = [], [], []
        self.lobby.status, self.lobby.during = 200, None
        url = f"http://127.0.0.1:{self.lobby.server_port}"
        self.env = dict(MANAGERS_ADMIN_KEY=ADMIN, MANAGERS_DATA=str(self.root / "state"), SHEETS_DIR=str(self.root / "sheets"),
                        RESULTS_DIR=str(self.results), LOBBY_EVENT_KEY="test-lobby-key", LOBBY_URL=url,
                        EVENT_HOST="play.invalid", REPLAY_SOURCE=url)
        self.http = self.serve(app.Handler, app.Server)
        self.restart()
        self.base = f"http://127.0.0.1:{self.http.server_port}"
        self.files = 0

    def restart(self):
        self.app = self.http.app = app.Managers(self.env)
        return self.app

    def req(self, path, data=None, key=None, status=200, raw=False):
        headers = {"Content-Type": "application/json"} if data is not None else {}
        if key:
            headers["Authorization"] = "Bearer " + key
        body = None if data is None else data if isinstance(data, bytes) else json.dumps(data).encode()
        try:
            response = urlopen(Request(self.base + path, body, headers), timeout=10)
        except HTTPError as exc:
            response = exc
        with response:
            text = response.read().decode()
            self.assertEqual(response.status, status, text)
            self.assertEqual(response.headers["X-Content-Type-Options"], "nosniff")
            self.assertIsNone(response.headers["Access-Control-Allow-Origin"])
            return text if raw else json.loads(text)

    def desk(self, action=None, status=200, **body):
        return self.req("/v1/admin/" + (action or "night"), body if action else None, ADMIN, status)

    def create(self, **fields):
        body = dict(event="night1", name="Manager Night",
                    teams=[dict(name=f"Team {n}", manager=f"Manager {n}") for n in "ABCD"])
        self.desk("create", **dict(body, **fields))
        self.codes = {t["id"]: t["code"] for t in self.desk()["teams"]}

    def me(self, team, status=200):
        view = self.req("/v1/manager", key=self.codes[team], status=status)
        return view["me"] if status == 200 else view

    def put(self, team, sheet, status=200, **ready):
        return self.req("/v1/manager/sheet", dict(sheet=sheet, **ready), self.codes[team], status)

    def result(self, mid, winner=None, swap=False, picks=None, tag=None, **fields):
        """A result file for a match, as the game server would write it."""
        m = self.app.night.match(mid)
        game = self.app.state["games"].get(mid) or self.app.state["starting"].get(mid) or {}
        teams = m["teams"][::-1] if swap else m["teams"]
        names = [self.app.team(t)["name"] for t in teams]
        winner = winner or m["teams"][0]
        picks = picks or {t: [f"{t}_{mid.lower()}_{i}" for i in range(5)] for t in teams}
        rows = [dict(team=i, name=names[i], players=[
            dict(name=f"seat {n}", champion=f"res://data/{pick}.tres", kills=(3 if t == winner else 2) + n, deaths=1, assists=0)
            for n, pick in enumerate(picks[t])]) for i, t in enumerate(teams)]
        data = dict(event_match=tag or self.app.tag(mid, game.get("attempt", 1)), map="prime", team_size=5,
                    duration_seconds=1800.5, winner=teams.index(winner), winner_name=names[teams.index(winner)], teams=rows)
        return dict(data, **fields)

    def write(self, data, name=None):
        self.files += 1
        path = self.results / (name or f"match_{self.files:03}.json")
        path.write_text(data if isinstance(data, str) else json.dumps(data))
        return path

    def play(self, mid, winner=None, **fields):
        self.desk("start", match=mid)
        self.write(self.result(mid, winner, **fields))
        self.app.scan()
        self.assertEqual(self.app.night.match(mid)["status"], "done", self.app.state["issues"])


class NightTest(ServiceTest):
    def test_whole_night(self):
        self.assertEqual(self.req("/v1/night"), dict(event="", name="", phase="setup", round=1, updated_at=None, teams=[],
                                                     matches=[], standings=[], champion=None))
        self.create()
        self.assertEqual(self.req("/v1/night")["teams"][0], dict(id="t1", name="Team A", manager="Manager A", ready=False))
        me = self.me("t2")
        self.assertEqual(me, dict(team="t2", sheet=default_sheet(1), saved_at=None, ready=False, locked=False, next=me["next"],
                                  used=[], live=None, budget=40, reports=[]))
        self.assertEqual((me["next"]["id"], me["next"]["teams"]), ("R1A", ["t1", "t2"]))
        picks = {t: [] for t in TEAMS}
        for rnd in (1, 2, 3):
            for t in TEAMS:
                self.req("/v1/manager/ready", {"ready": True}, self.codes[t])
            self.lobby.calls.clear()
            self.desk("start", round=rnd)
            self.assertEqual(len(self.lobby.calls), 2)
            for key, body in self.lobby.calls:
                self.assertEqual(key, "Bearer test-lobby-key")
                mid = body["event_match"].split(":")[1]
                m = self.app.night.match(mid)
                blue, red = m["teams"]
                expected = dict(map="prime", team_size=5, series=1, tournament=True, fearless=True, first_team=1,
                                team_names=[self.app.team(blue)["name"], self.app.team(red)["name"]],
                                event_match=f"night1:{mid}", team_sheets=f"night1-{mid}-1")
                if rnd > 1:
                    expected["used_voyagers"] = [picks[blue], picks[red]]
                self.assertEqual({k: v for k, v in body.items() if "password" not in k}, expected)
                self.assertLessEqual(len(json.dumps(body)), 2048, "the lobby service's limit")
                live = self.me(blue)["live"]
                self.assertEqual((live["match"], live["password"]), (mid, body["password"]))
                self.assertRegex(live["connect"], r"^play\.invalid:77\d\d$")
                self.assertNotEqual(body["password"], body["admin_password"])
            for mid in [m["id"] for m in self.app.night.matches() if m["status"] == "live"]:
                data = self.result(mid, swap=rnd == 2)
                for row, name in ((r, r["name"]) for r in data["teams"]):
                    team = next(t for t in TEAMS if self.app.team(t)["name"] == name)
                    picks[team] += [p["champion"][11:-5] for p in row["players"]]
                self.write(data)
            self.app.scan()
            self.assertEqual([t["ready"] for t in self.req("/v1/night")["teams"]], [False] * 4, "each game needs a new Ready")
        self.assertEqual(self.me("t1")["used"], [])
        night = self.req("/v1/night")
        self.assertEqual((night["phase"], night["round"]), ("final", 1))
        first, second = (r["team"] for r in night["standings"][:2])
        for mid, winner in (("F1", first), ("F2", second), ("F3", second)):
            self.desk("start", final=True)
            self.assertEqual(self.lobby.calls[-1][1]["event_match"], "night1:" + mid)
            self.write(self.result(mid, winner))
            self.app.scan()
        used = self.lobby.calls[-1][1]["used_voyagers"]
        self.assertEqual([len(u) for u in used], [10, 10])
        self.assertTrue(all("_f" in v for side in used for v in side), "league picks are free again in the final")
        night = self.req("/v1/night")
        self.assertEqual((night["phase"], night["champion"]), ("done", second))
        self.desk("start", 409, final=True)
        self.assertEqual(self.me(second)["reports"][-3:], FINAL)
        self.assertIsNone(self.me(second)["next"])

    def test_match_file_is_private_and_holds_the_locked_sheets(self):
        self.create()
        sheet = default_sheet(0)
        sheet["players"][0]["name"] = "Snapshot"
        self.put("t1", sheet)
        self.desk("start", match="R1A")
        path = self.root / "sheets" / "night1-R1A-1.json"
        self.assertEqual(json.loads(path.read_text()), {"version": 1, "teams": {"Team A": sheet, "Team B": default_sheet(1)}})
        if os.name == "posix":
            for private in (path, self.app.path, self.app.audit_path):
                self.assertEqual(stat.S_IMODE(private.stat().st_mode), 0o600)
            self.assertEqual(stat.S_IMODE(path.parent.stat().st_mode), 0o700)

    def test_swapped_sides(self):
        self.create()
        self.desk("start", match="R1A")
        self.write(self.result("R1A", "t2", swap=True))
        self.app.scan()
        row = self.req("/v1/night")["matches"][0]
        self.assertEqual((row["teams"], row["winner"], row["kills"]), (["t1", "t2"], "t2", [20, 25]))
        self.assertEqual([side[0] for side in row["voyagers"]], ["t1_r1a_0", "t2_r1a_0"])
        self.assertEqual(self.req("/v1/night")["standings"][0]["kill_diff"], 5)
        self.assertFalse(self.req("/v1/manager/report/R1A", key=self.codes["t1"])["won"])
        self.assertTrue(self.req("/v1/manager/report/R1A", key=self.codes["t2"])["won"])

    def test_locking(self):
        self.create()
        self.desk("start", match="R1A")
        for path, body in (("sheet", {"sheet": default_sheet(), "ready": True}), ("ready", {"ready": True})):
            self.assertIn("locked", self.req("/v1/manager/" + path, body, self.codes["t1"], 409)["error"])
        self.assertTrue(self.me("t1")["locked"])
        self.assertFalse(self.me("t3")["locked"])
        self.put("t3", default_sheet(2), ready=True)
        self.write(self.result("R1A"))
        self.app.scan()
        self.assertFalse(self.me("t1")["locked"])
        self.put("t1", default_sheet(), ready=True)

    def test_dead_match_void_and_award(self):
        self.create()
        self.put("t1", default_sheet(), ready=True)
        self.desk("start", match="R1A")
        self.desk("start", 409, match="R1A")
        self.lobby.rows.clear()
        with mock.patch.object(app, "MISSING_AFTER", 0):
            self.app.watch_servers()
            self.assertEqual(self.desk()["matches"][0]["server"], "gone")
        self.desk("void", 400, match="R1A")
        self.desk("void", match="R1A", reason="The server died")
        self.assertFalse(self.me("t1")["locked"])
        self.assertEqual(self.me("t1")["reports"], [])
        old = self.result("R1A", tag="night1:R1A")
        self.desk("start", match="R1A")
        self.assertEqual(self.lobby.calls[-1][1]["event_match"], "night1:R1A:2")
        # The voided server wakes up and finishes after all.
        self.write(old, "match_old.json")
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["status"], "live")
        self.assertIn("thrown out", self.desk()["issues"][0]["error"])
        self.write(self.result("R1A", "t2"))
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["winner"], "t2")
        self.assertEqual(self.lobby.calls[-1][1]["team_sheets"], "night1-R1A-2")
        # A finished game can be thrown out too. Its picks are free again and its report is gone.
        self.assertEqual(len(self.me("t1")["used"]), 5)
        self.desk("void", match="R1A", reason="Wrong build")
        self.assertEqual((self.me("t1")["used"], self.me("t1")["reports"]), ([], []))
        self.req("/v1/manager/report/R1A", key=self.codes["t1"], status=404)
        self.desk("award", 409, match="R1A", winner="t3", reason="x")
        self.desk("award", match="R1A", winner="t1", reason="Team B left")
        self.assertEqual(self.req("/v1/night")["matches"][0]["decided_by"], "award")
        self.assertEqual(self.me("t1")["reports"], [], "no sheets were locked, so there is nothing to show")
        # Awarded while it was live: the two managers may see the locked sheets.
        self.desk("start", match="R1B")
        self.desk("award", match="R1B", winner="t4", reason="Server trouble")
        report = self.req("/v1/manager/report/R1B", key=self.codes["t3"])
        self.assertEqual((report["title"], report["gold"], report["settings"]), ("Team D Awarded The Win Over Team C", [], []))
        self.write(self.result("R1B", "t3"))
        self.app.scan()
        self.assertEqual(self.app.night.match("R1B")["winner"], "t4")
        self.assertIn("already decided", self.desk()["issues"][-1]["error"])
        self.restart()

    def test_bad_and_duplicate_results(self):
        self.create()
        self.desk("start", round=1)
        good = self.result("R1A")
        bad = dict(
            names=dict(good, teams=[dict(r, name="Nobody") for r in good["teams"]]),
            one=dict(good, teams=good["teams"][:1]), no_teams=dict(good, teams=None),
            winner=dict(good, winner=1), winner_type=dict(good, winner="0"), kills=self.result("R1A", kills=1),
            length=dict(good, duration_seconds="long"), decided=dict(good, decided_by="magic"),
            unknown=dict(good, event_match="night1:R9A"), third=dict(good, event_match="night1:F3"),
            early=dict(good, event_match="night1:R2A"), attempt=dict(good, event_match="night1:R1A:7"))
        bad.pop("kills")
        rows = copy.deepcopy(good)
        rows["teams"][0]["players"][0]["kills"] = -1
        bad["kills"] = rows
        for name, data in bad.items():
            self.write(data, f"match_bad_{name}.json")
        self.write("{", "match_partial.json")
        self.write(dict(good, event_match="other:R1A"), "match_other.json")
        self.write(dict(good, decided_by="remake"), "match_remake.json")
        self.write([1], "match_list.json")
        self.app.scan()
        self.app.scan()
        issues = {i["file"]: i for i in self.desk()["issues"]}
        self.assertEqual(set(issues), {f"match_bad_{name}.json" for name in bad})
        self.assertEqual(self.app.night.match("R1A")["status"], "live")
        # An unreadable file is only a problem once it stays that way, and heals when it is repaired.
        for key in self.app.retry:
            self.app.retry[key] -= 61
        self.app.scan()
        self.assertEqual([i["status"] for i in self.desk()["issues"][-2:]], ["Unreadable result"] * 2)
        self.write(good, "match_partial.json")
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["status"], "done")
        self.assertNotIn("match_partial.json", [i["file"] for i in self.desk()["issues"]])
        self.write(good, "match_twice.json")
        self.app.scan()
        self.restart().scan()
        self.assertIn("already decided", self.desk()["issues"][-1]["error"])
        self.assertEqual(self.req("/v1/night")["standings"][0]["played"], 1)

    def test_create(self):
        self.create()
        sheet = default_sheet()
        sheet["players"][0]["name"] = "Kept"
        self.put("t1", sheet)
        old = dict(self.codes)
        names = [dict(name=n, manager="M") for n in ("Team B", "Team A", "New", "Team D")]
        self.create(teams=names)
        self.assertEqual(self.codes["t2"], old["t1"], "a team that keeps its name keeps its code and its sheet")
        self.assertEqual(self.me("t2")["sheet"]["players"][0]["name"], "Kept")
        self.assertNotIn(self.codes["t3"], old.values())
        self.req("/v1/manager", key=old["t3"], status=401)
        good = dict(event="n", name="N", teams=names)
        for bad in (dict(event="a:b"), dict(event="x" * 31), dict(event=""), dict(name=" "), dict(name="x" * 41), dict(teams=[]),
                    dict(teams=names[:3]), dict(teams=[names[0]] * 4), dict(teams=[None] * 4), dict(teams="abcd"),
                    dict(teams=names[:3] + [dict(name="a,b", manager="M")]), dict(teams=names[:3] + [dict(name="x" * 21, manager="M")]),
                    dict(teams=names[:3] + [dict(name="ok", manager="")])):
            with self.subTest(bad):
                self.assertTrue(self.desk("create", 400, **dict(good, **bad))["error"])
        # The match server writes one space, and the result is matched by name.
        self.create(teams=[dict(name=" Team   B ", manager="M  M")] + names[1:])
        self.assertEqual({k: self.app.team("t1")[k] for k in ("name", "manager")}, {"name": "Team B", "manager": "M M"})
        self.desk("start", match="R1A")
        self.assertIn("already started", self.desk("create", 409, **good)["error"])
        # Old results with the same event ID would count at once, so the ID can't be used again.
        for mid in ["R1A", "R1B"]:
            self.desk("award", match=mid, winner=self.app.night.match(mid)["teams"][0], reason="x")
        for mid in LEAGUE[2:] + FINAL[:2]:
            m = self.app.night.match(mid)
            self.desk("award", match=mid, winner=self.app.night.standings()[0]["team"] if mid[0] == "F" else m["teams"][0], reason="x")
        self.assertEqual(self.app.night.phase(), "done")
        self.write(dict(event_match="n:R1A"), "match_before.json")
        self.assertIn("n-2", self.desk("create", 409, **good)["error"])
        self.create(event="night2", teams=names)
        self.assertEqual(self.desk()["phase"], "setup")
        self.assertEqual(list((self.root / "sheets").iterdir()), [], "the last night's sheets are gone")

    def test_replay_link(self):
        self.create()
        self.desk("start", round=1)
        self.write(self.result("R1B", replay="replay_2026-12-27T01-02-03_prime-7782.rrep"))
        self.write(self.result("R1A"))
        self.app.scan()
        rows = {m["id"]: m["replay"] for m in self.req("/v1/night")["matches"]}
        self.assertEqual(rows["R1B"], "http://play.invalid:7777/replays/replay_2026-12-27T01-02-03_prime-7782.rrep")
        self.assertEqual(rows["R1A"], "")
        game = self.app.state["games"]["R1A"]
        stamp = lambda s: time.strftime("%Y-%m-%dT%H-%M-%S", time.gmtime(time.time() - s))
        game.update(started_at=time.strftime("%Y-%m-%dT%H:%M:%S+00:00", time.gmtime(time.time() - 3000)),
                    finished_at=time.strftime("%Y-%m-%dT%H:%M:%S+00:00", time.gmtime(time.time() - 100)))
        right = f"replay_{stamp(2800)}_prime-{game['port']}.rrep"
        names = ["Team A", "Team B"]
        self.lobby.replays = [dict(name=right, team_names=names)] + [
            dict(name=n, team_names=t) for n, t in (
                (f"replay_{stamp(2800)}_prime-7799.rrep", names), (f"replay_{stamp(4000)}_prime-{game['port']}.rrep", names),
                (f"replay_{stamp(20)}_prime-{game['port']}.rrep", names), ("../x", names),
                (f"replay_{stamp(2700)}_prime-{game['port']}.rrep", names[::-1]))] + [7, {}]
        self.app.find_replays()
        self.assertEqual(self.req("/v1/night")["matches"][0]["replay"], "http://play.invalid:7777/replays/" + right)
        self.assertEqual(self.req("/v1/manager/report/R1A", key=self.codes["t1"])["replay"], "http://play.invalid:7777/replays/" + right)


class HiddenTest(ServiceTest):
    """Nothing about a sheet reaches anybody else before its match is done."""

    def secret_sheet(self, team, version):
        """A legal sheet in which every name can be recognized."""
        sheet = default_sheet()
        for i, p in enumerate(sheet["players"]):
            p["name"] = f"{team}v{version}p{i}"
            p["pool"] = [f"pool_{team}_{version}_{i}"]
        sheet["bans"] = [f"ban_{team}_{version}"]
        return sheet

    def everything(self, viewer):
        """Every answer this viewer can get, good or bad, as one text."""
        key = {"public": None, "desk": ADMIN}.get(viewer, self.codes.get(viewer))
        paths = ["/v1/health", "/v1/night", "/v1/manager", "/v1/admin/night", "/v1/manager/sheet", "/v1/nope", "/", "/desk"]
        paths += [f"/v1/manager/report/{mid}" for mid in LEAGUE + FINAL + ["R9", "../R1A"]]
        out = []
        for path in paths:
            for body in (None, b"{}"):
                if body and path.startswith("/v1/admin"):
                    continue
                headers = {"Authorization": "Bearer " + key} if key else {}
                if body:
                    headers["Content-Type"] = "application/json"
                try:
                    response = urlopen(Request(self.base + path, body, headers), timeout=10)
                except HTTPError as exc:
                    response = exc
                with response:
                    out.append(str(response.headers) + response.read().decode())
        return "\n".join(out)

    def check(self, revealed):
        """`revealed[viewer]` is the (team, version) sheets this viewer may see besides their own."""
        audit = self.app.audit_path.read_text()
        for viewer in ["public", "desk"] + TEAMS:
            text = self.everything(viewer) + (audit if viewer == "desk" else "")
            seen = set(re.findall(r"(t\d)v(\d+)p\d", text)) | set(re.findall(r"(?:pool|ban)_(t\d)_(\d+)", text))
            self.assertEqual({s for s in seen if s[0] != viewer}, revealed.get(viewer, set()), viewer)
            for team, code in self.codes.items():
                self.assertEqual(code in text, viewer == "desk" and code not in audit, (viewer, team))
            if viewer != "desk":
                self.assertNotIn("admin_password", text)
                self.assertNotIn(ADMIN, text)
            for word in ("skills", "bans", "saved_at"):
                if viewer in ("public", "desk"):
                    self.assertNotIn(word, text)

    def test_every_phase(self):
        self.create()
        version = {t: 0 for t in TEAMS}
        revealed = {}

        def save_all():
            for t in TEAMS:
                version[t] += 1
                if not self.app.locked(t):
                    self.put(t, self.secret_sheet(t, version[t]), ready=bool(version[t] % 2))
        self.check(revealed)
        save_all()
        self.check(revealed)
        for mid in LEAGUE + FINAL:
            if self.app.night.phase() == "done":
                break
            save_all()
            blue, red = self.app.night.match(mid)["teams"]
            locked = {t: (t, str(version[t])) for t in (blue, red)}
            self.desk("start", match=mid)
            self.check(revealed)
            for team in (blue, red):
                self.put(team, self.secret_sheet(team, 99), 409)
            self.write(self.result(mid, blue if mid != "F2" else red))
            self.check(revealed)  # The game is over, but the service hasn't read the result.
            self.app.scan()
            revealed.setdefault(blue, set()).add(locked[red])
            revealed.setdefault(red, set()).add(locked[blue])
            self.check(revealed)
            save_all()  # The report keeps showing the locked sheet, never the new one.
            self.check(revealed)
            self.restart()
            self.check(revealed)

    def test_void_reveals_nothing(self):
        self.create()
        self.put("t1", self.secret_sheet("t1", 1))
        self.put("t2", self.secret_sheet("t2", 1))
        self.desk("start", match="R1A")
        self.desk("void", match="R1A", reason="crash")
        self.check({})
        self.desk("award", match="R1A", winner="t1", reason="no-show")
        self.check({})

    def test_saving_leaves_no_trace(self):
        self.create()
        before = [self.req("/v1/night"), self.desk(), self.me("t2"), self.app.audit_path.read_text()]
        time.sleep(1.1)  # The time stamps have whole seconds.
        self.put("t1", self.secret_sheet("t1", 1))
        self.put("t1", self.secret_sheet("t1", 2), ready=False)
        self.assertEqual(before, [self.req("/v1/night"), self.desk(), self.me("t2"), self.app.audit_path.read_text()])
        self.assertIsNotNone(self.me("t1")["saved_at"])
        self.put("t1", self.secret_sheet("t1", 3), ready=True)
        self.assertTrue(self.req("/v1/night")["teams"][0]["ready"])
        self.assertEqual([e["action"] for e in self.desk()["audit"]], ["create", "ready"])

    def test_nothing_private_in_the_service_log(self):
        with self.assertLogs(app.LOG, "WARNING") as logs:
            app.LOG.warning("start")
            self.create()
            self.put("t1", self.secret_sheet("t1", 1))
            self.desk("start", match="R1A")
            self.write(dict(self.result("R1A"), winner=9))
            self.app.scan()
        text = "\n".join(logs.output)
        self.assertIn("Unmatched result", text)
        for private in [ADMIN, "t1v1", "pool_", "ban_", *self.codes.values(), self.lobby.calls[0][1]["password"]]:
            self.assertNotIn(private, text)


class RecoveryTest(ServiceTest):
    def crash(self, target, name, call, after=False):
        """Runs `call` in a process that dies in `target.name`, then starts the service again."""
        real = getattr(target, name)

        def die(*args, **kwargs):
            if after:
                real(*args, **kwargs)
            raise Crash()
        with mock.patch.object(target, name, die), self.assertRaises(Crash):
            call()
        self.restart()

    def finish(self, attempt=1, posts=1):
        """The desk presses Start again, and the match is live once with the sheets that were locked."""
        locked = self.app.state["starting"].get("R1A", self.app.state["games"].get("R1A", {})).get("sheets")
        if self.app.night.match("R1A")["status"] == "ready":
            self.desk("start", match="R1A")
        self.assertEqual(self.app.night.match("R1A")["status"], "live")
        self.assertEqual(len(self.lobby.calls), posts)
        game = self.app.state["games"]["R1A"]
        self.assertEqual(game["attempt"], attempt)
        sent = self.lobby.calls[-1][1]
        self.assertEqual((game["password"], game["admin_password"]), (sent["password"], sent["admin_password"]))
        if locked:
            self.assertEqual(game["sheets"], locked)
        stored = json.loads((self.root / "sheets" / (sent["team_sheets"] + ".json")).read_text())
        self.assertEqual(stored["teams"], {"Team A": game["sheets"]["t1"], "Team B": game["sheets"]["t2"]})
        self.assertEqual(self.app.state["starting"], {})
        self.write(self.result("R1A"))
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["status"], "done")
        ids = [e["id"] for e in self.desk()["audit"]]
        self.assertEqual(len(ids), len(set(ids)))

    def start(self):
        self.app.action("start", {"match": "R1A"})

    def test_dies_before_the_lock_is_saved(self):
        self.create()
        self.crash(app, "atomic_write", self.start)
        self.assertFalse(self.me("t1")["locked"])
        self.finish()

    def test_dies_after_the_lock(self):
        self.create()
        self.crash(self.app, "launch", self.start)
        self.assertTrue(self.me("t1")["locked"])
        self.assertTrue(self.desk()["matches"][0]["starting"])
        self.put("t1", default_sheet(), 409)
        self.finish()

    def test_dies_between_the_lock_and_its_audit_line(self):
        self.create()
        self.app.flush_audit()
        real, count = self.app.flush_audit, []

        def second():
            count.append(1)
            if len(count) == 2:
                raise Crash()
            real()
        with mock.patch.object(self.app, "flush_audit", second), self.assertRaises(Crash):
            self.start()
        self.restart()
        self.assertEqual(self.desk()["audit"][-1]["action"], "lock")
        self.finish()

    def test_dies_before_and_after_the_request(self):
        self.create()
        self.crash(app, "urlopen", self.start)
        # It may or may not have reached the lobby service, so a retry waits first.
        self.assertIn("Wait", self.desk("start", 409, match="R1A")["error"])
        self.assertTrue(self.me("t1")["locked"])
        with mock.patch.object(app, "SETTLE", 0):
            self.finish()

    def test_dies_after_the_lobby_accepted(self):
        self.create()
        self.crash(app, "urlopen", self.start, after=True)
        self.finish()  # Adopts the running server: one request in all.

    def test_dies_before_the_start_is_saved(self):
        self.create()
        self.crash(self.app, "confirm", self.start, after=True)
        self.finish()

    def test_lost_reply(self):
        self.create()
        self.lobby.status = 0
        self.assertIn("stay locked", self.desk("start", 502, match="R1A")["error"])
        self.assertTrue(self.me("t1")["locked"])
        self.lobby.status = 200
        self.restart()
        self.finish()

    def test_result_arrives_before_the_retry(self):
        self.create()
        self.crash(app, "urlopen", self.start, after=True)
        self.write(self.result("R1A", "t2"))
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["winner"], "t2")
        self.assertEqual(self.app.state["starting"], {})
        self.assertEqual(self.me("t1")["reports"], ["R1A"])
        self.restart()
        self.desk("start", 409, match="R1A")

    def test_dies_while_reading_a_result(self):
        self.create()
        self.start()
        self.write(self.result("R1A"))
        self.crash(self.app, "save", self.app.scan)
        self.assertEqual(self.app.night.match("R1A")["status"], "live")
        self.crash(app, "atomic_write", self.app.scan, after=True)  # The kept copy is written, the state isn't.
        self.assertEqual(self.app.night.match("R1A")["status"], "live")
        self.app.scan()
        self.assertEqual(self.app.night.match("R1A")["status"], "done")

    def test_dies_during_void_award_and_save(self):
        self.create()
        sheet = default_sheet()
        sheet["players"][0]["name"] = "New Name"
        self.crash(app, "atomic_write", lambda: self.app.manager_save("t1", {"sheet": sheet}, True))
        self.assertEqual(self.me("t1")["sheet"], default_sheet())
        self.start()
        for action, body in (("void", dict(match="R1A", reason="x")), ("award", dict(match="R1A", winner="t1", reason="x")),
                             ("code", dict(team="t1"))):
            self.crash(app, "atomic_write", lambda: self.app.action(action, body))
            self.assertEqual(self.app.night.match("R1A")["status"], "live")
            self.assertTrue(self.me("t1")["locked"])

    def test_disk_full(self):
        self.create()
        for action in ("start", "void", "award", "code"):
            with mock.patch.object(app, "atomic_write", side_effect=OSError("full")):
                self.desk(action, 409 if action == "void" else 503, match="R1A", winner="t1", reason="x", team="t1")
                self.put("t1", default_sheet(3), 503)
            self.assertEqual(self.me("t1")["sheet"], default_sheet())
            self.assertFalse(self.me("t1")["locked"])
        # The match file can't be written: nothing was asked for, so both teams are free again.
        real = app.atomic_write

        def broken(path, data):
            if path.parent.name == "sheets":
                raise OSError("full")
            real(path, data)
        with mock.patch.object(app, "atomic_write", broken):
            self.desk("start", 503, match="R1A")
        self.assertFalse(self.me("t1")["locked"])
        self.assertEqual(self.lobby.calls, [])
        self.start()
        self.finish()

    def test_refusals_unlock(self):
        self.create()
        self.lobby.status = 429
        error = self.desk("start", 502, round=1)["error"]
        self.assertIn("R1A: Server Full for [redacted]", error)
        self.assertIn("R1B: Server Full for [redacted]", error)
        self.assertFalse(self.me("t1")["locked"])
        self.lobby.status = 503  # The lobby service tried to start it, so the next try gets a new tag.
        self.desk("start", 502, match="R1A")
        self.assertEqual(self.lobby.calls[-1][1]["event_match"], "night1:R1A")
        self.lobby.status = 200
        self.desk("start", round=1)
        self.assertEqual([b["event_match"] for _, b in self.lobby.calls[-2:]], ["night1:R1A:2", "night1:R1B"])
        self.app.lobby = "http://127.0.0.1:9"  # Nothing listens there.
        for mid in ("R1A", "R1B"):
            self.write(self.result(mid))
        self.app.scan()
        self.assertIn("not running", self.desk("start", 502, round=2)["error"])
        self.assertFalse(self.me("t1")["locked"])
        self.app.lobby_key = ""
        self.desk("start", 503, round=2)

    def test_half_a_round(self):
        self.create()
        self.lobby.during = lambda body: setattr(self.lobby, "status", 429 if "R1B" in body["event_match"] else 200)
        self.assertIn("R1B", self.desk("start", 502, round=1)["error"])
        self.assertEqual([m["status"] for m in self.desk()["matches"][:2]], ["live", "ready"])
        self.lobby.during, self.lobby.status = None, 200
        self.desk("start", round=1)
        self.assertEqual([m["status"] for m in self.desk()["matches"][:2]], ["live", "live"])
        self.assertEqual(len(self.lobby.calls), 3)

    def test_giving_up_on_a_start(self):
        self.create()
        self.lobby.status = 0
        self.desk("start", 502, match="R1A")
        self.desk("void", match="R1A", reason="stuck")
        self.assertFalse(self.me("t1")["locked"])
        self.lobby.status = 200
        self.desk("start", match="R1A")
        self.assertEqual([b["event_match"] for _, b in self.lobby.calls], ["night1:R1A", "night1:R1A:2"])
        self.lobby.status = 0
        self.desk("start", 502, match="R1B")
        self.desk("award", match="R1B", winner="t3", reason="stuck")
        self.assertFalse(self.me("t3")["locked"])
        self.restart()

    def test_corrupt_state(self):
        self.create()
        self.play("R1A")
        self.desk("start", match="R1B")
        good = json.loads(self.app.path.read_text())

        def broken(change):
            state = copy.deepcopy(good)
            change(state)
            return json.dumps(state)
        cases = ["{", "[]", "null", broken(lambda s: s.pop("codes")), broken(lambda s: s["codes"].pop("t1")),
                 broken(lambda s: s["codes"].update(t1="")), broken(lambda s: s["sheets"]["t1"]["sheet"].pop("bans")),
                 broken(lambda s: s["night"]["actions"].append(["start", "R1A"])), broken(lambda s: s["games"].pop("R1B")),
                 broken(lambda s: s["games"]["R1A"]["sheets"].pop("t1")), broken(lambda s: s["games"]["R1A"].update(port="x")),
                 broken(lambda s: s.update(ready={})), broken(lambda s: s.pop("event"))]
        for text in cases:
            with self.subTest(text[:60]):
                self.app.path.write_text(text)
                with self.assertRaisesRegex(ValueError, "Corrupt managers state.json"):
                    app.Managers(self.env)
                self.assertEqual(self.app.path.read_text(), text, "the file is left for repair")
        self.app.path.write_text(json.dumps(good))
        self.restart()
        # A lost copy of a result still gives a short report.
        for path in (self.root / "state" / "results").iterdir():
            path.write_text("{")
        with self.assertLogs(app.LOG, "ERROR"):
            self.assertTrue(self.req("/v1/manager/report/R1A", key=self.codes["t1"])["won"])

    def test_report_with_a_broken_log(self):
        self.create()
        self.play("R1A", managers=dict(version=1, players=[[{"seat": "x"}], [{}]], gold="?"))
        with self.assertLogs(app.LOG, "ERROR"):
            report = self.req("/v1/manager/report/R1A", key=self.codes["t1"])
        self.assertEqual((report["won"], report["gold"], len(report["players"][0])), (True, [], 5))


class RaceTest(ServiceTest):
    def test_save_against_start(self):
        """A save that was accepted is in the locked sheet. A later one is refused."""
        self.create()
        for turn in range(12):
            accepted, refused = [], []
            go = threading.Barrier(3)

            def saver(offset):
                go.wait()
                for n in range(8):
                    sheet = default_sheet()
                    sheet["players"][0]["name"] = f"save {offset + n}"
                    try:
                        saved = self.app.manager_save("t1", {"sheet": sheet}, True)["me"]["sheet"]
                        accepted.append((time.monotonic(), saved["players"][0]["name"]))
                    except app.Error as exc:
                        self.assertEqual(exc.status, 409)
                        refused.append(offset + n)
            threads = [threading.Thread(target=saver, args=(base,)) for base in (100, 200)]
            for t in threads:
                t.start()
            go.wait()
            time.sleep(random.random() * 0.02)
            self.app.action("start", {"match": "R1A"})
            for t in threads:
                t.join()
            game = self.app.state["games"]["R1A"]
            locked = game["sheets"]["t1"]["players"][0]["name"]
            self.assertEqual(self.app.state["sheets"]["t1"]["sheet"]["players"][0]["name"], locked)
            self.assertTrue(not accepted or locked in [name for _, name in accepted[-2:]], (locked, accepted))
            name = self.lobby.calls[-1][1]["team_sheets"]
            stored = json.loads((self.root / "sheets" / (name + ".json")).read_text())
            self.assertEqual(stored["teams"]["Team A"]["players"][0]["name"], locked)
            self.app.action("void", {"match": "R1A", "reason": "again"})

    def test_pages_answer_while_a_match_starts(self):
        """The lobby service can take half a minute. Nobody else waits for it."""
        self.create()
        entered, leave = threading.Event(), threading.Event()
        self.lobby.during = lambda body: (entered.set(), leave.wait(10))
        thread = threading.Thread(target=self.app.action, args=("start", {"match": "R1A"}))
        thread.start()
        self.assertTrue(entered.wait(5))
        self.assertTrue(self.me("t1")["locked"])
        self.assertIsNone(self.me("t1")["live"])
        self.put("t1", default_sheet(), 409)
        self.put("t3", default_sheet(2), ready=True)
        self.assertTrue(self.desk()["matches"][0]["starting"])
        with mock.patch.object(app, "atomic_write", side_effect=OSError):
            self.put("t3", default_sheet(3), 503)  # Reloads the state under the start.
        leave.set()
        thread.join()
        self.assertEqual(self.me("t1")["live"]["match"], "R1A")
        self.assertTrue(self.app.state["games"]["R1A"]["password"])


class AccessTest(ServiceTest):
    def wait(self, true):
        for _ in range(200):
            if true():
                return
            time.sleep(0.02)
        self.fail("took too long")

    def test_one_visitor_cannot_use_up_the_box(self):
        with mock.patch.object(app.Server, "EACH", 3):
            held = [socket.create_connection(("127.0.0.1", self.http.server_port), 5) for _ in range(3)]
            self.wait(lambda: self.http.open == {"127.0.0.1": 3})
            with socket.create_connection(("127.0.0.1", self.http.server_port), 5) as extra:
                self.assertEqual(extra.recv(1), b"", "the fourth is closed at once")
            for s in held:
                s.close()
            self.wait(lambda: not self.http.open)
            self.req("/v1/health")
            self.wait(lambda: not self.http.open)

    def test_a_slow_request_is_cut_off(self):
        with mock.patch.object(app.Handler, "READ_LIMIT", 0.3):
            for start in (b"GET /v1/hea", b"POST /v1/manager/ready HTTP/1.0\r\nContent-Length: 50\r\n"):
                with socket.create_connection(("127.0.0.1", self.http.server_port), 5) as slow:
                    slow.sendall(start)
                    self.assertEqual(slow.recv(1), b"")
            self.wait(lambda: not self.http.open)

    def test_starting_a_match_may_take_longer(self):
        self.create()
        self.lobby.during = lambda _: time.sleep(0.8)
        with mock.patch.object(app.Handler, "READ_LIMIT", 0.3):
            self.desk("start", match="R1A")

    def test_codes(self):
        self.create()
        for code in self.codes.values():
            self.assertRegex(code, f"^[{app.ALPHABET}]{{12}}$")
        self.req("/v1/manager", status=401)
        self.req("/v1/manager", key=ADMIN, status=401)
        self.req("/v1/admin/night", key=self.codes["t1"], status=401)
        self.req("/v1/admin/start", {"match": "R1A"}, self.codes["t1"], 401)
        old = self.codes["t1"]
        self.desk("code", team="t1")
        self.desk("code", 400, team="t9")
        self.req("/v1/manager", key=old, status=401)
        self.codes = {t["id"]: t["code"] for t in self.desk()["teams"]}
        self.assertEqual(self.me("t1")["team"], "t1")
        self.assertNotIn(self.codes["t1"], self.app.audit_path.read_text())

    def test_one_typo_does_not_lock_out_the_house(self):
        self.create()
        self.me("t1")
        for _ in range(30):  # A page left open with an old code is one wrong try, not thirty.
            self.req("/v1/manager", key="old-code", status=401)
        self.me("t2")
        for i in range(9):
            self.req("/v1/manager", key=f"typo {i}", status=401)
        self.req("/v1/manager", key="one more", status=429)
        self.assertEqual(self.me("t1")["team"], "t1")
        self.assertEqual(self.me("t2")["team"], "t2")
        self.assertIn("Try again in 10 minutes", self.me("t3", 429)["error"])
        self.desk()  # The desk has its own count.
        self.app.limiter.wrong = {k: {m: t - 601 for m, t in v.items()} for k, v in self.app.limiter.wrong.items()}
        self.me("t3")

    def test_requests(self):
        self.create()
        code = self.codes["t1"]
        self.req("/v1/manager/sheet", b"{", code, 400)
        self.req("/v1/manager/sheet", b"[]", code, 400)
        self.req("/v1/manager/sheet", b'{"sheet": NaN}', code, 400)
        self.req("/v1/manager/sheet", b"[" * 9000, code, 400)
        self.req("/v1/manager/sheet", b"x" * 16385, code, 413)
        self.req("/v1/manager/sheet", {}, code, 400)
        self.req("/v1/manager/ready", {}, code, 400)
        self.req("/v1/manager/ready", {"ready": 1}, code, 400)
        self.req("/v1/manager/nope", {}, code, 404)
        self.req("/v1/night", {}, status=404)
        sheet = default_sheet()
        sheet["players"][1]["skills"]["farming"] = 9
        self.assertEqual(self.put("t1", sheet, 400)["error"], "Moth: Farming must be 1 to 5.")
        answer = self.put("t1", default_sheet(2), ready=True)
        self.assertEqual((answer["ok"], answer["me"]["ready"], answer["me"]["sheet"]), (True, True, default_sheet(2)))
        self.put("t1", default_sheet(1))
        self.assertTrue(self.me("t1")["ready"], "saving without a word about ready keeps it")
        for action, body in (("start", {}), ("start", {"match": 5}), ("start", {"round": "1"}), ("start", {"final": 1}),
                             ("void", {"match": "R1A"}), ("award", {"match": "R1A", "winner": "t1"})):
            self.desk(action, 400, **body)
        for action, body in (("start", {"round": 2}), ("start", {"final": True}), ("start", {"match": "R9Z"}),
                             ("void", {"match": "R1A", "reason": "x"})):
            self.desk(action, 409, **body)
        self.desk("nope", 404)

    def test_unknown_voyagers(self):
        self.create()
        pages = self.root / "pages"
        pages.mkdir()
        (pages / "voyagers.json").write_text('[{"id": "glass", "name": "Glass", "class": "Assassin"}]')
        with mock.patch.object(manager_report, "VOYAGERS", pages / "voyagers.json"):
            sheet = default_sheet()
            sheet["players"][1]["pool"] = ["glass"]
            self.put("t1", sheet)
            sheet["bans"] = ["dozer"]
            self.assertEqual(self.put("t1", sheet, 400)["error"], "The ban list has an unknown Voyager: dozer.")

    def test_static_pages(self):
        pages = self.root / "pages"
        (pages / "fonts").mkdir(parents=True)
        for name in ("index.html", "desk.html", "app.js", "a.css", "voyagers.json", "fonts/x.woff2", "p.webp", "notes.txt",
                     ".hidden.js", "x.py"):
            (pages / name).write_text("page " + name)
        (self.root / "outside.js").write_text("secret")
        try:
            (pages / "link.js").symlink_to(self.root / "outside.js")
        except OSError:
            pass  # Windows without the right.
        with mock.patch.object(app, "STATIC", pages):
            for path, name, kind in (("/", "index.html", "text/html; charset=utf-8"), ("/desk", "desk.html", "text/html; charset=utf-8"),
                                     ("/?x=1", "index.html", "text/html; charset=utf-8"),
                                     ("/static/app.js", "app.js", "text/javascript; charset=utf-8"),
                                     ("/static/a.css", "a.css", "text/css; charset=utf-8"),
                                     ("/static/voyagers.json", "voyagers.json", "application/json; charset=utf-8"),
                                     ("/static/fonts/x.woff2", "fonts/x.woff2", "font/woff2"), ("/static/p.webp", "p.webp", "image/webp")):
                with urlopen(self.base + path, timeout=5) as response:
                    self.assertEqual(response.read().decode(), "page " + name)
                    self.assertEqual(response.headers["Content-Type"], kind)
                    policy = response.headers["Content-Security-Policy"]
                    self.assertIn("default-src 'none'; script-src 'self';", policy)
            for path in ("/static/../relay-managers.py", "/static/..%2foutside.js", "/static/link.js", "/static/notes.txt",
                         "/static/.hidden.js", "/static/x.py", "/static/", "/static/fonts", "/static//etc/passwd", "/index.html",
                         "/static/missing.js", "/static/fonts/../app.js", "/static/index.html", "/static/app.js%00.css",
                         "/static/" + str(self.root / "outside.js"), "/desk/", "/../state.json"):
                with self.subTest(path):
                    self.req(path, status=404)

    def test_needs_a_key(self):
        with self.assertRaisesRegex(ValueError, "MANAGERS_ADMIN_KEY"):
            app.Managers(dict(self.env, MANAGERS_ADMIN_KEY=" "))


class DevTest(unittest.TestCase):
    def test_the_local_night_plays_through(self):
        """The stand-in game server's results go through the real service, to the last report."""
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "results").mkdir()
            lobby = dev_managers.FakeLobby(root / "sheets", root / "results", rng=random.Random(4))
            threading.Thread(target=lobby.serve_forever, daemon=True).start()
            self.addCleanup(lobby.server_close)
            self.addCleanup(lobby.shutdown)
            night = app.Managers(dict(MANAGERS_ADMIN_KEY="x", MANAGERS_DATA=str(root / "state"), SHEETS_DIR=str(root / "sheets"),
                                      RESULTS_DIR=str(root / "results"), LOBBY_EVENT_KEY="x",
                                      LOBBY_URL=f"http://127.0.0.1:{lobby.server_port}"))
            night.action("create", {"event": "dev", "name": "Night", "teams": dev_managers.TEAMS})
            for slot, team in enumerate(TEAMS):
                night.manager_save(team, {"sheet": dev_managers.random_sheet(lobby.rng, slot)}, True)
            dev_managers.advance(night, lobby, "done")
            self.assertEqual((night.view()["phase"], night.state["issues"]), ("done", {}))
            for team in TEAMS:
                played = [v for m in night.night.matches() if team in m["teams"] and m["stage"] == "league"
                          for v in m["voyagers"][m["teams"].index(team)]]
                self.assertEqual((len(played), len(set(played))), (15, 15), "no Voyager twice in the league")
                for mid in night.manager_view(team)["me"]["reports"]:
                    report = night.report(team, mid)
                    self.assertEqual(report["match"], mid)
                    self.assertGreaterEqual(len(report["settings"]), 5)


if __name__ == "__main__":
    unittest.main()
