class_name ItemPassivesA
extends RefCounted
## Per-wielder state lives on Inventory. Damage previews never advance the count.

const SPLIT := "item_split_plating"
var _attacks := 0
var _primary_target: Unit


func inventory_changed(inv: Inventory) -> void:
	if inv.find_effect("half_phased") == null:
		_attacks = 0


static func power(c: Champion, flat: float, stats: Dictionary, pct: Dictionary) -> float:
	if c.inventory != null:
		var it: ItemData = c.inventory.find_effect("fusion_output")
		if it != null:
			flat += c.max_mana * it.param("mana_ratio", 0.0)
	return flat * (1.0 + float(stats.get("ability_power_pct", 0.0)) + float(pct.get("ability_power", 0.0)))


## Use net component changes, including mana bought while holding Fusion Lattice.
static func preview_power(c, it: ItemData, before: float, change: Dictionary, pct: Dictionary) -> float:
	var mult := 1.0 + float(pct.get("ability_power", 0.0)) + float(c.inventory.stat_totals().get("ability_power_pct", 0.0))
	var flat := before / mult + float(change.get("ability_power", 0.0))
	var mana_gain := float(change.get("max_mana", 0.0)) * (1.0 + float(pct.get("max_mana", 0.0)))
	if c.get("shark") != null:
		mana_gain = 0.0
	var held: ItemData = c.inventory.find_effect("fusion_output")
	if it.effect == "fusion_output":
		flat += (c.max_mana + mana_gain) * it.param("mana_ratio", 0.0)
	elif held != null:
		flat += mana_gain * held.param("mana_ratio", 0.0)
	return flat * (mult + float(change.get("ability_power_pct", 0.0)))


static func seam_mult(src, target) -> float:
	if src is Champion and src.inventory != null and target is Champion and target.team != src.team and target.max_hp > src.max_hp:
		var it: ItemData = src.inventory.find_effect("seam_finder")
		if it != null:
			return 1.0 + it.param("bonus", 0.0)
	return 1.0


## The attack source label persists through on-hit procs. Only arm the
## actual melee/projectile impact, and consume it after parry/stasis checks.
static func attack_hit(src, target, damage: float, kind: int) -> float:
	if not (src is Champion) or src.inventory == null or not (target is Champion) or target.team == src.team:
		return target.take_damage(damage, src, kind)
	var state: ItemPassivesA = src.inventory.passives_a
	state._primary_target = target
	var dealt: float = target.take_damage(damage, src, kind)
	state._primary_target = null
	return dealt


static func hit_pen(src, target, redirected: bool) -> float:
	if redirected or not (src is Champion) or src.inventory == null:
		return 0.0
	var inv: Inventory = src.inventory
	if inv.passives_a._primary_target == target:
		inv.passives_a._primary_target = null
		var shiv := inv.find_effect("half_phased")
		if shiv != null:
			inv.passives_a._attacks += 1
			if inv.passives_a._attacks >= shiv.param("attacks", INF):
				inv.passives_a._attacks = 0
				return shiv.param("pen", 0.0)
	if Unit.pending_crit == Crits.ATTACK:
		var rail := inv.find_effect("punch_through")
		if rail != null:
			return rail.param("pen", 0.0)
	return 0.0


static func shield_mult(src, kind: int) -> float:
	if kind == Unit.DMG_ENERGY and src is Champion and src.inventory != null:
		var it: ItemData = src.inventory.find_effect("piercing_beat")
		if it != null:
			return 1.0 + it.param("bonus", 0.0)
	return 1.0


static func split_plating(inv: Inventory, target, amount: float, crit: bool) -> void:
	if not crit or amount <= 0.0 or not is_instance_valid(target) or not (target is Champion) or not inv._enemy_champ(target):
		return
	var it := inv.find_effect("split_plating")
	if it == null:
		return
	var held: Dictionary = target.timed_stats.get(SPLIT, {})
	var loss := it.param("armor", 0.0)
	var total := loss
	if float(held.get("until", 0.0)) > Game.match_time:
		total -= float(held.stats.armor)
	target.add_timed_stats(SPLIT, {"armor": -minf(total, loss * it.param("max_stacks", 0.0))}, it.param("duration", 0.0))
