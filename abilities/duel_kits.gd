class_name DuelKits
extends RefCounted
## The duelist mechanics of Perihelion, Equinox and Parsec, kept in one place
## so the shared ability runner only needs one call per hook:
##   orbit_lock  (Perihelion R): a tether that drags the caster back to its
##               target and makes it hit harder (a Construct "lock" beam).
##   flare_aura  (Perihelion W): a burn that moves with the caster.
##   parry       (Equinox W): block the next enemy Voyager hit, stun its source.
##   even_scales (Equinox R): two Voyagers' health shares held within a gap
##               (a Construct "scales" beam).
##   long_jump   (Parsec R): out of sight for `delay`, then land on a circle.
##   taunt       (Parsec W, any ability with taunt_duration).
## Passives (PassiveData effects with trigger "always"):
##   proximity_damage (Perihelion): up to `amount` more damage the closer the
##               target, full at melee, none past `radius`.
##   equal_measure (Equinox): while lower in health share than the target,
##               `amount` x the gap more damage.
##   dash_guard  (Parsec): after a dash, take up to `amount` less damage for
##               `duration` s, full at a dash of `radius` meters or longer.

## Seconds between Heat Flare's damage ticks.
const FLARE_TICK := 0.5


## Kinds this file runs (AbilityRunner.execute hands them over).
static func handles(kind: String) -> bool:
	return kind in ["orbit_lock", "parry", "even_scales", "long_jump", "flare_aura"]


static func execute(caster, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"orbit_lock":
			var t = AbilityRunner.strike_target(caster, point, a.cast_range)
			if t == null:
				return
			_tether(caster, t, a, "lock")
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"even_scales":
			var t = AbilityRunner.strike_target(caster, point, a.cast_range)
			if t == null:
				return
			_tether(caster, t, a, "scales")
		"parry":
			caster.parry_time = a.duration
			caster.parry_stun = a.stun_duration
			caster.parry_ability = a
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"flare_aura":
			caster.flare_time = a.duration
			caster.flare_ability = a
			caster.flare_damage = AbilityRunner.scaled_damage(caster, a)
			caster.flare_tick = 0.0
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"long_jump":
			var origin: Vector3 = caster.global_position
			var dest := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, dest) > a.cast_range:
				dest = origin + dir * a.cast_range
				dest.y = 0.0
			dest = Game.clamp_near(origin, dest)
			var zone := AreaEffect.new()
			zone.setup(caster, AbilityRunner.scaled_damage(caster, a), a.radius, a.delay, a)
			Game.world.add_child(zone)
			zone.global_position = Vector3(dest.x, 0.0, dest.z)
			caster.start_long_jump(dest, a.delay, a)
			LoreBondsC.start_ride(caster, a.delay)


## Whether `a` has something to land on (orbit_lock and even_scales need an
## enemy Voyager in range), as AbilityRunner.why_no_target words it.
static func why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if a.kind in ["orbit_lock", "even_scales"] and AbilityRunner.strike_target(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	return ""


static func _tether(caster, t, a: AbilityData, kind: String) -> void:
	for c in caster.get_tree().get_nodes_in_group("duel_tethers"):
		if is_instance_valid(c) and c.caster == caster and c.kind == kind:
			c.queue_free()
	var c := Construct.new()
	c.kind = kind
	c.caster = caster
	c.team = caster.team
	c.ability = a
	c.target = t
	c.duration = a.duration
	c.amount = a.damage_amp_pct if kind == "lock" else a.health_gap
	c.add_to_group("duel_tethers")
	Game.world.add_child(c)
	c.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	if kind == "lock":
		caster.lock_target = t
		caster.lock_time = a.duration
		caster.lock_amp = a.damage_amp_pct
	if t.counts_as_voyager():
		t.note_assist(caster)


## Hit hooks (AbilityRunner.apply_talent_hit): Balance Cut's heal and taunts.
static func on_hit(src, target, a: AbilityData, dealt: float) -> void:
	if src == null or target == null or not is_instance_valid(target):
		return
	if a.heal_share_if_lower > 0.0 and dealt > 0.0 and src.has_method("heal") \
			and src.hp / maxf(src.max_hp, 1.0) < target.hp / maxf(target.max_hp, 1.0) + dealt / maxf(target.max_hp, 1.0):
		src.heal(dealt * a.heal_share_if_lower, src)
		Game.emit_fx("buffed", src, null, {"ability": a, "source": src})
	if a.taunt_duration > 0.0 and a.taunt_radius <= 0.0 and target.alive and target.has_method("apply_taunt"):
		target.apply_taunt(src, a.taunt_duration)


## Cast-time self effects (AbilityRunner._apply_cast_buffs).
static func on_cast(caster, a: AbilityData) -> void:
	if a.self_damage_cut_pct > 0.0 and a.self_damage_cut_duration > 0.0:
		caster.apply_damage_cut(a.self_damage_cut_pct, a.self_damage_cut_duration)
		Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})
	if a.self_heal_missing_pct > 0.0 and caster.has_method("heal"):
		caster.heal(maxf(0.0, caster.max_hp - caster.hp) * a.self_heal_missing_pct, caster)
		Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})


## Multiplier on damage `src` deals to `target` from its passive and Orbit Lock.
static func outgoing_mult(src, target) -> float:
	var m := 1.0
	if src.lock_target == target and src.lock_time > 0.0:
		m += src.lock_amp
	var p: PassiveData = src.data.passive if src.data != null else null
	if p == null or target == null or not is_instance_valid(target) or not target.alive:
		return m
	match p.effect:
		"proximity_damage":
			var melee: float = src.radius + target.radius + 0.6
			var d := Game.flat_dist(src.global_position, target.global_position)
			var reach := maxf(p.radius - melee, 0.1)
			m += p.amount * clampf(1.0 - (d - melee) / reach, 0.0, 1.0)
		"equal_measure":
			if target.counts_as_voyager():
				var gap: float = target.hp / maxf(target.max_hp, 1.0) - src.hp / maxf(src.max_hp, 1.0)
				if gap > 0.0:
					m += p.amount * gap
	return m


## Multiplier on `src`'s attack on `target` from Photon's Focal Length: more
## the farther away the target is, measured edge to edge like attack range.
static func attack_mult(src, target) -> float:
	var p: PassiveData = src.data.passive if src.data != null else null
	if p == null or p.effect != "focal_length" or target == null or not is_instance_valid(target):
		return 1.0
	var gap: float = Game.flat_dist(src.global_position, target.global_position) - src.radius - target.radius
	return 1.0 + p.amount * clampf((gap - p.focal_near) / maxf(p.focal_far - p.focal_near, 0.1), 0.0, 1.0)


## An attack on `target` is being released: Focal Length at its full bonus on an
## enemy Voyager shows a lens closing on them.
static func note_focal(src, target) -> void:
	if target != null and is_instance_valid(target) and target.counts_as_voyager() and target.team != src.team \
			and attack_mult(src, target) >= 1.0 + src.data.passive.amount - 0.001:
		Game.emit_fx("passive", src, null, {"target": target, "effect": "focal"})


## Parsec's Distance: a dash just ended (`length` meters).
static func on_dash_end(c, length: float) -> void:
	var p: PassiveData = c.data.passive if c.data != null else null
	if p == null or p.effect != "dash_guard" or length < 0.5:
		return
	var cut := p.amount * clampf(length / maxf(p.radius, 0.5), 0.0, 1.0)
	c.apply_damage_cut(cut, p.duration)
	Game.emit_fx("passive", c, null, {"effect": "dash_guard"})


## Per-frame upkeep for a Voyager with these mechanics (Champion._simulate).
static func tick(c, delta: float) -> void:
	if c.lock_time > 0.0:
		c.lock_time = maxf(0.0, c.lock_time - delta)
		if c.lock_time <= 0.0:
			c.lock_target = null
	if c.flare_time > 0.0:
		# A pulse due exactly at expiration is outside the aura.
		while c.flare_tick <= delta and c.flare_tick < c.flare_time - 0.000001:
			c.flare_tick += FLARE_TICK
			_flare_pulse(c)
		c.flare_time = maxf(0.0, c.flare_time - delta)
		c.flare_tick -= delta
		if c.flare_time <= 0.0:
			c.flare_ability = null


static func _flare_pulse(c) -> void:
	var a: AbilityData = c.flare_ability
	if a == null or not c.alive:
		return
	var center: Vector3 = c.global_position
	for e in Game.enemies_of(c.team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(center, e.global_position) > a.radius + e.radius:
			continue
		AbilityRunner.hit(c, e, c.flare_damage * FLARE_TICK, a)


# ------------------------------------------------------------ tooltips

## AbilityText's sentence for the kinds this file runs.
static func effect_text(a: AbilityData, dmg: String, rng: String, rad: String, dur: String) -> String:
	match a.kind:
		"orbit_lock":
			return "Locks onto the enemy Voyager nearest the cursor within %s m for %s s. If you get more than %s m from them you're dragged back, and you deal %d%% more damage to them." % [rng, dur, AbilityText._n(a.leash_range), roundi(a.damage_amp_pct * 100.0)]
		"parry":
			return "For %s s, the next attack or ability hit from an enemy Voyager is blocked, and its attacker is stunned." % dur
		"even_scales":
			return "Binds the enemy Voyager nearest the cursor within %s m to you for %s s: your health shares are held within %d%% of each other. Whoever is ahead loses health (true damage, up to %d%% of max health per second) until they're level." % [rng, dur, roundi(a.health_gap * 100.0), roundi(a.scales_rate * 100.0)]
		"long_jump":
			if a.warning_lead > 0.0:
				var line := "Leaps out of sight and lands %s s later, up to %s m away. Enemies see the %s m landing circle during the last %s s and take %s damage on impact." % [AbilityText._n(a.delay), rng, rad, AbilityText._n(a.warning_lead), dmg]
				if a.slow_field_duration > 0.0:
					line += " The landing leaves a field that slows by %s%% for %s s." % [AbilityText._n(a.land_field_slow * 100.0), AbilityText._n(a.slow_field_duration)]
				return line
			return "Leaps out of sight and lands %s s later on a spot up to %s m away, marked for everyone to see. Enemies within %s m of the landing take %s damage." % [AbilityText._n(a.delay), rng, rad, dmg]
		"flare_aura":
			return "For %s s, burns every enemy within %s m of you for %s damage per second." % [dur, rad, dmg]
	return a.kind


## Extra sentences for the duelist fields any ability can carry.
static func extra_text(a: AbilityData) -> PackedStringArray:
	var parts := PackedStringArray()
	if a.self_damage_cut_pct > 0.0 and a.self_damage_cut_duration > 0.0:
		parts.append("You take %d%% less damage for %s s." % [roundi(a.self_damage_cut_pct * 100.0), AbilityText._n(a.self_damage_cut_duration)])
	if a.self_heal_missing_pct > 0.0:
		parts.append("Heals you for %s%% of your missing health." % AbilityText._n(a.self_heal_missing_pct * 100.0))
	if a.heal_share_if_lower > 0.0:
		parts.append("While your health share is lower than the target's, heals you for %d%% of the damage." % roundi(a.heal_share_if_lower * 100.0))
	# A decoy's taunt is on the decoy (AbilityText.decoy_extra_text).
	if a.taunt_duration > 0.0 and a.taunt_radius <= 0.0 and a.kind not in ["all_hands", "red_alert"]:
		parts.append("Taunts enemies hit for %s s (they must attack you)." % AbilityText._n(a.taunt_duration))
	return parts
