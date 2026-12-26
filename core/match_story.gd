class_name MatchStory
extends RefCounted
## What a broadcast tells about a match so far, kept by the simulation (the
## server online) and sent to spectators by WatchFeed: each team's gold every
## GOLD_EVERY seconds from the start, the towers and objectives each team took,
## and the moments worth naming on the gold graph (ui/stats_band.gd). Read-only
## for the match itself: nothing here changes play.

const GOLD_EVERY := 10.0
## Kills this close together (seconds) are one fight.
const FIGHT_GAP := 8.0
## A fight is worth naming from this many kills, won by this many.
const FIGHT_KILLS := 3
const FIGHT_LEAD := 2
const MOST_MOMENTS := 24

## The first sample is at 0 seconds, then one every GOLD_EVERY: [team 0's gold,
## team 1's, team 2's].
var gold: Array = []
var towers := [0, 0, 0]
var objectives := [0, 0, 0]
## In order: [match second, team, what, team's kills, other kills]. `what` is
## "tower" (the match's first), "core", "fight" or an objective's name; the
## kills are for fights only.
var moments: Array = []

## When each team was knocked out of The Delta, or -1.
var out_at := [-1, -1, -1]
## The last tower bought back: [match second, team, gold paid (0: a Power Cell),
## strength in percent, what the next one there costs]. Empty before the first.
var rebuilt: Array = []
## Per team, the Ordnance it has used: {id: match second}.
var ordnance: Array = [{}, {}, {}]

var _fight: Array = []


## Called every server tick; `team_gold` gives a team's gold.
func tick(now: float, team_gold: Callable) -> void:
	while gold.size() * GOLD_EVERY <= now:
		gold.append([0, 1, 2].map(func(t: int) -> int: return int(team_gold.call(t)) if t < Game.team_count else 0))
	if not _fight.is_empty() and now - float(_fight.back()[0]) > FIGHT_GAP:
		_end_fight()


## `team` killed an enemy Voyager.
func on_kill(now: float, team: int) -> void:
	if not Game.is_team(team):
		return
	if not _fight.is_empty() and now - float(_fight.back()[0]) > FIGHT_GAP:
		_end_fight()
	_fight.append([now, team])


func on_tower(now: float, team: int) -> void:
	if not Game.is_team(team):
		return
	if towers.max() == 0:
		_note(now, team, "tower")
	towers[team] += 1


func on_objective(now: float, team: int, what: String) -> void:
	if not Game.is_team(team):
		return
	objectives[team] += 1
	_note(now, team, what)


func on_core(now: float, team: int) -> void:
	if Game.is_team(team):
		_note(now, team, "core")


func on_out(now: float, team: int) -> void:
	out_at[team] = roundi(now)


func on_rebuilt(now: float, team: int, paid: int, strength: float, next_cost: int) -> void:
	rebuilt = [roundi(now), team, paid, roundi(strength * 100.0), next_cost]


func on_ordnance(now: float, team: int, id: String) -> void:
	ordnance[team][id] = roundi(now)


func _end_fight() -> void:
	var kills := [0, 0, 0]
	for k in _fight:
		kills[k[1]] += 1
	var most: int = kills.max()
	var others := _fight.size() - most
	if _fight.size() >= FIGHT_KILLS and most - others >= FIGHT_LEAD:
		_note(float(_fight.back()[0]), kills.find(most), "fight", most, others)
	_fight.clear()


func _note(now: float, team: int, what: String, kills := 0, lost := 0) -> void:
	moments.append([roundi(now), team, what, kills, lost])
	if moments.size() > MOST_MOMENTS:
		moments.pop_front()
