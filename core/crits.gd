class_name Crits
extends RefCounted
## Rolls critical hits for the simulation (offline, or the server online:
## clients never roll, they draw the crit events the server sends). Numbers
## come from data/crit_rules.tres (CritRules).
##
## Attack crits roll in Unit._release_attack; the projectile carries the
## result so a ranged crit lands as rolled. Spell crits roll per target in
## AbilityRunner.hit, and once per zone in FieldEffect.setup. The roller sets
## Unit.pending_crit around its take_damage call, and Unit.take_damage
## reports a "crit" fx event that visuals/crit_fx.gd draws.

const NONE := 0
const ATTACK := 1
const SPELL := 2

## One generator for the whole match, so a seeded test is repeatable.
static var rng := RandomNumberGenerator.new()


## New match: reseeds the generator (random seed unless one is given).
static func reset(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


static func rules() -> CritRules:
	return CritRules.get_rules()


## `u`'s attack crit chance after the cap (0 for units without one).
static func attack_chance(u) -> float:
	if u == null or not is_instance_valid(u):
		return 0.0
	return clampf(float(u.crit_chance), 0.0, rules().attack_crit_cap)


static func spell_chance(u) -> float:
	if u == null or not is_instance_valid(u):
		return 0.0
	return clampf(float(u.spell_crit_chance), 0.0, rules().spell_crit_cap)


## Damage multiplier of one of `u`'s attack crits.
static func attack_mult(u) -> float:
	var bonus := float(u.crit_damage) if u != null and is_instance_valid(u) else 0.0
	return maxf(1.0, rules().attack_crit_base + bonus)


static func spell_mult(u) -> float:
	var bonus := float(u.spell_crit_damage) if u != null and is_instance_valid(u) else 0.0
	return maxf(1.0, rules().spell_crit_base + bonus)


## Share of crit damage `target` still takes: 1 minus the cut of a held
## "crit_guard" item (Hullplate Armor), else 1.
static func taken_mult(target) -> float:
	if target == null or not is_instance_valid(target) or not ("inventory" in target) or target.inventory == null:
		return 1.0
	var it = target.inventory.find_effect("crit_guard")
	return 1.0 - clampf(float(it.param("crit_damage_cut", 0.3)), 0.0, 1.0) if it != null else 1.0


## Multiplier of `u`'s attack crit landing on `target` (crit guard applied;
## a crit never deals less than a normal hit).
static func attack_mult_on(u, target) -> float:
	return maxf(1.0, attack_mult(u) * taken_mult(target))


static func spell_mult_on(u, target) -> float:
	return maxf(1.0, spell_mult(u) * taken_mult(target))


## Average attack damage multiplier, crits included (bots use it to judge
## trades and kills): 1 + chance x (multiplier - 1).
static func expected_attack_mult(u) -> float:
	return 1.0 + attack_chance(u) * (attack_mult(u) - 1.0)


static func expected_spell_mult(u) -> float:
	return 1.0 + spell_chance(u) * (spell_mult(u) - 1.0)


## Rolls an attack crit by `src` on `target`. True on a crit.
static func roll_attack(src, target) -> bool:
	if target != null and is_instance_valid(target) and (not target.is_proc_target(true)
			or (target.is_structure and not rules().attack_crits_hit_structures)):
		return false
	return _roll(attack_chance(src))


## Rolls a spell crit by `src`; `target` null for a zone rolled once.
static func roll_spell(src, target = null) -> bool:
	if target != null and is_instance_valid(target) and (not target.is_proc_target(true)
			or (target.is_structure and not rules().spell_crits_hit_structures)):
		return false
	return _roll(spell_chance(src))


static func _roll(chance: float) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	return rng.randf() < chance
