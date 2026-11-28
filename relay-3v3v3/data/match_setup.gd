class_name MatchSetup
extends Resource
## Who plays in the match. Edit data/match_setup.tres to change the format
## (1v1, 2v2, 3v3 in the shared lane) or the champions, without touching code.
## The first champion on the blue team is yours; everyone else is a bot.
## The champion select screen (ui/champion_select.gd) can swap in a different
## champion for you and a different team size; see roster_for(). It can also
## pick each bot's champion and, on the 5v5 map, the lane each bot plays (or
## the jungle); see lineup_for().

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
	var n := mini(blue_team.size(), red_team.size())
	if mode == Mode.THREE_TEAMS:
		n = mini(n, green_team.size())
	return maxi(1, n)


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
