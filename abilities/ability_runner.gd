class_name AbilityRunner
extends RefCounted
## Turns an AbilityData into something happening in the world.


static func scaled_damage(caster, a: AbilityData) -> float:
	return a.damage * (1.0 + 0.08 * (caster.level - 1)) + a.ad_ratio * caster.attack_damage + a.ap_ratio * caster.ability_power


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
			s.setup(caster, dir, scaled_damage(caster, a), a.speed, a.cast_range, a.width)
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
			zone.setup(caster, scaled_damage(caster, a), a.radius, a.delay)
			Game.world.add_child(zone)
			zone.global_position = target
		"empower":
			caster.bonus_next_attack = scaled_damage(caster, a)
			caster.empower_time = a.duration
			caster._attack_cooldown = 0.0
		"shield":
			caster.shield = scaled_damage(caster, a)
			caster.shield_time = a.duration
