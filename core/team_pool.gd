class_name TeamPool
extends RefCounted
## Each team's shared gold pool (5v5 only). Fed by a bonus on top of every gold
## gain (Game.award_gold, TeamRules.pool_bonus; players keep their gold); spent on ruin recaptures and, once Salvage drones
## unlock it, items. When the pool can't cover a cost, the paying player
## makes up the rest from their own gold. Simulation only: the top bar reads it.

var rules: TeamRules
## Pool gold per team (floats, so the bonus on small gains isn't rounded away).
var gold := [0.0, 0.0, 0.0]
## Per team: source -> gold the pool gained from it this match: "bonus" (the
## share on top of what players earn), "drone", "reactor" and "cell". Refunds
## don't count. The server's simulation only.
var gained := [{}, {}, {}]
## Per team: the relay cells it stores (core/team_cells.gd), one entry each:
## the Voyager who earned it. An online client only knows how many (nulls).
var cells := [{"power": [], "signal": []}, {"power": [], "signal": []}, {"power": [], "signal": []}]
## Per team: true once the team may buy items with pool gold.
var items_unlocked := [false, false, false]


func _init(r: TeamRules) -> void:
	rules = r


func add(team: int, amount: float, source := "other") -> void:
	if not Game.is_team(team) or amount <= 0.0:
		return
	gold[team] += amount
	gained[team][source] = gained[team].get(source, 0.0) + amount


## Whole gold the team's pool holds.
func available(team: int) -> int:
	return int(floor(gold[team] + 0.0001))


## Relay cells of `kind` that `team` has stored.
func stored(team: int, kind: String) -> int:
	return cells[team][kind].size() if Game.is_team(team) else 0


## Stores a cell `earner` won for `team`. False if the store is full.
func store_cell(team: int, kind: String, earner) -> bool:
	if not Game.is_team(team) or stored(team, kind) >= rules.cell_store_max:
		return false
	cells[team][kind].append(earner)
	return true


## True if `champ` earned one of the cells its team has stored.
func earned_cell(champ, kind: String) -> bool:
	return cells[champ.team][kind].any(func(e) -> bool: return is_instance_valid(e) and e == champ)


## Spends one of `champ`'s team's cells: one `champ` earned if there is one,
## else the oldest. False if none is left. With `own_only`, a cell a teammate
## earned is never spent (bots).
func spend_cell(champ, kind: String, own_only := false) -> bool:
	var list: Array = cells[champ.team][kind]
	if list.is_empty() or (own_only and not earned_cell(champ, kind)):
		return false
	var at := 0
	for i in list.size():
		if is_instance_valid(list[i]) and list[i] == champ:
			at = i
			break
	list.remove_at(at)
	return true


## What the server sends: how many of each kind `team` has (TeamCells.KINDS).
func cell_counts(team: int) -> Array:
	return TeamCells.KINDS.map(func(kind: String) -> int: return stored(team, kind))


## Online client: the counts the server sent.
func set_cell_counts(team: int, counts: Array) -> void:
	for i in mini(counts.size(), TeamCells.KINDS.size()):
		cells[team][TeamCells.KINDS[i]].resize(int(counts[i]))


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
	return true
