class_name SurrenderVote
extends RefCounted
## Surrender votes, one per team, with the numbers in data/surrender_rules.gd.
## Pure bookkeeping, no network and no scene: the online server
## (net/dedicated_server.gd) owns one per match and passes in who may vote
## (the team's connected human players) and the match clock; an offline match
## (core/main.gd) uses one with its lone player. Voter ids are whatever the
## caller uses (peer ids online). When evaluate() says a vote passed, the
## caller ends the team's match (Game.eliminate_team).

enum Result { NONE, PASSED, FAILED }

var rules: SurrenderRules
## team -> {ends_at: float, by: String, yes: {id: true}, no: {id: true}}
var _votes := {}
## team -> match clock when that team may start its next vote.
var _retry_at := {}


func _init(r: SurrenderRules = null) -> void:
	rules = r if r != null else load(SurrenderRules.PATH)


func active(team: int) -> bool:
	return _votes.has(team)


## Why `team` can't start a vote now, or "" if it can.
func why_not_start(team: int, now: float, tournament := false) -> String:
	if not rules.enabled:
		return "Surrender is turned off."
	if tournament and not rules.allow_in_tournament:
		return "Tournament matches can't be surrendered. Ask a referee."
	if _votes.has(team):
		return "A surrender vote is already running."
	if now < rules.earliest_seconds:
		return "You can surrender from %s." % clock(rules.earliest_seconds)
	var at: float = _retry_at.get(team, 0.0)
	if now < at:
		return "Your team can vote again in %d s." % ceili(at - now)
	return ""


## Drops `team`'s running vote without a result (the team is already out).
func cancel(team: int) -> void:
	_votes.erase(team)


## Starts a vote for `team` with `voter` voting yes. Returns why not, or "".
func start(team: int, voter: int, voter_name: String, now: float, tournament := false) -> String:
	var why := why_not_start(team, now, tournament)
	if why != "":
		return why
	_votes[team] = {"ends_at": now + rules.vote_seconds, "by": voter_name, "yes": {voter: true}, "no": {}}
	return ""


## `voter` votes on `team`'s running vote (changing a vote is allowed).
## Returns why not, or "".
func cast(team: int, voter: int, yes: bool) -> String:
	if not _votes.has(team):
		return "No surrender vote is running."
	var v: Dictionary = _votes[team]
	(v.yes as Dictionary).erase(voter)
	(v.no as Dictionary).erase(voter)
	(v.yes if yes else v.no)[voter] = true
	return ""


## Settles `team`'s vote if it can: PASSED once enough of `voters` said yes,
## FAILED once that can't happen any more or time is up (the team then waits
## retry_seconds), else NONE. Votes from ids no longer in `voters` (players
## who left) don't count. A team with nobody left to vote drops its vote.
func evaluate(team: int, voters: Array, now: float) -> Result:
	if not _votes.has(team):
		return Result.NONE
	if voters.is_empty():
		_votes.erase(team)
		return Result.NONE
	var t := tally(team, voters)
	if t.yes >= t.needed:
		_votes.erase(team)
		_retry_at.erase(team)
		return Result.PASSED
	if voters.size() - t.no < t.needed or now >= float(_votes[team].ends_at):
		_votes.erase(team)
		_retry_at[team] = now + rules.retry_seconds
		return Result.FAILED
	return Result.NONE


## {yes, no, needed, voters} for `team`'s running vote (zeros if none).
func tally(team: int, voters: Array) -> Dictionary:
	var out := {"yes": 0, "no": 0, "needed": rules.votes_needed(voters.size()), "voters": voters.size()}
	if not _votes.has(team):
		return out
	var v: Dictionary = _votes[team]
	for id in voters:
		if (v.yes as Dictionary).has(id):
			out.yes += 1
		elif (v.no as Dictionary).has(id):
			out.no += 1
	return out


## What one voter's client shows: {active, by, yes, no, needed, voters,
## left (seconds), mine ("yes", "no" or "")}; just {active: false} when no
## vote is running.
func view(team: int, voters: Array, now: float, voter: int) -> Dictionary:
	if not _votes.has(team):
		return {"active": false}
	var v: Dictionary = _votes[team]
	var out := tally(team, voters)
	out.active = true
	out.by = v.by
	out.left = maxf(0.0, float(v.ends_at) - now)
	out.mine = "yes" if (v.yes as Dictionary).has(voter) else ("no" if (v.no as Dictionary).has(voter) else "")
	return out


## The team that wins when `team` surrenders: the only other team with two
## in play, else -1 (3v3v3: the team is knocked out and nobody is credited).
static func winner_credit(team: int) -> int:
	var others: Array = Game.alive_teams().filter(func(t): return t != team)
	return others[0] if others.size() == 1 else -1


static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [floori(s / 60.0), s % 60]
