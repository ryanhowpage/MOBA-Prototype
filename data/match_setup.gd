class_name MatchSetup
extends Resource
## Who plays in the match. Edit data/match_setup.tres to change the format
## (1v1, 2v2, 3v3 in the shared lane) or the champions, without touching code.
## The first champion on the blue team is yours; everyone else is a bot.
## The champion select screen (ui/champion_select.gd) can swap in a different
## champion for you and a different team size; see roster_for().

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
