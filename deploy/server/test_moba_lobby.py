import contextlib
import io
import errno
import json
import socket
import os
import subprocess
import runpy
import tempfile
import threading
import time
import unittest
from http.client import HTTPConnection
from pathlib import Path
from unittest.mock import patch

module = runpy.run_path(str(Path(__file__).with_name("moba-lobby.py")))


class LobbyTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.dir = Path(temp.name)
        self.lobby = module["Lobby"]({"STATUS_DIR": temp.name, "SYSTEMCTL": "fake-systemctl"})
        self.write_status(7777)
        self.server = module["LimitedHTTPServer"](("127.0.0.1", 0), module["Handler"])
        self.server.lobby = self.lobby
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def write_status(self, port, age=0, players=0, **fields):
        row = dict(port=port, name=f"Match {port - 7779}", phase="lobby", players=players, spectators=0,
                   max_players=10, map="prime", team_size=5, protocol=89, build="test",
                   started_at=1234, updated=time.time() - age, **fields)
        (self.dir / f"{port}.json").write_text(json.dumps(row))

    def query(self, body=None, auth=""):
        conn = HTTPConnection(*self.server.server_address)
        conn.request("GET" if body is None else "POST", "/v1/matches", json.dumps(body),
                     {"Content-Type": "application/json", "Authorization": auth})
        response = conn.getresponse()
        result = response.status, json.loads(response.read())
        conn.close()
        return result

    def test_listing(self):
        self.write_status(7777, event_match="delta-cup-2027:PI")
        self.assertEqual(self.query()[1]["matches"][0]["event_match"], "delta-cup-2027:PI")
        self.write_status(7782, age=11)
        self.assertEqual([m["name"] for m in self.query()[1]["matches"]], ["Match 1"])

    def test_restart_reserves_port(self):
        self.lobby.cap = 3
        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(7782)
                return subprocess.CompletedProcess(args, 0)
            state = "activating" if args[-1].endswith("@7781") else "inactive"
            return subprocess.CompletedProcess(args, 3, stdout=state)
        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.lobby.create({"map": "prime", "team_size": 2})["port"], 7782)
        self.assertFalse((self.dir / "7781.env").exists())

    def test_total_limit(self):
        self.assertEqual(self.server.total_limit, 200)
        self.server.total_limit = 1
        self.assertTrue(self.server.verify_request(object(), ("a", 1)))
        self.assertFalse(self.server.verify_request(object(), ("b", 2)))

    def test_create(self):
        def systemctl(args, **kwargs):
            if "start" in args:
                self.assertEqual(args, ["fake-systemctl", "start", "moba-match@7781"])
                self.write_status(7781)
            return module["subprocess"].CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")
        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.query({"map": "delta", "team_size": 3}), (200, {"port": 7781, "name": "Match 2"}))
        self.assertIn('MAP="delta"', (self.dir / "7781.env").read_text())

    def test_event_options(self):
        body = dict(map="delta", team_size=3, tournament=True, official=False, spectator_delay=120.5, series=5, fearless=False,
                    team_names=["Blue", "O'Brien", "Green"], password="match=test", admin_password="ref test")
        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(7781)
            return module["subprocess"].CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")
        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.query(body), (200, {"port": 7781, "name": "Match 2"}))
        env = (self.dir / "7781.env").read_text().splitlines()
        for line in ['TOURNAMENT="true"', 'OFFICIAL="false"', 'SPECTATOR_DELAY="120.5"', 'SERIES="5"', 'FEARLESS="false"', 'PASSWORD="match=test"',
                     'ADMIN_PASSWORD="ref test"', "TEAM_NAMES=\"Blue,O'Brien,Green\""]:
            self.assertIn(line, env)
        self.assertFalse(self.lobby.listing()["can_create"])
        with self.assertRaises(module["Refusal"]):
            self.lobby.create({"map": "delta", "team_size": 3})

    def test_event_round_overlap(self):
        settings = dict(line.split("=", 1) for line in Path(__file__).with_name("event.env").read_text().splitlines()
                        if line.startswith("LOBBY_MAX_MATCHES="))
        lobby = module["Lobby"]({"INST":"event", "MAX_MATCHES":settings["LOBBY_MAX_MATCHES"],
                                 "STATUS_DIR":str(self.dir), "SYSTEMCTL":"fake-systemctl"})
        self.assertEqual(lobby.cap, 10)
        self.assertGreaterEqual(len(lobby.ports), lobby.cap - 1)
        for port in range(7781, 7785):
            self.write_status(port, event_match="cup:finished")
        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(int(args[-1].split("@")[1]), players=1)
            return subprocess.CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")
        with patch("subprocess.run", side_effect=systemctl):
            ports = [lobby.create(dict(map="delta", team_size=3, event_match=f"cup:round2_{i}"))["port"]
                     for i in range(4)]
        self.assertEqual(ports, [7785, 7786, 7787, 7788])

    def test_series_launch(self):
        body = dict(map="prime", team_size=5, team_names=["Wolves", "Kings"], event_match="cup:GF",
                    tournament=True, series=5, fearless=True, series_wins=[1, 2], start_wins=[0, 1],
                    used_voyagers=[["glass", "torque"], ["drone_druid"]])
        self.lobby.event_key = b"secret"
        self.assertEqual(self.query(body)[0], 403)
        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(7781)
            return subprocess.CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")
        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.query(body, "Bearer secret")[0], 200)
        env = {"INST":"event", "IDLE_EXIT":"300"}
        for line in (self.dir / "7781.env").read_text().splitlines():
            key, value = line.split("=", 1)
            env[key] = json.loads(value)
        self.assertEqual(env["SERIES_WINS"], "1,2")
        self.assertEqual(env["START_WINS"], "0,1")
        self.assertEqual(env["USED_VOYAGERS"], "glass,torque:drone_druid")
        # Capture the launcher's argv without touching a real instance.
        script = Path(__file__).with_name("moba-match.sh").read_text()
        script = script.replace('cd "/opt/moba/$INST"', ':').replace('/etc/moba/$INST.env', 'event.env')
        script = script.replace('exec /usr/bin/stdbuf -oL -eL ./MOBA.x86_64', "printf '%s\\n'")
        for flags, enabled in [("--record --build-check --decision-log --replay-keep=500", True),
                               ("--build-check=false --build-checker --no-build-check --decision-log", False)]:
            (self.dir / "event.env").write_text('EXTRA_ARGS="' + flags + '"\n', newline="\n")
            result = subprocess.run(["sh", "-s", "--", "7781"], input=script, cwd=self.dir,
                                    env={**os.environ, **env}, text=True, capture_output=True, check=True)
            args = result.stdout.splitlines()
            self.assertEqual("--build-check" in args, enabled)
            self.assertEqual([a for a in args if a.startswith("--replay-keep=")],
                             ["--replay-keep=500"] if enabled else [])
            for arg in ["--decision-log", "--series-wins=1,2", "--start-wins=0,1", "--used-voyagers=glass,torque:drone_druid"]:
                self.assertIn(arg, args)

    def test_refuse_bad_series_state(self):
        valid = dict(map="prime", team_size=5, team_names=["A", "B"], event_match="cup:GF",
                     tournament=True, series=5, fearless=True, series_wins=[1, 1])
        for key, bad in [("series_wins", [[-1, 0], [0, 3], [1.0, 0], [False, 0], [0], [0, 1, 0], "1,0"]),
                         ("start_wins", [[2, 0], [1, True], [0, -1]]),
                         ("used_voyagers", [["glass", []], [[], ["../glass"]], [[], ["a:b"]], [[], ["a,b"]],
                                            [[], [""]], [[], [1]], [[], ["a"*41]], [[], ["a"]*21], [[]]])]:
            for value in bad:
                with self.subTest(key=key, value=value), self.assertRaises(module["Refusal"]):
                    module["match_options"]({**valid, key:value})
        del valid["event_match"]
        with self.assertRaises(module["Refusal"]):
            module["match_options"](valid)

    def test_event_key(self):
        event = dict(map="prime", team_size=5, event_match="delta-cup-2027:US1", first_team=1,
                     password="test-player-secret", admin_password="test-ref-secret")
        auth = "Bearer test-event-secret"
        self.assertEqual(self.query(event, auth)[0], 403)
        self.lobby.event_key = b"test-event-secret"
        self.assertEqual(self.query(event)[0], 403)
        self.assertEqual(self.query(event, "Bearer incorrect")[0], 403)
        self.lobby.rate_limit("127.0.0.1")

        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(7781)
            return module["subprocess"].CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")

        log = io.StringIO()
        with patch("subprocess.run", side_effect=systemctl), contextlib.redirect_stdout(log), contextlib.redirect_stderr(log):
            self.assertEqual(self.query(event, auth)[0], 200)
        env = (self.dir / "7781.env").read_text().splitlines()
        self.assertIn('EVENT_MATCH="delta-cup-2027:US1"', env)
        self.assertIn('FIRST_TEAM="1"', env)
        for secret in (event["password"], event["admin_password"], "test-event-secret"):
            self.assertNotIn(secret, log.getvalue())

    def test_ranked_match(self):
        ranked = dict(map="prime", team_size=5, ranked_match="0b9f3a52-6c1d-4e7a-9d53-2f6f1b1f9a10")
        self.lobby.event_key = b"test-event-secret"
        self.assertEqual(self.query(ranked)[0], 403)
        self.lobby.rate_limit("127.0.0.1")  # The account service isn't rate limited.

        def systemctl(args, **kwargs):
            if "start" in args:
                self.write_status(7781)
            return module["subprocess"].CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")

        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.query(ranked, "Bearer test-event-secret"), (200, {"port": 7781, "name": "Match 2"}))
        self.assertIn('RANKED_MATCH="0b9f3a52-6c1d-4e7a-9d53-2f6f1b1f9a10"', (self.dir / "7781.env").read_text().splitlines())
        self.assertIn('"--ranked-match=$RANKED_MATCH"', Path(__file__).with_name("moba-match.sh").read_text())
        for value in ("", "match 1", "0B9F3A52-6C1D-4E7A-9D53-2F6F1B1F9A10", 7):
            with self.subTest(value=value), self.assertRaises(module["Refusal"]):
                self.lobby.create(dict(ranked, ranked_match=value))

    def test_invalid_event_options(self):
        for value in ("", "x" * 41, "bad/name", "bad\\n", 1):
            with self.assertRaises(module["Refusal"]):
                self.lobby.create(dict(map="prime", team_size=5, event_match=value))
        for map_id, first in (("delta", 0), ("prime", 2), ("spire", -1), ("prime", True)):
            with self.assertRaises(module["Refusal"]):
                self.lobby.create(dict(map=map_id, team_size=3, first_team=first))
        for key, value in [("spectator_delay", 601), ("spectator_delay", True), ("spectator_delay", -1), ("official", 1), ("series", True), ("series", 2), ("tournament", 1), ("fearless", "yes"),
                           ("team_names", ["A", 2]), ("password", "line\nbreak"), ("admin_password", False)]:
            with self.subTest(key=key, value=value), self.assertRaises(module["Refusal"]):
                self.lobby.create({"map": "prime", "team_size": 1, key: value})

    def test_existing_managed_install(self):
        for instance, port in [("main", 7777), ("beta", 7778)]:
            with self.subTest(instance=instance):
                self.write_status(port)
                lobby = module["Lobby"](dict(INST=instance, MAX_MATCHES="2", DEFAULT_PORT=port,
                                             STATUS_DIR=str(self.dir), SYSTEMCTL="fake-systemctl"))
                self.assertEqual(lobby.listing()["max_matches"], 1)
                self.assertFalse(lobby.listing()["can_create"])
                with self.assertRaises(module["Refusal"]) as failure:
                    lobby.create({"map": "prime", "team_size": 5})
                self.assertEqual(failure.exception.status, 429)
        self.assertEqual(module["Lobby"](dict(INST="event", MAX_MATCHES="6")).cap, 6)
        self.assertEqual(module["Lobby"](dict(INST="beta", MAX_MATCHES="6", RANKED_HOST="true")).cap, 6)

    def test_binary_reservations_with_legacy_config(self):
        for port in self.lobby.ports:
            (self.dir / f"{port}.drain").touch()
        self.assertFalse(self.query()[1]["can_create"])
        with patch.object(self.lobby, "active", return_value=False):
            self.assertEqual(self.query({"map": "prime", "team_size": 5})[0], 429)

    def test_no_reuse_after_cap_reduction(self):
        self.write_status(7777, players=10)
        self.write_status(7781)
        self.lobby.cap = 1
        self.assertFalse(self.query()[1]["can_create"])
        self.assertEqual(self.query({"map": "prime", "team_size": 5}), (429, {"error": "Server Full"}))

    def test_reuse(self):
        self.write_status(7781)
        self.assertEqual(self.query({"map": "prime", "team_size": 5})[1]["port"], 7781)

    def test_incompatible_empty_lobby(self):
        self.write_status(7781)
        for body in [dict(map="spire", team_size=5), dict(map="prime", team_size=2)]:
            with self.subTest(body=body), self.assertRaises(module["Refusal"]) as refusal:
                self.lobby.create(body)
            self.assertEqual(refusal.exception.status, 429)

    def test_listing_preserves_launch_name(self):
        self.write_status(7782)
        self.assertEqual([m["name"] for m in self.lobby.listing()["matches"]], ["Match 1", "Match 3"])

    def test_draining_lobby_cannot_be_reused(self):
        self.write_status(7781)
        (self.dir / "7781.drain").touch()
        self.assertFalse(self.query()[1]["can_create"])
        self.assertEqual(self.query({"map": "prime", "team_size": 2})[0], 429)

    def test_draining_port_is_skipped(self):
        (self.dir / "7781.drain").touch()
        def systemctl(args, **kwargs):
            if "start" in args:
                self.assertEqual(args[-1], "moba-match@7782")
                self.write_status(7782)
            return module["subprocess"].CompletedProcess(args, 3 if "is-active" in args else 0, stdout="inactive\n")
        with patch("subprocess.run", side_effect=systemctl):
            self.assertEqual(self.query({"map": "prime", "team_size": 2})[1]["port"], 7782)

    def test_capacity(self):
        self.write_status(7781, players=1)
        with patch.object(self.lobby, "active", return_value=False):
            self.assertEqual(self.query({"map": "prime", "team_size": 5})[0], 429)

    def test_invalid(self):
        self.assertEqual(self.query({"map": "delta", "team_size": 4})[0], 400)

    def test_rate(self):
        self.write_status(7781)
        body = {"map": "prime", "team_size": 5}
        self.assertEqual(self.query(body)[0], 200)
        self.assertEqual(self.query(body)[0], 429)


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

    def test_limits(self):
        handler = module["Handler"]
        self.assertEqual(handler.timeout, 5)
        server_type = module["LimitedHTTPServer"]
        self.assertEqual(server_type.read_limit, 10)
        self.assertEqual(server_type.per_address, 20)
        with server_type(("127.0.0.1", 0), handler) as server:
            server.per_address = 1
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
        with module["LimitedHTTPServer"](("127.0.0.1", 0), module["Handler"]) as server:
            for code in (errno.EMFILE, errno.ENFILE):
                with patch.object(socket.socket, "accept", side_effect=OSError(code, "limit")), \
                        patch("time.sleep") as sleep, self.assertRaises(OSError):
                    server.get_request()
                sleep.assert_called_once()
                self.assertGreater(sleep.call_args.args[0], 0)


if __name__ == "__main__":
    unittest.main()
