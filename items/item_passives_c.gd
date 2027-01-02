class_name ItemPassivesC
extends RefCounted
## Per-inventory counters and match-time deadlines. Item damage clears the
## pending ability/crit context through Inventory._item_damage.

var recharge_ready := 0.0
var shots := 0
var consecutive := 0
var last_target := 0
var burns: Array = []
var ready := {}
var primed := {}


func _prime(it: ItemData) -> bool:
	if it == null or Game.match_time < ready.get(it.effect, 0.0):
		return false
	ready[it.effect] = Game.match_time + it.effect_params.cooldown
	primed[it.effect] = Game.match_time + it.effect_params.window
	return true


func _spend(it: ItemData) -> bool:
	if it == null or not primed.has(it.effect):
		return false
	var valid: bool = Game.match_time < primed[it.effect]
	primed.erase(it.effect)
	return valid


## After parry and mitigation, before shields. Marks can be on any enemy.
static func incoming(target, src, damage: float) -> float:
	if damage <= 0.0 or not is_instance_valid(src) or src.team == target.team:
		return damage
	if target.has_meta("target_overlay"):
		var marks: Dictionary = target.get_meta("target_overlay")
		for id in marks:
			var mark: Dictionary = marks[id]
			if Game.match_time < mark.end_time and src.team == mark.team and src.get_instance_id() != id:
				damage *= 1.0 + mark.amp
				break
	if target is Champion and target.inventory != null and (src.is_champion and Inventory.ability_hit_now() or src.get("move_landing") == true):
		var inv: Inventory = target.inventory
		inv.passives_c._prime(inv.find_effect("reverse_polarity"))
		var veil := inv.find_effect("scatter_field")
		if inv.passives_c._prime(veil):
			damage *= 1.0 - veil.effect_params.cut
	return damage


func ability_hit(inv: Inventory, target) -> void:
	if not primed.has("scatter_field") or not Inventory.ability_hit_now() or target.team == inv.champ.team:
		return
	var veil := inv.find_effect("scatter_field")
	if _spend(veil):
		inv._item_damage(target, veil.effect_params.damage, Unit.DMG_ENERGY, veil)


func attack(inv: Inventory, target, amount: float, crit: bool) -> void:
	if amount <= 0.0:
		return
	var c = inv.champ
	if target is Champion and target.alive and target.inventory != null:
		target.inventory.passives_c._prime(target.inventory.find_effect("riot_control"))
	var id: int = target.get_instance_id()
	if last_target != id:
		consecutive = 0
		last_target = id
	# Ward health counts hits, so switching to one breaks the streak but adds no damage.
	if target.is_ward:
		return
	for it in inv.slots:
		if it == null:
			continue
		var p: Dictionary = it.effect_params
		match it.effect:
			"recharge_loop":
				if target.counts_as_voyager() and Game.match_time >= recharge_ready:
					recharge_ready = Game.match_time + p.cooldown
					for key in ["Q", "W", "E"]:
						if c.abilities.has(key):
							c.refund_cooldown_share(c.abilities[key], p.refund)
			"hot_barrel":
				shots += 1
				if shots >= p.hits:
					shots = 0
					inv._item_damage(target, p.damage, Unit.DMG_ENERGY, it)
			"thermal_bite":
				if target is Champion and target.inventory != null:
					consecutive += 1
					if consecutive >= p.hits:
						consecutive = 0
						if target.alive:
							target.inventory.passives_c.burns.append({
								"source": c, "item": it, "left": p.duration, "tick": 0.0,
								"dps": target.max_hp * p.max_hp_pct / p.duration})
			"target_overlay":
				if crit and target.alive:
					var marks: Dictionary = target.get_meta("target_overlay", {})
					marks[c.get_instance_id()] = {"team": c.team, "end_time": Game.match_time + p.duration, "amp": p.amp}
					target.set_meta("target_overlay", marks)
					inv._fx(target, it)
			"riot_control", "reverse_polarity":
				if target.alive and _spend(it):
					var bonus: float = p.damage + p.bonus_hp_ratio * inv.bonus_health()
					if it.effect == "riot_control":
						inv._item_damage(target, bonus, Unit.DMG_KINETIC, it)
						if target.alive and not target.is_structure:
							target.apply_slow(p.slow_pct, p.duration)
							target.mark_cc(c, p.duration, false)
					else:
						var dealt := inv._item_damage(target, bonus, Unit.DMG_ENERGY, it)
						if dealt > 0.0:
							c.heal(dealt, c)


## Same half-second cadence as item burn. Each proc finishes independently.
func tick_burns(target, delta: float) -> void:
	if burns.is_empty():
		return
	for i in range(burns.size() - 1, -1, -1):
		var burn: Dictionary = burns[i]
		burn.tick += minf(delta, burn.left)
		burn.left -= delta
		if burn.tick >= 0.5 or burn.left <= 0.0:
			if burn.left <= 0.0:
				burns.remove_at(i)
			if is_instance_valid(burn.source) and burn.source.inventory != null:
				burn.source.inventory._item_damage(target, burn.dps * burn.tick, Unit.DMG_ENERGY, burn.item, false, true)
			burn.tick = 0.0
			if not target.alive:
				return


func reset_on_death(target) -> void:
	burns.clear()
	primed.clear()
	consecutive = 0
	shots = 0
	target.remove_meta("target_overlay")
