class_name ItemPassivesB
extends RefCounted
## Per-inventory ability passives. Delayed projectiles and dual-stance casts
## share a cast record without mutating the champion's reusable ability data.

class Cast:
	var key: String
	var count: int
	var cooldown: float
	var tapped := false
	var refunded := false
	var hit := {}


var splashing := false
var guard_until := 0.0
var _guard_ready := 0.0
var _tap_ready := 0.0
var _chill_ready := {}
var _fault_ready := {}
var _fault_hits := {}
var _fallback := {}


static func _new_cast(inv: Inventory, key: String) -> Cast:
	var cast := Cast.new()
	cast.key = key
	cast.count = inv.champ.cast_counts.get(key, 0)
	return cast


static func track_cast(inv: Inventory, spells: Array, key: String) -> Array:
	if inv == null or not (inv.find_effect("capacitor_tap") or inv.find_effect("fault_line") or inv.find_effect("peak_output")):
		return spells
	var cast := _new_cast(inv, key)
	inv.passives_b._fallback[key] = cast
	cast.cooldown = inv.champ.cooldown_after_haste(spells[0])
	var copies := []
	for spell in spells:
		var copy: AbilityData = spell.duplicate()
		copy.set_meta(&"item_cast", cast)
		copies.append(copy)
	return copies


# Some kit hits construct their own AbilityData. Group those by slot and cast count.
func _cast_for(inv: Inventory, a: AbilityData) -> Cast:
	if a.has_meta(&"item_cast"):
		return a.get_meta(&"item_cast")
	var key := a.key
	if not _fallback.has(key) or _fallback[key].count != inv.champ.cast_counts.get(key, 0):
		_fallback[key] = _new_cast(inv, key)
	return _fallback[key]


func on_hit(inv: Inventory, target, amount: float, kind: int) -> void:
	if not Inventory.ability_hit_now() or target.team == inv.champ.team:
		return
	var crit := Unit.pending_crit == Crits.SPELL
	if crit:
		var peak := inv.find_effect("peak_output")
		if peak != null:
			_refund(inv, peak, _cast_for(inv, Unit.pending_source), Unit.pending_source)
	if not target.counts_as_voyager():
		return
	var now := Game.match_time
	var id: int = target.get_instance_id()
	for it in inv.slots:
		if it == null:
			continue
		match it.effect:
			"capacitor_tap":
				var cast := _cast_for(inv, Unit.pending_source)
				if not cast.tapped:
					cast.tapped = true
					if now >= _tap_ready:
						_tap_ready = now + it.param("cooldown", 0)
						inv._item_damage(target, it.param("damage", 0) + inv.champ.max_mana * it.param("max_mana_ratio", 0), Unit.DMG_KINETIC, it)
			"chill_vent":
				if now >= _chill_ready.get(id, 0.0) and target.alive:
					_chill_ready[id] = now + it.param("cooldown", 0)
					target.add_timed_stats("item_chill_vent", {"attack_speed_pct": -it.param("attack_speed_pct", 0)}, it.param("duration", 0))
			"fault_line":
				_fault(inv, it, target, id, now, _cast_for(inv, Unit.pending_source))
			"ravenous":
				var buff: Dictionary = inv.champ.timed_stats.get("item_ravenous", {})
				var bonus: float = it.param("attack_damage", 0)
				if now < buff.get("until", 0.0):
					bonus += buff.stats.attack_damage
				bonus = minf(bonus, it.param("max_stacks", 0) * it.param("attack_damage", 0))
				inv.champ.add_timed_stats("item_ravenous", {"attack_damage": bonus}, it.param("duration", 0))
			"surge_guard":
				if now >= _guard_ready and Game.flat_dist(inv.champ.global_position, target.global_position) <= it.param("radius", 0):
					_guard_ready = now + it.param("cooldown", 0)
					guard_until = now + it.param("duration", 0)
			"nova_burst":
				if crit:
					_splash(inv, it, target, amount, kind)


## Match times of this Voyager's Fault Line hits on the unit with instance
## id `id` (MarkFx shows them).
func fault_hits(id: int) -> Array:
	return _fault_hits.get(id, [])


func _fault(inv: Inventory, it: ItemData, target, id: int, now: float, cast: Cast) -> void:
	if cast.hit.has(id):
		return
	cast.hit[id] = true
	if now < _fault_ready.get(id, 0.0):
		return
	var times: Array = _fault_hits.get(id, [])
	while not times.is_empty() and now - times.front() > it.param("window", 0):
		times.pop_front()
	times.append(now)
	_fault_hits[id] = times
	if times.size() >= it.param("hits", 0):
		times.clear()
		_fault_ready[id] = now + it.param("cooldown", 0)
		inv._item_damage(target, target.max_hp * it.param("max_hp_ratio", 0), Unit.DMG_ENERGY, it)


func _refund(inv: Inventory, it: ItemData, cast: Cast, a: AbilityData) -> void:
	var c = inv.champ
	var key := cast.key
	if cast.refunded or key not in ["Q", "W", "E"] or cast.count != c.cast_counts.get(key, 0):
		return
	cast.refunded = true
	var full: float = cast.cooldown if cast.cooldown > 0.0 else c.cooldown_after_haste(a)
	var cut := full * it.param("refund", 0)
	c.cooldowns[key] = maxf(0.0, c.cooldowns.get(key, 0.0) - cut)


func _splash(inv: Inventory, it: ItemData, target, amount: float, kind: int) -> void:
	splashing = true
	for e in Game.enemies_of(inv.champ.team):
		if not is_instance_valid(e) or e == target or not e.alive or not e.targetable or not e.is_proc_target():
			continue
		if Game.flat_dist(e.global_position, target.global_position) <= it.param("radius", 0):
			inv._item_damage(e, amount * it.param("share", 0), kind, it)
	splashing = false


func guard_mult(inv: Inventory) -> float:
	if Game.match_time < guard_until:
		var it := inv.find_effect("surge_guard")
		if it != null:
			return 1.0 - it.param("reduction", 0)
	return 1.0


func damage_mult(inv: Inventory) -> float:
	if Inventory.ability_hit_now():
		var it := inv.find_effect("void_hunger")
		if it != null:
			return 1.0 + it.param("bonus_pct", 0)
	return 1.0


static func drain_mult(inv: Inventory, target) -> float:
	if inv != null and target.counts_as_voyager() and target.team != inv.champ.team:
		var it := inv.find_effect("void_hunger")
		if it != null:
			return it.param("drain_mult", 1)
	return 1.0
