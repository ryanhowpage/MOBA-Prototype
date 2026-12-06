#!/usr/bin/env python3
"""List game instances and allocate one systemd service per extra match."""
import json
import os
import subprocess
import threading
import time
from collections import deque
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

FIELDS = "port name phase players max_players spectators map team_size protocol build started_at".split()
MAP_SIZES = {"prime": 5, "spire": 5, "delta": 3}


class Refusal(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


class Lobby:
    def __init__(self, settings):
        self.default = int(settings.get("DEFAULT_PORT", 7777))
        first, last = map(int, settings.get("MATCH_PORTS", "7781-7796").split("-"))
        if not 7781 <= first <= last <= 7796:
            raise ValueError("Invalid match port range")
        self.ports = range(first, last + 1)
        self.cap = int(settings.get("MAX_MATCHES", 2))
        self.directory = Path(settings.get("STATUS_DIR", "/run/moba"))
        self.systemctl = [settings["SYSTEMCTL"]] if "SYSTEMCTL" in settings else ["sudo", "-n", "/usr/bin/systemctl"]
        self.create_lock = threading.Lock()
        self.rate_lock = threading.Lock()
        self.calls = {}

    def status(self, port):
        try:
            data = json.loads((self.directory / f"{port}.json").read_text())
            if data["port"] == port and 0 <= time.time() - data["updated"] <= 10:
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
        for number, match in enumerate(extras, 2):
            match["name"] = f"Match {number}"
        reusable = [m for m in extras if not self.draining(m["port"])]
        used_ports = {m["port"] for m in matches}
        free = any(p not in used_ports and not self.draining(p) for p in self.ports)
        return dict(build=default.get("build", ""), protocol=default.get("protocol", 0),
                    max_matches=self.cap, matches=matches,
                    can_create=bool(default and ((len(matches) < self.cap and free) or self.empty(reusable))))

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

    def create(self, body):
        if not isinstance(body, dict) or set(body) != {"map", "team_size"}:
            raise Refusal(400, "Expected map and team_size")
        map_id, size = body["map"], body["team_size"]
        if not isinstance(map_id, str) or type(size) is not int or not 1 <= size <= MAP_SIZES.get(map_id, 0):
            raise Refusal(400, "Invalid Map Or Team Size")
        with self.allocation():
            matches = self.listing()["matches"]
            if not any(m["port"] == self.default for m in matches):
                raise Refusal(503, "Default Match Unavailable")
            empty = self.empty([m for m in matches if m["port"] != self.default and not self.draining(m["port"])])
            if empty:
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
            number = next(n for n in range(2, len(matches) + 3) if f"Match {n}" not in names)
            name = f"Match {number}"
            env = self.directory / f"{port}.env"
            env.write_text(f"MAP={map_id}\nTEAM_SIZE={size}\nMATCH_NAME='{name}'\n")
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
        return subprocess.run([ctl, "is-active", "--quiet", f"moba-match@{port}"],
                              check=False, timeout=3).returncode == 0


class Handler(BaseHTTPRequestHandler):
    def send_json(self, status, body):
        encoded = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def do_GET(self):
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
            self.server.lobby.rate_limit(self.client_address[0])
            if self.headers.get_content_type() != "application/json":
                raise Refusal(415, "JSON Required")
            length = int(self.headers.get("Content-Length", "-1"))
            if not 0 < length <= 1024:
                raise Refusal(400, "Invalid Body Length")
            self.connection.settimeout(5)
            body = json.loads(self.rfile.read(length))
            result = self.server.lobby.create(body)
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
    server = ThreadingHTTPServer(("", int(os.environ.get("PORT", 7780))), Handler)
    server.lobby = Lobby(os.environ)
    server.serve_forever()
