class_name RocheKit
extends RefCounted
## Roche, The Tidal Limit (Enchanter, Halcyon).
## Tidal Tithe: enemy Voyagers within tithe_radius lose tithe_pct of the
## healing and shielding they receive, through the shared cut pool
## (Champion.add_heal_cut: only the strongest cut or wound applies, so a
## stronger wound means nothing is stolen). What the cut stops comes back
## here (EclipseKits.on_cut -> on_steal): it is paid out about twice a second
## to the lowest-health allied Voyager near Roche (healing as healing,
## shielding as a 2.5 s shield) and fills the Tidal Mass bank (bank_cap,
## drains bank_drain/s after bank_idle s out of combat).
## Fracture Line (Q) is a skillshot with shield_double and a wound. Turn the
## Tide (W) cleanses and shields an ally for its base plus the bank. Tidebind
## (E) tethers an enemy Voyager and drains its shield into Roche's. Roche
## Limit (R) is a FieldEffect with kit_zone "roche_limit" (EclipseKits runs
## the zone: 50% theft inside, allies cleansed once), plus the cast hit,
## pull and shield shatter here.

const KINDS := ["turn_the_tide", "tidebind", "roche_limit"]
const TITHE_KEY := "roche_tithe"
const PAYOUT_EVERY := 0.5
const TICK := 0.25
const PAYOUT_SHIELD_TIME := 2.5
const PAYOUT_RANGE := 7.0


static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "tidal_tithe"


static func handles(kind: String) -> bool:
	return kind in KINDS


## Each Roche's Tithe is its own cut, so two Roches don't overwrite each
## other; equal cuts go to the nearer Roche (Champion._strongest_cut).
static func tithe_key(c) -> String:
	return "%s@%d" % [TITHE_KEY, c.get_instance_id()]


static func bank_cap(c) -> float:
	return c.passive_value("bank_cap")


## Server tick: refresh the Tithe aura, pay out stolen healing and shields,
## drain the bank out of combat and run the Tidebind tether.
static func tick(c, delta: float) -> void:
	if not c.alive:
		return
	c.roche_tick_left -= delta
	if c.roche_tick_left <= 0.0:
		c.roche_tick_left = TICK
		var r: float = c.passive_value("tithe_radius")
		var pct: float = c.passive_value("tithe_pct")
		for e in Game.enemies_of(c.team):
			if is_instance_valid(e) and e.alive and e.is_champion and e.has_method("add_heal_cut") \
					and Game.flat_dist(c.global_position, e.global_position) <= r + e.radius:
				e.add_heal_cut(tithe_key(c), pct, TICK + 0.15, c, true, true)
	c.roche_payout_left -= delta
	if c.roche_payout_left <= 0.0:
		c.roche_payout_left = PAYOUT_EVERY
		_payout(c)
	if c.roche_bank > 0.0 and Game.match_time - maxf(c.roche_combat_at, c._last_damaged_at) > c.passive_value("bank_idle"):
		c.roche_bank = maxf(0.0, c.roche_bank - c.passive_value("bank_drain") * delta)
	_tick_tether(c, delta)


## A cut of Roche's stopped `prevented` healing (or shield gain) on `target`.
static func on_steal(c, target, prevented: float, shield_gain: bool) -> void:
	if prevented <= 0.0 or not c.alive:
		return
	if shield_gain:
		c.roche_pool_shield += prevented
	else:
		c.roche_pool_heal += prevented
	c.roche_bank = minf(bank_cap(c), c.roche_bank + prevented)
	c.roche_combat_at = Game.match_time


static func _payout(c) -> void:
	if c.roche_pool_heal <= 0.0 and c.roche_pool_shield <= 0.0:
		return
	var best = c
	var best_ratio: float = c.hp / maxf(c.max_hp, 1.0)
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team and u != c \
				and Game.flat_dist(c.global_position, u.global_position) <= PAYOUT_RANGE:
			var ratio: float = u.hp / maxf(u.max_hp, 1.0)
			if ratio < best_ratio:
				best = u
				best_ratio = ratio
	if c.roche_pool_heal > 0.0:
		best.heal(AbilityRunner.ally_amount(c, best, c.roche_pool_heal), c)
		Relics.on_support(c, best, "heal")
	if c.roche_pool_shield > 0.0:
		best.grant_shield(AbilityRunner.ally_amount(c, best, c.roche_pool_shield), PAYOUT_SHIELD_TIME, c)
		Relics.on_support(c, best, "shield")
	Game.emit_fx("passive", c, null, {"effect": "steal", "target": best, "amount": c.roche_pool_heal + c.roche_pool_shield})
	c.roche_pool_heal = 0.0
	c.roche_pool_shield = 0.0


static func execute(c, a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	c.roche_combat_at = Game.match_time
	match a.kind:
		"turn_the_tide":
			var u = AbilityRunner.ally_target(c, point, a.cast_range)
			u.cleanse(0.0)
			var amount: float = AbilityRunner.scaled_damage(c, a) + c.roche_bank
			c.roche_bank = 0.0
			u.grant_shield(AbilityRunner.ally_amount(c, u, amount), a.duration, c)
			Relics.on_support(c, u, "shield")
			if a.move_speed_pct > 0.0:
				u.apply_haste(a.move_speed_pct, 0.0, a.buff_duration)
			Game.emit_fx("buffed", u, null, {"ability": a, "source": c})
		"tidebind":
			var t = AbilityRunner.strike_target(c, point, a.cast_range)
			if t == null:
				return
			c.roche_tether = t
			c.roche_tether_left = a.duration
			c.roche_tether_tick = 1.0
			Game.emit_fx("passive", c, null, {"effect": "tether", "target": t, "dur": a.duration})
		"roche_limit":
			var at: Vector3 = c.global_position
			var base := AbilityRunner.scaled_damage(c, a)
			var shatter: float = a.shatter_cap + a.shatter_ap_ratio * c.ability_power
			for e in Game.enemies_of(c.team):
				if not (is_instance_valid(e) and e.alive) or e.is_structure or e.get("is_ward"):
					continue
				if Game.flat_dist(at, e.global_position) > a.radius + e.radius:
					continue
				if e.is_champion and e.shield > 0.0 and not e.can_parry_hit(c):
					var cut := minf(e.shield, shatter)
					e.shield -= cut
					Game.emit_fx("passive", c, e.global_position, {"effect": "shatter", "target": e, "amount": cut})
				if not AbilityRunner.hit(c, e, base, a):
					continue
				if e.alive and not e.in_stasis() and e.cc_immune_time <= 0.0 and a.pull_distance > 0.0:
					var to_c: Vector3 = at - e.global_position
					to_c.y = 0.0
					var step := minf(a.pull_distance, maxf(0.0, to_c.length() - c.radius - e.radius))
					if step > 0.05:
						e.knock_to(Game.clamp_near(e.global_position, e.global_position + to_c.normalized() * step), 14.0)
			var field := FieldEffect.new()
			field.setup(c, 0.0, a)
			Game.world.add_child(field)
			field.global_position = at


## FieldEffect hook for Roche Limit (EclipseKits.field_tick calls it after the
## zone's cut): each allied Voyager is cleansed the first time it is inside.
static func zone_tick(field) -> void:
	var c = field.caster
	var a: AbilityData = field.ability
	if not field.has_meta("cleansed"):
		field.set_meta("cleansed", {})
	var done: Dictionary = field.get_meta("cleansed")
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == field.team and not done.has(u) \
				and Game.flat_dist(field.global_position, u.global_position) <= a.radius + u.radius:
			done[u] = true
			u.cleanse(0.0)
			Game.emit_fx("buffed", u, null, {"ability": a, "source": c})


static func _tick_tether(c, delta: float) -> void:
	var t = c.roche_tether
	if t == null:
		return
	var a: AbilityData = c.abilities.E
	if not is_instance_valid(t) or not t.alive or not t.targetable or t.in_stasis() \
			or Game.flat_dist(c.global_position, t.global_position) > a.leash_range:
		break_tether(c)
		return
	c.roche_combat_at = Game.match_time
	c.roche_tether_tick -= delta
	c.roche_tether_left -= delta
	if c.roche_tether_tick <= 0.0:
		c.roche_tether_tick += 1.0
		if t.shield > 0.0:
			var drained: float = t.shield * a.shield_drain_pct
			t.shield -= drained
			if drained > 0.0 and is_instance_valid(Game.synergies):
				Game.synergies.mark(t, "feeding_ground:" + str(c.get_instance_id()), c.roche_tether_left)
			c.grant_shield(drained, PAYOUT_SHIELD_TIME, c, true)
	if c.roche_tether_left <= 0.0:
		if t.cc_immune_time <= 0.0:
			t.apply_slow(a.slow_pct, a.slow_duration)
			t.mark_cc(c, a.slow_duration, false)
		break_tether(c)


static func break_tether(c) -> void:
	if c.roche_tether != null:
		Game.emit_fx("passive", c, null, {"effect": "tether_end"})
	c.roche_tether = null
	c.roche_tether_left = 0.0


static func reset(c) -> void:
	break_tether(c)
	c.roche_bank = 0.0
	c.roche_pool_heal = 0.0
	c.roche_pool_shield = 0.0
