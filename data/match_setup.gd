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

## Maps. Each has an id (used on the command line, `--map=prime`, and in
## online messages) and a player-facing name. Relay Prime is the three-lane
## map with the team systems, The Spire the single lane (core/main.gd,
## _build_map). Any team size plays on either; without a map choice, 5v5
## plays Relay Prime and smaller matches The Spire.
const MAP_PRIME := "prime"
const MAP_SPIRE := "spire"
## Every map, in the order the map pickers cycle through them.
const MAPS: Array[String] = [MAP_PRIME, MAP_SPIRE]
const MAP_TITLES := {MAP_PRIME: "Relay Prime", MAP_SPIRE: "The Spire"}
const MAP_THREE_LANE := "Relay Prime"
const MAP_SINGLE_LANE := "The Spire"
const THREE_LANE_SIZE := 5


## The map a match with `size` champions per team plays on when nobody chose one.
static func default_map(size: int) -> String:
	return MAP_PRIME if size >= THREE_LANE_SIZE else MAP_SPIRE


## `id` if it names a map, otherwise the default map for `size`.
static func checked_map(id: String, size: int) -> String:
	return id if id in MAPS else default_map(size)


## The player-facing name of map `id` ("" or unknown: the default for `size`).
static func map_title(id: String, size := THREE_LANE_SIZE) -> String:
	return MAP_TITLES[checked_map(id, size)]


## The name of the map a match with `size` champions per team plays on, on
## map `id` if given (otherwise the default for that size).
static func map_name(size: int, id := "") -> String:
	return map_title(id, size)


## The map after `id` in MAPS, wrapping around (for "next map" buttons).
static func next_map(id: String) -> String:
	var at := MAPS.find(id)
	return MAPS[(at + 1) % MAPS.size()]

## Champions per team. Uses the first `team_size` entries of each roster.
@export_range(1, 5) var team_size := 2
## ChampionData resources for the blue team. The first one is the player.
@export var blue_team: Array = []
## ChampionData resources for the red team.
@export var red_team: Array = []


## The champions that actually play for `team`, capped at team_size.
func roster(team: int) -> Array:
	var list: Array = blue_team if team == Game.TEAM_BLUE else red_team
	return list.slice(0, mini(team_size, list.size()))


## Like roster(), but with `pick` as the player's champion (first on blue) and
## `size` champions per team (0 keeps team_size). If `pick` was already one of
## your teammates, the roster's usual first champion takes that teammate's place,
## so the same champion is never on your team twice.
func roster_for(team: int, pick: ChampionData = null, size := 0) -> Array:
	var list: Array = (blue_team if team == Game.TEAM_BLUE else red_team).duplicate()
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


## Both teams' lineups for a single player match, as [blue, red], with every
## champion in the match at most once (no mirror picks). `overrides` is
## [blue, red] bot picks as for lineup_for(). Your champion comes first, then
## bot picks (blue, then red, in slot order); see allowed_overrides(). A slot
## left on Auto whose roster champion is already in the match takes the next
## free champion from the rosters, then from `pool` (every champion there is).
func match_lineups(pick: ChampionData = null, size := 0, overrides: Array = [], pool: Array = []) -> Array:
	var clean := allowed_overrides(pick, overrides, size if size > 0 else team_size)
	var lists: Array = [
		lineup_for(Game.TEAM_BLUE, pick, size, clean[Game.TEAM_BLUE]),
		lineup_for(Game.TEAM_RED, null, size, clean[Game.TEAM_RED]),
	]
	var used: Array = []
	var fixed := {}
	if pick != null and not lists[Game.TEAM_BLUE].is_empty():
		used.append(lists[Game.TEAM_BLUE][0])
		fixed["0:0"] = true
	for t in 2:
		for i in mini(lists[t].size(), clean[t].size()):
			if clean[t][i] != null and _find([lists[t][i]], clean[t][i]) == 0:
				used.append(lists[t][i])
				fixed["%d:%d" % [t, i]] = true
	var spare: Array = blue_team + red_team + pool
	for t in 2:
		for i in lists[t].size():
			if fixed.has("%d:%d" % [t, i]):
				continue
			if _find(used, lists[t][i]) >= 0:
				for c in spare:
					if c != null and _find(used, c) < 0:
						lists[t][i] = c
						break
			used.append(lists[t][i])
	return lists


## `overrides` ([blue, red] bot picks) with every pick of a champion that is
## already taken set back to null (Auto). Your champion is taken first, then
## bot picks in order: blue's slots, then red's. Slots past `size` (0 for
## all) are kept as they are but don't take anything. Returns [blue, red].
func allowed_overrides(pick: ChampionData = null, overrides: Array = [], size := 0) -> Array:
	var used: Array = [pick] if pick != null else []
	var out: Array = []
	for t in 2:
		var row: Array = (overrides[t] if t < overrides.size() and overrides[t] is Array else []).duplicate()
		for i in row.size():
			if size > 0 and i >= size:
				continue
			if row[i] == null or (t == Game.TEAM_BLUE and i == 0):
				row[i] = null
			elif _find(used, row[i]) >= 0:
				row[i] = null
			else:
				used.append(row[i])
		out.append(row)
	return out


static func _find(list: Array, d) -> int:
	for i in list.size():
		if list[i] == d or (list[i] != null and d != null and list[i].resource_path != "" and list[i].resource_path == d.resource_path):
			return i
	return -1
