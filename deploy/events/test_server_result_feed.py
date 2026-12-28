"""End to end: a game server's result file -> event service -> /v1/event.

Nobody hand-edits the Delta Cup standings on event day: the dedicated server
writes match_*.json into RESULTS_DIR, relay-bracket.py scores it with the real
format engine (delta_cup.py) and serves /v1/event, which the Spectator's
Standings screen reads (core/event_feed.gd). This checks every hop.

Two ways to run it:
  python3 -m unittest discover -s deploy/events -p test_server_result_feed.py
      Uses SAMPLE below, shaped like DedicatedServer._result_info on The Delta.
  python3 deploy/events/test_server_result_feed.py --results DIR --names A,B,C
      Uses the result file a real Godot server just wrote (tools/ci/run_tests.py
      "event_feed_online"), with the team names that server was started with.
"""
import argparse
import importlib.util
import json
import sys
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.request import Request, urlopen

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
import delta_cup  # noqa: E402  (the real engine, never the stand-in)

spec = importlib.util.spec_from_file_location("relay_bracket_feed", HERE / "relay-bracket.py")
app = importlib.util.module_from_spec(spec)
spec.loader.exec_module(app)

EVENT = "ci"
MATCH = "S1R1A"
# Draw slots 1-3 meet in round 1 lobby A (blue, red, green).
NAMES = ["Nova Nine", "Iron Comets", "Green Static"]
# A Delta game as the dedicated server writes it (net/dedicated_server.gd
# _result_info), trimmed to what the event service reads plus a few extras.
SAMPLE = {
    "game": "Ryan's Relay", "protocol": 108, "map": "delta", "team_size": 3, "duration_seconds": 1712.4,
    "winner": 1, "winner_name": NAMES[1], "event_match": f"{EVENT}:{MATCH}", "placement": [1, 2, 0],
    "series": {"length": 1, "game": 1, "wins": [0, 1, 0], "over": True},
    "teams": [
        {"team": 0, "name": NAMES[0], "color": "Blue", "series_wins": 0, "players": [],
         "reactor_captures": 0, "eliminated_at": 1203.5, "cores_credited": 0},
        {"team": 1, "name": NAMES[1], "color": "Red", "series_wins": 1, "players": [],
         "reactor_captures": 1, "eliminated_at": None, "cores_credited": 1},
        {"team": 2, "name": NAMES[2], "color": "Green", "series_wins": 0, "players": [],
         "reactor_captures": 0, "eliminated_at": None, "cores_credited": 0},
    ],
}


class Lobby(BaseHTTPRequestHandler):
    """Stand-in lobby directory: accepts every event lobby and remembers the request."""
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(json.dumps({"matches": []}).encode())

    def do_POST(self):
        self.server.calls.append(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
        self.send_response(201)
        self.end_headers()
        self.wfile.write(json.dumps({"port": 7900 + len(self.server.calls), "name": "Tournament"}).encode())

    def log_message(self, *_):
        pass


def expected(result, names):
    """Points per team from a result file: 2/1/0 by placement, +1 Reactor capture, +1 per core."""
    by_slot = {row["team"]: row for row in result["teams"]}
    points = {}
    for place, slot in enumerate(result["placement"]):
        row = by_slot[slot]
        points[row["name"]] = (2, 1, 0)[place] + min(row.get("reactor_captures", 0), 1) + row.get("cores_credited", 0)
    assert set(points) == set(names), (points, names)
    return points


class FeedTest(unittest.TestCase):
    results_dir = None  # set by --results
    names = NAMES

    def serve(self, handler):
        server_type = app.LimitedHTTPServer if handler is app.Handler else ThreadingHTTPServer
        server = server_type(("127.0.0.1", 0), handler)
        server.daemon_threads = True
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return server

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.results = Path(self.results_dir) if self.results_dir else self.root / "results"
        if not self.results_dir:
            self.results.mkdir()
        self.lobby = self.serve(Lobby)
        self.lobby.calls = []
        env = dict(BRACKET_DATA=str(self.root / "state"), BRACKET_ADMIN_KEY="feed-admin",
                   RESULTS_DIR=str(self.results), LOBBY_EVENT_KEY="feed-lobby",
                   LOBBY_URL=f"http://127.0.0.1:{self.lobby.server_port}")
        self.http = self.serve(app.Handler)
        self.http.app = app.Bracket(env)
        self.base = f"http://127.0.0.1:{self.http.server_port}"

    def post(self, path, body):
        req = Request(self.base + path, json.dumps(body).encode(),
                      {"Authorization": "Bearer feed-admin", "Content-Type": "application/json"})
        with urlopen(req, timeout=10) as resp:
            return json.loads(resp.read())

    def feed(self):
        with urlopen(self.base + "/v1/event", timeout=10) as resp:
            page = json.loads(resp.read())
        lobbies = {lobby["id"]: lobby["status"] for r in page["rounds"] for lobby in r["lobbies"] if r["round"] == 1}
        return page, lobbies

    def test_server_result_reaches_the_standings(self):
        others = [f"Team {i}" for i in range(4, 13)]
        teams = [dict(id=f"T{i + 1}", name=n, tricode=f"T{i + 1}", color="#336699", stage1_draw=i + 1)
                 for i, n in enumerate(list(self.names) + others)]
        self.post("/v1/admin/import", dict(event=EVENT, name="Delta Cup", final=True, teams=teams))
        self.post("/v1/admin/start", {"round": 1})
        lobby = next(c for c in self.lobby.calls if c["event_match"] == f"{EVENT}:{MATCH}")
        # The lobby the service asked for seats the same names the game server reports.
        self.assertEqual(lobby["team_names"], list(self.names))
        self.assertEqual(lobby["map"], "delta")

        before, lobbies = self.feed()
        self.assertEqual(before["phase"], "stage1_round1")
        self.assertEqual(set(lobbies.values()), {"live"})

        if not self.results_dir:
            (self.results / "match_2027-03-13T19-00-00_1_1_g1.json").write_text(json.dumps(SAMPLE))
        files = sorted(self.results.glob("match_*.json"))
        self.assertEqual(len(files), 1, files)
        result = json.loads(files[0].read_text())
        self.assertEqual(result.get("event_match"), f"{EVENT}:{MATCH}")
        self.http.app.scan()  # the service's 5-second scan loop, run once now

        admin = json.loads(urlopen(Request(self.base + "/v1/admin/event",
                                           headers={"Authorization": "Bearer feed-admin"}), timeout=10).read())
        self.assertEqual(admin["results"], [], admin["results"])
        feed, lobbies = self.feed()
        rows = {t["name"]: t for t in feed["standings"]}
        points = expected(result, self.names)
        for name, pts in points.items():
            self.assertEqual(rows[name]["rounds"][0], pts, name)
            self.assertEqual(rows[name]["points"], pts, name)
        winner = result["winner_name"]
        self.assertEqual(rows[winner]["firsts"], 1)
        self.assertEqual(rows[winner]["place"], 1)
        self.assertEqual(feed["name"], "Delta Cup")
        # This lobby is done; B to D are still playing.
        self.assertEqual(lobbies.pop(MATCH), "done")
        self.assertEqual(set(lobbies.values()), {"live"})


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--results", help="RESULTS_DIR a real game server wrote into")
    parser.add_argument("--names", help="comma-separated team names the server was started with")
    args, rest = parser.parse_known_args()
    if args.results:
        FeedTest.results_dir = args.results
    if args.names:
        FeedTest.names = args.names.split(",")
    unittest.main(argv=[sys.argv[0], *rest])


if __name__ == "__main__":
    main()
