#!/usr/bin/env python3
"""List game instances and allocate one systemd service per extra match."""
import errno
import hmac
import json
import math
import os
import re
import socket
import tempfile
import subprocess
import threading
import time
from collections import deque
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

FIELDS = "port name phase players max_players spectators map team_size protocol build started_at event_match".split()
MAP_SIZES = {"prime": 5, "spire": 5, "delta": 3}


class Refusal(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


OPTION_TYPES = {"spectator_delay": (int, float), "official": bool, "tournament": bool, "series": int, "team_names": list,
                "password": str, "admin_password": str, "fearless": bool, "event_match": str, "first_team": int, "ranked_match": str,
                "series_wins": list, "start_wins": list, "used_voyagers": list}


def match_options(body):
    options = {}
    if {"series_wins", "start_wins", "used_voyagers"} & body.keys():
        if not body.get("event_match") or body.get("ranked_match") or body.get("tournament") is not True:
            raise Refusal(400, "Series state requires a tournament event")
        sides = 3 if body["map"] == "delta" else 2
        if type(body.get("team_names")) is not list or len(body["team_names"]) != sides:
            raise Refusal(400, "Missing event teams")
    for key, expected in OPTION_TYPES.items():
        if key not in body:
            continue
        value = body[key]
        if key == "spectator_delay":
            if type(value) not in expected or not 0 <= value <= 600 or not math.isfinite(value):
                raise Refusal(400, "Invalid spectator_delay")
        elif type(value) is not expected:
            raise Refusal(400, f"Invalid {key}")
        if key in ("series_wins", "start_wins"):
            if len(value) != sides or not all(type(n) is int and 0 <= n <= body.get("series", 1) // 2 for n in value):
                raise Refusal(400, f"Invalid {key}")
            if key == "start_wins" and any(a > b for a, b in zip(value, body.get("series_wins", [0] * sides))):
                raise Refusal(400, "Starting wins exceed current wins")
            value = ",".join(map(str, value))
        elif key == "used_voyagers":
            if (len(value) != sides or body.get("fearless") is not True or
                    any(type(row) is not list or len(row) > 20 or
                        not all(type(n) is str and re.fullmatch(r"[a-z0-9_]{1,40}", n) for n in row)
                        for row in value)):
                raise Refusal(400, "Invalid used_voyagers")
            value = ":".join(",".join(row) for row in value)
        elif key == "team_names":
            if len(value) > (3 if body["map"] == "delta" else 2) or not all(
                    isinstance(n, str) and (not body.get("event_match") or n.strip()) and
                    re.fullmatch(r"[a-zA-Z0-9 ._'&-]{0,20}", n) for n in value):
                raise Refusal(400, "Invalid team_names")
            value = ",".join(value)
        elif key == "event_match" and not re.fullmatch(r"[A-Za-z0-9:_-]{1,40}", value):
            raise Refusal(400, "Invalid event_match")
        elif key == "ranked_match" and not re.fullmatch(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}", value):
            raise Refusal(400, "Invalid ranked_match")
        elif key == "first_team" and (body["map"] == "delta" or value not in (0, 1)):
            raise Refusal(400, "Invalid first_team")
        elif key == "series" and value not in (1, 3, 5):
            raise Refusal(400, "Invalid series")
        elif expected is str and not all(ch.isprintable() for ch in value):
            raise Refusal(400, f"Invalid {key}")
        options[key.upper()] = str(value).lower() if expected is bool else str(value)
    return options


def write_match_env(path, values):
    # systemd EnvironmentFile double quotes preserve spaces. Escape literal
    # quotes and backslashes. Replace the old config with a private file.
    fd, name = tempfile.mkstemp(dir=path.parent)
    tmp = Path(name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            for key, value in values.items():
                escaped = value.replace('\\', '\\\\').replace('"', '\\"')
                stream.write(f'{key}="{escaped}"\n')
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


class Lobby:
    def __init__(self, settings):
        self.default = int(settings.get("DEFAULT_PORT", 7777))
        first, last = map(int, settings.get("MATCH_PORTS", "7781-7796").split("-"))
        if not 7781 <= first <= last <= 7796:
            raise ValueError("Invalid match port range")
        self.ports = range(first, last + 1)
        self.cap = int(settings.get("MAX_MATCHES", 2))
        # Existing installations may retain the old two-match setting.
        # Only the managed one-vCPU instances have a single-match ceiling;
        # a larger box rented for ranked sets RANKED_HOST=true to lift it.
        if settings.get("INST") in ("main", "beta") and settings.get("RANKED_HOST") != "true":
            self.cap = min(self.cap, 1)
        self.directory = Path(settings.get("STATUS_DIR", "/run/moba"))
        self.systemctl = [settings["SYSTEMCTL"]] if "SYSTEMCTL" in settings else ["sudo", "-n", "/usr/bin/systemctl"]
        self.event_key = settings.get("LOBBY_EVENT_KEY", "").encode()
        self.create_lock = threading.Lock()
        self.rate_lock = threading.Lock()
        self.calls = {}

    def status(self, port):
        try:
            data = json.loads((self.directory / f"{port}.json").read_text())
            if data["port"] == port and 0 <= time.time() - data["updated"] <= 10:
                data.setdefault("event_match", "")  # Older servers omit this optional field.
                return {key: data[key] for key in FIELDS}
        except (OSError, ValueError, KeyError, TypeError):
            pass
        return None

    def listing(self):
        matches = [row for port in (self.default, *self.ports) if (row := self.status(port))]
        matches.sort(key=lambda row: (row["port"] != self.default, row["started_at"], row["port"]))
        default = next((m for m in matches if m["port"] == self.default), {})
        if default:
            default["name"] = "Match 1"
        extras = [m for m in matches if m["port"] != self.default]
        reusable = [m for m in extras if not self.draining(m["port"]) and not self.configured(m["port"])]
        used_ports = {m["port"] for m in matches}
        free = any(p not in used_ports and not self.draining(p) for p in self.ports)
        return dict(build=default.get("build", ""), protocol=default.get("protocol", 0),
                    max_matches=self.cap, matches=matches,
                    can_create=bool(default and len(matches) <= self.cap and
                                    ((len(matches) < self.cap and free) or self.empty(reusable))))

    @staticmethod
    def empty(extras):
        return next((m for m in extras if m["phase"] == "lobby" and m["players"] == 0), None)

    def rate_limit(self, ip):
        now = time.monotonic()
        with self.rate_lock:
            self.calls = {k: v for k, v in self.calls.items() if now - v[-1] < 3600}
            times = self.calls.setdefault(ip, deque())
            while times and now - times[0] >= 3600:
                times.popleft()
            if times and (now - times[-1] < 20 or len(times) >= 6):
                raise Refusal(429, "Rate Limit")
            times.append(now)

    @contextmanager
    def allocation(self):
        # The deploying process takes the same flock while marking active units.
        with self.create_lock, (self.directory / "allocate.lock").open("a") as lock:
            if os.name == "posix":
                import fcntl
                fcntl.flock(lock, fcntl.LOCK_EX)
            yield

    def draining(self, port):
        return (self.directory / f"{port}.drain").exists()

    def configured(self, port):
        try:
            lines = (self.directory / f"{port}.env").read_text(encoding="utf-8").splitlines()
        except FileNotFoundError:
            return False
        return any(line.partition("=")[0].lower() in OPTION_TYPES for line in lines)

    def create(self, body):
        if not isinstance(body, dict) or not {"map", "team_size"} <= body.keys() or body.keys() - {"map", "team_size"} - OPTION_TYPES.keys():
            raise Refusal(400, "Expected map and team_size")
        map_id, size = body["map"], body["team_size"]
        if not isinstance(map_id, str) or type(size) is not int or not 1 <= size <= MAP_SIZES.get(map_id, 0):
            raise Refusal(400, "Invalid Map Or Team Size")
        options = match_options(body)
        with self.allocation():
            matches = self.listing()["matches"]
            if not any(m["port"] == self.default for m in matches):
                raise Refusal(503, "Default Match Unavailable")
            # Reuse at capacity is valid, but a surplus instance left by
            # a cap reduction must not accept a new allocation.
            if len(matches) > self.cap:
                raise Refusal(429, "Server Full")
            empty = self.empty(m for m in matches
                               if m["port"] != self.default and m["map"] == map_id and m["team_size"] == size
                               and not self.draining(m["port"]) and not self.configured(m["port"]))
            # A running match cannot change its flags or credentials. Keep
            # configured instances out of the generic reuse pool as well.
            if empty and not options:
                return {"port": empty["port"], "name": empty["name"]}
            used = {m["port"] for m in matches}
            if len(matches) >= self.cap:
                raise Refusal(429, "Server Full")
            # A stale status from a running service does not make its port free.
            occupied = used.union(p for p in self.ports if p not in used and self.active(p))
            port = next((p for p in self.ports if p not in occupied and not self.draining(p)), None)
            if len(occupied) >= self.cap or port is None:
                raise Refusal(429, "Server Full")
            names = {m["name"] for m in matches}
            # A live unit may temporarily lack a fresh status. Reserve its launch name too.
            for busy in occupied - used:
                try:
                    config = (self.directory / f"{busy}.env").read_text(encoding="utf-8")
                except FileNotFoundError:
                    continue
                names.update(re.findall(r'^MATCH_NAME="?(Match [0-9]+)"?$', config, re.MULTILINE))
            number = next(n for n in range(2, len(names) + 3) if f"Match {n}" not in names)
            name = f"Match {number}"
            env = self.directory / f"{port}.env"
            write_match_env(env, {"MAP": map_id, "TEAM_SIZE": str(size), "MATCH_NAME": name, **options})
            unit = f"moba-match@{port}"
            deadline = time.monotonic() + 25
            try:
                subprocess.run([*self.systemctl, "start", unit], check=True, timeout=25)
                while time.monotonic() < deadline:
                    if self.status(port):
                        return {"port": port, "name": name}
                    time.sleep(0.25)
            except (OSError, subprocess.SubprocessError):
                pass
            subprocess.run([*self.systemctl, "stop", unit], check=False, timeout=30)
            raise Refusal(503, "Match Failed To Start")

    def active(self, port):
        # Checking state needs no sudo permission.
        ctl = self.systemctl[-1]
        state = subprocess.run([ctl, "is-active", f"moba-match@{port}"],
                               check=False, timeout=3, capture_output=True, text=True)
        # Auto-restart is activating. Reserve unknown states and probe failures too.
        return state.stdout.strip() not in ("inactive", "failed")


# These services are installed separately. Keep the same limits on both.
class LimitedHTTPServer(ThreadingHTTPServer):
    total_limit = 200
    per_address = 20
    read_limit = 10

    def __init__(self, *args, **kwargs):
        self.guard = threading.Lock()
        self.active = {}
        self.reading = {}
        super().__init__(*args, **kwargs)

    def get_request(self):
        try:
            return super().get_request()
        except OSError as exc:
            if exc.errno in (errno.EMFILE, errno.ENFILE):
                time.sleep(0.2)
            raise

    def verify_request(self, request, address):
        # Reserve before ThreadingHTTPServer starts a worker.
        with self.guard:
            if len(self.active) >= self.total_limit:
                return False
            if sum(ip == address[0] for ip in self.active.values()) >= self.per_address:
                return False
            self.active[request] = address[0]
            self.reading[request] = time.monotonic() + self.read_limit
            return True

    def shutdown_request(self, request):
        with self.guard:
            self.active.pop(request, None)
            self.reading.pop(request, None)
        super().shutdown_request(request)

    def input_complete(self, request):
        # Match allocation and bracket actions can take longer than input.
        with self.guard:
            return time.monotonic() < self.reading.pop(request, 0)

    def service_actions(self):
        now = time.monotonic()
        with self.guard:
            for request, deadline in list(self.reading.items()):
                if now >= deadline:
                    del self.reading[request]
                    try:
                        request.shutdown(socket.SHUT_RDWR)
                    except OSError:
                        pass


class Handler(BaseHTTPRequestHandler):
    timeout = 5

    def handle(self):
        try:
            super().handle()
        except ConnectionError:
            pass  # Client disconnected or the input deadline closed the socket.

    def log_message(self, *_):
        pass  # The Spectator app asks every 5 seconds; allocations are printed below.

    def send_json(self, status, body):
        encoded = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def do_GET(self):
        if not self.server.input_complete(self.connection):
            return
        if self.path == "/v1/health":
            self.send_json(200, {"ok": True})
        elif self.path == "/v1/matches":
            self.send_json(200, self.server.lobby.listing())
        else:
            self.send_json(404, {"error": "Unknown Endpoint"})

    def do_POST(self):
        try:
            if self.path != "/v1/matches":
                raise Refusal(404, "Unknown Endpoint")
            lobby = self.server.lobby
            event_auth = bool(lobby.event_key) and hmac.compare_digest(
                self.headers.get("Authorization", "").encode(), b"Bearer " + lobby.event_key)
            if self.headers.get_content_type() != "application/json":
                raise Refusal(415, "JSON Required")
            length = int(self.headers.get("Content-Length", "-1"))
            if not 0 < length <= 2048:
                raise Refusal(400, "Invalid Body Length")
            raw = self.rfile.read(length)
            if not self.server.input_complete(self.connection):
                return
            if len(raw) != length:
                raise Refusal(400, "Incomplete Body")
            body = json.loads(raw)
            if isinstance(body, dict) and {"event_match", "ranked_match"} & body.keys() and not event_auth:
                raise Refusal(403, "Event Key Required")
            if not event_auth:
                lobby.rate_limit(self.client_address[0])
            result = lobby.create(body)
            self.send_json(200, result)
            print("Allocated", result, flush=True)
        except Refusal as exc:
            self.send_json(exc.status, {"error": str(exc)})
            print("Refused", exc, flush=True)
        except (ValueError, RecursionError):
            self.send_json(400, {"error": "Invalid JSON Request"})
            print("Refused invalid request", flush=True)
        except (OSError, subprocess.SubprocessError):
            self.send_json(503, {"error": "Lobby Unavailable"})
            print("Refused unavailable service", flush=True)


if __name__ == "__main__":
    server = LimitedHTTPServer(("", int(os.environ.get("PORT", 7780))), Handler)
    server.lobby = Lobby(os.environ)
    server.serve_forever()
