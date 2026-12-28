#!/usr/bin/env python3
"""Event-box bracket service. Run alongside the tournament lobby directory."""
import errno
import hmac
import ipaddress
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
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo

from delta_cup import DeltaCup, EventError

LOG = logging.getLogger("relay-bracket")
STATIC = Path(__file__).resolve().parent / "static"
ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
STANDING = ("team", "name", "tricode", "place", "points", "rounds", "firsts", "cores", "survived", "tied", "final_place")


class Error(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def auth_address(peer, forwarded):
    if forwarded and ipaddress.ip_address(peer).is_loopback:
        try:
            return str(ipaddress.ip_address(forwarded.rsplit(",", 1)[-1].strip()))
        except ValueError:
            pass
    return peer


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def require(data, key, typ=str):
    value = data.get(key)
    if type(value) is not typ or (typ is str and not value.strip()):
        raise Error(400, "Invalid " + key)
    return value


def number(value, label):
    if type(value) not in (int, float) or not math.isfinite(value) or value < 0:
        raise Error(400, "Invalid " + label)
    return value


def start_time(value):
    """A match's planned start as UTC, from an ISO time that names its zone."""
    try:
        at = datetime.fromisoformat(value.replace("Z", "+00:00"))
        if at.tzinfo is None or not 2020 <= at.year <= 2100:  # A mistyped year.
            raise ValueError
        return at.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    except (AttributeError, ValueError, OverflowError) as exc:
        raise Error(400, "A start time needs a date from 2020 to 2100, a time and a time zone") from exc


def read_json(raw):
    def invalid(_):
        raise ValueError("Invalid JSON number")
    return json.loads(raw, parse_constant=invalid)


def atomic_write(path, data):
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


class Bracket:
    def __init__(self, env):
        self.key = env.get("BRACKET_ADMIN_KEY", "")
        if not self.key.strip():
            raise ValueError("BRACKET_ADMIN_KEY is required")
        # Lets casters read match addresses and player passwords, nothing else.
        self.caster_key = env.get("CASTER_KEY", "").strip()
        if self.caster_key and hmac.compare_digest(self.caster_key.encode(), self.key.strip().encode()):
            raise ValueError("CASTER_KEY must differ from BRACKET_ADMIN_KEY")
        self.data = Path(env.get("BRACKET_DATA", "/var/lib/moba/bracket"))
        self.results = Path(env.get("RESULTS_DIR", "/var/lib/moba/results"))
        self.lobby = env.get("LOBBY_URL", "http://127.0.0.1:7780").rstrip("/")
        self.lobby_key = env.get("LOBBY_EVENT_KEY", "")
        self.host = env.get("EVENT_HOST", "localhost")
        self.delay = int(env.get("SPECTATOR_DELAY", 0))
        self.teams_url = env.get("TEAMS_URL", "")
        self.zone = ZoneInfo(env.get("EVENT_ZONE", "").strip() or "America/New_York")
        self.subtitle = env.get("BROADCAST_SUBTITLE", "").strip()
        self.origins = set(re.split(r"[,\s]+", env.get("BRACKET_ORIGINS", "").strip()))
        self.origins.discard("")
        self.lock = threading.RLock()
        self.auth_lock = threading.Lock()
        self.failures = {}
        self.retry = {}
        self.voyager_games = {}
        self.data.mkdir(parents=True, exist_ok=True)
        self.path = self.data / "state.json"
        self.audit_path = self.data / "audit.jsonl"
        self.state = self.cup = None
        self.last_audited = None
        if self.audit_path.exists():
            with self.audit_path.open(encoding="utf-8") as f:
                last = deque(f, maxlen=1)
            if last:
                self.last_audited = read_json(last[0]).get("id")
        if self.path.exists():
            try:
                state = read_json(self.path.read_bytes())
                for key in ("event", "name", "updated_at"):
                    require(state, key)
                for key in ("lobbies", "selections", "issues", "processed"):
                    require(state, key, dict)
                require(state, "teams", list)
                require(state, "manual", int)
                self.cup = DeltaCup.from_state(state["cup"])
                self.state = state
                self.view(admin=True)
                for lobby in state["lobbies"].values():
                    require(lobby, "port", int)
                    for k in ("password", "admin_password", "name", "created_at"):
                        require(lobby, k)
                    require(lobby, "live", bool)
            except Exception as exc:
                raise ValueError("Corrupt bracket state.json; restore a backup before starting") from exc
            self.flush_audit()

    def authorize(self, ip, header, caster=False):
        key = self.caster_key if caster else self.key
        # The right key always works: a stranger's wrong ones, behind a proxy
        # where everyone shares one address, mustn't shut anyone out.
        if key and hmac.compare_digest(header.encode(), ("Bearer " + key).encode()):
            return
        moment = time.monotonic()
        # Counted apart, so a caster's typing mistakes can't lock out a referee.
        ip = (ip, caster)
        with self.auth_lock:
            for addr in list(self.failures):
                if self.failures[addr][-1] <= moment - 600:
                    del self.failures[addr]
            attempts = self.failures.get(ip, deque())
            while attempts and attempts[0] <= moment - 600:
                attempts.popleft()
            if len(attempts) >= 10:
                raise Error(429, "Too many authentication failures")
            attempts.append(moment)
            self.failures[ip] = attempts
            raise Error(401, "Caster code required" if caster else "Admin authorization required")

    def flush_audit(self):
        entry = self.state.get("last_audit")
        if entry and self.last_audited != entry["id"]:
            with self.audit_path.open("a", encoding="utf-8") as f:
                f.write(json.dumps(entry) + "\n")
                f.flush()
                os.fsync(f.fileno())
            self.last_audited = entry["id"]

    def save(self, action, **fields):
        self.flush_audit()
        self.state["updated_at"] = now()
        self.state["cup"] = self.cup.to_state()
        self.state["last_audit"] = dict(id=secrets.token_hex(8), at=self.state["updated_at"], action=action, **fields)
        atomic_write(self.path, self.state)
        self.flush_audit()

    def restore(self):
        if self.path.exists():
            self.state = read_json(self.path.read_bytes())
            self.cup = DeltaCup.from_state(self.state["cup"])
        else:
            self.state = self.cup = None

    def match(self, mid):
        for m in self.cup.matches():
            if m["id"] == mid:
                return m
        raise EventError("Unknown match")

    def import_event(self, body):
        if self.state and (self.state.get("starting") or self.state["lobbies"] or any(m["status"] in ("live", "done") for m in self.cup.matches())):
            raise EventError("The event has already started")
        draft = body.get("allow_draft") is True
        if not body or set(body) == {"allow_draft"}:
            if not self.teams_url:
                raise Error(400, "Set TEAMS_URL or supply teams.json")
            try:
                with urlopen(self.teams_url, timeout=10) as response:
                    raw = response.read(65537)
                if len(raw) > 65536:
                    raise Error(413, "Teams export is too large")
                body = read_json(raw)
            except (OSError, ValueError) as exc:
                raise Error(502, "Cannot read signup export") from exc
        if not isinstance(body, dict):
            raise Error(400, "Expected teams.json")
        slug = require(body, "event")
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,34}", slug):
            raise Error(400, "Invalid event slug for lobby match IDs")
        if body.get("final") is not True and not draft:
            raise EventError("Teams export is not final")
        name = require(body, "name")
        teams = require(body, "teams", list)
        times = require(body, "times", dict) if "times" in body else (self.state or {}).get("times", {})
        self.cup = DeltaCup(teams)
        ids = {m["id"] for m in self.cup.matches()}
        if not set(times) <= ids:
            raise Error(400, "Unknown match in times")
        times = {mid: start_time(at) for mid, at in times.items()}
        self.state = dict(event=slug, name=name, teams=teams, manual=0, lobbies={},
                          processed={}, issues={}, selections={}, times=times)
        self.save("import")
        self.retry.clear()

    def listed_lobbies(self, mid):
        try:
            with urlopen(self.lobby + "/v1/matches", timeout=10) as resp:
                rows = read_json(resp.read())["matches"]
            return [r for r in rows if r.get("event_match") == self.state["event"] + ":" + mid]
        except (OSError, ValueError, KeyError, TypeError) as exc:
            raise Error(502, "Cannot reconcile the previous lobby request") from exc

    def game_picks(self, data):
        # The result's used_voyagers is cumulative and may include a void.
        # Only this game's players count, keyed by stable team ID, never by slot.
        by_name = {t["name"]: t["id"] for t in self.state["teams"]}
        picks = {}
        for row in data["teams"]:
            side = picks[by_name[row["name"]]] = []
            players = row.get("players", [])
            if not isinstance(players, list):
                raise EventError("Invalid result players")
            for player in players:
                path = player.get("champion") if isinstance(player, dict) else None
                found = re.fullmatch(r"res://data/([a-z0-9_]{1,40})\.tres", path) if isinstance(path, str) else None
                if found and found[1] not in side:
                    side.append(found[1])
        return picks

    def used_voyagers(self, m):
        used = [[] for _ in m["teams"]]
        for key in m["games"]:
            picks = self.state.get("picks", {}).get(key)
            # Older saved events have the result files but no pick index.
            if picks is None and self.state["processed"].get(key) == m["id"]:
                try:
                    picks = self.game_picks(read_json((self.results / key).read_bytes()))
                except (OSError, ValueError, TypeError, KeyError, AttributeError) as exc:
                    raise Error(409, "Cannot restore picks from " + key) from exc
            for team, side in zip(m["teams"], used):
                for pick in (picks or {}).get(team, []):
                    if pick not in side:
                        side.append(pick)
        return used

    def overlap(self, m):
        """Why `m` must wait: the play-in and the upper semifinals never run at the same time. "" when it may start."""
        others = {x["id"]: x["status"] for x in self.cup.matches()}
        if m["id"] in ("US1", "US2") and others.get("PI", "done") != "done":
            return "The play-in isn't finished. The upper semifinals start after it."
        if m["id"] == "PI" and "live" in (others.get("US1"), others.get("US2")):
            return "An upper semifinal is being played. The play-in can't run at the same time."
        return ""

    def override(self, m, body, verb):
        """The referee's reason for overlapping `m`, or "" when nothing is in its way."""
        clash = self.overlap(m)
        reason = body.get("override") or ""
        if not isinstance(reason, str) or len(reason) > 200:
            raise Error(400, "Invalid override reason")
        if clash and not reason.strip():
            raise EventError(f"{clash} To {verb} it anyway, give a reason.")
        return reason.strip() if clash else ""

    def start(self, m, recreate=False, override=""):
        if not self.lobby_key:
            raise Error(503, "LOBBY_EVENT_KEY is required to start lobbies")
        if m["status"] != ("live" if recreate else "ready"):
            raise EventError("Match cannot be started in its current state")
        names = {t["id"]: t["name"] for t in self.state["teams"]}
        mid = m["id"]
        starting = self.state.setdefault("starting", {})
        previous = starting.get(mid)
        info = None
        if previous:
            # A crashed service may have sent the POST but not saved its reply.
            # Reuse the saved credentials and adopt the new event-tagged lobby.
            password, admin = previous["password"], previous["admin_password"]
            found = [r for r in self.listed_lobbies(mid)
                     if [r["port"], r.get("started_at")] not in previous["existing"]]
            if len(found) > 1:
                raise Error(409, "Multiple event lobbies found; close stale lobbies before retrying")
            if found:
                info = found[0]
        else:
            password, admin = ("".join(secrets.choice(ALPHABET) for _ in range(8)) for _ in range(2))
            existing = [[r["port"], r.get("started_at")] for r in self.listed_lobbies(mid)] if recreate else []
            starting[mid] = dict(password=password, admin_password=admin, existing=existing)
        fields = dict(map=m["map"], team_size=m["team_size"], series=m["series"],
                      tournament=True, official=True, fearless=m["series"] > 1,
                      team_names=[names[t] for t in m["teams"]], password=password,
                      admin_password=admin, spectator_delay=self.delay,
                      event_match=self.state["event"] + ":" + mid)
        if m["map"] != "delta":
            first = m["first_team"]
            if first is None:
                # Between games the next selection may still be pending.
                # Rebuild the last agreed seating until the referee applies the next one.
                # The engine keeps the sides of the last recorded game.
                if not recreate or not m["games"]:
                    raise EventError("Finish First Selection before creating this lobby")
                answers = self.state["selections"].get(mid, {})
                last = next((answers[k] for k in sorted(answers, key=int, reverse=True)
                             if answers[k].get("sides") == m["teams"]), None)
                fields["team_names"] = [names[t] for t in m["teams"]]
                first = fields["team_names"].index(last["first_pick"]) if last else 0
            fields["first_team"] = first
        # Omit empty options for older lobby services. The cup already orders
        # both tallies by m["teams"], including while selection is pending.
        if any(m["wins"]):
            fields["series_wins"] = m["wins"]
        if any(m["start_wins"]):
            fields["start_wins"] = m["start_wins"]
        if fields["fearless"] and m["games"]:
            used = self.used_voyagers(m)
            if any(used):
                fields["used_voyagers"] = used
        if not previous:
            atomic_write(self.path, self.state)
        req = Request(self.lobby + "/v1/matches", json.dumps(fields).encode(),
                      {"Authorization": "Bearer " + self.lobby_key, "Content-Type": "application/json"})
        try:
            if info is None:
                with urlopen(req, timeout=90) as resp:
                    info = read_json(resp.read(65536))
            port = info["port"]
            if type(port) is not int or not 0 < port <= 65535:
                raise ValueError("Invalid port")
        except HTTPError as exc:
            try:
                detail = str(read_json(exc.read(4096))["error"])
            except (KeyError, TypeError, ValueError):
                detail = "Lobby refused the request"
            finally:
                exc.close()
            del starting[mid]
            atomic_write(self.path, self.state)
            for secret in (self.key, self.lobby_key, password, admin):
                detail = detail.replace(secret, "[redacted]")
            raise Error(exc.code, detail) from exc
        except (OSError, ValueError, KeyError, TypeError) as exc:
            raise Error(502, "Lobby response unavailable; check the lobby directory before retrying") from exc
        if not recreate:
            self.cup.mark_started(mid)
        live = self.state["lobbies"].get(mid, {}).get("live", False)
        self.state["lobbies"][mid] = dict(port=port, name=info.get("name", mid), live=live,
                                          password=password, admin_password=admin, created_at=now())
        del starting[mid]
        self.save("recreate" if recreate else "start", match=mid, **({"override": override} if override else {}))


    @staticmethod
    def voyager_game(data):
        """One result file as {Voyager: [picked, won, banned, kills, deaths, assists, damage]}, by display name."""
        out = {}
        bans = data.get("draft") if isinstance(data.get("draft"), dict) else {}
        for side in bans.get("bans") or []:
            for name in side:
                if isinstance(name, str) and name:
                    out.setdefault(name, [0] * 7)[2] = 1
        for team in data["teams"]:
            for player in team.get("players") or []:
                name = player.get("name")
                if not isinstance(name, str) or not name:
                    continue
                row = out.setdefault(name, [0] * 7)
                row[0] += 1
                row[1] += team.get("team") == data.get("winner")
                for i, key in enumerate(("kills", "deaths", "assists")):
                    row[3 + i] += number(player.get(key, 0), key)
                row[6] += sum(number(v, "damage") for v in player.get("damage_to_champions") or [])
        return out

    def voyagers(self):
        """Every Voyager picked or banned so far. Voided games and results entered by hand don't count."""
        total, games = {}, 0
        for m in self.cup.matches() if self.cup else []:
            for key in m["games"]:
                if self.state["processed"].get(key) != m["id"]:
                    continue
                if key not in self.voyager_games:
                    try:
                        self.voyager_games[key] = self.voyager_game(read_json((self.results / key).read_bytes()))
                    except OSError:
                        # Only for now: the next request reads it again.
                        LOG.warning("Can't read %s for Voyager stats", key)
                        continue
                    except (Error, ValueError, TypeError, KeyError, AttributeError):
                        LOG.warning("No Voyager stats in %s", key)
                        self.voyager_games[key] = {}
                rows = self.voyager_games[key]
                games += bool(rows)
                for name, row in rows.items():
                    total[name] = [a + b for a, b in zip(total.get(name, [0] * 7), row)]
        fields = ("picks", "wins", "bans", "kills", "deaths", "assists", "damage")
        return {"event": self.state["event"] if self.cup else "", "games": games,
                "voyagers": [dict(zip(fields, map(round, total[n])), name=n) for n in sorted(total)]}

    def parse_game(self, mid, key, data):
        m = self.match(mid)
        team_ids = {t["name"]: t["id"] for t in self.state["teams"]}
        slots = {}
        game = dict(key=key, reactor_captures={}, cores_credited={}, eliminated_at={},
                    duration=number(data.get("duration_seconds"), "duration"),
                    decided_by=data.get("decided_by"))
        if game["decided_by"] not in (None, "referee", "surrender"):
            raise EventError("Unknown result decision")
        for row in require(data, "teams", list):
            if not isinstance(row, dict):
                raise EventError("Invalid result team")
            name = require(row, "name")
            team = team_ids.get(name)
            slot = require(row, "team", int)
            if team not in m["teams"] or slot in slots or team in slots.values():
                raise EventError("Result team names do not match this match")
            slots[slot] = team
            for field in ("reactor_captures", "cores_credited"):
                n = row.get(field, 0)
                if type(n) is not int or n < 0:
                    raise EventError("Invalid result statistic")
                game[field][team] = n
            eliminated = row.get("eliminated_at")
            game["eliminated_at"][team] = None if eliminated is None else number(eliminated, "elimination time")
        if set(slots.values()) != set(m["teams"]) or set(slots) != set(range(len(m["teams"]))):
            raise EventError("Result team names do not match this match")
        winner = slots.get(require(data, "winner", int))
        if not winner or team_ids.get(data.get("winner_name")) != winner:
            raise EventError("Result winner does not match its team name")
        game["winner"] = winner
        if m["map"] == "delta":
            order = require(data, "placement", list)
            if any(type(i) is not int for i in order) or sorted(order) != sorted(slots) or slots[order[0]] != winner:
                raise EventError("Invalid Delta placement")
            game["placement"] = [slots[i] for i in order]
        return game

    def ingest(self, path, mid, data):
        key = path.name
        game = self.parse_game(mid, key, data)
        self.cup.record_game(mid, game)
        self.state["processed"][key] = mid
        if self.match(mid)["series"] > 1:
            self.state.setdefault("picks", {})[key] = self.game_picks(data)
        self.state["issues"].pop(key, None)
        self.save("ingest", match=mid, file=key)

    def integrity(self, key):
        # Restrict lookup to scored games of this event, excluding voids and manual keys.
        missing = Error(404, "No integrity report is available for this game.")
        if not self.cup or not re.fullmatch(r"match_[A-Za-z0-9_-]+\.json", key):
            raise missing
        mid = self.state["processed"].get(key)
        if not mid or key not in self.match(mid)["games"]:
            raise missing
        path = self.results / ("integrity_" + key)
        if path.is_symlink() or not path.is_file():
            raise missing
        try:
            report = read_json(path.read_bytes())
        except FileNotFoundError:
            raise missing
        except (ValueError, RecursionError):
            raise Error(503, "The integrity report is unreadable.")
        if not isinstance(report, dict) or report.get("version") != 1 or not isinstance(report.get("seats"), list):
            raise Error(503, "The integrity report is unreadable.")
        if report.get("event_match") != self.state["event"] + ":" + mid:
            raise missing
        return {"seats": report["seats"], "skipped_rows": report.get("skipped_rows", 0)}

    def issue(self, key, status, detail):
        self.state["issues"][key] = {"file": key, "status": status, "error": detail}
        self.save(status, file=key)
        LOG.warning("%s: %s", status, key)

    def scan(self):
        with self.lock:
            if not self.cup:
                return
            for path in sorted(self.results.glob("match_*.json")):
                key = path.name
                if key in self.state["processed"] or key in self.state["issues"]:
                    continue
                try:
                    data = read_json(path.read_bytes())
                    if not isinstance(data, dict):
                        raise ValueError("Invalid result object")
                except (ValueError, OSError):
                    if time.monotonic() - self.retry.setdefault(key, time.monotonic()) >= 60:
                        self.issue(key, "Unreadable result", "Could not read result JSON")
                        self.retry.pop(key, None)
                    continue
                self.retry.pop(key, None)
                tag = data.get("event_match")
                prefix = self.state["event"] + ":"
                if not isinstance(tag, str) or not tag.startswith(prefix) or data.get("decided_by") == "remake":
                    continue
                try:
                    self.ingest(path, tag[len(prefix):], data)
                except OSError:
                    self.restore()
                    raise
                except (Error, EventError, TypeError, KeyError) as exc:
                    self.restore()
                    self.issue(key, "Unmatched result", str(exc))

    def action(self, name, body):
        with self.lock:
            try:
                if self.state:
                    self.flush_audit()
                self._action(name, body)
            except Exception:
                self.restore()
                raise
            return {"ok": True}

    def _action(self, name, body):
        if name == "import":
            self.import_event(body)
            return
        if not self.cup:
            raise EventError("Import teams first")
        mid = body.get("match")
        if name == "start" and "round" in body:
            rnd = require(body, "round", int)
            ready = [m for m in self.cup.ready_matches() if m["stage"] == "stage1" and m["id"].startswith(f"S1R{rnd}")]
            if not ready:
                raise EventError("No ready lobbies for this round")
            for m in ready:
                self.start(m)
            return
        if name == "times":
            at = start_time(body["time"]) if body.get("time") else None
            if "round" in body:
                rnd = require(body, "round", int)
                ids = [m["id"] for m in self.cup.matches() if m["stage"] == "stage1" and m["id"].startswith(f"S1R{rnd}")]
                if not ids:
                    raise EventError("Unknown round")
            else:
                ids = [self.match(require(body, "match"))["id"]]
            times = self.state.setdefault("times", {})
            for i in ids:
                if at:
                    times[i] = at
                else:
                    times.pop(i, None)
            self.save("times", matches=ids, time=at)
            return
        if name in ("start", "recreate"):
            m = self.match(require(body, "match"))
            override = ""
            if name == "start" and m["status"] == "ready":
                override = self.override(m, body, "start")
            self.start(m, recreate=name == "recreate", override=override)
            return
        if name == "unmatched":
            key = require(body, "file")
            if key not in self.state["issues"] or Path(key).name != key:
                raise EventError("Unknown result file")
            if body.get("action") == "assign":
                try:
                    data = read_json((self.results / key).read_bytes())
                except (OSError, ValueError) as exc:
                    raise Error(400, "Result file is unreadable") from exc
                if not isinstance(data, dict) or data.get("decided_by") == "remake":
                    raise EventError("Invalid result for assignment")
                self.ingest(self.results / key, require(body, "match"), data)
                self.save("assign", file=key, match=mid)
                return
            if body.get("action") != "ignore":
                raise Error(400, "Unknown result action")
            self.state["processed"][key] = None
            del self.state["issues"][key]
            self.save("ignore", file=key)
            return
        if name == "step":
            kind = require(body, "kind")
            if "choice" not in body:
                raise Error(400, "Missing choice")
            old = self.match(mid) if mid else {}
            self.cup.apply_step(kind, mid, body.get("team"), body["choice"])
            if kind in ("first_selection", "side", "pick_order"):
                idx = str(len(old["games"]) + 1)
                selections = self.state["selections"].setdefault(mid, {})
                # The engine keeps the sides of the last game still on record,
                # which is how the live lobby is seated (also after a void).
                previous = old["teams"]
                entry = selections.setdefault(idx, {})
                entry[kind] = {"team": body.get("team"), "choice": body["choice"]}
                if "side" in entry and "pick_order" in entry:
                    m = self.match(mid)
                    entry["sides"] = list(m["teams"])
                    entry["swap_sides"] = idx != "1" and previous != m["teams"]
                    first = m["teams"][m["first_team"]]
                    entry["first_pick"] = next(t["name"] for t in self.state["teams"] if t["id"] == first)
            self.save("step", match=mid, kind=kind)
            return
        m = self.match(require(body, "match"))
        if name == "live":
            live = require(body, "live", bool)
            if mid not in self.state["lobbies"]:
                raise EventError("Start the match before marking it live on stream")
            self.state["lobbies"][mid]["live"] = live
        elif name == "void":
            key = require(body, "game")
            self.cup.void_game(mid, key)
            # Reopening a finished match puts it back in play, so it counts as a start.
            override = self.override(m, body, "reopen") if m["status"] == "done" and self.match(mid)["status"] != "done" else ""
            # Decisions made after the voided game used a different result history.
            history = self.state["selections"].get(mid, {})
            # Game numbers shift after a void, so drop the voided game's
            # selection and every later one.
            for idx in list(history):
                if int(idx) > m["games"].index(key):
                    del history[idx]
            for match_id, history in self.state["selections"].items():
                match = self.match(match_id)
                limit = len(match["games"]) + 1
                for game in list(history):
                    if int(game) > limit or (int(game) == limit and match["status"] == "waiting"):
                        del history[game]
        elif name == "result":
            if "winner" in body:
                self.cup.set_series_winner(mid, require(body, "winner"), require(body, "reason"))
            else:
                game = dict(require(body, "game", dict))
                self.state["manual"] += 1
                game["key"] = "manual-" + str(self.state["manual"])
                self.cup.record_game(mid, game)
        else:
            raise Error(404, "Unknown admin action")
        fields = {"match": mid}
        if name == "void":
            fields["game"] = body["game"]
            if override:
                fields["override"] = override
        elif name == "live":
            fields["live"] = body["live"]
        elif "winner" in body:
            fields["winner"] = body["winner"]
        else:
            fields["game"] = game["key"]
        self.save(name, **fields)

    def spoken(self, at):
        """A start time in the event's own zone: a caster's computer can't work out
        the clock of a day on the other side of a daylight saving change."""
        if not at:
            return dict(day="", clock="")
        t = datetime.fromisoformat(at.replace("Z", "+00:00")).astimezone(self.zone)
        return dict(day=f"{t:%A, %B} {t.day}", clock=f"{t.hour % 12 or 12}:{t:%M %p %Z}")

    def view(self, admin=False, caster=False):
        public = dict(event="", name="", phase="setup", updated_at=None, standings=[], rounds=[],
                      bracket={}, pending=[], final_places=[], schedule=[])
        if caster:
            public["connect"] = {}
        matches, steps, teams = [], [], []
        if self.cup:
            s = self.state
            teams = [{k: t.get(k) for k in ("id", "name", "color", "tricode", "stage1_draw")} for t in s["teams"]]
            by_id = {t["id"]: t for t in teams}
            rows = [{k: r[k] for k in STANDING if k in r} for r in self.cup.standings()]
            ranked = {r["team"]: r for r in rows}
            steps = self.cup.pending_steps()
            public.update(event=s["event"], name=s["name"], updated_at=s["updated_at"], phase=self.cup.phase(),
                          standings=rows, pending=[p["label"] for p in steps],
                          rounds=[{"round": n, "lobbies": []} for n in range(1, 5)],
                          final_places=sorted((r for r in rows if r.get("final_place")), key=lambda r: r["final_place"]))
            for m in self.cup.matches():
                mid = m["id"]
                lobby = s["lobbies"].get(mid, {})
                sides = m["teams"]
                selection = s["selections"].get(mid, {})
                public["schedule"].append(dict(id=mid, map=m["map"], team_size=m["team_size"], series=m["series"],
                    status=m["status"], teams=[by_id.get(t, {}).get("name", "") for t in sides], wins=list(m["wins"]),
                    winner=by_id.get(m["winner"], {}).get("name", ""), game=len(m["games"]) + 1,
                    live=lobby.get("live", False), time=s.get("times", {}).get(mid),
                    **self.spoken(s.get("times", {}).get(mid))))
                if caster and lobby and m["status"] == "live":
                    public["connect"][mid] = dict(host=self.host, port=lobby["port"], password=lobby["password"])
                if m["stage"] == "stage1":
                    rnd = int(mid[3])
                    seats, points = [], {}
                    for base, tid in zip(("blue", "red", "green"), sides):
                        if tid not in by_id:
                            continue
                        seats.append({k: by_id[tid][k] for k in ("id", "name", "tricode", "color")} | {"base": base})
                        points[tid] = ranked[tid]["rounds"][rnd - 1]
                    public["rounds"][rnd-1]["lobbies"].append(dict(id=mid, lobby=mid[-1], teams=seats,
                        status=m["status"], placement=m.get("placement"), points=points,
                        live=lobby.get("live", False)))
                else:
                    names = [by_id.get(t, {}).get("name", "") for t in sides] + ["", ""]
                    wins = list(m["wins"]) + [None, None] if m["status"] != "waiting" else [None, None]
                    public["bracket"][mid] = dict(a=names[0], b=names[1], sa=wins[0], sb=wins[1], series=m["series"],
                        status=m["status"], done=m["status"] == "done", winner=m["winner"], live=lobby.get("live", False),
                        game=len(m["games"]) + 1, first_selection=selection)
                if admin:
                    matches.append(dict(m, wait=self.overlap(m) if m["status"] in ("ready", "done") else "",
                        port=lobby.get("port"), lobby_name=lobby.get("name"),
                        connect=f"{self.host}:{lobby['port']}" if lobby else None, password=lobby.get("password"),
                        admin_password=lobby.get("admin_password"), created_at=lobby.get("created_at"),
                        live=lobby.get("live", False), first_selection=selection))
        if admin:
            audit = []
            if self.audit_path.exists():
                with self.audit_path.open(encoding="utf-8") as f:
                    audit = [read_json(line) for line in deque(f, maxlen=100)]
            public.update(matches=matches, teams=teams, pending_steps=steps, audit=audit,
                          results=list(self.state["issues"].values()) if self.cup else [])
        return public

    def broadcast(self, view):
        """The stream page's window.DELTA_CUP (tools/broadcast/standings.html), filled from results."""
        subtitle = " · ".join(x for x in (self.subtitle, phase_label(view["phase"])) if x)
        live_teams = {seat["name"] for r in view["rounds"] for lobby in r["lobbies"]
                      if lobby["status"] == "live" for seat in lobby["teams"]}
        return dict(title=view["name"] or "Delta Cup", subtitle=subtitle, next=up_next(view),
                    stage1={"teams": [dict(name=r["name"], rounds=r["rounds"], wins=r["firsts"], cores=r["cores"],
                                           order=r["place"], live=r["name"] in live_teams)
                                      for r in view["standings"]]},
                    stage2=view["bracket"])


MATCH_NAMES = {"PI": "Spire play-in", "US1": "Upper semifinal 1", "US2": "Upper semifinal 2", "UF": "Upper final",
               "LR1a": "Lower round 1 A", "LR1b": "Lower round 1 B", "LR2a": "Lower round 2 A",
               "LR2b": "Lower round 2 B", "LS": "Lower semifinal", "LF": "Lower final", "GF": "Grand final"}


def phase_label(phase):
    if phase.startswith("stage1_round"):
        return "Stage 1 · Round " + phase[-1]
    return {"playin": "Spire play-in", "stage2": "Stage 2", "done": "Final results"}.get(phase, "")


def up_next(view):
    """Headline chip: the match on stream, else what is playing, else what is next."""
    def name(m):
        label = MATCH_NAMES.get(m["id"], m["id"])
        return label + (f" · Game {m['game']}" if m.get("series", 1) > 1 and m["status"] != "done" else "")
    stage1 = [dict(lobby, round=r["round"]) for r in view["rounds"] for lobby in r["lobbies"]]
    stage2 = [dict(m, id=mid) for mid, m in view["bracket"].items()]
    for m in stage2:
        if m["live"] and m["status"] != "done":
            return {"label": "Live: " + name(m), "time": ""}
    for lobby in stage1:
        if lobby["live"] and lobby["status"] != "done":
            return {"label": f"Live: Round {lobby['round']} · Lobby {lobby['lobby']}", "time": ""}
    for status, word in (("live", "Live"), ("ready", "Next")):
        lobby = next((x for x in stage1 if x["status"] == status), None)
        if lobby:
            return {"label": f"{word}: Stage 1 · Round {lobby['round']}", "time": ""}
        m = next((x for x in stage2 if x["status"] == status), None)
        if m:
            return {"label": f"{word}: " + name(m), "time": ""}
    # Seated but waiting on First Selection: still the next series to play.
    m = next((x for x in stage2 if x["status"] == "waiting" and x["a"] and x["b"]), None)
    if m:
        return {"label": "Next: " + name(m), "time": ""}
    return {"label": "Final results" if view["phase"] == "done" else "", "time": ""}


ACTIONS = {"import", "times", "start", "step", "result", "void", "recreate", "live", "unmatched"}
PUBLIC = {"/v1/health", "/v1/event", "/v1/voyagers", "/event.js"}
FILES = {"/": "bracket.html", "/admin": "admin.html", "/static/style.css": "style.css"}


# These services are installed separately. Keep the same limits on both.
class LimitedHTTPServer(ThreadingHTTPServer):
    per_address = 20
    total_limit = 200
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
            if (not ipaddress.ip_address(address[0]).is_loopback
                    and sum(ip == address[0] for ip in self.active.values()) >= self.per_address):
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
        pass  # Never put headers, query strings, or request bodies into access logs.

    def send(self, status, raw, content_type, public=False):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        if public:
            self.send_header("Vary", "Origin")
            origin = self.headers.get("Origin")
            if origin and origin in self.server.app.origins:
                self.send_header("Access-Control-Allow-Origin", origin)
        self.end_headers()
        self.wfile.write(raw)

    def handle_api(self, post):
        path = urlsplit(self.path).path
        app = self.server.app
        public = not post and path in PUBLIC
        try:
            caster = path.startswith("/v1/caster/")
            if caster or path.startswith("/v1/admin/"):
                forwarded = self.headers.get_all("X-Forwarded-For", [""])[-1]
                app.authorize(auth_address(self.client_address[0], forwarded),
                              self.headers.get("Authorization", ""), caster)
            if post:
                action = path.removeprefix("/v1/admin/")
                if not path.startswith("/v1/admin/") or action not in ACTIONS:
                    raise Error(404, "Unknown endpoint")
                limit = 65536 if action == "import" else 4096
                size = self.headers.get("Content-Length", "0")
                if not size.isdecimal() or self.headers.get("Transfer-Encoding"):
                    raise Error(400, "Invalid body length")
                size = int(size)
                if size > limit:
                    raise Error(413, "Request body is too large")
                if size and self.headers.get_content_type() != "application/json":
                    raise Error(415, "Expected application/json")
                raw = self.rfile.read(size)
                if not self.server.input_complete(self.connection):
                    return
                if len(raw) != size:
                    raise Error(400, "Incomplete body")
                data = read_json(raw) if size else {}
                if not isinstance(data, dict):
                    raise Error(400, "Expected a JSON object")
                result = app.action(action, data)
            elif path.startswith("/v1/admin/integrity/"):
                with app.lock:
                    result = app.integrity(path.removeprefix("/v1/admin/integrity/"))
            elif path == "/v1/health":
                result = {"ok": True}
            elif path == "/v1/voyagers":
                with app.lock:
                    result = app.voyagers()
            elif path in ("/v1/event", "/event.js", "/v1/admin/event", "/v1/caster/event"):
                with app.lock:
                    result = app.view(path == "/v1/admin/event", path == "/v1/caster/event")
                    if path == "/event.js":
                        script = "window.DELTA_CUP = " + json.dumps(app.broadcast(result)) + ";\n"
                        self.send(200, script.encode(), "application/javascript; charset=utf-8", public)
                        return
            elif path in FILES:
                file = STATIC / FILES[path]
                if not file.is_file():
                    raise Error(404, "Static page unavailable")
                mime = "text/css" if file.suffix == ".css" else "text/html"
                self.send(200, file.read_bytes(), mime + "; charset=utf-8")
                return
            else:
                raise Error(404, "Unknown endpoint")
            status = 200
        except Error as exc:
            status, result = exc.status, {"error": str(exc)}
        except EventError as exc:
            status, result = 409, {"error": str(exc)}
        except (ValueError, TypeError, KeyError, IndexError, RecursionError):
            status, result = 400, {"error": "Invalid request data"}
        except OSError:
            LOG.error("Storage operation failed")
            status, result = 503, {"error": "Bracket storage unavailable"}
        self.send(status, json.dumps(result).encode(), "application/json; charset=utf-8", public)

    def do_GET(self):
        if not self.server.input_complete(self.connection):
            return
        self.handle_api(False)

    def do_POST(self):
        self.handle_api(True)


def scan_loop(app, stop):
    while not stop.wait(5):
        try:
            app.scan()
        except Exception:
            LOG.error("Result scan failed; retrying")


def main():
    logging.basicConfig(level=logging.INFO)
    app = Bracket(os.environ)
    stop = threading.Event()
    with LimitedHTTPServer(("", int(os.getenv("BRACKET_PORT", "7798"))), Handler) as server:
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
