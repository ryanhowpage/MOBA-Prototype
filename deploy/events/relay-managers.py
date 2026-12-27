#!/usr/bin/env python3
"""Manager Night's service: private codes, hidden team sheets, the league and its matches.

The contract is docs/events/manager-night.md and the guide is README-managers.md.
Two locks: `lock` guards the state and is never held during a network call.
`desk_lock` runs the desk's actions one at a time, and is always taken first.
"""
import hashlib
import hmac
import json
import logging
import math
import os
import re
import secrets
import socket
import tempfile
import threading
import time
from collections import deque
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

import manager_report
from manager_night import BUDGET, LEAGUE, ManagerNight, NightError, check_sheet, default_sheet

LOG = logging.getLogger("relay-managers")
STATIC = Path(__file__).resolve().parent / "static" / "managers"
ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
MATCH_ID = r"R[1-3][AB]|F[1-3]"
# A reply to a start request can be lost while the lobby is still starting the
# match. Wait this long before asking again, so one match never gets two servers.
SETTLE = 60
MISSING_AFTER = 30
REPLAY_AFTER, REPLAY_UNTIL = 60, 3600


class Error(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def age(stamp):
    return time.time() - datetime.fromisoformat(stamp).timestamp()


def require(data, key, typ=str):
    value = data.get(key)
    if type(value) is not typ or (typ is str and not value.strip()):
        raise Error(400, "Invalid " + key)
    return value


def read_json(raw):
    def invalid(_):
        raise ValueError("Invalid JSON number")
    return json.loads(raw, parse_constant=invalid)


def atomic_write(path, data):
    """Replaces a private file (0600) in one step."""
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False, encoding="utf-8") as f:
        tmp = Path(f.name)
        try:
            json.dump(data, f, ensure_ascii=False, allow_nan=False)
            f.flush()
            os.fsync(f.fileno())
        except BaseException:
            f.close()
            tmp.unlink(missing_ok=True)
            raise
    try:
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


def new_code(length=12):
    return "".join(secrets.choice(ALPHABET) for _ in range(length))


class Limiter:
    """Ten wrong keys from one address in ten minutes, then that address waits.

    Several managers can share one home address. A key that already worked
    there keeps working while the address waits, and a page that keeps sending
    the same old key counts as one wrong try.
    """
    WINDOW, LIMIT = 600, 10

    def __init__(self):
        self.lock = threading.Lock()
        self.wrong = {}
        self.good = {}

    def check(self, who, header, find):
        """`find(token)` returns the signed-in value or None. `who` is the address and the kind of key."""
        if not header.startswith("Bearer ") or not header[7:].strip():
            raise Error(401, "Authorization required")
        token = header[7:].strip().encode()
        mark = hashlib.sha256(token).digest()
        found = find(token)
        moment = time.monotonic()
        with self.lock:
            for key in list(self.wrong):
                self.wrong[key] = {m: t for m, t in self.wrong[key].items() if t > moment - self.WINDOW}
                if not self.wrong[key]:
                    del self.wrong[key]
            tries = self.wrong.get(who, {})
            if found is not None and mark in self.good.get(who, ()):
                return found
            if len(tries) >= self.LIMIT:
                raise Error(429, "Too many wrong codes from your address. Try again in 10 minutes.")
            if found is None:
                self.wrong.setdefault(who, {})[mark] = moment
                raise Error(401, "That code is not valid.")
            self.good.setdefault(who, set()).add(mark)
            return found


class Managers:
    def __init__(self, env):
        self.key = env.get("MANAGERS_ADMIN_KEY", "")
        if not self.key.strip():
            raise ValueError("MANAGERS_ADMIN_KEY is required")
        self.data = Path(env.get("MANAGERS_DATA", "/var/lib/moba/managers"))
        self.sheets = Path(env.get("SHEETS_DIR", "/var/lib/moba/sheets"))
        self.results = Path(env.get("RESULTS_DIR", "/var/lib/moba/results"))
        self.lobby = env.get("LOBBY_URL", "http://127.0.0.1:7780").rstrip("/")
        self.lobby_key = env.get("LOBBY_EVENT_KEY", "")
        self.host = env.get("EVENT_HOST", "localhost")
        self.replay_url = env.get("REPLAY_URL", f"http://{self.host}:7777").rstrip("/")
        self.replay_source = env.get("REPLAY_SOURCE", "http://127.0.0.1:7777").rstrip("/")
        self.lock = threading.RLock()
        self.desk_lock = threading.RLock()
        self.limiter = Limiter()
        self.retry = {}
        self.skipped = set()
        self.missing = {}
        self.server_seen = {}
        for folder in (self.data, self.data / "results", self.sheets):
            folder.mkdir(mode=0o700, parents=True, exist_ok=True)
        self.path = self.data / "state.json"
        self.audit_path = self.data / "audit.jsonl"
        self.state = self.night = None
        self.last_audited = None
        if self.audit_path.exists():
            with self.audit_path.open(encoding="utf-8") as f:
                last = deque(f, maxlen=1)
            if last:
                self.last_audited = read_json(last[0]).get("id")
        if self.path.exists():
            try:
                self.restore()
                self.check_state()
            except Exception as exc:
                raise ValueError("Corrupt managers state.json; restore a backup before starting") from exc
            self.flush_audit()

    # State

    def check_state(self):
        s = self.state
        for key in ("event", "name", "updated_at"):
            require(s, key)
        teams = {t["id"] for t in s["night"]["teams"]}
        for key in ("codes", "sheets", "ready", "starting", "games", "attempts", "processed", "issues"):
            require(s, key, dict)
        if set(s["codes"]) != teams or set(s["sheets"]) != teams or set(s["ready"]) != teams:
            raise ValueError("Teams do not match")
        for team in teams:
            require(s["codes"], team)
            require(s["ready"], team, bool)
            check_sheet(s["sheets"][team]["sheet"])
        for mid, game in list(s["starting"].items()) + list(s["games"].items()):
            for key in ("password", "admin_password"):
                require(game, key)
            require(game, "attempt", int)
            if set(game["sheets"]) != set(self.night.match(mid)["teams"]):
                raise ValueError("Locked sheets do not match")
            for sheet in game["sheets"].values():
                check_sheet(sheet)
        for m in self.night.matches():
            if m["status"] == "live" and m["id"] not in s["games"]:
                raise ValueError("A live match has no lobby")
        for game in s["games"].values():
            require(game, "port", int)
        self.admin_view()
        for team in teams:
            self.manager_view(team)

    def restore(self):
        """Back to what is on disk, after a change that failed halfway."""
        if self.path.exists():
            self.state = read_json(self.path.read_bytes())
            self.night = ManagerNight.from_state(self.state["night"])
        else:
            self.state = self.night = None

    def flush_audit(self):
        entry = self.state.get("last_audit")
        if entry and self.last_audited != entry["id"]:
            fd = os.open(self.audit_path, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o600)
            with os.fdopen(fd, "a", encoding="utf-8") as f:
                f.write(json.dumps(entry) + "\n")
                f.flush()
                os.fsync(f.fileno())
            self.last_audited = entry["id"]

    def save(self, action, **fields):
        """Saves a change everybody may know about."""
        self.flush_audit()
        self.state["updated_at"] = now()
        self.state["last_audit"] = dict(id=secrets.token_hex(8), at=self.state["updated_at"], action=action, **fields)
        self.save_quietly()
        self.flush_audit()

    def save_quietly(self):
        """Saves without a trace in the audit log or the public time stamp.
        That a manager saved a sheet is hidden too."""
        self.state["night"] = self.night.to_state()
        atomic_write(self.path, self.state)

    def need_night(self):
        if not self.night:
            raise Error(409, "Create the night first.")

    def team(self, tid):
        return next(t for t in self.state["night"]["teams"] if t["id"] == tid)

    def names(self, m):
        return [self.team(t)["name"] for t in m["teams"]]

    def locked(self, team):
        """True from the moment a match takes the team's sheet until that match ends."""
        return any(team in self.night.match(mid)["teams"] for mid in self.state["starting"]) or \
            any(m["status"] == "live" and team in m["teams"] for m in self.night.matches())

    def unready(self, m):
        """Each game needs a new Ready."""
        for team in m["teams"]:
            if not self.locked(team):
                self.state["ready"][team] = False

    # Who is asking

    def admin(self, ip, header):
        self.limiter.check((ip, "admin"), header,
                           lambda token: True if hmac.compare_digest(token, self.key.strip().encode()) else None)

    def manager(self, ip, header):
        with self.lock:
            codes = dict(self.state["codes"]) if self.state else {}

        def find(token):
            found = None
            for team, code in codes.items():  # Always compares every code.
                if hmac.compare_digest(token, code.encode()):
                    found = team
            return found
        return self.limiter.check((ip, "manager"), header, find)

    # Managers

    def manager_save(self, team, body, sheet_too):
        with self.lock:
            if self.locked(team):
                raise Error(409, "Your team is locked until this match ends.")
            if "ready" in body or not sheet_too:
                require(body, "ready", bool)
            if sheet_too:
                try:
                    clean = check_sheet(body.get("sheet"), manager_report.voyager_names())
                except NightError as exc:
                    raise Error(400, str(exc)) from exc
            try:
                changed = body.get("ready", self.state["ready"][team]) != self.state["ready"][team]
                if sheet_too:
                    self.state["sheets"][team] = dict(sheet=clean, saved_at=now())
                if changed:
                    self.state["ready"][team] = body["ready"]
                    self.save("ready", team=team, ready=body["ready"])
                elif sheet_too:
                    self.save_quietly()
            except Exception:
                self.restore()
                raise
            return dict(self.manager_view(team), ok=True)

    # The desk

    def action(self, name, body):
        with self.desk_lock:
            if name == "start":
                self.start(body)
                return {"ok": True}
            with self.lock:
                try:
                    if self.state:
                        self.flush_audit()
                    getattr(self, "desk_" + name)(body)
                except Exception:
                    self.restore()
                    raise
            return {"ok": True}

    def desk_create(self, body):
        event, name = require(body, "event").strip(), require(body, "name").strip()
        rows = require(body, "teams", list)
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,30}", event):
            raise Error(400, "The event ID can only use letters, numbers, _ and -, up to 30 characters.")
        if len(name) > 40 or not name.isprintable():
            raise Error(400, "The night's name is too long. The limit is 40 characters.")
        if self.night and self.night.phase() not in ("setup", "done") or self.state and self.state["starting"]:
            raise Error(409, "This night has already started. Finish it before you create another.")
        teams = []
        for i, row in enumerate(rows):
            if not isinstance(row, dict):
                raise Error(400, "Each team needs a name and a manager.")
            # One space between words, as the match server writes a team's name.
            team, manager = (" ".join(str(row.get(k) or "").split()) for k in ("name", "manager"))
            if not re.fullmatch(r"[A-Za-z0-9 ._'&-]{1,20}", team):
                raise Error(400, f"Team {i + 1} needs a name of 1 to 20 letters, numbers, spaces and . _ ' & -")
            if not 1 <= len(manager) <= 24 or not manager.isprintable():
                raise Error(400, f"{team} needs a manager's name of 1 to 24 characters.")
            teams.append({"id": f"t{i + 1}", "name": team, "manager": manager})
        try:
            night = ManagerNight(teams)
        except NightError as exc:
            raise Error(400, str(exc)) from exc
        for path, data in self.result_files():
            if str(data.get("event_match")).startswith(event + ":"):
                raise Error(409, f"There are already results for {event}. Choose another event ID, such as {event}-2.")
        # Fixing a typo before the first match keeps the codes and sheets of
        # every team whose name didn't change.
        old = {}
        if self.night and self.night.phase() == "setup" and self.state["event"] == event:
            old = {t["name"]: t["id"] for t in self.state["night"]["teams"]}
        elif self.state:
            for path in self.sheets.glob(self.state["event"] + "-*.json"):
                path.unlink(missing_ok=True)
        state = dict(event=event, name=name, codes={}, sheets={}, ready={}, starting={}, games={}, attempts={},
                     processed={}, issues={}, last_audit=(self.state or {}).get("last_audit"))
        for slot, team in enumerate(teams):
            tid, was = team["id"], old.get(team["name"])
            state["codes"][tid] = self.state["codes"][was] if was else new_code()
            state["sheets"][tid] = self.state["sheets"][was] if was else dict(sheet=default_sheet(slot), saved_at=None)
            state["ready"][tid] = self.state["ready"][was] if was else False
        self.state, self.night = state, night
        self.save("create", event=event)
        self.retry.clear()
        self.skipped.clear()
        self.missing.clear()
        self.server_seen.clear()

    def desk_code(self, body):
        self.need_night()
        team = require(body, "team")
        if team not in self.state["codes"]:
            raise Error(400, "Unknown team.")
        self.state["codes"][team] = new_code()
        self.save("code", team=team)

    def desk_void(self, body):
        self.need_night()
        mid, reason = require(body, "match"), require(body, "reason").strip()[:200]
        m = self.night.match(mid)
        if m["status"] == "ready" and mid in self.state["starting"]:
            del self.state["starting"][mid]  # Never confirmed, so the league doesn't know about it.
        else:
            self.night.void(mid, reason)
        # The next start gets a new tag, so a voided server that is still
        # running can't score. Its sheets are dropped here unseen.
        self.state["games"].pop(mid, None)
        self.unready(m)
        self.save("void", match=mid, reason=reason)

    def desk_award(self, body):
        self.need_night()
        mid, winner, reason = require(body, "match"), require(body, "winner"), require(body, "reason").strip()[:200]
        m = self.night.match(mid)
        self.night.award(mid, winner, reason)
        self.state["starting"].pop(mid, None)
        self.unready(m)
        self.save("award", match=mid, winner=winner, reason=reason)

    # Starting matches

    def tag(self, mid, attempt):
        """What the match server writes in its result. Attempts after the first carry their number."""
        return f"{self.state['event']}:{mid}" + (f":{attempt}" if attempt > 1 else "")

    def start(self, body):
        """Locks the sheets of every match asked for in one step, then starts them one by one."""
        if not self.lobby_key:
            raise Error(503, "LOBBY_EVENT_KEY is required to start matches.")
        with self.lock:
            self.need_night()
            ready = [m for m in self.night.matches() if m["status"] == "ready"]
            if "match" in body:
                mid = require(body, "match")
                if self.night.match(mid)["status"] != "ready":
                    raise Error(409, f"{mid} is not ready to start.")
                ready = [m for m in ready if m["id"] == mid]
            elif "round" in body:
                rnd = require(body, "round", int)
                ready = [m for m in ready if m["stage"] == "league" and m["round"] == rnd]
                if not ready:
                    raise Error(409, f"Round {rnd} has no match ready to start.")
            elif body.get("final") is True:
                ready = [m for m in ready if m["stage"] == "final"]
                if not ready:
                    raise Error(409, "The final has no game ready to start.")
            else:
                raise Error(400, "Choose a match, a round or the final.")
            try:
                fresh = [m for m in ready if m["id"] not in self.state["starting"]]
                for m in fresh:
                    mid = m["id"]
                    attempt = self.state["attempts"].get(mid, 0) + 1
                    self.state["attempts"][mid] = attempt
                    self.state["starting"][mid] = dict(
                        attempt=attempt, password=new_code(8), admin_password=new_code(8), sent=None,
                        sheets={t: self.state["sheets"][t]["sheet"] for t in m["teams"]})
                if fresh:
                    self.save("lock", matches=[m["id"] for m in fresh])
            except Exception:
                self.restore()
                raise
        failed = []
        for m in ready:
            try:
                self.launch(m["id"])
            except Error as exc:
                failed.append(exc)
        if failed:
            raise Error(failed[0].status, " ".join(dict.fromkeys(str(exc) for exc in failed)))

    def release(self, mid, reuse, detail):
        """The match certainly didn't start: unlock both teams."""
        with self.lock:
            entry = self.state["starting"].pop(mid, None)
            if entry and reuse:
                self.state["attempts"][mid] = entry["attempt"] - 1
            try:
                self.save("start_failed", match=mid)
            except Exception:
                self.restore()
                raise
        raise detail

    def launch(self, mid):
        with self.lock:
            # A copy: another request may reload the state while the lobby answers.
            entry = dict(self.state["starting"].get(mid) or {})
            if not entry:
                return  # Its result has arrived since.
            m = self.night.match(mid)
            tag = self.tag(mid, entry["attempt"])
            name = f"{self.state['event']}-{mid}-{entry['attempt']}"
            used = [self.night.used(t, m["stage"], skip=mid) for t in m["teams"]]
            teams = dict(zip(self.names(m), (entry["sheets"][t] for t in m["teams"])))
            fields = dict(map="prime", team_size=5, series=1, tournament=True, fearless=True,
                          team_names=self.names(m), first_team=m["first_team"], password=entry["password"],
                          admin_password=entry["admin_password"], event_match=tag, team_sheets=name)
            if any(used):
                fields["used_voyagers"] = used
        info = None
        if entry["sent"]:
            # The last request may have worked without its reply reaching us.
            found = [r for r in self.listed() if r.get("event_match") == tag]
            if len(found) > 1:
                raise Error(409, f"{mid} has more than one server. Void it, then start it again.")
            wait = SETTLE - abs(time.time() - entry["sent"])
            if not found and wait > 0:
                raise Error(409, f"The last try to start {mid} may still be working. "
                                 f"Wait {math.ceil(wait)} seconds, then start it again.")
            info = found[0] if found else None
        if info is None:
            try:
                atomic_write(self.sheets / (name + ".json"), {"version": 1, "teams": teams})
                with self.lock:
                    if mid not in self.state["starting"]:
                        return
                    self.state["starting"][mid]["sent"] = time.time()
                    self.save_quietly()
            except OSError:
                LOG.error("Cannot write the match file for %s", mid)
                self.release(mid, True, Error(503, f"The team sheets for {mid} can't be saved on the server."))
        try:
            if info is None:
                req = Request(self.lobby + "/v1/matches", json.dumps(fields).encode(),
                              {"Authorization": "Bearer " + self.lobby_key, "Content-Type": "application/json"})
                with urlopen(req, timeout=90) as resp:
                    info = read_json(resp.read(65536))
            port = info["port"]
            if type(port) is not int or not 0 < port <= 65535:
                raise ValueError("Invalid port")
        except HTTPError as exc:
            try:
                detail = str(read_json(exc.read(4096))["error"])[:200]
            except (KeyError, TypeError, ValueError):
                detail = "The lobby service refused the match."
            finally:
                exc.close()
            for secret in (self.key, self.lobby_key, entry["password"], entry["admin_password"]):
                detail = detail.replace(secret, "[redacted]")
            self.release(mid, exc.code < 500, Error(502, f"{mid}: {detail}"))
        except (OSError, ValueError, KeyError, TypeError) as exc:
            if isinstance(exc, URLError) and isinstance(exc.reason, ConnectionRefusedError):
                self.release(mid, True, Error(502, "The lobby service is not running."))
            raise Error(502, f"No answer about {mid} from the lobby service. Its sheets stay locked. "
                             "Start it again in a minute.") from exc
        with self.lock:
            if mid in self.state["starting"]:  # Its result may have arrived first.
                try:
                    self.confirm(mid, port, info.get("name"))
                    self.save("start", match=mid)
                except Exception:
                    self.restore()
                    raise

    def confirm(self, mid, port, name):
        """A server has the match: it is live."""
        entry = self.state["starting"].pop(mid)
        entry.pop("sent")
        self.night.mark_started(mid)
        self.state["games"][mid] = dict(entry, port=port, lobby_name=str(name or mid), started_at=now(),
                                        file=None, finished_at=None, replay="")
        self.missing.pop(mid, None)

    def listed(self):
        """The lobby service's running matches."""
        try:
            with urlopen(self.lobby + "/v1/matches", timeout=10) as resp:
                rows = read_json(resp.read(1 << 20))["matches"]
            return [r for r in rows if isinstance(r, dict)]
        except (OSError, ValueError, KeyError, TypeError) as exc:
            raise Error(502, "The lobby service doesn't answer. Try again in a moment.") from exc

    # Results

    def result_files(self):
        for path in sorted(self.results.glob("match_*.json")):
            try:
                data = read_json(path.read_bytes())
            except (OSError, ValueError, RecursionError):
                continue
            if isinstance(data, dict):
                yield path, data

    def parse(self, m, data):
        """A result file as the league counts it, in the match's side order whichever way round it was played."""
        names = self.names(m)
        rows = require(data, "teams", list)
        if len(rows) != 2 or not all(isinstance(r, dict) for r in rows) or \
                sorted(str(r.get("name")) for r in rows) != sorted(names) or \
                sorted(str(r.get("team")) for r in rows) != ["0", "1"]:
            raise Error(409, "The result's team names don't match this match.")
        by_name = {r["name"]: r for r in rows}
        winner = next((r["name"] for r in rows if r["team"] == data.get("winner")), None)
        if type(data.get("winner")) is not int or data.get("winner_name") != winner:
            raise Error(409, "The result's winner doesn't match its team name.")
        kills, voyagers = [], []
        for name in names:
            players = by_name[name].get("players", [])
            if not isinstance(players, list) or not all(isinstance(p, dict) for p in players):
                raise Error(409, "The result's players can't be read.")
            count = [p.get("kills", 0) for p in players]
            if not all(type(n) in (int, float) and n >= 0 and n == int(n) for n in count):
                raise Error(409, "The result's kills can't be read.")
            kills.append(int(sum(count)))
            picks = [re.fullmatch(r"res://data/([a-z0-9_]{1,40})\.tres", str(p.get("champion"))) for p in players]
            voyagers.append(list(dict.fromkeys(p[1] for p in picks if p)))
        return dict(winner=m["teams"][names.index(winner)], duration=data.get("duration_seconds"),
                    decided_by=data.get("decided_by"), kills=kills, voyagers=voyagers)

    def ingest(self, path, data):
        key, tag = path.name, data["event_match"]
        found = re.fullmatch(f"({MATCH_ID})(?::([0-9]{{1,4}}))?", tag[len(self.state["event"]) + 1:])
        mid = found and found[1]
        if not mid or mid not in [m["id"] for m in self.night.matches()]:
            raise Error(409, "This night has no match with the result's tag.")
        attempt = int(found[2] or 1)
        current = self.state["games"].get(mid) or self.state["starting"].get(mid)
        if not current or current["attempt"] != attempt:
            raise Error(409, f"This result is from a game of {mid} that was thrown out, so it doesn't count.")
        m = self.night.match(mid)
        if m["status"] == "done":
            raise Error(409, f"{mid} was already decided, so this result doesn't count.")
        if mid in self.state["starting"]:
            # The service stopped before it heard that the match had started.
            result = self.parse(m, data)
            self.confirm(mid, 0, None)
        else:
            result = self.parse(m, data)
        self.night.record_result(mid, result)
        replay = data.get("replay")
        kept = {k: data[k] for k in manager_report.RESULT_KEYS if k in data}
        atomic_write(self.report_path(mid, attempt), kept)
        self.state["games"][mid].update(file=key, finished_at=now(), replay=self.replay_link(replay))
        self.state["processed"][key] = mid
        self.state["issues"].pop(key, None)
        self.unready(m)
        self.save("result", match=mid, file=key)

    def report_path(self, mid, attempt):
        return self.data / "results" / f"{self.state['event']}-{mid}-{attempt}.json"

    def issue(self, key, status, detail):
        entry = {"file": key, "status": status, "error": detail}
        if self.state["issues"].get(key) != entry:
            self.state["issues"][key] = entry
            self.save("issue", file=key)
            LOG.warning("%s: %s", status, key)

    def scan(self):
        with self.lock:
            if not self.night:
                return
            prefix = self.state["event"] + ":"
            for path in sorted(self.results.glob("match_*.json")):
                key = path.name
                broken = self.state["issues"].get(key, {}).get("status") == "Unreadable result"
                if key in self.skipped or key in self.state["processed"] or (key in self.state["issues"] and not broken):
                    continue
                try:
                    data = read_json(path.read_bytes())
                    if not isinstance(data, dict):
                        raise ValueError("Invalid result object")
                except (ValueError, OSError, RecursionError):
                    if time.monotonic() - self.retry.setdefault(key, time.monotonic()) >= 60:
                        self.issue(key, "Unreadable result", "This result file can't be read.")
                    continue
                self.retry.pop(key, None)
                tag = data.get("event_match")
                if not isinstance(tag, str) or not tag.startswith(prefix) or data.get("decided_by") == "remake":
                    self.skipped.add(key)
                    if broken:
                        del self.state["issues"][key]
                        self.save_quietly()
                    continue
                try:
                    self.ingest(path, data)
                except OSError:
                    self.restore()
                    raise
                except (Error, NightError, TypeError, KeyError, ValueError, OverflowError) as exc:
                    self.restore()
                    known = isinstance(exc, (Error, NightError))
                    self.issue(key, "Unmatched result", str(exc) if known else "This result file has invalid data.")

    def watch_servers(self):
        """Notices a live match whose server is gone, for the desk."""
        with self.lock:
            live = {m["id"]: self.tag(m["id"], self.state["games"][m["id"]]["attempt"])
                    for m in self.night.matches() if m["status"] == "live"} if self.night else {}
        if not live:
            return
        try:
            tags = {r.get("event_match") for r in self.listed()}
        except Error:
            self.server_seen = {}
            return
        moment = time.monotonic()
        seen = {}
        for mid, tag in live.items():
            if tag in tags:
                self.missing.pop(mid, None)
                seen[mid] = "up"
            elif moment - self.missing.setdefault(mid, moment) >= MISSING_AFTER:
                seen[mid] = "gone"
        self.server_seen = seen

    # Replays

    def replay_link(self, name):
        if self.replay_url and isinstance(name, str) and re.fullmatch(r"replay_[A-Za-z0-9_-]+\.rrep", name):
            return f"{self.replay_url}/replays/{name}"
        return ""

    def find_replays(self):
        """The box's default match shares every match's replay (net/replay_share.gd).
        A file's name has its start time and port, and its header has the teams."""
        with self.lock:
            if not self.night or not self.replay_url or not self.replay_source:
                return
            wanted = {}
            for mid, game in self.state["games"].items():
                if game["file"] and not game["replay"] and REPLAY_AFTER <= age(game["finished_at"]) <= REPLAY_UNTIL:
                    wanted[mid] = (dict(game), self.names(self.night.match(mid)))
        if not wanted:
            return
        try:
            with urlopen(self.replay_source + "/replays", timeout=5) as resp:
                rows = read_json(resp.read(1 << 22))
        except (OSError, ValueError):
            return
        for mid, (game, names) in wanted.items():
            # The replay starts after the draft, so always after the lobby did.
            since = datetime.fromisoformat(game["started_at"]).strftime("%Y-%m-%dT%H-%M-%S")
            until = datetime.fromisoformat(game["finished_at"]).strftime("%Y-%m-%dT%H-%M-%S")
            found = []
            for row in rows if isinstance(rows, list) else []:
                name = row.get("name") if isinstance(row, dict) else None
                stamp = re.fullmatch(r"replay_([0-9T-]{19})_prime-([0-9]+)(?:-[0-9]+)?\.rrep", str(name))
                if stamp and int(stamp[2]) == game["port"] and since <= stamp[1] <= until and \
                        row.get("team_names") == names:
                    found.append(name)
            if not found:
                continue
            with self.lock:
                current = self.state["games"].get(mid)
                if current and current["attempt"] == game["attempt"] and current["file"] == game["file"]:
                    current["replay"] = self.replay_link(max(found))
                    self.save("replay", match=mid)

    # Views

    def row(self, m):
        game = self.state["games"].get(m["id"], {})
        out = {k: m[k] for k in ("id", "stage", "round", "teams", "status", "winner", "kills", "duration",
                                 "decided_by", "voyagers")}
        out["replay"] = game.get("replay", "") if m["status"] == "done" else ""
        return out

    def view(self):
        if not self.night:
            return dict(event="", name="", phase="setup", round=1, updated_at=None, teams=[], matches=[], standings=[],
                        champion=None)
        s = self.state
        return dict(event=s["event"], name=s["name"], phase=self.night.phase(), round=self.night.round(),
                    updated_at=s["updated_at"],
                    teams=[{k: t[k] for k in ("id", "name", "manager")} | {"ready": s["ready"][t["id"]]}
                           for t in s["night"]["teams"]],
                    matches=[self.row(m) for m in self.night.matches()],
                    standings=self.night.standings(), champion=self.night.champion())

    def manager_view(self, team):
        s = self.state
        saved = s["sheets"][team]
        m = self.night.next_match(team)
        live = None
        if m and m["status"] == "live":
            game = s["games"][m["id"]]
            if game["port"]:
                live = dict(match=m["id"], connect=f"{self.host}:{game['port']}", password=game["password"])
        me = dict(team=team, sheet=saved["sheet"], saved_at=saved["saved_at"], ready=s["ready"][team],
                  locked=self.locked(team), next=self.row(m) if m else None, used=self.night.used(team), live=live,
                  budget=BUDGET, reports=[g["id"] for g in self.night.matches() if self.has_report(team, g)])
        return dict(self.view(), me=me)

    def has_report(self, team, m):
        """Only a finished match that really started has locked sheets to show."""
        return m["status"] == "done" and team in m["teams"] and m["id"] in self.state["games"]

    def admin_view(self):
        """Never sheets, and never a hint that one was saved."""
        view = self.view()
        view.update(issues=[], audit=[])
        if not self.night:
            return view
        s = self.state
        for team in view["teams"]:
            team["code"] = s["codes"][team["id"]]
        for row in view["matches"]:
            mid = row["id"]
            m, game = self.night.match(mid), s["games"].get(mid, {})
            port = game.get("port")
            row.update(first_team=m["first_team"], reason=m["reason"], starting=mid in s["starting"],
                       attempt=(game or s["starting"].get(mid) or {}).get("attempt"),
                       connect=f"{self.host}:{port}" if port else None, password=game.get("password"),
                       admin_password=game.get("admin_password"), started_at=game.get("started_at"),
                       file=game.get("file"), server=self.server_seen.get(mid) if row["status"] == "live" else None)
        view["issues"] = list(s["issues"].values())
        if self.audit_path.exists():
            with self.audit_path.open(encoding="utf-8") as f:
                view["audit"] = [read_json(line) for line in deque(f, maxlen=100)]
        return view

    def report(self, team, mid):
        with self.lock:
            m = next((m for m in self.night.matches() if m["id"] == mid), None)
            if not m or not self.has_report(team, m):
                raise Error(404, "You have no report for this match.")
            game = self.state["games"][mid]
            names = self.names(m)
            sheets = {name: game["sheets"][t] for name, t in zip(names, m["teams"])}
            name, replay = self.team(team)["name"], game["replay"]
            winner = self.team(m["winner"])["name"]
            path = self.report_path(mid, game["attempt"])
        # Without a readable log (an awarded match), the result alone.
        plain = dict(map="prime", team_size=5, winner=names.index(winner), winner_name=winner,
                     duration_seconds=m["duration"], decided_by=m["decided_by"],
                     teams=[dict(team=i, name=n, players=[]) for i, n in enumerate(names)])
        result = plain
        if m["decided_by"] != "award":
            try:
                result = read_json(path.read_bytes())
            except (OSError, ValueError):
                LOG.error("The saved result of %s can't be read", mid)
        for data in (result, {k: v for k, v in result.items() if k != "managers"}, plain):
            try:
                side = next(r["team"] for r in data["teams"] if r["name"] == name)
                built = manager_report.build(data, sheets, side)
                break
            except Exception:
                LOG.error("The report of %s failed; trying with less", mid)
        else:
            raise Error(503, "This report can't be made.")
        return dict(built, match=mid, replay=replay)


ACTIONS = {"create", "start", "void", "award", "code"}
PAGES = {"/": "index.html", "/desk": "desk.html"}
MIME = {".html": "text/html; charset=utf-8", ".css": "text/css; charset=utf-8",
        ".js": "text/javascript; charset=utf-8", ".json": "application/json; charset=utf-8",
        ".webp": "image/webp", ".woff2": "font/woff2"}
CSP = ("default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; "
       "font-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")


class Server(ThreadingHTTPServer):
    """Turns extra connections away, so one visitor can't use up the box the matches run on."""
    TOTAL, EACH = 96, 32  # Managers can share an address, and a page loads several files at once.

    def __init__(self, *args):
        self.open = {}
        self.count_lock = threading.Lock()
        super().__init__(*args)

    def process_request(self, request, address):
        with self.count_lock:
            full = self.open.get(address[0], 0) >= self.EACH or sum(self.open.values()) >= self.TOTAL
            if not full:
                self.open[address[0]] = self.open.get(address[0], 0) + 1
        if full:
            self.shutdown_request(request)
            return
        try:
            super().process_request(request, address)
        except Exception:
            self.closed(address)
            raise

    def process_request_thread(self, request, address):
        try:
            super().process_request_thread(request, address)
        finally:
            self.closed(address)

    def closed(self, address):
        with self.count_lock:
            self.open[address[0]] -= 1
            if not self.open[address[0]]:
                del self.open[address[0]]


class Handler(BaseHTTPRequestHandler):
    timeout = 20  # A connection that sends nothing doesn't hold a thread.
    READ_LIMIT = 30  # Nor does one that sends its request a byte at a time.

    def setup(self):
        super().setup()
        self.reading = threading.Timer(self.READ_LIMIT, self.cut)
        self.reading.daemon = True
        self.reading.start()

    def finish(self):
        self.reading.cancel()
        super().finish()

    def cut(self):
        try:
            self.connection.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass  # It closed by itself.

    def log_message(self, *_):
        pass  # Never put headers, query strings, or request bodies into access logs.

    def send(self, status, raw, content_type, cache="no-store"):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", cache)
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy", CSP)
        self.end_headers()
        self.wfile.write(raw)

    def static(self, path):
        if path in PAGES:
            name = PAGES[path]
        else:
            name = path.removeprefix("/static/")
            # Plain names only: no dot files, no "..", no percent escapes.
            if not path.startswith("/static/") or \
                    not re.fullmatch(r"(?:[A-Za-z0-9_-]+/)*[A-Za-z0-9_-][A-Za-z0-9_.-]*\.(?:css|js|json|webp|woff2)", name):
                raise Error(404, "Unknown endpoint")
        file = (STATIC / name).resolve()
        if not file.is_relative_to(STATIC.resolve()) or not file.is_file():
            raise Error(404, "Static page unavailable")
        cache = "max-age=86400" if file.suffix in (".webp", ".woff2") else "no-cache"
        self.send(200, file.read_bytes(), MIME[file.suffix], cache)

    def body(self, limit):
        size = self.headers.get("Content-Length", "0")
        if not size.isdecimal() or self.headers.get("Transfer-Encoding"):
            raise Error(400, "Invalid body length")
        size = int(size)
        if size > limit:
            raise Error(413, "Request body is too large")
        if self.headers.get_content_type() != "application/json":
            raise Error(415, "Expected application/json")
        raw = self.rfile.read(size)
        self.reading.cancel()  # Starting a match can take longer than sending the request.
        if len(raw) != size:
            raise Error(400, "The request was cut off.")
        data = read_json(raw)
        if not isinstance(data, dict):
            raise Error(400, "Expected a JSON object")
        return data

    def handle_api(self, post):
        path = urlsplit(self.path).path
        app = self.server.app
        ip, header = self.client_address[0], self.headers.get("Authorization", "")
        try:
            if path.startswith("/v1/admin/"):
                app.admin(ip, header)
                action = path.removeprefix("/v1/admin/")
                if post and action in ACTIONS:
                    result = app.action(action, self.body(16384 if action == "create" else 4096))
                elif not post and action == "night":
                    with app.lock:
                        result = app.admin_view()
                else:
                    raise Error(404, "Unknown endpoint")
            elif path == "/v1/manager" or path.startswith("/v1/manager/"):
                action = path.removeprefix("/v1/manager").removeprefix("/")
                report = re.fullmatch(f"report/({MATCH_ID})", action)
                app.manager(ip, header)  # Before reading anything from a stranger.
                data = self.body(16384) if post else None
                with app.lock:
                    # Checked again in one step with the answer: the code may
                    # have been replaced while the body arrived.
                    team = app.manager(ip, header)
                    if post and action in ("sheet", "ready"):
                        result = app.manager_save(team, data, action == "sheet")
                    elif not post and not action:
                        result = app.manager_view(team)
                    elif not post and report:
                        result = app.report(team, report[1])
                    else:
                        raise Error(404, "Unknown endpoint")
            elif post:
                raise Error(404, "Unknown endpoint")
            elif path == "/v1/health":
                result = {"ok": True}
            elif path == "/v1/night":
                with app.lock:
                    result = app.view()
            else:
                self.static(path)
                return
            status = 200
        except Error as exc:
            status, result = exc.status, {"error": str(exc)}
        except NightError as exc:
            status, result = 409, {"error": str(exc)}
        except TimeoutError:
            self.close_connection = True
            return
        except (ValueError, TypeError, KeyError, IndexError, RecursionError):
            status, result = 400, {"error": "Invalid request data"}
        except OSError:
            LOG.error("Storage operation failed")
            status, result = 503, {"error": "The server can't save right now. Try again in a moment."}
        self.send(status, json.dumps(result).encode(), "application/json; charset=utf-8")

    def do_GET(self):
        self.reading.cancel()
        self.handle_api(False)

    def do_POST(self):
        self.handle_api(True)


def scan_loop(app, stop, every=5):
    while not stop.wait(every):
        for job in (app.scan, app.watch_servers, app.find_replays):
            try:
                job()
            except Exception:
                LOG.error("%s failed; retrying", job.__name__)


def main():
    logging.basicConfig(level=logging.INFO)
    app = Managers(os.environ)
    stop = threading.Event()
    with Server(("", int(os.getenv("MANAGERS_PORT", "7797"))), Handler) as server:
        server.app = app
        thread = threading.Thread(target=scan_loop, args=(app, stop), daemon=True)
        thread.start()
        try:
            server.serve_forever()
        finally:
            stop.set()
            thread.join()


if __name__ == "__main__":
    main()
