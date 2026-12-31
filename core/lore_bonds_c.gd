class_name LoreBondsC
extends Node

var syn: Synergies


func _ready() -> void:
	syn = get_parent()
	syn.ability_hit.connect(_hit)
	syn.crossfire.connect(_crossfire)
	syn.rescue_ready.connect(_rescue)


static func bond(c, id: String) -> Dictionary:
	if not is_instance_valid(Game.synergies) or not is_instance_valid(c):
		return {}
	return Game.synergies.find_bond(c, id)


func _crossfire(b, target) -> void:
	if b.data.bond_id == "two_hunters" and syn.fire(b, b.a, b.b, target):
		var p: Dictionary = b.data.params
		target.reveal_to(b.a.team, p.reveal_s)
		target.apply_slow(p.slow_pct / 100.0, p.slow_time_s)


func _hit(c, target, a) -> void:
	if a == null or not is_instance_valid(c) or not is_instance_valid(target) or target.team == c.team:
		return
	var id: String
	match a.display_name:
		"Shard Lash", "Crystal Shot":
			id = "turning_to_glass"
		"Drone Volley", "Swarm Barrage", "Peck Swarm", "Flock Strike", "Scatter", "Reform":
			id = "one_sky"
		_:
			return
	var b := bond(c, id)
	if b.is_empty():
		return
	var other = b.b if c == b.a else b.a
	var p: Dictionary = b.data.params
	syn.mark(target, id + ":" + str(other.get_instance_id()), p.window_s)
	if not syn.has_mark(target, id + ":" + str(c.get_instance_id())) or not syn.fire(b, c, other, target):
		return
	if id == "one_sky":
		target.reveal_to(b.a.team, p.reveal_s)
		syn.mark(target, id, p.reveal_s)
		target.set_meta("one_sky_pct", p.damage_taken_pct)
	else:
		syn.bonus_damage(target, c, p.bonus_damage + p.per_level * (c.level - 1), AbilityRunner.damage_type_of(a))


func _rescue(b, hurt, rescuer) -> void:
	var id: String = b.data.bond_id
	if id == "forgiven_again":
		if hurt == b.a and syn.fire(b, rescuer, hurt):
			syn.refresh_ability(rescuer, "Patch Note")
			syn.arm(rescuer, "Patch Note", id, INF)
			syn.rescue_order(rescuer, hurt, "Patch Note", INF)
		return
	if hurt != b.b or id not in ["same_storm", "salvage_rights"]:
		return
	if id == "salvage_rights" and not rescuer.pet_up():
		return
	if not syn.fire(b, rescuer, hurt):
		return
	var p: Dictionary = b.data.params
	if id == "salvage_rights":
		var pet = rescuer.pet
		var offset: Vector3 = pet.global_position.direction_to(hurt.global_position)
		pet.knock_to(hurt.global_position - offset * (pet.radius + hurt.radius), Pet.LEAP_SPEED, 1.0, false)
	var amount: float = p.shield + p.per_level * (rescuer.level - 1)
	var retained := amount * minf(1.0, hurt.shield_gain_mult())
	hurt.grant_shield(amount, 0.0, rescuer)
	hurt.rescue_shield = maxf(hurt.rescue_shield, minf(hurt.shield, retained))


static func start_ride(c, seconds: float) -> void:
	var b := bond(c, "her_ride")
	if b.is_empty() or c != b.b or not b.a.alive or b.a.in_stasis():
		return
	var passenger = b.a
	if Game.flat_dist(c.global_position, passenger.global_position) > b.data.params.pickup_range_m:
		return
	if Game.synergies.fire(b, c, passenger):
		c.set_meta("ride_passenger", weakref(passenger))
		passenger.cancel_dash()
		passenger.set_meta("ride_pilot", weakref(c))
		passenger.jump_time = c.jump_time
		passenger.enter_stasis(seconds)
		passenger.attack_target = null
		passenger.move_target = null


static func riding(passenger) -> bool:
	if not passenger.has_meta("ride_pilot"):
		return false
	var pilot = passenger.get_meta("ride_pilot").get_ref()
	if is_instance_valid(pilot) and pilot.alive and pilot.jump_time > 0.0:
		passenger.jump_time = pilot.jump_time
		return true
	passenger.remove_meta("ride_pilot")
	passenger.jump_dest = passenger.global_position
	passenger.jump_time = 0.0
	return false


static func land_ride(c) -> void:
	if not c.has_meta("ride_passenger"):
		return
	var passenger = c.get_meta("ride_passenger").get_ref()
	c.remove_meta("ride_passenger")
	if not is_instance_valid(passenger) or not passenger.alive:
		return
	if not passenger.has_meta("ride_pilot") or passenger.get_meta("ride_pilot").get_ref() != c:
		return
	passenger.remove_meta("ride_pilot")
	passenger.jump_time = 0.0
	passenger.stasis_time = 0.0
	passenger.targetable = true
	var dest: Vector3 = c.global_position + Vector3.RIGHT * (c.radius + passenger.radius)
	dest = Game.push_out_of_rocks(Game.clamp_near(c.global_position, dest), passenger.radius, c.global_position)
	passenger.land_long_jump_at(dest)
	Game.synergies.refresh_ability(passenger, "Hot Mags")


static func note_dash(c) -> void:
	var b := bond(c, "never_stop")
	if b.is_empty() or not b.a.alive or not b.b.alive:
		return
	var p: Dictionary = b.data.params
	if Game.flat_dist(b.a.global_position, b.b.global_position) > p.range_m:
		return
	var stacks := int(b.get("stacks", 0)) if Game.match_time < float(b.get("stack_until", 0)) else 0
	stacks = mini(stacks + 1, int(p.max_stacks))
	b.stacks = stacks
	b.stack_until = Game.match_time + p.duration_s
	for champ in [b.a, b.b]:
		champ.add_timed_stats("never_stop", {"move_speed_pct": stacks * p.move_speed_per_stack_pct / 100.0}, p.duration_s)
	Game.synergies.fire(b, c, b.b if c == b.a else b.a)


static func nightfall(c, seconds: float) -> void:
	var b := bond(c, "toward_the_whisper")
	if not b.is_empty() and c == b.a and b.b.alive and Game.synergies.fire(b, c, b.b):
		Game.synergies.refresh_ability(b.b, "Signal Jump")
		Game.synergies.mark(b.b, "nightfall_jump", seconds)


static func jump_range(c, a) -> float:
	if a.display_name == "Signal Jump":
		var b := bond(c, "toward_the_whisper")
		if not b.is_empty() and Game.synergies.has_mark(c, "nightfall_jump"):
			return a.cast_range * (1.0 + b.data.params.extra_range_pct / 100.0)
	return a.cast_range


static func blink_landed(c) -> void:
	var b := bond(c, "keep_up")
	if not b.is_empty() and c == b.a and b.b.alive:
		b.follow_dest = c.global_position
		Game.synergies.arm(b.b, "Slipstream", "keep_up", b.data.params.window_s)


static func follow(c, dest: Vector3) -> Vector3:
	var b := bond(c, "keep_up")
	if b.is_empty() or not b.has("follow_dest") or Game.flat_dist(c.global_position, b.follow_dest) > b.data.params.max_follow_m:
		return dest
	if Game.synergies.consume_armed(c, "Slipstream", "keep_up") and Game.synergies.fire(b, c, b.a):
		return b.follow_dest
	return dest


static func brood_owner(m: Minion):
	if is_instance_valid(m.druid_claim_owner) and Game.match_time < m.druid_claim_until:
		return m.druid_claim_owner
	return m.druid_spawn_owner


static func hidden_swarm(c, point: Vector3) -> void:
	var b := bond(c, "hidden_swarm")
	if b.is_empty() or c != b.b or not b.a.alive or Game.flat_dist(point, b.a.global_position) > b.a.radius:
		return
	if Game.synergies.fire(b, c, b.a):
		for u in Game.units:
			if u is Minion and u.alive and brood_owner(u) == b.a:
				Game.synergies.mark(u, "hidden_swarm", b.data.params.invisible_s)
				u.stealthed = true
				u.set_meta("swarm_hidden", true)


static func garden(field) -> void:
	var b := bond(field.caster, "one_garden")
	if b.is_empty():
		return
	for u in Game.units:
		if u is Minion and u.alive and brood_owner(u) == b.b and Game.flat_dist(field.global_position, u.global_position) <= field.ability.radius + u.radius:
			u.set_meta("garden_radius", field.ability.radius)


static func garden_hit(m, t) -> void:
	var b := bond(brood_owner(m), "one_garden")
	if b.is_empty() or not m.has_meta("garden_radius") or not is_instance_valid(t):
		return
	var p: Dictionary = b.data.params
	if Game.synergies.fire(b, b.b, b.a, t):
		for ally in Game.units:
			if is_instance_valid(ally) and ally.team == m.team and ally.alive and ally.is_champion and Game.flat_dist(t.global_position, ally.global_position) <= m.get_meta("garden_radius") + ally.radius:
				ally.heal(p.heal_per_hit + p.per_level * (b.b.level - 1), b.b)


## Shade and Green: one of `units` stands in Mirage's Oasis or within
## shade_range_m of Mirage herself.
static func _in_shade(b: Dictionary, units: Array) -> bool:
	var mirage = b.a
	for u in units:
		if not is_instance_valid(u):
			continue
		if mirage.alive and Game.flat_dist(u.global_position, mirage.global_position) <= float(b.data.params.get("shade_range_m", 0.0)) + u.radius:
			return true
		for dome in VisionDome.concealing:
			if is_instance_valid(dome) and dome.caster == mirage and Game.flat_dist(u.global_position, dome.global_position) <= dome.radius:
				return true
	return false


static func heal_cast(c, a, main_target, recipients: Array, amount: float) -> float:
	var b: Dictionary
	match a.display_name:
		"Nanite Mend":
			b = bond(c, "paired_minds")
			if not b.is_empty():
				for link in Entangle.on(main_target):
					# The beam heals in steps: the bond fires with the first of them.
					if link.caster == b.a and link._ends_ok() and (Game.match_time < float(b.get("mend_until", -INF)) or Game.synergies.fire(b, c, b.a, main_target)):
						b.mend_until = Game.match_time + LumenKit.Beam.TICK * 1.5
						var paired = link.target if main_target == link.caster else link.caster
						paired.heal(AbilityRunner.ally_amount(c, main_target, amount) * b.data.params.paired_heal_pct / 100.0, c)
						break
		"Verdant Ring", "Graft":
			b = bond(c, "shade_and_green")
			if not b.is_empty() and c == b.b and _in_shade(b, [c, main_target]) and Game.synergies.fire(b, c, b.a, main_target):
				return amount * (1.0 + b.data.params.heal_bonus_pct / 100.0)
		"Mass Reboot", "Broadcast":
			b = bond(c, "hum_along")
			if b.is_empty():
				return amount
			var other = b.a if c == b.b else b.b
			var p: Dictionary = b.data.params
			if b.get("last_healer") == other and Game.match_time < float(b.get("heal_until", 0)) and Game.synergies.fire(b, c, other):
				for entry in b.heals:
					var ally = entry[0].get_ref()
					if is_instance_valid(ally) and ally.alive:
						ally.heal(entry[1] * p.heal_bonus_pct / 100.0, other)
				b.erase("last_healer")
				b.erase("heals")
				return amount * (1.0 + p.heal_bonus_pct / 100.0)
			b.last_healer = c
			b.heal_until = Game.match_time + p.window_s
			b.heals = []
			for ally in recipients:
				b.heals.append([weakref(ally), AbilityRunner.ally_amount(c, ally, amount)])
	return amount


## Mass Reboot heals `seconds` after it lands, so a Broadcast still counted when
## it did waits for it.
static func hold_hum(c, seconds: float) -> void:
	var b := bond(c, "hum_along")
	if not b.is_empty() and Game.match_time < float(b.get("heal_until", 0)):
		b.heal_until += seconds


static func patch_note(c, u, given: float) -> float:
	var b := bond(c, "forgiven_again")
	if not b.is_empty() and u == b.a and Game.synergies.consume_armed(c, "Patch Note", "forgiven_again"):
		return given * (1.0 + b.data.params.heal_bonus_pct / 100.0)
	return given
