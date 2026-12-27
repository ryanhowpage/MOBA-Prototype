class_name TeamPool
extends RefCounted
## Each team's shared gold pool (5v5 only). Fed by a bonus on top of every gold
## gain (Game.award_gold, TeamRules.pool_bonus; players keep their gold); spent on ruin recaptures and, once Salvage drones
## unlock it, items. When the pool can't cover a cost, the paying player
## makes up the rest from their own gold. Simulation only: the top bar reads it.

signal changed(team)

var rules: TeamRules
## Pool gold per team (floats, so the bonus on small gains isn't rounded away).
var gold := [0.0, 0.0, 0.0]
## Per team: true once the team may buy items with pool gold.
var items_unlocked := [false, false, false]


func _init(r: TeamRules) -> void:
	rules = r


func add(team: int, amount: float) -> void:
	if not Game.is_team(team) or amount <= 0.0:
		return
	gold[team] += amount
	changed.emit(team)


## Whole gold the team's pool holds.
func available(team: int) -> int:
	return int(floor(gold[team] + 0.0001))


## True if `champ`'s pool plus their own gold covers `cost`.
func can_afford(champ, cost: int) -> bool:
	return available(champ.team) + champ.gold >= cost


## Pays `cost`: pool first, then `champ`'s own gold. Returns false (and pays
## nothing) if the two together can't cover it.
func pay(champ, cost: int) -> bool:
	if cost <= 0:
		return true
	if not can_afford(champ, cost):
		return false
	var from_pool := mini(cost, available(champ.team))
	gold[champ.team] -= from_pool
	champ.gold -= cost - from_pool
	changed.emit(champ.team)
	return true
