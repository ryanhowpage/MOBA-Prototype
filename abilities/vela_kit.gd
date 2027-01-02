class_name VelaKit
extends RefCounted
## Vela, the solar-wind gunner (Marksman, Halcyon).
## Trade Wind: bonus attack speed also gives move speed (tw_ms_per_as of it, up
## to tw_cap). Full Sail: after sail_ready_time seconds of moving since her last
## attack, the next attack reaches sail_range meters farther and deals
## sail_damage (+sail_ad_ratio KIN) bonus damage. Only attacks reset the timer.
## Abilities: Unfurl (fading haste, readies Full Sail), Tack (dash that cuts
## Sail Shot's cooldown) and Solar Sail (attack range, on-hit energy damage and
## stacking move speed from Voyager and monster hits). Sail Shot itself is a
## piercing skillshot (AbilityData.pierce_falloff).

const KINDS := ["unfurl", "tack", "solar_sail"]
const SOLAR_KEY := "solar_sail"


## Solar Sail is up (its timed_stats entry exists and hasn't run out yet).
static func solar_on(c) -> bool:
	return c.timed_stats.has(SOLAR_KEY) and float(c.timed_stats[SOLAR_KEY]["until"]) > Game.match_time


static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "trade_wind"


static func handles(kind: String) -> bool:
	return kind in KINDS


## Bonus attack speed as a fraction (items, talents, timed stats and hastes).
static func bonus_attack_speed(c) -> float:
	if c.data.attack_speed <= 0.0:
		return 0.0
	return maxf(0.0, c.current_attack_speed() / c.data.attack_speed - 1.0)


## Move speed multiplier bonus: Trade Wind plus Solar Sail stacks.
static func move_bonus(c) -> float:
	if not owns(c):
		return 0.0
	var tw := minf(c.passive_value("tw_cap"), bonus_attack_speed(c) * c.passive_value("tw_ms_per_as"))
	var solar := 0.0
	if c.vela_solar_stacks > 0 and solar_on(c):
		solar = c.vela_solar_stacks * c.abilities.R.move_speed_pct
	return tw + solar


## Extra attack reach: Full Sail (when ready) and Solar Sail (while active).
static func reach_bonus(c) -> float:
	if not owns(c):
		return 0.0
	var r := 0.0
	if c.vela_sail_ready:
		r += c.passive_value("sail_range")
	if solar_on(c):
		r += c.abilities.R.attack_range_bonus
	return r


## Server tick: Full Sail charges while she moves, and Solar Sail stacks
## end with the buff.
static func tick(c, delta: float) -> void:
	if not c.alive:
		c.vela_last_pos = c.global_position
		return
	if c.vela_solar_stacks > 0 and not solar_on(c):
		c.vela_solar_stacks = 0
	var moved := Game.flat_dist(c.vela_last_pos, c.global_position)
	c.vela_last_pos = c.global_position
	if c.vela_sail_ready or moved <= 0.0005:
		return
	c.vela_move_time += delta
	if c.vela_move_time >= c.passive_value("sail_ready_time"):
		ready_sail(c)


static func ready_sail(c) -> void:
	if c.vela_sail_ready:
		return
	c.vela_sail_ready = true
	c.vela_move_time = 0.0
	Game.emit_fx("passive", c, null, {"effect": "full_sail"})


## Called when an attack is released at a proc target.
static func prepare_attack(c) -> void:
	c.vela_move_time = 0.0
	if not c.vela_sail_ready:
		return
	c.vela_sail_ready = false
	c.bonus_next_attack += c.passive_value("sail_damage") + c.passive_value("sail_ad_ratio") * c.attack_damage


## An attack landed on `t`: Solar Sail's on-hit energy damage, and a move
## speed stack for Voyager and monster hits (minions, pets and summons give
## the damage only).
static func attack_landed(c, t) -> void:
	if not solar_on(c) or t == null or not is_instance_valid(t) or t.team == c.team:
		return
	if t.is_structure or t.get("is_ward"):
		return
	var r: AbilityData = c.abilities.R
	if t.alive:
		t.take_damage_as(r, AbilityRunner.scaled_damage(c, r), c, Unit.DMG_ENERGY)
	# Only Voyagers and jungle monsters build stacks (not minions, pets or summons).
	if not (t.counts_as_voyager() or t.get("is_monster")):
		return
	var cap := int(r.max_stacks)
	if c.vela_solar_stacks < cap:
		c.vela_solar_stacks += 1
		Game.emit_fx("passive", c, null, {"effect": "solar_stack", "n": c.vela_solar_stacks})


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"unfurl":
			c.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration, true)
			Game.emit_fx("buffed", c, null, {"ability": a, "source": c})
			ready_sail(c)
		"tack":
			var distance := clampf(Game.flat_dist(c.global_position, point), 1.0, a.cast_range)
			c.start_dash(Game.clamp_near(c.global_position, c.global_position + dir * distance), a.speed)
			if c.cooldowns.has("Q"):
				c.cooldowns.Q = maxf(0.0, c.cooldowns.Q - a.refund_q_seconds)
		"solar_sail":
			c.vela_solar_stacks = 0
			c.add_timed_stats(SOLAR_KEY, {}, a.duration)


static func reset(c) -> void:
	c.vela_move_time = 0.0
	c.vela_sail_ready = false
	c.vela_solar_stacks = 0
	c.timed_stats.erase(SOLAR_KEY)
