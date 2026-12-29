class_name DraftRules
extends Resource
## Numbers for the online lobby and champion draft (net/draft.gd). Edit
## data/draft_rules.tres to change timers or ban counts; nothing here needs a
## code change.
##
## The draft runs in this order: every team bans at the same time (hidden
## until all bans are in), then teams pick in snake order (for two teams:
## 1, 2 2, 1 1, 2 2 ...; for three: A B C C B A A B C), then a final look to settle loadouts.
## Every champion can be in a match only once, across all teams.

@export_group("Lobby")
## Seconds between everyone being ready and the draft starting.
@export var lobby_countdown := 5.0
## Most seconds the server waits for clients to load the match.
@export var load_timeout := 15.0
## Seconds the post-game screen (results, stats and MVP) stays up before
## everyone goes back to the lobby.
@export var results_time := 30.0

@export_group("Bans")
## Bans per team, indexed by champions per team (index 0 unused). The
## default gives 1 ban in 1v1 to 3v3 (and 3v3v3), 2 bans in 4v4 and 5v5.
@export var bans_by_team_size := PackedInt32Array([0, 1, 1, 1, 2, 2])
## Seconds for the (simultaneous) ban step.
@export var ban_time := 25.0
## Tournament draft (net/draft.gd): bans per team, indexed by champions per
## team, cast one at a time in two phases. 5v5 gets 5 each, 3v3 (and 3v3v3) 2.
@export var tournament_bans_by_team_size := PackedInt32Array([0, 1, 1, 2, 3, 5])
## Seconds for each single ban in a tournament draft.
@export var tournament_ban_time := 30.0
@export var tournament_pick_time := 65.0
@export var tournament_reserve := 60.0

@export_group("Picks")
## Seconds for each pick turn. A team picking two in a row shares one timer,
## and each of its seats locks on its own.
@export var pick_time := 30.0
## The Spire: seconds to choose from your own three Voyagers, then seconds to
## confirm one from the team's pool.
@export var spire_personal_time := 20.0
@export var spire_pool_time := 45.0
## Seconds between the finished draft and the match loading, when players
## settle their spells, Reactor page and Jammer spot.
@export var final_time := 30.0
## The same with only bots in the draft: nobody has anything to choose.
@export var final_time_bots := 10.0
## Bots wait this long before locking, so their picks can be followed on
## screen. 0 picks instantly.
@export var bot_pick_delay := 1.0
## Seconds before a bot team's first ban lands (each later ban waits half as
## long again), so a Watch Bots draft shows its ban phase.
@export var bot_ban_delay := 1.5
## A team with no humans bans one of this many strongest free Voyagers (by
## the learned sim strength in bot_draft_weights). 0 turns bot bans off.
@export var bot_ban_top := 5
## Chance a bot picks a Voyager that forms a pair bond (data/synergies/)
## with one its team already has, when one is free. 0 never looks.
@export_range(0.0, 1.0) var bot_bond_chance := 0.5
## Bots pick with the draft policy learned from bot-vs-bot sims
## (tools/bot_sim_draft.py exports it to this file; net/learned_draft.gd
## reads it): strong Voyagers, good pairs with their team and counters to the
## enemy picks. Off, or with no file, bots pick at random, preferring a class
## their team lacks.
@export var bot_learned_draft := true
@export_file("*.json") var bot_draft_weights := "res://data/bot_draft_weights.json"


## Tournament bans each team gets with `team_size` champions per team.
func tournament_bans_for(team_size: int) -> int:
	if tournament_bans_by_team_size.is_empty():
		return 0
	return maxi(0, tournament_bans_by_team_size[clampi(team_size, 0, tournament_bans_by_team_size.size() - 1)])


## Bans each team gets with `team_size` champions per team.
func bans_for(team_size: int) -> int:
	if bans_by_team_size.is_empty():
		return 0
	return maxi(0, bans_by_team_size[clampi(team_size, 0, bans_by_team_size.size() - 1)])
