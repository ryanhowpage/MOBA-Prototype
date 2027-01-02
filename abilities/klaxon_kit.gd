class_name KlaxonKit
extends RefCounted


static func owns(c) -> bool:
	return c is Champion and c.data != null and c.data.passive != null and c.data.passive.effect == "drawn_fire"


static func taunt(c, enemy, seconds: float) -> bool:
	if not enemy.counts_as_voyager() or not enemy.alive or enemy.in_stasis() or enemy.cc_immune_time > 0.0:
		return false
	if enemy.can_parry_hit(c):
		enemy.take_damage(0.0, c)
		return false
	enemy.apply_taunt(c, seconds)
	enemy.drawn_fire_source = c
	enemy.drawn_fire_time = 1.0
	return true


static func pulse_targets(c, radius: float) -> Array:
	var enemies := []
	for e in Game.enemies_of(c.team):
		if e.alive and e.targetable and not e.is_structure and not e.is_ward and Game.flat_dist(c.global_position, e.global_position) <= radius + e.radius:
			enemies.append(e)
	return enemies


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"siren_pulse":
			var end: Vector3 = c.global_position + dir * a.cast_range
			var damage := AbilityRunner.scaled_damage(c, a)
			for e in Game.enemies_of(c.team):
				if e.alive and e.targetable and not e.is_structure and not e.is_ward and AbilityRunner._seg_dist(c.global_position, end, e.global_position) <= a.width * 0.5 + e.radius:
					AbilityRunner.hit(c, e, damage, a)
		"red_light":
			c.red_light_time = a.duration
			c.red_light_absorbed = 0.0
		"all_hands":
			if rescue_charge(c, a, point):
				return
			c.start_dash(c.global_position + dir * a.cast_range, a.speed)
			c.klaxon_charge = a
		"red_alert":
			c.cancel_attack()
			c.move_target = null
			c.attack_target = null
			c.alert_time = a.delay
			var ring := AreaEffect.new()
			ring.setup(c, 0.0, a.radius, a.delay, null)
			ring.fx_style = FxCatalog.key_for(c, a)
			ring.visual_only = true
			ring.show_all = true
			ring.wait_for_result = true
			Game.world.add_child(ring)
			ring.global_position = c.global_position
			c.alert_ring = ring


static func rescue_charge(c, a: AbilityData, point: Vector3) -> bool:
	var b := LoreBondsB.bond(c, "everyone_out")
	if b.is_empty() or b.a != c or not b.b.alive or Game.flat_dist(point, b.b.global_position) > b.b.radius:
		return false
	if Game.flat_dist(c.global_position, b.b.global_position) > b.data.params.range_m or not Game.synergies.consume_armed(c, a.display_name, "everyone_out"):
		return false
	if c.has_meta("bond_rescue"):
		c.remove_meta("bond_rescue")
	AbilityRunner.dash_to_unit(c, b.b, a.speed, rescue_arrival.bind(weakref(c), weakref(b.b), b.data.params.taunt_radius_m, a.taunt_duration))
	return true


static func rescue_arrival(source: WeakRef, partner: WeakRef, radius: float, duration: float) -> void:
	var c = source.get_ref()
	var hurt = partner.get_ref()
	if not is_instance_valid(c) or not c.alive or not is_instance_valid(hurt) or not hurt.alive:
		return
	# A blocked dash or a partner who moved away is not a rescue arrival.
	var distance := Game.flat_dist(c.global_position, hurt.global_position)
	var arrival_distance: float = c.radius + hurt.radius + AbilityRunner.DASH_UNIT_GAP
	if distance > arrival_distance and not is_equal_approx(distance, arrival_distance):
		return
	for enemy in Game.enemies_of(c.team):
		if enemy.targetable and Game.flat_dist(hurt.global_position, enemy.global_position) <= radius + enemy.radius:
			taunt(c, enemy, duration)


## Find the earliest contact on the entire step, including a dash's final frame.
static func charge_step(c, finish: Vector3) -> bool:
	var a: AbilityData = c.klaxon_charge
	var start: Vector3 = c.global_position
	var travel := finish - start
	var length := travel.length()
	if length <= 0.0001:
		return false
	var dir := travel.normalized()
	var best = null
	var earliest := INF
	for e in Game.enemies_of(c.team):
		if not e.counts_as_voyager() or not e.targetable or not e.alive:
			continue
		var offset: Vector3 = e.global_position - start
		offset.y = 0.0
		var along := offset.dot(dir)
		var r: float = c.radius + e.radius
		var discriminant := r * r - (offset.length_squared() - along * along)
		if discriminant < 0.0:
			continue
		var half_chord := sqrt(discriminant)
		var touch := maxf(0.0, along - half_chord)
		if along + half_chord >= 0.0 and touch <= length and touch < earliest:
			best = e
			earliest = touch
	if best == null:
		return false
	c.global_position = Game.push_out_of_rocks(start + dir * earliest, c.radius, start)
	c.dashing = false
	c.klaxon_charge = null
	var parried: bool = best.can_parry_hit(c)
	AbilityRunner.hit(c, best, AbilityRunner.scaled_damage(c, a), a)
	if not parried:
		taunt(c, best, a.taunt_duration)
	pile_on(c, a, best)
	return true


static func pile_on(c, a: AbilityData, first = null) -> void:
	if a.taunt_radius > 0.0:
		for e in pulse_targets(c, a.taunt_radius):
			if e != first:
				taunt(c, e, a.taunt_duration)


static func tick_brace(c, delta: float) -> void:
	c.red_light_time = maxf(0.0, c.red_light_time - delta)
	if c.red_light_time > 0.0:
		return
	var w: AbilityData = c.abilities.W
	var damage: float = c.red_light_absorbed * w.pulse_share
	c.red_light_absorbed = 0.0
	if damage > 0.0:
		for e in pulse_targets(c, w.radius):
			AbilityRunner.hit(c, e, damage, w)


## Cancels Red Alert's windup (stun, knock, stasis, death): no taunt, and
## the warning ring goes away.
static func cancel_alert(c) -> void:
	c.alert_time = 0.0
	_finish_ring(c, false)


static func _finish_ring(c, landed: bool) -> void:
	var ring := c.alert_ring as AreaEffect
	if not is_instance_valid(ring):
		return
	Game.emit_fx("red_alert_result", c, ring.global_position, {"ring_id": ring.get_instance_id(), "landed": landed})
	if landed:
		ring.land()
	else:
		ring.cancel()
	c.alert_ring = null


static func tick_alert(c, delta: float) -> void:
	c.alert_time = maxf(0.0, c.alert_time - delta)
	if c.alert_time > 0.0:
		return
	_finish_ring(c, true)
	var a: AbilityData = c.abilities.R
	var count := 0
	for e in pulse_targets(c, a.radius):
		if taunt(c, e, a.taunt_duration):
			count += 1
	if count > 0:
		var resist := count * a.resist_buff
		c.add_timed_stats("red_alert", {"armor": resist, "energy_resist": resist}, a.duration)
	if a.move_speed_pct > 0.0:
		for ally in Game.units:
			if is_instance_valid(ally) and ally != c and ally.team == c.team and ally.is_champion and ally.alive and Game.flat_dist(c.global_position, ally.global_position) <= 6.0:
				ally.apply_haste(a.move_speed_pct, 0.0, 3.0)
