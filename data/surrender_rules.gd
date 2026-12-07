class_name SurrenderRules
extends Resource
## Surrender vote numbers. Edit data/surrender_rules.tres.
##
## A player starts a vote for their own team (Ctrl+F, or Surrender in
## Settings) once the match clock passes `earliest_seconds`. Teammates vote
## yes or no for `vote_seconds`; bots never vote and don't count. The vote
## passes once `yes_share` of the team's human players (rounded up) vote yes:
## 4 of 5, 3 of 4, all 3 of 3, both of 2, and a lone human with bots
## surrenders straight away. It fails as soon as enough no votes make that
## impossible, or when time runs out, and the team then waits
## `retry_seconds` before it can start another. The match clock stops while
## a match is paused, so votes and the waits stop with it.
##
## A team that surrenders loses: with two teams the other team wins; in
## 3v3v3 the team is knocked out as if its core fell, and the other two play on.

const PATH := "res://data/surrender_rules.tres"

## Off: nobody can surrender.
@export var enabled := true
## Match clock (seconds) before the first vote can start.
@export var earliest_seconds := 900.0
## How long a vote stays open.
@export var vote_seconds := 60.0
## Share of the team's human players who must vote yes (rounded up).
@export_range(0.0, 1.0) var yes_share := 0.7
## Wait after a failed vote before the same team can start another.
@export var retry_seconds := 180.0
## Tournament matches (net/competition.gd FORMAT_TOURNAMENT): off by
## default, so a referee decides how an official match ends.
@export var allow_in_tournament := false


## Yes votes needed out of `voters` human players.
func votes_needed(voters: int) -> int:
	if voters <= 0:
		return 0
	return clampi(ceili(voters * yes_share - 0.0001), 1, voters)
