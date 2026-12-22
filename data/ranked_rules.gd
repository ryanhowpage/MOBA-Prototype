class_name RankedRules
extends Resource
## Timers for a ranked match on the server (net/ranked_match.gd). Edit
## data/ranked_rules.tres to change them. Ratings, ranks, penalties, hours and
## the queue are the account service's: tools/accounts/ranked.json.

@export_group("Draft")
## Seconds for each single ban. The order is the tournament one.
@export var ban_time := 20.0
@export var pick_time := 30.0
## Seconds everyone sees the finished draft before the match loads.
@export var final_time := 10.0
## A player may drop out of the draft this long. Then the match is called off.
@export var draft_grace := 45.0

@export_group("Start")
## Seconds for all ten to connect after they accepted.
@export var join_time := 180.0
## Someone who still hasn't loaded in at this match time calls the match off.
@export var no_show_time := 180.0
## Seconds the match waits for slow computers before it starts without them.
@export var load_timeout := 30.0

@export_group("Match")
## Spectators see the match this many seconds late.
@export var spectator_delay := 180.0
## With nobody connected for this long there is no result.
@export var empty_time := 300.0
## Seconds between signs of life to the account service.
@export var heartbeat := 30.0


## The draft's numbers with the ranked timers.
func draft_rules(base: DraftRules) -> DraftRules:
	var out: DraftRules = base.duplicate()
	out.tournament_ban_time = ban_time
	out.tournament_pick_time = pick_time
	out.tournament_reserve = 0.0
	out.final_time = minf(final_time, base.final_time)
	out.load_timeout = load_timeout
	return out
