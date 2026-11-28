class_name AbilityRunner
extends RefCounted
## Turns an AbilityData into something happening in the world.


static func scaled_damage(caster, a: AbilityData) -> float:
	return a.damage * (1.0 + 0.08 * (caster.level - 1)) + a.ad_ratio * caster.attack_damage + a.ap_ratio * caster.ability_power


## Applies the ability's stun and slow to an enemy it just hit.
static func apply_on_hit(target, a: AbilityData) -> void:
	if a == null or target == null or not is_instance_valid(target) or not target.alive:
		return
	if a.stun_duration > 0.0:
		target.apply_stun(a.stun_duration)
	if a.slow_pct > 0.0 and a.slow_duration > 0.0:
		target.apply_slow(a.slow_pct, a.slow_duration)


## The living allied champion nearest `point` within `max_range` of the caster,
## or the caster itself when no ally qualifies.
static func ally_target(caster, point: Vector3, max_range: float):
	var best = caster
	var best_d: float = Game.flat_dist(caster.global_position, point)
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or u == caster:
			continue
		if Game.flat_dist(caster.global_position, u.global_position) > max_range + u.radius:
			continue
		var d: float = Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	return best


static func _give_shield(t, amount: float, duration: float) -> void:
	t.shield = maxf(t.shield, amount)
	t.shield_time = maxf(t.shield_time, duration)


## Where an engage dash lands: one instant hit around the caster.
static func _engage_land(caster, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive:
		return
	var zone := AreaEffect.new()
	zone.setup(caster, scaled_damage(caster, a), a.radius, 0.0, a)
	Game.world.add_child(zone)
	zone.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)


static func execute(caster, a: AbilityData, point: Vector3) -> void:
	var origin: Vector3 = caster.global_position
	var dir := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
	if dir.length() < 0.01:
		dir = Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
	dir = dir.normalized()
	caster.face_point(origin + dir)

	match a.kind:
		"skillshot":
			var s := Skillshot.new()
			s.setup(caster, dir, scaled_damage(caster, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = origin + Vector3(0, 1.0, 0)
		"dash":
			var dist := minf(a.cast_range, Game.flat_dist(origin, point))
			dist = maxf(dist, 1.0)
			caster.start_dash(origin + dir * dist, a.speed)
		"area":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var zone := AreaEffect.new()
			zone.setup(caster, scaled_damage(caster, a), a.radius, a.delay, a)
			Game.world.add_child(zone)
			zone.global_position = target
		"empower":
			caster.bonus_next_attack = scaled_damage(caster, a)
			caster.empower_time = a.duration
			caster._attack_cooldown = 0.0
		"shield":
			caster.shield = scaled_damage(caster, a)
			caster.shield_time = a.duration
		"ally_shield":
			var t = ally_target(caster, point, a.cast_range)
			_give_shield(t, scaled_damage(caster, a), a.duration)
			if a.also_caster and t != caster:
				_give_shield(caster, scaled_damage(caster, a), a.duration)
		"ally_heal":
			var t = ally_target(caster, point, a.cast_range)
			t.heal(scaled_damage(caster, a))
			if a.also_caster and t != caster:
				caster.heal(scaled_damage(caster, a))
		"engage_dash":
			var dist := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
			caster.start_dash(origin + dir * dist, a.speed, func(): AbilityRunner._engage_land(caster, a))
