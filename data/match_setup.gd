class_name MatchSetup
extends Resource
## Who plays in the match. Edit data/match_setup.tres to change the format
## (1v1, 2v2, 3v3 in the shared lane) or the champions, without touching code.
## The first champion on the blue team is yours; everyone else is a bot.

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
