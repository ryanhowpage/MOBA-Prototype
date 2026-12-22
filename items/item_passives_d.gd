class_name ItemPassivesD
extends RefCounted
## Per-inventory timers. The shield cooldown persists through death and resale.

var wind_until := 0.0
var _cell_ready := 0.0


func on_cast(inv: Inventory, a: AbilityData) -> void:
	if a.key != "R":
		return
	var wind := inv.find_effect("wind_back")
	if wind != null:
		wind_until = Game.match_time + wind.param("duration", 0.0)
	var cells := inv.find_effect("spare_cells")
	if cells != null:
		# Independent restore entries avoid replacing unrelated heals over time.
		var duration := cells.param("duration", 0.0)
		if duration > 0.0:
			inv.restores.append({
				"id": cells.id, "left": duration, "mana_rate": 0.0,
				"hp_rate": inv.champ.max_hp * cells.param("max_hp_pct", 0.0) / duration,
			})


## Only at recharge start, never when computing refunds or reducing a running timer.
static func start_mult(c: Champion, a: AbilityData) -> float:
	if c.inventory == null or Game.match_time >= c.inventory.passives_d.wind_until or a.key not in ["Q", "W", "E"]:
		return 1.0
	var it := c.inventory.find_effect("wind_back")
	return 1.0 - it.param("cut", 0.0) if it != null else 1.0


static func drink_mult(c: Champion, target) -> float:
	if c.inventory == null or not is_instance_valid(target) or target.team == c.team:
		return 1.0
	var it := c.inventory.find_effect("drink_deep")
	if it != null and target.hp < target.max_hp * it.param("threshold", 0.0):
		return it.param("mult", 1.0)
	return 1.0


static func on_excess(c: Champion, excess: float) -> void:
	if c.inventory == null:
		return
	var it := c.inventory.find_effect("swarm_reserve")
	if it != null:
		var cap := it.param("cap", 0.0) + c.level * it.param("per_level", 0.0)
		c.add_shield(excess, it.param("duration", 0.0), c, cap)


static func drain(c: Champion, target, amount: float) -> void:
	if c.inventory == null:
		c.heal(amount, c)
		return
	var over := c.inventory.find_effect("overdraw")
	if over != null and c.hp < c.max_hp * over.param("threshold", 0.0):
		amount *= over.param("mult", 1.0)
	var before := c.hp
	c.heal(amount * drink_mult(c, target), c)
	var prism := c.inventory.find_effect("backscatter")
	if prism != null and c.hp > before and c.uses_mana() and c.shark == null:
		c.mana = minf(c.max_mana, c.mana + (c.hp - before) * prism.param("share", 0.0))


func on_damaged(inv: Inventory, taken: float) -> void:
	if taken <= 0.0 or Game.match_time < _cell_ready:
		return
	var it := inv.find_effect("cell_reserve")
	if it == null:
		return
	var c: Champion = inv.champ
	var threshold := c.max_hp * it.param("threshold", 0.0)
	if c.hp >= threshold:
		return
	_cell_ready = Game.match_time + it.param("cooldown", 0.0)
	var amount := it.param("shield", 0.0) + c.max_mana * it.param("mana_pct", 0.0)
	c.grant_shield(amount, it.param("duration", 0.0), c)
