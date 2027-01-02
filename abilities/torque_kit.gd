class_name TorqueKit
extends RefCounted


static func owns(c) -> bool:
	return c.data != null and c.data.passive != null and c.data.passive.effect == "flywheel"


static func cap(c) -> float:
	return c.max_hp * c.passive_value("cap_hp_ratio") * (2.0 if c.redline_time > 0.0 else 1.0)


static func damaged(c, amount: float, source) -> void:
	if amount <= 0.0:
		return
	c.spin_combat_at = Game.match_time
	# Truss constructs credit their maker for damage and carry their own ability.
	if Unit.pending_source is AbilityData and TrussKit.handles(Unit.pending_source.kind):
		return
	if is_instance_valid(source) and source.team != c.team and (source.counts_as_voyager() or source is Tower):
		c.spin = minf(cap(c), c.spin + amount * c.data.passive.amount)


static func targets(c, point: Vector3, reach: float, visible := false) -> Array:
	var found := []
	var enemies := Game.visible_enemies_of(c.team) if visible else Game.enemies_of(c.team)
	for e in enemies:
		if e.alive and e.targetable and not e.is_structure and not e.is_ward and Game.flat_dist(point, e.global_position) <= reach + e.radius:
			found.append(e)
	return found


static func grab_target(c, point: Vector3, reach: float):
	var best = null
	var nearest := INF
	for e in targets(c, c.global_position, reach, true):
		var d := Game.flat_dist(point, e.global_position)
		if d < nearest:
			best = e
			nearest = d
	return best


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"spanner_swing":
			var victims := []
			for e in targets(c, c.global_position, a.cast_range):
				var to: Vector3 = e.global_position - c.global_position
				to.y = 0.0
				if to.is_zero_approx() or dir.dot(to.normalized()) >= cos(deg_to_rad(a.cone_angle * 0.5)):
					victims.append(e)
			if not victims.is_empty():
				var damage := AbilityRunner.scaled_damage(c, a) + float(c.spin)
				c.spin = 0.0
				for victim in victims:
					AbilityRunner.hit(c, victim, damage, a)
		"clutch":
			c.clutch_time = a.duration
			c.cc_immune_time = maxf(c.cc_immune_time, a.duration)
			c.apply_damage_cut(a.damage_cut_pct, a.duration)
		"lug_wrench":
			var victim = grab_target(c, point, a.cast_range)
			if victim == null:
				return
			var damage := AbilityRunner.scaled_damage(c, a) + float(c.spin)
			c.spin = 0.0
			# Apply the stun on arrival, outside the normal on-hit effects.
			var impact: AbilityData = a.duplicate()
			impact.stun_duration = 0.0
			var parried: bool = victim.can_parry_hit(c)
			AbilityRunner.hit(c, victim, damage, impact)
			if parried or not victim.alive or victim.cc_immune_time > 0.0:
				return
			var facing := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y))
			var dest := Construct.clip_dash(victim.team, victim.global_position, c.global_position - facing * 2.5)
			var start: Vector3 = victim.global_position
			var steps := maxi(1, ceili(start.distance_to(dest) / maxf(victim.radius * 0.5, 0.05)))
			var last := start
			for i in range(1, steps + 1):
				var next := start.lerp(dest, float(i) / steps)
				if not Game.push_out_of_rocks(next, victim.radius, last).is_equal_approx(next):
					break
				last = next
			victim.knock_to(last, start.distance_to(last) / a.duration, 0.01)
			if victim.knocked:
				victim.wrench_stun = a.stun_duration
				victim.wrench_source = weakref(c)
		"redline":
			c.redline_time = a.duration
			c.apply_haste(0.0, a.attack_speed_pct, a.duration)


static func attack_landed(c, target) -> void:
	if c.redline_time <= 0.0 or not is_instance_valid(target):
		return
	var a: AbilityData = c.abilities.R
	# No one in the shockwave (a tower, a ward, a target the attack killed
	# alone): keep the spin.
	var victims := targets(c, target.global_position, a.radius)
	if victims.is_empty():
		return
	var released: float = c.spin * 0.25
	c.spin -= released
	var damage := AbilityRunner.scaled_damage(c, a) + released
	for e in victims:
		AbilityRunner.hit(c, e, damage, a)


static func tick(c, delta: float) -> void:
	c.clutch_time = maxf(0.0, c.clutch_time - delta)
	if Game.match_time - c.spin_combat_at > c.data.passive.out_of_combat:
		c.spin *= pow(0.95, delta)
	if c.redline_time <= 0.0:
		return
	c.redline_time = maxf(0.0, c.redline_time - delta)
	if c.redline_time > 0.0:
		return
	var a: AbilityData = c.abilities.R
	if a.blowout_radius > 0.0 and c.spin > 0.0:
		var burst: float = c.spin
		c.spin = 0.0
		for e in targets(c, c.global_position, a.blowout_radius):
			AbilityRunner.hit(c, e, burst, a)
	c.spin = minf(c.spin, cap(c))


static func toward_enemy(c, dir: Vector3) -> bool:
	var nearest = null
	var distance := 10.0
	for e in Game.visible_enemies_of(c.team):
		if not e.counts_as_voyager() or not e.alive:
			continue
		var d := Game.flat_dist(c.global_position, e.global_position)
		if d <= distance:
			distance = d
			nearest = e
	return nearest != null and dir.dot(c.global_position.direction_to(nearest.global_position)) > 0.5


static func swing_aim(c, a: AbilityData):
	var nearby := targets(c, c.global_position, a.cast_range, true)
	var best = null
	var best_count := 0
	for primary in nearby:
		if not primary.counts_as_voyager():
			continue
		var aim: Vector3 = c.global_position.direction_to(primary.global_position)
		var count := 0
		for other in nearby:
			if aim.dot(c.global_position.direction_to(other.global_position)) >= cos(deg_to_rad(a.cone_angle * 0.5)):
				count += 1
		if count > best_count:
			best_count = count
			best = primary.global_position
	return best
