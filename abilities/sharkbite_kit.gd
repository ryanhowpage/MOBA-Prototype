class_name SharkbiteKit
extends RefCounted

const KINDS := ["javelin_of_jarvis", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite"]
const BAR_COLOR := Color("#1594a0")

var life := 0
var bar := 0.0
var full_left := 0.0
var spent_left := 0.0
var ride_left := 0.0
var combat_at := 0.0
var lunge_left := 0.0
var speed_left := 0.0
var trail_left := 0.0
var quarry: Unit
var stuck: Unit
var stick_point := Vector3.ZERO
var dive_left := 0.0
var dive_point := Vector3.ZERO
var dive_a: AbilityData
var bite_left := 0.0
var victim: Unit
var bite_a: AbilityData

func fx(c, effect: String, target = null, extra := {}) -> void:
	extra["effect"] = effect
	extra["target"] = target
	var point: Variant = target.global_position if is_instance_valid(target) else null
	if effect == "javelin_stick":
		point = Vector3(extra.px, c.global_position.y, extra.pz)
	Game.emit_fx("passive", c, point, extra)

func ready_to_surface(c) -> bool:
	return c.shark_form == "sharkbite" and c.mana >= 100.0

## Fighting holds off the Shark Bar drain: Voyagers always, and with
## shark_rules.any_combat set, minions and monsters too (not structures or wards).
func combat(c, other) -> void:
	if not is_instance_valid(other) or c.team == other.team:
		return
	if other.is_champion or (float(c.data.passive.shark_rules.get("any_combat", 0)) > 0.0 and other.is_proc_target()):
		combat_at = Game.match_time

## While riding Jarvis, each hit on an enemy Voyager refills the ride to full.
func hit_landed(c, target) -> void:
	if c.shark_form != "jarvis" or not c.alive or float(c.data.passive.shark_rules.get("hit_refresh", 0)) <= 0.0:
		return
	if not is_instance_valid(target) or target.team == c.team or not target.is_champion or not target.is_proc_target():
		return
	ride_left = c.passive_value("duration")
	bar = 100.0

## On foot, his damage grows with his Bite Marks on the target (shark_rules.mark_amp per mark).
func outgoing_mult(c, target) -> float:
	if c.shark_form != "sharkbite" or not is_instance_valid(target):
		return 1.0
	return 1.0 + float(c.data.passive.shark_rules.get("mark_amp", 0.0)) * StackMarks.count(c, target)

func gain(c, source: String) -> void:
	gain_amount(c, float(c.data.passive.shark_rules[source]))

func gain_amount(c, amount: float) -> void:
	if c.shark_form == "jarvis" or spent_left > 0.0 or bar >= 100.0 or not c.alive:
		return
	bar = minf(100.0, bar + amount * c.passive_value("shark_gain_mult"))
	if bar >= 100.0:
		full_left = c.data.passive.shark_rules.full_delay
		fx(c, "bar_full")

## The part of tick() an ultimate Wiretap plays needs.
func tick_ultimate(c, delta: float) -> void:
	trail_left = maxf(0.0, trail_left - delta)
	if bite_left > 0.0:
		bite_left -= delta
		if bite_left <= 0.0 and is_instance_valid(victim) and victim.alive:
			finish_bite(c, victim, bite_a)


func tick(c, delta: float) -> void:
	var rules: Dictionary = c.data.passive.shark_rules
	if is_instance_valid(stuck):
		if c._recast_until.get("Q", 0.0) <= Game.match_time:
			stuck = null
		else:
			stick_point = stuck.global_position
			if not stuck.alive:
				stuck = null
	lunge_left = maxf(0.0, lunge_left - delta)
	speed_left = maxf(0.0, speed_left - delta)
	spent_left = maxf(0.0, spent_left - delta)
	if dive_left > 0.0:
		dive_left -= delta
		if dive_left <= 0.0:
			if dashes_over_walls(c):
				var from: Vector3 = c.global_position
				c.land_long_jump_at(dive_point)
				ReactorPage.on_self_moved(c, Game.flat_dist(from, c.global_position))
			else:
				ReactorPage.move_self(c, dive_point)
			for u in nearby(c, c.global_position, dive_a.radius):
				cash_hit(c, u, dive_a)
	tick_ultimate(c, delta)
	if c.shark_form == "jarvis":
		ride_left = maxf(0.0, ride_left - delta)
		bar = 100.0 * ride_left / c.passive_value("duration")
		if ride_left <= 0.0:
			form(c, "sharkbite")
			spent_left = c.passive_value("shark_spent")
			fx(c, "dive")
	elif ready_to_surface(c):
		full_left -= delta
		if full_left <= 0.0:
			surface(c)
	elif Game.match_time - combat_at > float(rules.drain_delay):
		bar = maxf(0.0, bar - float(rules.drain_rate) * minf(delta, Game.match_time - combat_at - float(rules.drain_delay)))

func form(c, next: String) -> void:
	if next == c.shark_form:
		return
	var fraction: float = c.hp / c.max_hp
	c.shark_form = next
	for key in c.base_abilities:
		c._refresh_ability(key)
	var old: float = c.cooldowns.R
	c.cooldowns.R = c.inactive_cooldowns.R
	c.inactive_cooldowns.R = old
	c._recast_until.erase("Q")
	stuck = null
	lunge_left = 0.0
	c.recalculate_stats()
	c.hp = fraction * c.max_hp

func surface(c) -> void:
	full_left = 0.0
	form(c, "jarvis")
	ride_left = c.passive_value("duration")
	bar = 100.0
	var r: Dictionary = c.data.passive.shark_rules
	fx(c, "surface", null, {"dur": ride_left})
	for u in nearby(c, c.global_position, r.surface_radius):
		var parried: bool = u.can_parry_hit(c)
		u.take_damage_as(c.data.passive, r.surface_damage + (c.level - 1) * r.surface_per_level + c.ability_power * r.surface_ratio, c, Unit.DMG_ENERGY)
		if not parried:
			u.apply_slow(r.surface_slow, r.surface_slow_time)

func reset(c) -> void:
	life += 1
	form(c, "sharkbite")
	bar = 0.0
	full_left = 0.0
	spent_left = 0.0
	ride_left = 0.0
	combat_at = Game.match_time
	lunge_left = 0.0
	speed_left = 0.0
	trail_left = 0.0
	dive_left = 0.0
	bite_left = 0.0
	stuck = null
	c._recast_until.erase("Q")

static func nearby(c, point: Vector3, radius: float) -> Array:
	return Game.enemies_of(c.team).filter(func(u): return u.is_proc_target() and Game.flat_dist(point, u.global_position) <= radius)

static func bite_target(c, point: Vector3, radius: float):
	var best = null
	var distance := INF
	for u in nearby(c, c.global_position, radius):
		if not u.is_champion or not Game.can_see(c.team, u):
			continue
		var d := Game.flat_dist(point, u.global_position)
		if d < distance:
			best = u
			distance = d
	return best

func mark(c, u, n: int) -> void:
	if is_instance_valid(u) and u.alive and u.is_champion and c.team != u.team:
		var total := StackMarks.add(c, u, n, c.data.passive.count, c.data.passive.stack_duration)
		fx(c, "mark", u, {"n": total, "dur": c.data.passive.stack_duration})

func _resolve_parry(c, target, a: AbilityData, damage: float) -> bool:
	if not target.can_parry_hit(c):
		return false
	target.take_damage_as(a, damage, c, AbilityRunner.damage_type_of(a))
	return true

func cash_hit(c, u, a: AbilityData) -> int:
	var damage := AbilityRunner.scaled_damage(c, a)
	if _resolve_parry(c, u, a, damage):
		return 0
	var n := StackMarks.consume(c, u) if u.is_champion else 0
	if n > 0:
		var p: PassiveData = c.data.passive
		damage += n * p.amount_for(c)
		c.heal(n * float(p.shark_rules.mark_heal) * c.max_hp, c)
		fx(c, "cash", u, {"n": n})
	var hit := a
	if a.kind == "thrash":
		hit = a.duplicate()
		if n >= a.execute_stacks:
			hit.slow_pct = 0.0
		else:
			hit.stun_duration = 0.0
	AbilityRunner.hit(c, u, damage, hit)
	return n

func cast(c, a: AbilityData, point: Vector3) -> void:
	var dir := AbilityRunner.cast_direction(c, point)
	match a.kind:
		"javelin_of_jarvis", "blood_trail":
			AbilityRunner._fire_projectiles(c, a, c.global_position, dir)
		"circling":
			c.start_phase(a.duration)
			c.reveal_radius = a.radius
			speed_left = a.buff_duration
			lunge_left = a.empower_window
		"fin_hop":
			var credit := {"gain": 0.0}
			var dest := destination(c, point, a.cast_range)
			c.start_dash(dest, 16.0, func(): hop_land(c, a, dir, true, credit))
		"chomp":
			var dest := destination(c, c.global_position + dir * a.cast_range, a.cast_range)
			c.start_dash(dest, 16.0, func():
				for u in nearby(c, c.global_position, a.radius):
					var delta_pos: Vector3 = u.global_position - c.global_position
					if delta_pos.is_zero_approx() or dir.angle_to(delta_pos.normalized()) <= deg_to_rad(a.cone_angle * 0.5):
						cash_hit(c, u, a))
		"thrash":
			for u in nearby(c, c.global_position, a.radius):
				cash_hit(c, u, a)
			c.grant_shield(a.self_shield + c.bonus_health() * a.bonus_hp_ratio, a.duration, c)
		"deep_dive":
			dive_point = destination(c, point, a.cast_range)
			dive_a = a
			dive_left = a.delay
			c.enter_stasis(a.delay)
		"last_bite":
			victim = bite_target(c, point, a.cast_range)
			if is_instance_valid(victim):
				if not victim.can_parry_hit(c) and victim.apply_stun(a.delay):
					victim.mark_cc(c, a.delay, true)
				bite_a = a
				bite_left = a.delay

## Where one of his dashes ends. With shark_rules.dash_walls set (the long-jump
## rule, like Payload and Drogue) it goes over terrain and built walls and lands
## on the nearest clear ground; otherwise it stops at the first wall in the way.
static func dashes_over_walls(c) -> bool:
	return c.data != null and c.data.passive != null and float(c.data.passive.shark_rules.get("dash_walls", 0)) > 0.0

static func destination(c, point: Vector3, reach: float) -> Vector3:
	var start: Vector3 = c.global_position
	var end := Game.clamp_near(start, start + (point - start).limit_length(reach))
	if dashes_over_walls(c):
		return Game.push_out_of_rocks(end, c.radius, start)
	var steps := maxi(1, ceili(Game.flat_dist(start, end) / maxf(c.radius * 0.5, 0.05)))
	var clear := start
	for i in range(1, steps + 1):
		var next := start.lerp(end, float(i) / steps)
		if not Game.push_out_of_rocks(next, c.radius, clear, true).is_equal_approx(next):
			break
		clear = next
	return Construct.clip_dash(c.team, start, clear)

func hop_land(c, a: AbilityData, dir: Vector3, bounce: bool, credit: Dictionary) -> void:
	var touched := false
	var rules: Dictionary = c.data.passive.shark_rules
	for u in Game.units:
		if not is_instance_valid(u) or u == c or not u.alive or not u.targetable or Game.flat_dist(c.global_position, u.global_position) > a.radius:
			continue
		if u.team == c.team or not u.is_proc_target():
			touched = true
			continue
		var damage := AbilityRunner.scaled_damage(c, a)
		if _resolve_parry(c, u, a, damage):
			continue
		touched = true
		var earned: float = rules.ability_voyager if u.is_champion else rules.ability_other
		if earned > float(credit.gain) and c.shark_form == "sharkbite" and spent_left <= 0.0:
			gain_amount(c, earned - float(credit.gain))
			credit.gain = earned
		mark(c, u, int(a.residue_gain))
		AbilityRunner.hit(c, u, damage, a)
	if touched and bounce and c.alive and not c.is_stunned() and not c.is_grounded() and not c.is_rooted():
		var dest := destination(c, c.global_position + dir * a.jump_range, a.jump_range)
		c.start_dash(dest, 16.0, func(): hop_land(c, a, dir, false, credit))

func stick(c, target, point: Vector3, seconds: float) -> void:
	if c.shark_form != "sharkbite":
		return
	stuck = target
	stick_point = Vector3(point.x, c.global_position.y, point.z)
	c._recast_until.Q = Game.match_time + seconds
	fx(c, "javelin_stick", target, {"dur": seconds, "px": point.x, "pz": point.z})

func pull(c, a: AbilityData) -> bool:
	var target = stuck
	var pos: Vector3 = target.global_position if is_instance_valid(target) and target.alive else stick_point
	var end := destination(c, pos, a.cast_range)
	fx(c, "javelin_pull")
	# Hold the target weakly: an impaled minion can die and be freed mid-dash.
	var held: WeakRef = weakref(target) if is_instance_valid(target) else null
	c.start_dash(end, 18.0, func():
		var t = held.get_ref() if held != null else null
		if t != null and t.alive and t.targetable and Game.flat_dist(c.global_position, t.global_position) <= t.radius + c.radius:
			mark(c, t, 1)
			# The recast counts as its own ability for Nightfall Shard (Q, then Q2).
			if c.inventory != null:
				c.inventory.note_ability_hit(t, "Q2"))
	return true

func shot_hit(c, target, a: AbilityData, damage: float, point: Vector3) -> void:
	if _resolve_parry(c, target, a, damage):
		return
	if not c.is_borrower():
		mark(c, target, int(a.residue_gain))
	if a.kind == "blood_trail":
		if not c.is_borrower():
			gain(c, "blood_trail")
		target.reveal_to(c.team, a.duration)
		quarry = target
		trail_left = a.duration
	else:
		gain(c, "ability_voyager" if target.is_champion else "ability_other")
		stick(c, target, point, a.duration)
	AbilityRunner.hit(c, target, damage, a)

func attack_landed(c, u) -> void:
	gain(c, "attack_voyager" if u.is_champion else "attack_other")
	# Structures and wards don't use up the lunge.
	if lunge_left <= 0.0 or not u.is_proc_target():
		return
	lunge_left = 0.0
	var a: AbilityData = c.abilities.W
	if not c.is_grounded():
		c.start_dash(destination(c, u.global_position, a.cast_range), 18.0)
	if u.alive:
		mark(c, u, int(a.residue_gain))
		gain(c, "ability_voyager" if u.is_champion else "ability_other")
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)

func move_mult(c) -> float:
	var mult := 1.0
	if speed_left > 0.0:
		mult += float(c.base_abilities.W.move_speed_pct)
	if trail_left > 0.0 and is_instance_valid(quarry) and quarry.alive:
		var aim = c.move_target
		if is_instance_valid(c.attack_target):
			aim = c.attack_target.global_position
		if aim != null and (aim - c.global_position).dot(quarry.global_position - c.global_position) > 0.0:
			mult += float((c.abilities if c.is_borrower() else c.base_abilities).R.move_speed_pct)
	return mult

func finish_bite(c, u, a: AbilityData) -> void:
	if not u.targetable:
		return
	var parried: bool = u.can_parry_hit(c)
	if parried:
		# The parry takes the hit; marks stay and nothing heals.
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
		return
	var n := cash_hit(c, u, a)
	if not parried and u.alive and u.targetable and u.hp < u.max_hp * (a.execute_threshold + a.per_stack_execute * n) and not u._on_lethal(c):
		fx(c, "execute", u)
		if u is Champion:
			u.recap.executed = true
		u.die(c)
	if not u.alive and not c.is_borrower():
		var maximum: float = c.passive_value("duration")
		if c.shark_form == "jarvis":
			ride_left = maximum if c.passive_value("shark_refill") > 0.0 else minf(maximum, ride_left + a.takedown_extension)
			c.cooldowns.R *= 1.0 - a.refund_on_kill
		else:
			c.inactive_cooldowns.R *= 1.0 - a.refund_on_kill

func bot_cast(c, enemy, hp_ratio: float) -> bool:
	if not is_instance_valid(enemy) or not Game.can_see(c.team, enemy):
		return false
	var dist := Game.flat_dist(c.global_position, enemy.global_position)
	var pos: Vector3 = enemy.global_position
	if c.shark_form == "jarvis" or ready_to_surface(c):
		var options: Dictionary = c.inactive_abilities if ready_to_surface(c) else c.abilities
		if c.shark_form == "jarvis" and c.can_cast("R"):
			var best = null
			var score := -1
			var a: AbilityData = options.R
			for u in nearby(c, c.global_position, a.cast_range):
				if not u.is_champion or not Game.can_see(c.team, u):
					continue
				var n := StackMarks.count(c, u)
				var p: PassiveData = c.data.passive
				var damage: float = AbilityRunner.scaled_damage(c, a) + n * p.amount_for(c)
				var execute: bool = u.hp - u.preview_damage(damage, c, Unit.DMG_ENERGY) < u.max_hp * (a.execute_threshold + n * a.per_stack_execute)
				if not execute and u.hp >= 0.4 * u.max_hp:
					continue
				var priority := n + (4 if execute else 0)
				if priority > score:
					score = priority
					best = u
			if best != null and c.cast("R", best.global_position):
				return true
		var keys := ["E", "Q", "W"]
		if c.shark_form == "jarvis" and dist <= options.W.radius and StackMarks.count(c, enemy) >= options.W.execute_stacks:
			keys = ["W", "E", "Q"]
		for key in keys:
			var a: AbilityData = options[key]
			if dist <= a.cast_range + a.radius and c.cast(key, pos):
				return true
		return false
	if hp_ratio < 0.35:
		return escape_cast(c, c.spawn_point)
	if enemy.is_champion and enemy.hp < enemy.max_hp * 0.6 and bar >= 50.0 and dist <= c.abilities.R.cast_range and c.cast("R", pos):
		return true
	if dist >= 3.0 and dist <= 6.0 and c.cast("W", pos):
		return true
	if dist <= c.abilities.E.cast_range and (StackMarks.count(c, enemy) > 0 or not c.can_cast("Q")) and c.cast("E", pos):
		return true
	return dist <= c.abilities.Q.cast_range and c.cast("Q", pos)

func escape_cast(c, home: Vector3) -> bool:
	var escape := destination(c, home, c.abilities.Q.cast_range)
	if c.shark_form == "jarvis" or ready_to_surface(c):
		return c.cast("E", home) or c.cast("Q", home)
	if c._recast_until.get("Q", 0.0) > Game.match_time:
		if not is_instance_valid(stuck) and stick_point.distance_to(home) < c.global_position.distance_to(home) and c.cast("Q", escape):
			return true
	elif c.cast("Q", escape):
		return true
	return c.cast("E", home) or c.cast("W", home)
