"""Deterministic Delta Cup format. Public views are detached JSON values."""
from copy import deepcopy
from math import isfinite

FORMAT = {
    "rotation": [
        [[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 12]],
        [[9, 1, 10], [6, 12, 2], [5, 3, 8], [11, 7, 4]],
        [[8, 4, 1], [2, 10, 7], [3, 6, 11], [12, 9, 5]],
    ],
    "points": [2, 1, 0],
    "round4_multiplier": 2,
    "series": {"stage1": 1, "playin": 3, "stage2": 3, "GF": 5},
}
BASES = ["blue", "red", "green"]
ROUNDS = [[f"S1R{n}{letter}" for letter in "ABCD"] for n in range(1, 5)]
BRACKET = ["PI", "US1", "US2", "UF", "LR1a", "LR1b", "LR2a", "LR2b", "LS", "LF", "GF"]
FEEDS = {
    "PI": ["LR1a", "LR1b"], "US1": ["UF", "LR2b"], "US2": ["UF", "LR2a"],
    "LR1a": ["LR2a", "LR2b"], "LR1b": ["LR2a", "LR2b"],
    "LR2a": ["LS"], "LR2b": ["LS"], "LS": ["LF"], "UF": ["LF", "GF"], "LF": ["GF"],
}
for r, ids in enumerate(ROUNDS):
    for mid in ids:
        FEEDS[mid] = ROUNDS[r + 1] if r < 3 else ["PI", "US1", "US2", "LR1a", "LR1b"]


class EventError(ValueError):
    """An action the referee can correct."""


def require(ok, message):
    if not ok:
        raise EventError(message)


def permutation(value, options):
    return (isinstance(value, list) and len(value) == len(options)
            and all(value.count(option) == 1 for option in options))


def seconds(value):
    return type(value) in (int, float) and value >= 0 and (type(value) is int or isfinite(value))


class DeltaCup:
    def __init__(self, teams: list[dict]):
        require(isinstance(teams, list) and len(teams) == 12, "Expected exactly 12 teams")
        for team in teams:
            require(isinstance(team, dict) and all(isinstance(team.get(k), str) and team[k].strip()
                    for k in ("id", "name")), "Each team needs an ID and name")
            require(type(team.get("stage1_draw")) is int, "Each team needs a numeric draw slot")
        for key in ("id", "name"):
            require(len({t[key] for t in teams}) == 12, f"Duplicate team {key}")
        require({t["stage1_draw"] for t in teams} == set(range(1, 13)), "Draw slots must be distinct from 1 to 12")
        self._teams = deepcopy(sorted(teams, key=lambda t: t["stage1_draw"]))
        self._ids = [t["id"] for t in self._teams]
        self._history = []
        self._started = set()
        self._games = {}
        self._choices = {}
        self._awards = {}
        self._render()

    def to_state(self):
        return deepcopy({"teams": self._teams, "actions": self._history})

    @classmethod
    def from_state(cls, state):
        require(isinstance(state, dict) and isinstance(state.get("actions"), list), "Invalid event state")
        cup = cls(state.get("teams"))
        actions = {"start": cup.mark_started, "step": cup.apply_step, "game": cup.record_game,
                   "void": cup.void_game, "award": cup.set_series_winner}
        for entry in state["actions"]:
            require(isinstance(entry, list) and entry and isinstance(entry[0], str)
                    and entry[0] in actions, "Invalid saved action")
            try:
                changed = actions[entry[0]](*entry[1:])
                require(changed is not False, "Duplicate game in saved history")
            except (TypeError, KeyError) as error:
                raise EventError("Invalid saved action arguments") from error
        return cup

    def _changed(self, *action):
        self._history.append(deepcopy(list(action)))
        self._render()

    def matches(self):
        return deepcopy(list(self._matches.values()))

    def ready_matches(self):
        return deepcopy([m for m in self._matches.values() if m["status"] == "ready"])

    def pending_steps(self):
        return deepcopy([step for _, step in self._pending])

    def standings(self):
        return deepcopy(self._table)

    def phase(self):
        return self._phase

    def _decision(self, key, kind, mid, team, options, label):
        if key in self._choices:
            return self._choices[key]
        self._pending.append((key, dict(kind=kind, match=mid, team=team, options=options, label=label)))
        return None

    def _table_at(self, rounds, decide):
        rows = {t["id"]: dict(team=t["id"], name=t["name"], tricode=t.get("tricode", ""),
                points=0, rounds=[None]*4, firsts=0, cores=0, survived=0) for t in self._teams}
        shared = []
        for r, ids in enumerate(ROUNDS[:rounds]):
            for mid in ids:
                order = self._matches[mid]["placement"]
                if not order:
                    continue
                shared.append(order)
                games = self._games.get(mid, [])
                game = games[0] if games else {}
                for i, team in enumerate(order):
                    row = rows[team]
                    cores = game.get("cores_credited", {}).get(team, 0)
                    points = FORMAT["points"][i] * (FORMAT["round4_multiplier"] if r == 3 else 1)
                    points += cores + int(game.get("reactor_captures", {}).get(team, 0) > 0)
                    out = game.get("eliminated_at", {}).get(team)
                    row["rounds"][r] = points
                    row["points"] += points
                    row["survived"] += game.get("duration", 0) if out is None else out
                    row["firsts"] += int(i == 0)
                    row["cores"] += cores

        result = []
        def rank(group):
            if len(group) > 1:
                above = {t: 0 for t in group}
                for placement in shared:
                    rivals = [t for t in placement if t in above]
                    for i, t in enumerate(rivals):
                        above[t] += len(rivals) - 1 - i
                for field in ("points", "firsts", "cores", "shared", "survived"):
                    buckets = {}
                    for t in group:
                        score = above[t] if field == "shared" else rows[t][field]
                        buckets.setdefault(score, []).append(t)
                    if len(buckets) > 1:
                        for score in sorted(buckets, reverse=True):
                            rank(buckets[score])
                        return
                if decide:
                    key = ("table", rounds, tuple(group))
                    ordered = self._decision(key, "tiebreak", None, None, group,
                                             "Order tied teams: " + ", ".join(rows[t]["name"] for t in group))
                    if ordered:
                        for team in ordered:
                            rank([team])
                        return
            place = len(result) + 1
            for t in group:
                result.append(dict(rows[t], place=place, tied=len(group) > 1))
        rank(self._ids)
        return result

    def _render(self):
        self._pending = []
        self._eligible = set()
        self._matches = {}
        for mid in sum(ROUNDS, []) + BRACKET:
            stage = "stage1" if mid.startswith("S1") else "playin" if mid == "PI" else "stage2"
            delta = stage == "stage1"
            n = 3 if delta else 2
            self._matches[mid] = dict(id=mid, stage=stage, map="delta" if delta else "spire" if mid=="PI" else "prime",
                team_size=3 if delta else 5, series=FORMAT["series"].get(mid, FORMAT["series"][stage]),
                teams=[], first_team=0 if delta else None, start_wins=[0]*n, status="waiting", games=[],
                wins=[0]*n, winner=None, placement=None, decided_by=None)
        for ids, rotation in zip(ROUNDS, FORMAT["rotation"]):
            for mid, lobby in zip(ids, rotation):
                self._matches[mid]["teams"] = [self._ids[slot-1] for slot in lobby]
        for r, ids in enumerate(ROUNDS):
            self._phase = f"stage1_round{r+1}"
            if r == 3:
                ranked = self._table_at(3, True)
                if any(t["tied"] for t in ranked):
                    self._table = ranked
                    return
            for i, mid in enumerate(ids):
                if r < 3:
                    seats = self._matches[mid]["teams"]
                else:
                    group = [t["team"] for t in ranked[i*3:i*3+3]]
                    seats = self._bases(mid, group)
                if seats:
                    self._seat(mid, seats)
            if not all(self._matches[m]["status"] == "done" for m in ids):
                self._table = self._table_at(r+1, False)
                # Before any round-four result, keep the referee's round-three order.
                if r == 3 and not any(self._matches[m]["placement"] for m in ids):
                    self._table = ranked
                return
        self._table = self._table_at(4, True)
        if any(t["tied"] for t in self._table):
            return
        self._bracket([t["team"] for t in self._table])

    def _bases(self, mid, group):
        remaining = BASES.copy()
        seats = [None]*3
        for i, team in enumerate(group[:2]):
            pick = self._decision((mid, "base", i), "base_pick", mid, team, remaining.copy(), "Choose a Delta base")
            if pick is None:
                return []
            remaining.remove(pick)
            seats[BASES.index(pick)] = team
        seats[BASES.index(remaining[0])] = group[2]
        return seats

    def _bracket(self, order):
        def winner(mid):
            return self._matches[mid]["winner"]
        def loser(mid):
            m = self._matches[mid]
            return next((t for t in m["teams"] if t != m["winner"]), None) if m["winner"] else None
        def draw(mid, pair):
            if all(pair):
                self._seat(mid, pair, higher=min(pair, key=seeds.index) if mid != "GF" else pair[0])
        self._phase = "playin"
        challenger = winner("S1R4D")
        if challenger in order[:8]:
            challenger = order[8]
        self._seat("PI", [order[7], challenger], higher=order[7])
        seeds = order[:7] + [winner("PI")]
        for offset, pick_id, match, other in [(0, "seed1_pick", "US1", "US2"), (4, "seed5_pick", "LR1a", "LR1b")]:
            if offset and not winner("PI"):
                continue
            options = seeds[offset+1:offset+4]
            choice = self._decision((match, pick_id), pick_id, match, seeds[offset], options,
                                    "Seed 5 picks its lower bracket opponent" if offset else "Seed 1 picks its upper semifinal opponent")
            if choice is not None:
                draw(match, [seeds[offset], choice])
                draw(other, [t for t in options if t != choice])
        if winner("PI"):
            self._phase = "stage2"
        draw("UF", [winner("US1"), winner("US2")])
        lower = [winner("LR1a"), winner("LR1b")]
        if all(lower):
            better, worse = sorted(lower, key=seeds.index)
            draw("LR2a", [better, loser("US2")])
            draw("LR2b", [worse, loser("US1")])
        draw("LS", [winner("LR2a"), winner("LR2b")])
        draw("LF", [winner("LS"), loser("UF")])
        draw("GF", [winner("UF"), winner("LF")])
        places = {}
        for pos, mid in [(2, "GF"), (3, "LF"), (4, "LS")]:
            if loser(mid):
                places[loser(mid)] = pos
        for pos, pair in [(5, ["LR2a", "LR2b"]), (7, ["LR1a", "LR1b"])]:
            eliminated = [loser(mid) for mid in pair]
            if all(eliminated):
                for i, team in enumerate(sorted(eliminated, key=seeds.index)):
                    places[team] = pos+i
        if winner("GF"):
            places[winner("GF")] = 1
            self._phase = "done"
        for row in self._table:
            if row["team"] in places:
                row["final_place"] = places[row["team"]]
        for m in self._matches.values():
            m["final_place"] = {t: places[t] for t in m["teams"] if t in places}

    def _selection(self, mid, ids, chooser, prefix):
        def pick(kind, who, options, label):
            return self._decision((mid, "selection", prefix, kind), kind, mid, who, options, label)
        other = next(t for t in ids if t != chooser)
        first = pick("first_selection", chooser, ["side", "pick"], "Choose side or pick order")
        if first is None:
            return ids, None
        side_team = chooser if first == "side" else other
        pick_team = other if first == "side" else chooser
        answers = {}
        sequence = ["side", "pick_order"] if first == "side" else ["pick_order", "side"]
        for kind in sequence:
            side = kind == "side"
            value = pick(kind, side_team if side else pick_team, ["blue", "red"] if side else ["first", "second"],
                         "Choose a side" if side else "Choose pick order")
            if value is None:
                return ids, None
            answers[kind] = value
        sides = [side_team, pick_team] if answers["side"] == "blue" else [pick_team, side_team]
        drafts_first = pick_team if answers["pick_order"] == "first" else side_team
        return sides, sides.index(drafts_first)

    def _seat(self, mid, ids, higher=None):
        self._eligible.add(mid)
        m = self._matches[mid]
        games = self._games.get(mid, [])
        tally = {t: int(mid == "GF" and t == ids[0]) for t in ids}
        for game in games:
            tally[game["winner"]] += 1
        winner = next((t for t in ids if tally[t] > m["series"]//2), None)
        award = self._awards.get(mid)
        sides, first = ids, m["first_team"]
        if higher and not (award or winner):
            chooser = next(t for t in ids if t != games[-1]["winner"]) if games else higher
            sides, first = self._selection(mid, ids, chooser, tuple(g["key"] for g in games))
            if first is None and games:
                sides = games[-1]["sides"]
        elif higher and award:
            sides, first = award[3], award[4]
        elif higher and games:
            sides, first = games[-1]["sides"], games[-1]["first_team"]
        m.update(teams=sides, first_team=first, games=[g["key"] for g in games],
                 wins=[tally[t] for t in sides], start_wins=[int(mid=="GF" and t==ids[0]) for t in sides])
        m["status"] = "live" if mid in self._started else "ready" if first is not None else "waiting"
        if award:
            subject, reason, forfeit = award[:3]
            m["reason"] = reason
            if len(ids) == 3:
                others = [t for t in ids if t != subject]
                order = self._decision((mid, "award"), "forfeit_order", mid, None, others,
                                       "Order the remaining teams")
                if not order:
                    m["status"] = "live"
                    return
                m["placement"] = order+[subject] if forfeit else [subject]+order
                winner = m["placement"][0]
            else:
                winner = subject
            m["decided_by"] = "forfeit" if forfeit else "referee"
        elif winner:
            m["decided_by"] = "games"
            if len(ids) == 3:
                m["placement"] = games[-1]["placement"]
        if winner:
            m.update(winner=winner, status="done")

    def _match(self, mid):
        require(isinstance(mid, str) and mid in self._matches, "Unknown match")
        return self._matches[mid]

    def mark_started(self, match_id):
        require(self._match(match_id)["status"] == "ready", "Match is not ready")
        self._started.add(match_id)
        self._changed("start", match_id)

    def apply_step(self, kind, match_id, team_id, choice):
        for key, step in self._pending:
            if (kind, match_id, team_id) != (step["kind"], step["match"], step["team"]):
                continue
            options = step["options"]
            valid = permutation(choice, options) if kind in ("tiebreak", "forfeit_order") else choice in options
            if valid:
                self._choices[key] = deepcopy(choice)
                self._changed("step", kind, match_id, team_id, choice)
                return
        raise EventError("No pending decision accepts that choice for this team")

    def record_game(self, match_id, game):
        m = self._match(match_id)
        require(isinstance(game, dict) and isinstance(game.get("key"), str) and game["key"].strip(),
                "Missing game key")
        if any(game["key"] == g["key"] for games in self._games.values() for g in games):
            return False
        require(m["status"] == "live" and match_id not in self._awards, "Match is not live")
        require(m["first_team"] is not None, "Complete First Selection before recording a game")
        require(not game["key"].startswith("remake_"), "Remake files cannot count")
        require(game.get("decided_by") in (None, "referee", "surrender"), "Remakes or unknown decisions cannot count")
        ids = m["teams"]
        require(game.get("winner") in ids, "Winner does not play in this match")
        require(seconds(game.get("duration")), "Invalid game duration")
        if "teams" in game:
            require(permutation(game["teams"], ids), "Result teams do not match the match")
        if m["stage"] == "stage1":
            require(permutation(game.get("placement"), ids) and game["placement"][0] == game["winner"],
                    "Placement must list all match teams with the winner first")
        elif game.get("placement"):
            require(permutation(game["placement"], ids) and game["placement"][0] == game["winner"],
                    "Placement does not match the teams and winner")
        for k in ("reactor_captures", "cores_credited", "eliminated_at"):
            stats = game.get(k, {})
            require(isinstance(stats, dict) and all(t in ids for t in stats), "Unexpected team in game statistics")
            for v in stats.values():
                if k == "eliminated_at":
                    require(v is None or seconds(v) and v <= game["duration"], "Invalid elimination time")
                else:
                    require(type(v) is int and v >= 0, "Invalid game statistic")
        self._games.setdefault(match_id, []).append(dict(deepcopy(game), sides=ids[:], first_team=m["first_team"]))
        self._changed("game", match_id, game)
        return True

    def set_series_winner(self, match_id, team_id, reason):
        """Award a winner, or identify a Delta no-show and request the other two places."""
        m = self._match(match_id)
        require(match_id in self._eligible and m["status"] != "done" and match_id not in self._awards,
                "Match cannot be awarded now")
        require(team_id in m["teams"], "Team does not play in this match")
        require(isinstance(reason, str) and reason.strip(), "A reason is required")
        forfeit = reason.lower().startswith(("forfeit", "no-show", "no show"))
        self._awards[match_id] = (team_id, reason, forfeit, m["teams"][:], m["first_team"])
        self._started.add(match_id)
        self._changed("award", match_id, team_id, reason)

    def void_game(self, match_id, game_key):
        m = self._match(match_id)
        require(game_key in m["games"], "Unknown game for this match")
        descendants = set()
        todo = list(FEEDS.get(match_id, []))
        while todo:
            child = todo.pop()
            if child not in descendants:
                descendants.add(child)
                todo.extend(FEEDS.get(child, []))
        require(not self._started.intersection(descendants), "A dependent match has already started")
        games = self._games[match_id]
        index = m["games"].index(game_key)
        del games[index]
        self._awards.pop(match_id, None)
        for key in list(self._choices):
            owner = key[0]
            if owner in descendants or (owner == "table" and match_id in sum(ROUNDS[:key[1]], [])):
                del self._choices[key]
            elif owner == match_id and (key[1] == "award" or key[1] == "selection" and game_key in key[2]):
                del self._choices[key]
        self._changed("void", match_id, game_key)
