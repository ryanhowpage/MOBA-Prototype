class_name MatchSetup
extends Resource
## Who plays in the match. Edit data/match_setup.tres to change the format
## (1v1, 2v2, 3v3 in the shared lane) or the champions, without touching code.
## The first champion on the blue team is yours; everyone else is a bot.
## The champion select screen (ui/champion_select.gd) can swap in a different
## champion for you and a different team size; see roster_for(). It can also
## pick each bot's champion and, on the 5v5 map, the lane each bot plays (or
## the jungle); see lineup_for(). Every champion plays at most once per
## match, across both teams; see match_lineups().

## Bot lane choices (5v5 map). Lane indexes follow the map's lane order
## (data/map/three_lane.tres: top, middle, bottom). Positionless: a lane is
## only where a bot plays, never a role.
const LANE_AUTO := -1
const LANE_JUNGLE := 3
const LANE_CHOICES := {LANE_AUTO: "Auto", 0: "Top", 1: "Mid", 2: "Bottom", LANE_JUNGLE: "Jungle"}

## Which mode the match plays. CLASSIC is two teams (the single lane, or
## the 5v5 map at five per team); THREE_TEAMS is three teams of three on the
## triangle map. Pick it here so both stay playable.
enum Mode { CLASSIC, THREE_TEAMS }
@export var mode: Mode = Mode.CLASSIC
## Champions per team in 3v3v3.
const THREE_TEAM_SIZE := 3

## Maps. Each has an id (used on the command line, `--map=prime`, and in
## online messages) and a player-facing name: The Spire (the single lane),
## Relay Prime (three lanes, with the team systems) and The Delta (the 3v3v3
## triangle, three teams). The Spire and Relay Prime take any team size;
## The Delta up to THREE_TEAM_SIZE a team. Without a map choice, single
## player picks by mode and size (core/main.gd, _build_map).
const MAP_PRIME := "prime"
const MAP_SPIRE := "spire"
const MAP_DELTA := "delta"
## Every map, in the order the map pickers cycle through them.
const MAPS: Array[String] = [MAP_PRIME, MAP_SPIRE, MAP_DELTA]
const MAP_TITLES := {MAP_PRIME: "Relay Prime", MAP_SPIRE: "The Spire", MAP_DELTA: "The Delta"}
const THREE_LANE_SIZE := 5


## The map a match with `size` champions per team plays on when nobody chose
## one: Relay Prime for 5v5, otherwise The Spire.
static func default_map(size: int) -> String:
	return MAP_PRIME if size >= THREE_LANE_SIZE else MAP_SPIRE


## Single player (two teams): the map for `size` per team when the player
## picked map `picked` in the menu or on Voyager select. Only The Spire
## overrides the size default, so a 5v5 can play the single lane too;
## anything else ("" included) is default_map(size).
static func two_team_map(size: int, picked := "") -> String:
	if picked == MAP_SPIRE and size <= max_size_on(MAP_SPIRE):
		return MAP_SPIRE
	return default_map(size)


## `id` if it names a map, otherwise the default map for `size`.
static func checked_map(id: String, size: int) -> String:
	return id if id in MAPS else default_map(size)


## The player-facing name of map `id` ("" or unknown: the default for `size`).
static func map_title(id: String, size := THREE_LANE_SIZE) -> String:
	if id.begins_with("holdout_"):
		var held := HoldoutRules.get_rules().map_named(id)
		if held != null:
			return held.display_name
	return MAP_TITLES[checked_map(id, size)]


## The name of the map a match with `size` champions per team plays on, on
## map `id` if given (otherwise the default for that size).
static func map_name(size: int, id := "") -> String:
	return map_title(id, size)


## The map after `id` in MAPS, wrapping around (for "next map" buttons).
static func next_map(id: String) -> String:
	var at := MAPS.find(id)
	return MAPS[(at + 1) % MAPS.size()]


## The team-size label for `size` per team on map `id`: "3v3v3" on The
## Delta (three teams), otherwise "5v5", "2v2" and so on.
static func size_label(size: int, id := "") -> String:
	var parts := PackedStringArray()
	for i in teams_on(id):
		parts.append(str(size))
	return "v".join(parts)


## How many teams play on map `id`: three on The Delta, otherwise two.
static func teams_on(id: String) -> int:
	return 3 if id == MAP_DELTA else 2


## Most champions per team map `id` takes.
static func max_size_on(id: String) -> int:
	return THREE_TEAM_SIZE if id == MAP_DELTA else 5


## Champions per team. Uses the first `team_size` entries of each roster.
@export_range(1, 5) var team_size := 2
## ChampionData resources for the blue team. The first one is the player.
@export var blue_team: Array = []
## ChampionData resources for the red team.
@export var red_team: Array = []
## ChampionData resources for the green team (3v3v3 only).
@export var green_team: Array = []


## How many teams play in this mode (Game.team_count).
func team_count() -> int:
	return 3 if mode == Mode.THREE_TEAMS else 2


## The roster list for `team` (blue, red or green).
func _list(team: int) -> Array:
	match team:
		Game.TEAM_BLUE:
			return blue_team
		Game.TEAM_RED:
			return red_team
		Game.TEAM_GREEN:
			return green_team
	return []


## The champions that actually play for `team`, capped at team_size.
func roster(team: int) -> Array:
	var list: Array = _list(team)
	return list.slice(0, mini(team_size, list.size()))


## Like roster(), but with `pick` as the player's champion (first on blue) and
## `size` champions per team (0 keeps team_size). If `pick` was already one of
## your teammates, the roster's usual first champion takes that teammate's place,
## so the same champion is never on your team twice.
func roster_for(team: int, pick: ChampionData = null, size := 0) -> Array:
	var list: Array = _list(team).duplicate()
	if team == Game.TEAM_BLUE and pick != null:
		var at := -1
		for i in list.size():
			if list[i] == pick or (list[i] != null and list[i].resource_path == pick.resource_path):
				at = i
				break
		if at > 0:
			list[at] = list[0]
		if list.is_empty():
			list.append(pick)
		else:
			list[0] = pick
	var n := size if size > 0 else team_size
	return list.slice(0, mini(n, list.size()))


## Most champions per team the rosters can fill.
func max_team_size() -> int:
	return maxi(1, mini(blue_team.size(), red_team.size()))


## Like roster_for(), but `overrides[slot]` (a ChampionData or null) replaces
## that slot's champion. The player's slot (0 on blue) is never replaced. A
## champion moved in from another slot of the same team swaps places with it,
## so nobody is on a team twice.
func lineup_for(team: int, pick: ChampionData = null, size := 0, overrides: Array = []) -> Array:
	var list := roster_for(team, pick, size)
	var first := 1 if team == Game.TEAM_BLUE else 0
	for i in range(first, mini(list.size(), overrides.size())):
		var o = overrides[i]
		if o == null:
			continue
		var at := _find(list, o)
		if at == i or (at >= 0 and at < first):
			continue
		if at >= 0:
			list[at] = list[i]
		list[i] = o
	return list


static func _find(list: Array, d) -> int:
	for i in list.size():
		if list[i] == d or (list[i] != null and d != null and list[i].resource_path != "" and list[i].resource_path == d.resource_path):
			return i
	return -1


## Every team's champions for one match, indexed by team (an empty list for a
## team not in `teams`). Each champion plays at most once in the whole match:
## no mirror picks, across two or three teams. Who keeps a contested champion:
## the player's `pick` (first on blue), then bot picks (`overrides[team][slot]`,
## earlier teams first), then the rosters. An "Auto" slot whose roster champion
## already plays elsewhere takes the next free champion from the rosters, then
## from `pool` (every champion), so balance stays in the data files.
## `random_bots` gives every bot a random champion from `pool` instead of the
## rosters'. With three teams (The Delta) the bot picks still count, and only
## the seats left on Auto are random.
func match_lineups(teams: Array, pick: ChampionData, size: int, overrides: Array = [], pool: Array = [], random_bots := false) -> Array:
	if random_bots:
		var kept: Array = overrides.map(func(row): return row.slice(0, size)) if teams.size() > 2 else []
		var shuffled := pool.filter(func(d): return d != null and not _same(d, pick) and not kept.any(func(row): return _find(row, d) >= 0))
		shuffled.shuffle()
		overrides = [[], [], []]
		for t in teams:
			for slot in size:
				var human: bool = t == Game.TEAM_BLUE and slot == 0 and pick != null
				var chosen = kept[t][slot] if t < kept.size() and slot < kept[t].size() else null
				if chosen == null and not human and not shuffled.is_empty():
					chosen = shuffled.pop_back()
				overrides[t].append(chosen)
	var out := [[], [], []]
	var fixed := [[], [], []]
	for t in teams:
		var o: Array = overrides[t] if t < overrides.size() and overrides[t] is Array else []
		out[t] = lineup_for(t, pick if t == Game.TEAM_BLUE else null, size, o)
		for i in out[t].size():
			fixed[t].append((t == Game.TEAM_BLUE and i == 0 and pick != null) or (i < o.size() and o[i] != null and _same(o[i], out[t][i])))
	var used := {}
	# The player, then bot picks, claim their champions first.
	if pick != null and teams.has(Game.TEAM_BLUE):
		used[_key(pick)] = true
	for t in teams:
		for i in out[t].size():
			if fixed[t][i] and not (t == Game.TEAM_BLUE and i == 0 and pick != null):
				if used.has(_key(out[t][i])):
					fixed[t][i] = false
				else:
					used[_key(out[t][i])] = true
	# Auto slots keep their roster champion when it is still free.
	var open := []
	for t in teams:
		for i in out[t].size():
			if fixed[t][i]:
				continue
			if used.has(_key(out[t][i])):
				open.append([t, i])
			else:
				used[_key(out[t][i])] = true
	# The rest take the next free champion: own roster, other rosters, then everyone.
	for slot in open:
		var t: int = slot[0]
		var spare: Array = _list(t).duplicate()
		for other in Game.TEAMS:
			if other != t:
				spare.append_array(_list(other))
		spare.append_array(pool)
		for d in spare:
			if d != null and not used.has(_key(d)):
				out[t][slot[1]] = d
				used[_key(d)] = true
				break
	return out


static func _key(d) -> String:
	if d == null:
		return ""
	return d.resource_path if d.resource_path != "" else str(d.get_instance_id())


static func _same(a, b) -> bool:
	return a != null and b != null and _key(a) == _key(b)
