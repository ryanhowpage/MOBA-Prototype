"""Manager Night's rules: team sheets, the league, the final. Pure and deterministic.

Four teams play a round robin, then the top two play a best of three. The
contract is docs/events/manager-night.md. Public views are detached JSON values.
"""
import re
from copy import deepcopy
from math import isfinite

LANES = ["top", "jungle", "mid", "bottom", "bottom"]
SKILLS = {"farming": "Farming", "reactions": "Reactions", "fight_sense": "Fight Sense", "map_sense": "Map Sense"}
PLAN = {"group_up": "Group Up", "objectives": "Objectives", "towers": "Towers"}
COST = {1: 0, 2: 1, 3: 2, 4: 4, 5: 6}
BUDGET = 40
MAX_POOL = 3
MAX_BANS = 5
# Slots in draw order. The left team is blue and the right one picks first, so
# every team gets exactly one of the two advantages in every game, and nobody
# is on the same side for the whole league.
ROUNDS = [[("R1A", 0, 1), ("R1B", 2, 3)], [("R2A", 2, 0), ("R2B", 1, 3)], [("R3A", 3, 0), ("R3B", 1, 2)]]
LEAGUE = [mid for games in ROUNDS for mid, _, _ in games]
FINAL = ["F1", "F2", "F3"]
FIRST_TEAM = 1
DECISIONS = (None, "referee", "surrender")
# Four names for each lane, so a team that never saved a sheet still has its
# own five players. None is a Voyager's name.
DEFAULT_NAMES = [["Halyard", "Moth", "Tinder", "Osprey", "Pike"],
                 ["Bramble", "Juno", "Flint", "Wren", "Marlow"],
                 ["Cobalt", "Echo", "Saffron", "Rook", "Dune"],
                 ["Kestrel", "Basil", "Nettle", "Sorrel", "Quill"]]


class NightError(ValueError):
    """An action the desk or a manager can correct."""


def require(ok, message):
    if not ok:
        raise NightError(message)


def whole(value, low, high):
    return type(value) is int and low <= value <= high


def only_keys(data, keys, where):
    require(isinstance(data, dict), f"{where} is missing.")
    for key in data:
        require(key in keys, f"{where} has an unknown setting: {str(key)[:40]}.")
    for key in keys:
        require(key in data, f"{where} is missing {key}.")


def default_sheet(slot=0):
    return {"version": 1,
            "players": [{"name": DEFAULT_NAMES[slot % 4][seat], "lane": lane, "skills": dict.fromkeys(SKILLS, 3),
                         "style": 3, "pool": []} for seat, lane in enumerate(LANES)],
            "plan": dict.fromkeys(PLAN, 3), "bans": []}


def sheet_cost(sheet):
    return sum(COST[level] for player in sheet["players"] for level in player["skills"].values())


def voyager_list(value, limit, where, known):
    """Checks a pool or ban list. `known` is the Voyagers in the game, or empty to accept any ID."""
    require(isinstance(value, list), f"{where} must be a list of Voyagers.")
    require(len(value) <= limit, f"{where} can have at most {limit} Voyagers.")
    for i, voyager in enumerate(value):
        require(isinstance(voyager, str) and re.fullmatch(r"[a-z0-9_]{1,40}", voyager)
                and (not known or voyager in known), f"{where} has an unknown Voyager: {str(voyager)[:40]}.")
        require(voyager not in value[:i], f"{where} lists {(known or {}).get(voyager, voyager)} twice.")
    return list(value)


def check_sheet(sheet, known=None):
    """A clean copy of the sheet, or a NightError with a sentence a manager can act on.
    `known` maps each Voyager's ID to its name."""
    only_keys(sheet, ("version", "players", "plan", "bans"), "The team sheet")
    require(type(sheet["version"]) is int and sheet["version"] == 1,
            "This team sheet is from another version. Reload the page.")
    require(isinstance(sheet["players"], list) and len(sheet["players"]) == 5, "A team needs exactly 5 players.")
    players = []
    for seat, player in enumerate(sheet["players"]):
        label = f"Player {seat + 1}"
        only_keys(player, ("name", "lane", "skills", "style", "pool"), label)
        name = player["name"]
        require(isinstance(name, str) and name.strip(), f"{label} needs a name.")
        name = name.strip()
        require(len(name) <= 16, f"{label}'s name is too long. The limit is 16 characters.")
        require(re.fullmatch(r"[A-Za-z0-9 ._'&-]+", name),
                f"{label}'s name can only use letters, numbers, spaces and . _ ' & -")
        require(name not in [p["name"] for p in players], f"Two players are named {name}. Each name must be different.")
        require(player["lane"] == LANES[seat], f"{name}: the lane must be {LANES[seat]}.")
        only_keys(player["skills"], SKILLS, f"{name}'s skills")
        for key, title in SKILLS.items():
            require(whole(player["skills"][key], 1, 5), f"{name}: {title} must be 1 to 5.")
        require(whole(player["style"], 1, 5), f"{name}: Style must be 1 to 5.")
        pool = voyager_list(player["pool"], MAX_POOL, f"{name}'s pool", known)
        players.append({"name": name, "lane": LANES[seat], "skills": {k: player["skills"][k] for k in SKILLS},
                        "style": player["style"], "pool": pool})
    only_keys(sheet["plan"], PLAN, "The team plan")
    for key, title in PLAN.items():
        require(whole(sheet["plan"][key], 1, 5), f"Team plan: {title} must be 1 to 5.")
    bans = voyager_list(sheet["bans"], MAX_BANS, "The ban list", known)
    clean = {"version": 1, "players": players, "plan": {k: sheet["plan"][k] for k in PLAN}, "bans": bans}
    cost = sheet_cost(clean)
    require(cost <= BUDGET, f"Your skills cost {cost} points. The limit is {BUDGET}.")
    return clean


class ManagerNight:
    """The league and the final. The state is the list of actions taken, replayed on load."""

    def __init__(self, teams):
        require(isinstance(teams, list) and len(teams) == 4, "A night needs exactly 4 teams.")
        for team in teams:
            require(isinstance(team, dict) and all(isinstance(team.get(k), str) and team[k].strip()
                    for k in ("id", "name")), "Each team needs an ID and a name.")
        for key in ("id", "name"):
            require(len({t[key].casefold() for t in teams}) == 4, f"Two teams have the same {key}.")
        self._teams = deepcopy(teams)
        self._ids = [t["id"] for t in teams]
        self._history = []
        self._live = set()
        self._results = {}
        self._render()

    def to_state(self):
        return deepcopy({"teams": self._teams, "actions": self._history})

    @classmethod
    def from_state(cls, state):
        require(isinstance(state, dict) and isinstance(state.get("actions"), list), "Invalid night state")
        night = cls(state.get("teams"))
        actions = {"start": night.mark_started, "result": night.record_result, "void": night.void, "award": night.award}
        for entry in state["actions"]:
            require(isinstance(entry, list) and entry and isinstance(entry[0], str) and entry[0] in actions,
                    "Invalid saved action")
            try:
                actions[entry[0]](*entry[1:])
            except (TypeError, KeyError) as error:
                raise NightError("Invalid saved action arguments") from error
        return night

    # Views

    def matches(self):
        return deepcopy(list(self._matches.values()))

    def match(self, mid):
        return deepcopy(self._match(mid))

    def standings(self):
        return deepcopy(self._table)

    def phase(self):
        return self._phase

    def round(self):
        """The league round being played, or the final's game number."""
        return self._round

    def champion(self):
        return self._champion

    def next_match(self, team):
        """The team's match that isn't done yet: the live one, else the first to play."""
        rows = [m for m in self._matches.values() if team in m["teams"] and m["status"] != "done"]
        return deepcopy(next((m for m in rows if m["status"] == "live"), rows[0] if rows else None))

    def used(self, team, stage=None, skip=None):
        """Voyagers the team has played in this stage's finished matches, in order."""
        stage = stage or ("final" if self._phase in ("final", "done") else "league")
        out = []
        for m in self._matches.values():
            if m["stage"] == stage and m["status"] == "done" and team in m["teams"] and m["id"] != skip:
                out += [v for v in m["voyagers"][m["teams"].index(team)] if v not in out]
        return out

    # Rendering

    def _blank(self, mid, stage, rnd, teams):
        return dict(id=mid, stage=stage, round=rnd, teams=teams, first_team=FIRST_TEAM, status="waiting", winner=None,
                    kills=None, duration=None, decided_by=None, reason="", voyagers=[[], []])

    def _fill(self, m):
        result = self._results.get(m["id"])
        if result:
            m.update(deepcopy(result), status="done")
        elif m["id"] in self._live:
            m["status"] = "live"

    def _render(self):
        self._matches = {}
        blocked = set()
        for r, games in enumerate(ROUNDS):
            for mid, blue, red in games:
                m = self._matches[mid] = self._blank(mid, "league", r + 1, [self._ids[blue], self._ids[red]])
                self._fill(m)
                if m["status"] == "live":
                    blocked.update(m["teams"])
        # A match can start once both teams have finished their earlier ones.
        # After a void, that is the voided match again, before any later one.
        for m in self._matches.values():
            if m["status"] == "waiting" and not blocked.intersection(m["teams"]):
                m["status"] = "ready"
            if m["status"] != "done":
                blocked.update(m["teams"])
        self._table = self._rank_all()
        self._champion = None
        undone = [m["round"] for m in self._matches.values() if m["status"] != "done"]
        self._phase = "league" if self._history else "setup"
        self._round = min(undone, default=1)
        if undone:
            for n, mid in enumerate(FINAL[:2]):
                self._matches[mid] = self._blank(mid, "final", n + 1, [None, None])
            return
        self._phase = "final"
        first, second = (row["team"] for row in self._table[:2])
        wins = {first: 0, second: 0}
        playing = False  # An earlier game isn't done yet.
        for n, mid in enumerate(FINAL):
            if n == 2 and (playing or max(wins.values()) == 2):
                break
            # Sides swap every game. The league winner is blue in games 1 and 3.
            m = self._matches[mid] = self._blank(mid, "final", n + 1, [second, first] if n == 1 else [first, second])
            self._fill(m)
            if m["status"] == "done":
                wins[m["winner"]] += 1
                continue
            if m["status"] == "waiting" and not playing:
                m["status"] = "ready"
            if not playing:
                self._round = n + 1
            playing = True
        for team, count in wins.items():
            if count == 2:
                self._phase, self._champion, self._round = "done", team, sum(wins.values())

    def _rank_all(self):
        rows = {t: dict(team=t, place=0, played=0, wins=0, losses=0, kill_diff=0) for t in self._ids}
        spent = dict.fromkeys(self._ids, 0)
        beat = set()
        for mid in LEAGUE:
            m = self._matches[mid]
            if m["status"] != "done":
                continue
            loser = next(t for t in m["teams"] if t != m["winner"])
            beat.add((m["winner"], loser))
            rows[m["winner"]]["wins"] += 1
            rows[loser]["losses"] += 1
            spent[m["winner"]] += m["duration"] or 0
            for i, team in enumerate(m["teams"]):
                rows[team]["played"] += 1
                if m["kills"]:
                    rows[team]["kill_diff"] += m["kills"][i] - m["kills"][1 - i]

        order = []

        def rank(group, scores):
            """Splits a tied group by the first score that differs. Each smaller
            group starts over, so two teams left from three compare their own match."""
            if len(group) == 2 and tuple(group) in beat:
                return order.extend(group)
            if len(group) == 2 and tuple(group[::-1]) in beat:
                return order.extend(group[::-1])
            for score in scores:
                buckets = {}
                for team in group:
                    buckets.setdefault(score(team), []).append(team)
                if len(buckets) > 1:
                    for key in sorted(buckets, reverse=True):
                        rank(buckets[key], scores)
                    return None
            return order.extend(group)  # Draw order.
        for wins in (3, 2, 1, 0):
            group = [t for t in self._ids if rows[t]["wins"] == wins]
            if group:
                rank(group, [lambda t: rows[t]["kill_diff"], lambda t: -spent[t]])
        for place, team in enumerate(order, 1):
            rows[team]["place"] = place
        return [rows[t] for t in order]

    # Actions

    def _match(self, mid):
        require(isinstance(mid, str) and mid in self._matches, "Unknown match.")
        return self._matches[mid]

    def _changed(self, *action):
        self._history.append(deepcopy(list(action)))
        self._render()

    def mark_started(self, mid):
        require(self._match(mid)["status"] == "ready", f"{mid} is not ready to start.")
        self._live.add(mid)
        self._changed("start", mid)

    def record_result(self, mid, result):
        """`result`: winner, kills and voyagers in the match's side order, duration, decided_by."""
        m = self._match(mid)
        require(m["status"] == "live", f"{mid} is not live.")
        require(isinstance(result, dict) and result.get("winner") in m["teams"], "The winner did not play in this match.")
        duration, kills, voyagers = result.get("duration"), result.get("kills"), result.get("voyagers")
        require(type(duration) in (int, float) and isfinite(duration) and duration >= 0, "Invalid match length.")
        require(isinstance(kills, list) and len(kills) == 2 and all(type(k) is int and k >= 0 for k in kills),
                "Invalid kill count.")
        require(isinstance(voyagers, list) and len(voyagers) == 2 and
                all(isinstance(side, list) and all(isinstance(v, str) for v in side) for side in voyagers),
                "Invalid Voyager list.")
        require(result.get("decided_by") in DECISIONS, "Unknown way of deciding the match.")
        self._live.discard(mid)
        kept = {k: deepcopy(result.get(k)) for k in ("winner", "kills", "duration", "decided_by", "voyagers")}
        self._results[mid] = kept
        self._changed("result", mid, kept)

    def award(self, mid, winner, reason):
        m = self._match(mid)
        require(m["status"] in ("ready", "live"), f"{mid} can't be awarded now.")
        require(winner in m["teams"], "That team doesn't play in this match.")
        require(isinstance(reason, str) and reason.strip(), "Give a reason.")
        self._live.discard(mid)
        self._results[mid] = dict(winner=winner, decided_by="award", reason=reason.strip()[:200])
        self._changed("award", mid, winner, reason)

    def void(self, mid, reason):
        """Throws out a live or finished game, so it can be played again."""
        m = self._match(mid)
        require(m["status"] in ("live", "done"), f"{mid} has not been played.")
        require(isinstance(reason, str) and reason.strip(), "Give a reason.")
        later = FINAL if m["stage"] == "league" else FINAL[FINAL.index(mid) + 1:]
        require(not any(f in self._live or f in self._results for f in later),
                "A later game of the final has already started. Void that one first.")
        self._live.discard(mid)
        self._results.pop(mid, None)
        self._changed("void", mid, reason)
