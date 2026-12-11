#!/usr/bin/env python3
"""Tournament signup service for relaymoba.com/tournament.

One file, standard library only, SQLite storage (same style as moba-lobby).
Captains register a team (name, tri code, 5 to 7 players with IGN + Discord
username) and get a private edit token instead of an account. The first
EVENTS_CAP active teams by signup order hold berths; the rest are the
waitlist, which moves up automatically when a team withdraws or is removed.
Signups and roster edits close at the deadline (roster lock); check-in runs
for EVENTS_CHECKIN_MINUTES before the first match. An admin finalizes the
field after check-in and exports teams.json for the event service.

Nothing is accepted until signups are switched on (EVENTS_ENABLED=1, or
POST /v1/admin/open from the launch button), so the service can be deployed
and tested before signups launch. See README.md for endpoints.
"""
import hashlib
import hmac
import json
import os
import re
import secrets
import sqlite3
import threading
import time
import urllib.request
from collections import deque
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROSTER_MIN, ROSTER_MAX = 5, 7
TEAM_NAME_MIN, TEAM_NAME_MAX = 3, 20   # net/competition.gd MAX_NAME_LENGTH
IGN_MIN, IGN_MAX = 3, 16               # core/player_profile.gd
RESERVED_NAMES = {"blue", "red", "green", "neutral", "admin"}
TEAM_NAME_CHARS = re.compile(r"^[A-Za-z0-9 \-_.'&]+$")
IGN_CHARS = re.compile(r"^[A-Za-z0-9 \-_.]+$")
TRICODE_RE = re.compile(r"^[A-Z0-9]{2,4}$")  # TSM, 100T, C9
DISCORD_RE = re.compile(r"^[a-z0-9_.]{2,32}$")
TEAM_PATH = re.compile(r"^/v1/(admin/)?teams/(T[0-9a-f]{8})(/checkin|/logo)?$")
COLOR_RE = re.compile(r"^#[0-9A-F]{6}$")
MAX_BODY = 8192
# Team logo: square PNG or JPG, 256x256 to 2048x2048, 1 MB max (512x512 PNG recommended).
LOGO_MIN, LOGO_MAX, LOGO_BYTES = 256, 2048, 1024 * 1024

SCHEMA = """
CREATE TABLE IF NOT EXISTS teams (
    seq INTEGER PRIMARY KEY AUTOINCREMENT,
    id TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    name_key TEXT NOT NULL,
    tricode TEXT NOT NULL,
    token_hash TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'active',
    created_at REAL NOT NULL,
    updated_at REAL NOT NULL,
    checked_in_at REAL,
    final_slot INTEGER,
    draw INTEGER,
    color TEXT NOT NULL DEFAULT '',
    logo TEXT,
    logo_version INTEGER NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX IF NOT EXISTS teams_name ON teams(name_key) WHERE status = 'active';
CREATE UNIQUE INDEX IF NOT EXISTS teams_tricode ON teams(tricode) WHERE status = 'active';
CREATE TABLE IF NOT EXISTS players (
    team_id TEXT NOT NULL,
    slot INTEGER NOT NULL,
    ign TEXT NOT NULL,
    ign_key TEXT NOT NULL,
    discord TEXT NOT NULL,
    PRIMARY KEY (team_id, slot)
);
CREATE TABLE IF NOT EXISTS log (
    at REAL NOT NULL,
    team_id TEXT,
    action TEXT NOT NULL,
    detail TEXT
);
CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT);
"""


class Refusal(Exception):
    def __init__(self, status, message, field=None):
        super().__init__(message)
        self.status = status
        self.field = field


def parse_time(value):
    """ISO 8601 with offset (e.g. 2027-03-13T18:00:00-06:00) to epoch seconds, or None."""
    if not value:
        return None
    moment = datetime.fromisoformat(value)
    if moment.tzinfo is None:
        raise ValueError(f"time needs a UTC offset: {value}")
    return moment.timestamp()


def iso(epoch):
    return None if epoch is None else datetime.fromtimestamp(epoch, timezone.utc).isoformat()


def collapse(raw):
    return " ".join(str(raw).split())


def image_size(data):
    """(kind, width, height) of PNG or JPEG bytes, or None when it's neither."""
    if data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR":
        return "png", int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")
    if data[:2] == b"\xff\xd8":
        i = 2
        while i + 9 < len(data):
            if data[i] != 0xFF:
                return None
            marker = data[i + 1]
            if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
                i += 2
                continue
            length = int.from_bytes(data[i + 2:i + 4], "big")
            if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
                return "jpg", int.from_bytes(data[i + 7:i + 9], "big"), int.from_bytes(data[i + 5:i + 7], "big")
            i += 2 + length
    return None


def hash_token(token):
    return hashlib.sha256(token.encode()).hexdigest()


class Events:
    def __init__(self, settings, clock=time.time):
        self.clock = clock
        self.name = settings.get("EVENTS_NAME", "Tournament")
        self.slug = settings.get("EVENTS_SLUG", "tournament")
        self.enabled = settings.get("EVENTS_ENABLED", "0") == "1"
        self.cap = int(settings.get("EVENTS_CAP", "12"))
        self.open_at = parse_time(settings.get("EVENTS_OPEN_AT"))
        self.deadline = parse_time(settings.get("EVENTS_DEADLINE"))
        self.first_match = parse_time(settings.get("EVENTS_FIRST_MATCH"))
        self.checkin_minutes = int(settings.get("EVENTS_CHECKIN_MINUTES", "60"))
        self.admin_key = settings.get("EVENTS_ADMIN_KEY", "")
        self.trust_proxy = settings.get("EVENTS_TRUST_PROXY", "0") == "1"
        # Private Discord webhook (a channel only Ryan and the admins can see): one
        # message per signup, edit, withdrawal and promotion. Blank: no messages.
        self.notify_url = settings.get("EVENTS_NOTIFY_WEBHOOK", "").strip()
        self.origins = {o.strip() for o in settings.get("EVENTS_ORIGINS", "https://relaymoba.com").split(",") if o.strip()}
        blocklist = settings.get("EVENTS_BLOCKLIST")
        self.blocked = []
        if blocklist and Path(blocklist).exists():
            self.blocked = [w.strip().lower() for w in Path(blocklist).read_text().splitlines()
                            if w.strip() and not w.startswith("#")]
        self.logo_dir = Path(settings.get("EVENTS_LOGO_DIR") or Path(settings.get("EVENTS_DB", "events.db")).parent / "logos")
        self.lock = threading.RLock()  # one SQLite connection: every request runs under it
        self.rate_lock = threading.Lock()
        self.calls = {}
        self.db = sqlite3.connect(settings.get("EVENTS_DB", "events.db"), check_same_thread=False,
                                  isolation_level=None)
        self.db.row_factory = sqlite3.Row
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.executescript(SCHEMA)

    # ---- time and phase -------------------------------------------------
    @property
    def checkin_opens(self):
        return None if self.first_match is None else self.first_match - self.checkin_minutes * 60

    def finalized(self):
        return self.db.execute("SELECT value FROM meta WHERE key='final'").fetchone() is not None

    def is_open(self):
        """Signups are switched on by EVENTS_ENABLED=1 or by POST /v1/admin/open (the launch button)."""
        row = self.db.execute("SELECT value FROM meta WHERE key='enabled'").fetchone()
        return row["value"] == "1" if row else self.enabled

    def set_open(self, value):
        with self.lock:
            self.db.execute("INSERT OR REPLACE INTO meta VALUES ('enabled', ?)", ("1" if value else "0",))
            self.log(None, "signups_opened" if value else "signups_closed")
            return self.overview()

    def phase(self):
        now = self.clock()
        if self.finalized():
            return "final"
        if not self.is_open():
            return "not_open"
        if self.open_at is not None and now < self.open_at:
            return "upcoming"
        if self.deadline is None or now < self.deadline:
            return "open"
        if self.checkin_opens is None or now < self.checkin_opens:
            return "locked"
        if now < self.first_match:
            return "checkin"
        return "started"

    def require_phase(self, *allowed):
        phase = self.phase()
        if phase not in allowed:
            messages = {"not_open": "Signups Are Not Open Yet", "upcoming": "Signups Are Not Open Yet",
                        "locked": "Rosters Are Locked", "checkin": "Rosters Are Locked",
                        "started": "The Event Has Started", "final": "The Field Is Final",
                        "open": "Check-In Is Not Open"}
            raise Refusal(409, messages.get(phase, "Not Allowed Now"))

    # ---- rate limit -----------------------------------------------------
    def rate_limit(self, ip, per_hour=40, gap=0.0):
        now = time.monotonic()
        with self.rate_lock:
            if len(self.calls) > 5000:
                self.calls = {k: v for k, v in self.calls.items() if v and now - v[-1] < 3600}
            times = self.calls.setdefault(ip, deque())
            while times and now - times[0] >= 3600:
                times.popleft()
            if times and (now - times[-1] < gap or len(times) >= per_hour):
                raise Refusal(429, "Too Many Requests, Try Again Soon")
            times.append(now)

    # ---- validation -----------------------------------------------------
    def check_blocked(self, text, field):
        squashed = re.sub(r"[^a-z0-9]", "", text.lower())
        if any(word and word in squashed for word in self.blocked):
            raise Refusal(400, "That Name Isn't Allowed", field)

    def clean_team(self, body, exclude=None):
        if not isinstance(body, dict):
            raise Refusal(400, "Invalid Request")
        name = collapse(body.get("name", ""))
        if len(name) < TEAM_NAME_MIN or len(name) > TEAM_NAME_MAX:
            raise Refusal(400, f"Team Names Need {TEAM_NAME_MIN} To {TEAM_NAME_MAX} Characters", "name")
        if not TEAM_NAME_CHARS.match(name) or not re.search(r"[A-Za-z0-9]", name):
            raise Refusal(400, "Team Names Use Letters, Digits, Spaces And - _ . ' & Only", "name")
        if name.lower() in RESERVED_NAMES:
            raise Refusal(400, "That Name Is Reserved By The Game", "name")
        self.check_blocked(name, "name")
        code = str(body.get("tricode", "")).strip().upper()
        if not TRICODE_RE.match(code):
            raise Refusal(400, "Tri Codes Are 3 (Or 2 To 4) Letters Or Digits, Like TSM, 100T Or C9", "tricode")
        self.check_blocked(code, "tricode")
        color = str(body.get("color", "")).strip().upper()
        if not color.startswith("#"):
            color = "#" + color
        if not COLOR_RE.match(color):
            raise Refusal(400, "Team Color Must Be A Hex Code Like #4FC3F7", "color")
        roster = body.get("players")
        if not isinstance(roster, list) or not ROSTER_MIN <= len(roster) <= ROSTER_MAX:
            raise Refusal(400, f"Rosters Need {ROSTER_MIN} To {ROSTER_MAX} Players", "players")
        players, igns, discords = [], set(), set()
        for i, p in enumerate(roster):
            if not isinstance(p, dict):
                raise Refusal(400, "Invalid Player", f"players.{i}")
            ign = collapse(p.get("ign", ""))
            if not IGN_MIN <= len(ign) <= IGN_MAX or not IGN_CHARS.match(ign) or not re.search(r"[A-Za-z0-9]", ign):
                raise Refusal(400, "IGNs Need 3 To 16 Letters, Digits, Spaces Or - _ .", f"players.{i}.ign")
            self.check_blocked(ign, f"players.{i}.ign")
            discord = str(p.get("discord", "")).strip().lower().lstrip("@")
            if not DISCORD_RE.match(discord) or ".." in discord:
                raise Refusal(400, "Discord Usernames Are 2 To 32 Of a-z 0-9 _ .", f"players.{i}.discord")
            if ign.lower() in igns:
                raise Refusal(400, "That Player Is Listed Twice", f"players.{i}.ign")
            if discord in discords:
                raise Refusal(400, "That Discord Account Is Listed Twice", f"players.{i}.discord")
            igns.add(ign.lower())
            discords.add(discord)
            players.append((ign, discord))
        active = "SELECT id FROM teams WHERE status='active'" + (" AND id != ?" if exclude else "")
        args = (exclude,) if exclude else ()
        if self.db.execute(f"SELECT 1 FROM teams WHERE status='active' AND name_key=?{' AND id != ?' if exclude else ''}",
                           (name.lower(), *args)).fetchone():
            raise Refusal(409, "Another Team Already Has That Name", "name")
        if self.db.execute(f"SELECT 1 FROM teams WHERE status='active' AND tricode=?{' AND id != ?' if exclude else ''}",
                           (code, *args)).fetchone():
            raise Refusal(409, "That Tri Code Is Taken", "tricode")
        for i, (ign, discord) in enumerate(players):
            if self.db.execute(f"SELECT 1 FROM players WHERE ign_key=? AND team_id IN ({active})",
                               (ign.lower(), *args)).fetchone():
                raise Refusal(409, f"{ign} Is Already On Another Team", f"players.{i}.ign")
            if self.db.execute(f"SELECT 1 FROM players WHERE discord=? AND team_id IN ({active})",
                               (discord, *args)).fetchone():
                raise Refusal(409, f"@{discord} Is Already On Another Team", f"players.{i}.discord")
        return name, code, color, players

    # ---- standings ------------------------------------------------------
    def active_ids(self):
        return [r["id"] for r in self.db.execute("SELECT id FROM teams WHERE status='active' ORDER BY seq")]

    def berth_ids(self):
        return set(self.active_ids()[: self.cap])

    def place(self, team_id):
        ids = self.active_ids()
        if team_id not in ids:
            return None, None
        index = ids.index(team_id)
        return ("berth", index + 1) if index < self.cap else ("waitlist", index - self.cap + 1)

    def log(self, team_id, action, detail=""):
        self.db.execute("INSERT INTO log VALUES (?,?,?,?)", (self.clock(), team_id, action, detail))

    def log_promotions(self, before):
        for team_id in self.berth_ids() - before:
            self.log(team_id, "promoted", "moved off the waitlist into a berth")

    def roster(self, team_id):
        return [dict(ign=r["ign"], discord=r["discord"]) for r in
                self.db.execute("SELECT ign, discord FROM players WHERE team_id=? ORDER BY slot", (team_id,))]

    def write_roster(self, team_id, players):
        self.db.execute("DELETE FROM players WHERE team_id=?", (team_id,))
        self.db.executemany("INSERT INTO players VALUES (?,?,?,?,?)",
                            [(team_id, i, ign, ign.lower(), discord) for i, (ign, discord) in enumerate(players)])

    def team_row(self, team_id):
        row = self.db.execute("SELECT * FROM teams WHERE id=?", (team_id,)).fetchone()
        if row is None or row["status"] != "active":
            raise Refusal(404, "Team Not Found")
        return row

    def describe(self, row, private=False):
        status, position = self.place(row["id"])
        roster = self.roster(row["id"])
        out = dict(id=row["id"], name=row["name"], tricode=row["tricode"], status=status, position=position,
                   size=len(roster), checked_in=row["checked_in_at"] is not None,
                   players=[p["ign"] for p in roster], color=row["color"], logo=self.logo_path(row))
        if private:
            out.update(players=roster, registered_at=iso(row["created_at"]), checked_in_at=iso(row["checked_in_at"]))
        return out

    @staticmethod
    def logo_path(row):
        """API path of the team's logo (versioned so browsers refetch after a change), or None."""
        return f"/v1/teams/{row['id']}/logo?v={row['logo_version']}" if row["logo"] else None

    def set_logo(self, team_id, data, token=None, admin=False):
        with self.lock:
            if admin:
                self.team_row(team_id)
                if self.finalized():
                    raise Refusal(409, "The Field Is Final")
            else:
                self.authorize(team_id, token)
                self.require_phase("open")
            size = image_size(data)
            if size is None:
                raise Refusal(400, "Logos Must Be PNG Or JPG", "logo")
            kind, width, height = size
            if width != height:
                raise Refusal(400, f"Logos Must Be Square (This One Is {width}x{height})", "logo")
            if not LOGO_MIN <= width <= LOGO_MAX:
                raise Refusal(400, f"Logos Must Be {LOGO_MIN}x{LOGO_MIN} To {LOGO_MAX}x{LOGO_MAX}", "logo")
            self.logo_dir.mkdir(parents=True, exist_ok=True)
            tmp = self.logo_dir / f"{team_id}.tmp"
            tmp.write_bytes(data)
            tmp.replace(self.logo_dir / f"{team_id}.{kind}")
            for old in self.logo_dir.glob(f"{team_id}.*"):
                if old.suffix not in (f".{kind}",):
                    old.unlink(missing_ok=True)
            self.db.execute("UPDATE teams SET logo=?, logo_version=logo_version+1, updated_at=? WHERE id=?",
                            (kind, self.clock(), team_id))
            self.log(team_id, "logo", f"{width}x{height} {kind}")
            return self.describe(self.team_row(team_id), private=True)

    def logo(self, team_id):
        row = self.db.execute("SELECT logo FROM teams WHERE id=?", (team_id,)).fetchone()
        if row is None or not row["logo"]:
            raise Refusal(404, "No Logo")
        path = self.logo_dir / f"{team_id}.{row['logo']}"
        if not path.exists():
            raise Refusal(404, "No Logo")
        return ("image/png" if row["logo"] == "png" else "image/jpeg"), path.read_bytes()

    # ---- public API -----------------------------------------------------
    def overview(self):
        ids = self.active_ids()
        return dict(event=self.name, phase=self.phase(), cap=self.cap,
                    berths_taken=min(len(ids), self.cap), waitlist=max(0, len(ids) - self.cap),
                    open_at=iso(self.open_at), deadline=iso(self.deadline),
                    checkin_opens=iso(self.checkin_opens), first_match=iso(self.first_match),
                    roster_min=ROSTER_MIN, roster_max=ROSTER_MAX)

    def listing(self):
        if self.finalized():
            rows = self.db.execute("SELECT * FROM teams WHERE final_slot IS NOT NULL ORDER BY final_slot")
        else:
            rows = self.db.execute("SELECT * FROM teams WHERE status='active' ORDER BY seq")
        return dict(teams=[self.describe(r) for r in rows])

    def register(self, body):
        with self.lock:
            self.require_phase("open")
            name, code, color, players = self.clean_team(body)
            token = secrets.token_urlsafe(24)
            now = self.clock()
            self.db.execute("BEGIN IMMEDIATE")
            try:
                while True:
                    team_id = "T" + secrets.token_hex(4)
                    if not self.db.execute("SELECT 1 FROM teams WHERE id=?", (team_id,)).fetchone():
                        break
                self.db.execute("INSERT INTO teams (id,name,name_key,tricode,color,token_hash,created_at,updated_at) "
                                "VALUES (?,?,?,?,?,?,?,?)", (team_id, name, name.lower(), code, color, hash_token(token), now, now))
                self.write_roster(team_id, players)
                self.log(team_id, "registered", name)
                self.db.execute("COMMIT")
            except BaseException:
                self.db.execute("ROLLBACK")
                raise
            result = self.describe(self.team_row(team_id), private=True)
            result["token"] = token
            return result

    def authorize(self, team_id, token):
        row = self.team_row(team_id)
        if not token or not hmac.compare_digest(row["token_hash"], hash_token(token)):
            raise Refusal(403, "That Edit Link Isn't Valid")
        return row

    def team(self, team_id, token):
        return self.describe(self.authorize(team_id, token), private=True)

    def update(self, team_id, body, token=None, admin=False):
        with self.lock:
            row = self.team_row(team_id) if admin else self.authorize(team_id, token)
            if not admin:
                self.require_phase("open")
            elif self.finalized():
                raise Refusal(409, "The Field Is Final")
            name, code, color, players = self.clean_team(body, exclude=team_id)
            self.db.execute("BEGIN IMMEDIATE")
            try:
                self.db.execute("UPDATE teams SET name=?, name_key=?, tricode=?, color=?, updated_at=? WHERE id=?",
                                (name, name.lower(), code, color, self.clock(), team_id))
                self.write_roster(team_id, players)
                if admin and "checked_in" in body:
                    self.db.execute("UPDATE teams SET checked_in_at=? WHERE id=?",
                                    (self.clock() if body["checked_in"] else None, team_id))
                self.log(team_id, "admin_edit" if admin else "edited", name)
                self.db.execute("COMMIT")
            except BaseException:
                self.db.execute("ROLLBACK")
                raise
            return self.describe(self.team_row(row["id"]), private=True)

    def withdraw(self, team_id, token=None, admin=False):
        with self.lock:
            if not admin:
                self.authorize(team_id, token)
            else:
                self.team_row(team_id)
            if self.finalized():
                raise Refusal(409, "The Field Is Final")
            before = self.berth_ids()
            self.db.execute("BEGIN IMMEDIATE")
            try:
                self.db.execute("UPDATE teams SET status=?, updated_at=? WHERE id=?",
                                ("removed" if admin else "withdrawn", self.clock(), team_id))
                self.log(team_id, "removed" if admin else "withdrawn")
                self.log_promotions(before)
                self.db.execute("COMMIT")
            except BaseException:
                self.db.execute("ROLLBACK")
                raise
            return dict(ok=True)

    def checkin(self, team_id, token):
        with self.lock:
            self.authorize(team_id, token)
            self.require_phase("checkin")
            self.db.execute("UPDATE teams SET checked_in_at=COALESCE(checked_in_at, ?) WHERE id=?",
                            (self.clock(), team_id))
            self.log(team_id, "checked_in")
            return self.describe(self.team_row(team_id), private=True)

    # ---- private notifications -------------------------------------------
    NOTIFY_ACTIONS = {"registered": "New signup", "edited": "Roster edited", "withdrawn": "Withdrew",
                      "removed": "Removed by an admin", "promoted": "Moved off the waitlist",
                      "checked_in": "Checked in"}

    def pending_notices(self, limit=20):
        """Log lines not yet sent to the webhook, oldest first, as (rowid, text).

        The last sent log row is kept in meta, so a restart or a failed post
        never loses a signup: the next pass sends it."""
        with self.lock:
            row = self.db.execute("SELECT value FROM meta WHERE key='notified'").fetchone()
            if row is None:   # first run: start from now, don't replay history
                last = self.db.execute("SELECT COALESCE(MAX(rowid), 0) FROM log").fetchone()[0]
                self.db.execute("INSERT OR REPLACE INTO meta VALUES ('notified', ?)", (str(last),))
                return []
            out = []
            for l in self.db.execute("SELECT rowid, * FROM log WHERE rowid > ? ORDER BY rowid LIMIT ?",
                                     (int(row["value"]), limit)):
                label = self.NOTIFY_ACTIONS.get(l["action"])
                team = self.db.execute("SELECT * FROM teams WHERE id=?", (l["team_id"],)).fetchone() if label else None
                out.append((l["rowid"], self.notice_text(label, team) if team else None))
            return out

    def notice_text(self, label, team):
        roster = self.roster(team["id"])
        status, position = self.place(team["id"])
        where = (f"berth {position} of {self.cap}" if status == "berth" else
                 f"waitlist #{position}" if status == "waitlist" else "no longer entered")
        active = len(self.active_ids())
        players = ", ".join(f"{p['ign']} ({p['discord']})" for p in roster)
        return (f"**{label}: {team['name']} [{team['tricode']}]** ({where})\n"
                f"Captain: {roster[0]['discord'] if roster else '?'} · {len(roster)} players: {players}\n"
                f"{self.name}: {min(active, self.cap)}/{self.cap} berths filled, {max(active - self.cap, 0)} on the waitlist")

    def mark_notified(self, rowid):
        with self.lock:
            self.db.execute("INSERT OR REPLACE INTO meta VALUES ('notified', ?)", (str(rowid),))

    def notify_loop(self, post=None, interval=10, once=False):
        """Send pending notices to EVENTS_NOTIFY_WEBHOOK; retries on the next pass if Discord fails."""
        post = post or self.post_webhook
        while True:
            try:
                for rowid, text in self.pending_notices():
                    if text:
                        post(text)
                    self.mark_notified(rowid)
            except Exception as exc:   # network down or rate limited: keep the row, try again later
                print("Notify failed:", type(exc).__name__, flush=True)
            if once:
                return
            time.sleep(interval)

    def post_webhook(self, text):
        data = json.dumps(dict(content=text[:1900], allowed_mentions=dict(parse=[]))).encode()
        request = urllib.request.Request(self.notify_url, data=data, method="POST",
                                         headers={"Content-Type": "application/json", "User-Agent": "relay-events"})
        urllib.request.urlopen(request, timeout=10).read()

    # ---- admin ----------------------------------------------------------
    def is_admin(self, key):
        return bool(self.admin_key) and bool(key) and hmac.compare_digest(self.admin_key, key)

    def admin_listing(self):
        rows = self.db.execute("SELECT * FROM teams ORDER BY seq")
        teams = []
        for r in rows:
            item = self.describe(r, private=True) if r["status"] == "active" else dict(
                id=r["id"], name=r["name"], tricode=r["tricode"], status=r["status"], players=self.roster(r["id"]))
            item["final_slot"] = r["final_slot"]
            teams.append(item)
        log = [dict(at=iso(l["at"]), team=l["team_id"], action=l["action"], detail=l["detail"])
               for l in self.db.execute("SELECT * FROM log ORDER BY at DESC LIMIT 200")]
        return dict(overview=self.overview(), teams=teams, log=log)

    def finalize(self):
        """Fix the field: checked-in berth teams keep their place, and each berth
        whose team didn't check in goes to the next checked-in waitlist team."""
        with self.lock:
            if self.finalized():
                raise Refusal(409, "The Field Is Already Final")
            if self.phase() in ("not_open", "upcoming", "open"):
                raise Refusal(409, "Signups Are Still Open")
            rows = list(self.db.execute("SELECT * FROM teams WHERE status='active' ORDER BY seq"))
            checked = [r for r in rows if r["checked_in_at"] is not None]
            field = sorted(checked[: self.cap], key=lambda r: r["seq"])
            self.db.execute("BEGIN IMMEDIATE")
            try:
                draw = list(range(1, len(field) + 1))
                secrets.SystemRandom().shuffle(draw)   # Stage 1 draw is random (Ryan, 12/7)
                for slot, r in enumerate(field, 1):
                    self.db.execute("UPDATE teams SET final_slot=?, draw=? WHERE id=?", (slot, draw[slot - 1], r["id"]))
                self.db.execute("INSERT INTO meta VALUES ('final', ?)", (str(self.clock()),))
                self.log(None, "finalized", f"{len(field)} teams")
                self.db.execute("COMMIT")
            except BaseException:
                self.db.execute("ROLLBACK")
                raise
            return self.export()

    def export(self):
        """teams.json for the event service: the final field if fixed, else the current berths.
        stage1_draw is the random Stage 1 draw (1..12), set when the field is finalized."""
        if self.finalized():
            rows = list(self.db.execute("SELECT * FROM teams WHERE final_slot IS NOT NULL ORDER BY draw"))
        else:
            rows = list(self.db.execute("SELECT * FROM teams WHERE status='active' ORDER BY seq LIMIT ?", (self.cap,)))
        teams = []
        for seed, r in enumerate(rows, 1):
            roster = self.roster(r["id"])
            teams.append(dict(id=r["id"], name=r["name"], tricode=r["tricode"], color=r["color"],
                              logo=self.logo_path(r), signup_order=seed,
                              stage1_draw=r["draw"],
                              captain=roster[0]["ign"] if roster else None,
                              players=roster[:ROSTER_MIN], subs=roster[ROSTER_MIN:],
                              checked_in=r["checked_in_at"] is not None))
        return dict(event=self.slug, name=self.name, final=self.finalized(),
                    generated_at=iso(self.clock()), teams=teams)

ADMIN_PAGE = """<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="robots" content="noindex">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Signups (Admin)</title>
<style>body{background:#0a0c1a;color:#eef1fb;font:15px/1.5 system-ui,sans-serif;margin:0;padding:24px}
h1{font-size:22px;margin:0 0 4px}.dim{color:#8a92b8}table{border-collapse:collapse;width:100%;margin-top:16px}
th,td{text-align:left;padding:8px 10px;border-bottom:1px solid #2a2f5c;vertical-align:top}th{color:#8a92b8;font-weight:600}
.berth{color:#4fc3f7}.waitlist{color:#ffc857}.gone{color:#ff5d73}input,button{font:inherit;padding:8px 12px;border-radius:8px;border:1px solid #2a2f5c;background:#121530;color:#eef1fb}
button{background:#4fc3f7;color:#06121c;border:0;cursor:pointer}#err{color:#ff5d73}</style></head><body>
<h1>Signups</h1><div class="dim" id="sum">Enter the admin key to see every team.</div>
<form id="f"><input id="k" type="password" placeholder="Admin Key" autocomplete="current-password" size="40">
<button>Show Signups</button> <button type="button" id="csv">Download CSV</button></form><div id="err"></div>
<table id="t" hidden><thead><tr><th>#</th><th>Team</th><th>Place</th><th>Players (Discord)</th><th>Signed Up</th><th>Check-In</th></tr></thead><tbody></tbody></table>
<script>
const k=document.getElementById('k');k.value=sessionStorage.getItem('ak')||'';let data=null;
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
async function load(){document.getElementById('err').textContent='';
 const r=await fetch('/v1/admin/teams',{headers:{Authorization:'Bearer '+k.value}});
 if(!r.ok){document.getElementById('err').textContent=r.status==403?'That Admin Key Is Not Right.':'Could Not Load ('+r.status+').';return}
 sessionStorage.setItem('ak',k.value);data=await r.json();const o=data.overview||{};
 const act=data.teams.filter(t=>t.status==='berth'||t.status==='waitlist');
 document.getElementById('sum').textContent=act.length+' teams entered ('+act.filter(t=>t.status==='berth').length+' in berths), '+(data.teams.length-act.length)+' withdrawn or removed. Refreshes every 30 seconds.';
 document.querySelector('#t tbody').innerHTML=data.teams.map((t,i)=>{const cls=t.status==='berth'||t.status==='waitlist'?t.status:'gone';
  const place=t.status==='berth'?'Berth '+t.position:t.status==='waitlist'?'Waitlist '+t.position:t.status;
  return '<tr><td>'+(i+1)+'</td><td><b>'+esc(t.name)+'</b> ['+esc(t.tricode)+']</td><td class="'+cls+'">'+esc(place)+'</td><td>'+
  (t.players||[]).map(p=>esc(p.ign)+' <span class=dim>('+esc(p.discord)+')</span>').join('<br>')+'</td><td>'+esc((t.registered_at||'').replace('T',' ').slice(0,16))+'</td><td>'+(t.checked_in?'Yes':'')+'</td></tr>'}).join('');
 document.getElementById('t').hidden=false}
document.getElementById('f').onsubmit=e=>{e.preventDefault();load()};
document.getElementById('csv').onclick=()=>{if(!data)return;const rows=[['team','tricode','status','position','ign','discord','registered_at']];
 data.teams.forEach(t=>(t.players||[]).forEach(p=>rows.push([t.name,t.tricode,t.status,t.position??'',p.ign,p.discord,t.registered_at||''])));
 const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([rows.map(r=>r.map(v=>'"'+String(v).replace(/"/g,'""')+'"').join(',')).join('\\n')],{type:'text/csv'}));a.download='signups.csv';a.click()};
if(k.value)load();setInterval(()=>{if(data)load()},30000);
</script></body></html>"""


class Handler(BaseHTTPRequestHandler):
    server_version = "relay-events"

    def cors(self):
        origin = self.headers.get("Origin")
        if origin and origin in self.server.events.origins:
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")

    def send_json(self, status, body):
        encoded = json.dumps(body).encode()
        self.send_response(status)
        self.cors()
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def send_image(self, content_type, data):
        self.send_response(200)
        self.cors()
        self.send_header("Content-Type", content_type)
        self.send_header("Cache-Control", "public, max-age=300")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def image_body(self):
        if self.headers.get_content_type() not in ("image/png", "image/jpeg"):
            raise Refusal(415, "Logos Must Be PNG Or JPG", "logo")
        length = int(self.headers.get("Content-Length", "-1"))
        if not 0 < length <= LOGO_BYTES:
            raise Refusal(413, "Logos Must Be 1 MB Or Smaller", "logo")
        self.connection.settimeout(15)
        return self.rfile.read(length)

    def client_ip(self):
        # Behind Caddy every request comes from 127.0.0.1; trust its header then.
        forwarded = self.headers.get("X-Forwarded-For", "")
        if self.server.events.trust_proxy and forwarded:
            return forwarded.split(",")[-1].strip()
        return self.client_address[0]

    def bearer(self):
        value = self.headers.get("Authorization", "")
        return value[7:].strip() if value.startswith("Bearer ") else ""

    def body(self):
        if self.headers.get_content_type() != "application/json":
            raise Refusal(415, "JSON Required")
        length = int(self.headers.get("Content-Length", "-1"))
        if not 0 < length <= MAX_BODY:
            raise Refusal(400, "Invalid Body Length")
        self.connection.settimeout(5)
        return json.loads(self.rfile.read(length))

    def do_OPTIONS(self):
        self.send_response(204)
        self.cors()
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.send_header("Access-Control-Max-Age", "600")
        self.end_headers()

    def handle_any(self, method):
        events = self.server.events
        path = self.path.split("?", 1)[0]
        try:
            if (method, path) == ("GET", "/admin"):
                return self.send_admin_page()
            if path.startswith("/v1/admin"):
                if not events.is_admin(self.bearer()):
                    raise Refusal(403, "Admin Key Required")
            elif method != "GET":
                events.rate_limit(self.client_ip())
            with events.lock:
                result = self.route(method, path)
            if isinstance(result, tuple):
                self.send_image(*result)
            else:
                self.send_json(200, result)
        except Refusal as exc:
            body = dict(error=str(exc))
            if exc.field:
                body["field"] = exc.field
            self.send_json(exc.status, body)
        except (ValueError, RecursionError, TypeError):
            self.send_json(400, dict(error="Invalid JSON Request"))
        except sqlite3.IntegrityError:
            self.send_json(409, dict(error="That Name Or Tri Code Was Just Taken"))

    def route(self, method, path):
        events = self.server.events
        match = TEAM_PATH.match(path)
        route = (method, path)
        if route == ("GET", "/v1/health"):
            result = dict(ok=True)
        elif route == ("GET", "/v1/event"):
            result = events.overview()
        elif route == ("GET", "/v1/teams"):
            result = events.listing()
        elif route == ("POST", "/v1/teams"):
            result = events.register(self.body())
            print("Registered", result["id"], flush=True)
        elif route == ("GET", "/v1/admin/teams"):
            result = events.admin_listing()
        elif route == ("GET", "/v1/admin/export"):
            result = events.export()
        elif route == ("POST", "/v1/admin/open"):
            result = events.set_open(True)
        elif route == ("POST", "/v1/admin/close"):
            result = events.set_open(False)
        elif route == ("POST", "/v1/admin/finalize"):
            result = events.finalize()
        elif match and not match.group(1):
            team_id, sub = match.group(2), match.group(3)
            if sub == "/checkin" and method == "POST":
                result = events.checkin(team_id, self.bearer())
            elif sub == "/logo" and method == "GET":
                result = events.logo(team_id)
            elif sub == "/logo" and method == "PUT":
                result = events.set_logo(team_id, self.image_body(), token=self.bearer())
            elif sub:
                raise Refusal(405, "Method Not Allowed")
            elif method == "GET":
                result = events.team(team_id, self.bearer())
            elif method == "PUT":
                result = events.update(team_id, self.body(), token=self.bearer())
            elif method == "DELETE":
                result = events.withdraw(team_id, token=self.bearer())
            else:
                raise Refusal(405, "Method Not Allowed")
        elif match and match.group(1) and match.group(3) == "/logo" and method == "PUT":
            result = events.set_logo(match.group(2), self.image_body(), admin=True)
        elif match and match.group(1) and not match.group(3):
            team_id = match.group(2)
            if method == "PUT":
                result = events.update(team_id, self.body(), admin=True)
            elif method == "DELETE":
                result = events.withdraw(team_id, admin=True)
            else:
                raise Refusal(405, "Method Not Allowed")
        else:
            raise Refusal(404, "Unknown Endpoint")
        return result

    def send_admin_page(self):
        """The private signup list: asks for the admin key in the browser and reads /v1/admin/teams."""
        data = ADMIN_PAGE.encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Robots-Tag", "noindex")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; img-src 'self'")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self.handle_any("GET")

    def do_POST(self):
        self.handle_any("POST")

    def do_PUT(self):
        self.handle_any("PUT")

    def do_DELETE(self):
        self.handle_any("DELETE")

    def log_message(self, fmt, *args):
        pass  # no IPs or tokens in the journal


if __name__ == "__main__":
    server = ThreadingHTTPServer((os.environ.get("HOST", "127.0.0.1"), int(os.environ.get("PORT", 7790))), Handler)
    server.events = Events(os.environ)
    if server.events.notify_url:
        threading.Thread(target=server.events.notify_loop, daemon=True).start()
    server.serve_forever()
