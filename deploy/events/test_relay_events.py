import json
import runpy
import tempfile
import threading
import unittest
from http.client import HTTPConnection
from pathlib import Path

module = runpy.run_path(str(Path(__file__).with_name("relay-events.py")))

DEADLINE = 1_800_000_000          # roster lock + signup close
FIRST_MATCH = DEADLINE + 7 * 86400
ADMIN = "admin-secret"


def team(n, size=5):
    return dict(name=f"Team {n}", tag=f"T{n}", players=[
        dict(ign=f"Player {n}-{i}", discord=f"p{n}_{i}") for i in range(size)])


class EventsTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.now = DEADLINE - 86400
        self.events = module["Events"](dict(
            EVENTS_DB=str(Path(temp.name) / "events.db"), EVENTS_ENABLED="1", EVENTS_CAP="3",
            EVENTS_DEADLINE="2027-01-15T08:00:00+00:00", EVENTS_FIRST_MATCH="2027-01-22T08:00:00+00:00",
            EVENTS_ADMIN_KEY=ADMIN, EVENTS_NAME="Test Cup"), clock=lambda: self.now)
        self.addCleanup(self.events.db.close)
        self.events.deadline, self.events.first_match = DEADLINE, FIRST_MATCH
        self.events.rate_limit = lambda *a, **k: None
        self.server = module["ThreadingHTTPServer"](("127.0.0.1", 0), module["Handler"])
        self.server.events = self.events
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def call(self, method, path, body=None, token=None, origin=None):
        conn = HTTPConnection(*self.server.server_address)
        headers = {"Content-Type": "application/json"}
        if token:
            headers["Authorization"] = "Bearer " + token
        if origin:
            headers["Origin"] = origin
        conn.request(method, path, None if body is None else json.dumps(body), headers)
        response = conn.getresponse()
        raw = response.read()
        result = response.status, (json.loads(raw) if raw else None), dict(response.getheaders())
        conn.close()
        return result

    def register(self, n, **extra):
        status, body, _ = self.call("POST", "/v1/teams", {**team(n), **extra})
        self.assertEqual(status, 200, body)
        return body

    def test_register_gives_berth_then_waitlist(self):
        first = self.register(1)
        self.assertEqual((first["status"], first["position"]), ("berth", 1))
        self.assertIn("token", first)
        self.register(2)
        self.register(3)
        fourth = self.register(4)
        self.assertEqual((fourth["status"], fourth["position"]), ("waitlist", 1))
        _, overview, _ = self.call("GET", "/v1/event")
        self.assertEqual((overview["berths_taken"], overview["waitlist"], overview["phase"]), (3, 1, "open"))

    def test_public_listing_hides_discord(self):
        self.register(1)
        _, body, _ = self.call("GET", "/v1/teams")
        self.assertEqual(body["teams"][0]["players"][0], "Player 1-0")
        self.assertNotIn("p1_0", json.dumps(body))

    def test_validation(self):
        cases = [
            (dict(name="AB"), "name"), (dict(name="X" * 21), "name"), (dict(name="Bad<Name>"), "name"),
            (dict(name="Blue"), "name"), (dict(tag="TOOLONG"), "tag"), (dict(tag="a!"), "tag"),
            (dict(players=team(9)["players"][:4]), "players"), (dict(players=team(9, 8)["players"]), "players"),
        ]
        for change, field in cases:
            status, body, _ = self.call("POST", "/v1/teams", {**team(9), **change})
            self.assertEqual((status, body.get("field", "").split(".")[0]), (400, field), change)
        dup = team(9)
        dup["players"][1]["ign"] = dup["players"][0]["ign"].upper()
        status, body, _ = self.call("POST", "/v1/teams", dup)
        self.assertEqual((status, body["field"]), (400, "players.1.ign"))
        bad = team(9)
        bad["players"][2]["ign"] = "ab"
        self.assertEqual(self.call("POST", "/v1/teams", bad)[1]["field"], "players.2.ign")

    def test_unique_across_teams(self):
        self.register(1)
        self.assertEqual(self.call("POST", "/v1/teams", {**team(2), "name": "team 1"})[0], 409)
        self.assertEqual(self.call("POST", "/v1/teams", {**team(2), "tag": "t1"})[0], 409)
        clash = team(2)
        clash["players"][3]["ign"] = "player 1-0"
        status, body, _ = self.call("POST", "/v1/teams", clash)
        self.assertEqual((status, body["field"]), (409, "players.3.ign"))
        clash = team(2)
        clash["players"][4]["discord"] = "@P1_2"
        self.assertEqual(self.call("POST", "/v1/teams", clash)[1]["field"], "players.4.discord")

    def test_edit_needs_token_and_keeps_place(self):
        first = self.register(1)
        self.register(2)
        edit = {**team(1), "name": "Renamed", "players": team(1, 7)["players"]}
        self.assertEqual(self.call("PUT", f"/v1/teams/{first['id']}", edit, token="wrong")[0], 403)
        status, body, _ = self.call("PUT", f"/v1/teams/{first['id']}", edit, token=first["token"])
        self.assertEqual((status, body["name"], body["size"], body["position"]), (200, "Renamed", 7, 1))
        # its own name, tag and players don't clash with themselves
        self.assertEqual(self.call("PUT", f"/v1/teams/{first['id']}", edit, token=first["token"])[0], 200)

    def test_withdraw_promotes_waitlist(self):
        teams = [self.register(n) for n in range(1, 5)]
        status, _, _ = self.call("DELETE", f"/v1/teams/{teams[1]['id']}", token=teams[1]["token"])
        self.assertEqual(status, 200)
        _, body, _ = self.call("GET", f"/v1/teams/{teams[3]['id']}", token=teams[3]["token"])
        self.assertEqual((body["status"], body["position"]), ("berth", 3))
        _, admin, _ = self.call("GET", "/v1/admin/teams", token=ADMIN)
        self.assertTrue(any(l["action"] == "promoted" and l["team"] == teams[3]["id"] for l in admin["log"]))
        # the freed name can be used again
        self.register(2)

    def test_lock_and_checkin(self):
        first = self.register(1)
        self.now = DEADLINE + 1
        self.assertEqual(self.call("POST", "/v1/teams", team(2))[1]["error"], "Rosters Are Locked")
        self.assertEqual(self.call("PUT", f"/v1/teams/{first['id']}", team(1), token=first["token"])[0], 409)
        self.assertEqual(self.call("POST", f"/v1/teams/{first['id']}/checkin", token=first["token"])[0], 409)
        self.now = FIRST_MATCH - 3600
        status, body, _ = self.call("POST", f"/v1/teams/{first['id']}/checkin", token=first["token"])
        self.assertEqual((status, body["checked_in"]), (200, True))
        # admin may still swap a sub after lock
        sub = {**team(1), "players": team(1, 6)["players"]}
        self.assertEqual(self.call("PUT", f"/v1/admin/teams/{first['id']}", sub, token=ADMIN)[1]["size"], 6)

    def test_finalize_fills_no_shows_from_checked_in_waitlist(self):
        teams = [self.register(n) for n in range(1, 6)]   # 3 berths, 2 waitlist
        self.assertEqual(self.call("POST", "/v1/admin/finalize", token=ADMIN)[0], 409)  # still open
        self.now = FIRST_MATCH - 1800
        for t in (teams[0], teams[2], teams[4]):           # team 2 no-show, waitlist #2 checked in
            self.call("POST", f"/v1/teams/{t['id']}/checkin", token=t["token"])
        status, export, _ = self.call("POST", "/v1/admin/finalize", token=ADMIN)
        self.assertEqual(status, 200)
        self.assertTrue(export["final"])
        self.assertEqual([t["name"] for t in export["teams"]], ["Team 1", "Team 3", "Team 5"])
        self.assertEqual(export["teams"][0]["captain"], "Player 1-0")
        self.assertEqual(len(export["teams"][0]["players"]), 5)
        _, listing, _ = self.call("GET", "/v1/teams")
        self.assertEqual([t["name"] for t in listing["teams"]], ["Team 1", "Team 3", "Team 5"])
        self.assertEqual(self.call("DELETE", f"/v1/teams/{teams[0]['id']}", token=teams[0]["token"])[0], 409)

    def test_disabled_and_admin_auth(self):
        self.events.enabled = False
        self.assertEqual(self.call("POST", "/v1/teams", team(1))[1]["error"], "Signups Are Not Open Yet")
        self.assertEqual(self.call("GET", "/v1/admin/teams")[0], 403)
        self.assertEqual(self.call("GET", "/v1/admin/teams", token="nope")[0], 403)
        self.assertEqual(self.call("GET", "/v1/admin/export", token=ADMIN)[0], 200)

    def test_cors_only_for_site(self):
        _, _, headers = self.call("GET", "/v1/event", origin="https://relaymoba.com")
        self.assertEqual(headers.get("Access-Control-Allow-Origin"), "https://relaymoba.com")
        _, _, headers = self.call("GET", "/v1/event", origin="https://evil.example")
        self.assertNotIn("Access-Control-Allow-Origin", headers)

    def test_bad_requests(self):
        self.assertEqual(self.call("POST", "/v1/teams", ["x"])[0], 400)
        self.assertEqual(self.call("GET", "/v1/nope")[0], 404)
        self.assertEqual(self.call("GET", "/v1/teams/Tdeadbeef", token="x")[0], 404)

    def test_rate_limit(self):
        events = module["Events"](dict(EVENTS_DB=":memory:"))
        self.addCleanup(events.db.close)
        events.rate_limit("1.2.3.4", gap=0)
        with self.assertRaises(module["Refusal"]):
            for _ in range(35):
                events.rate_limit("1.2.3.4", gap=0)


if __name__ == "__main__":
    unittest.main()
