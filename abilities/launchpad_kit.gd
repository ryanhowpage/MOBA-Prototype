class_name LaunchpadKit
extends RefCounted

var countdown: LaunchpadZone

static func aim(c, point: Vector3, reach: float) -> Vector3:
	var offset: Vector3 = point - c.global_position
	offset.y = 0.0
	return Game.clamp_near(c.global_position, c.global_position + offset.limit_length(reach))

static func make_zone(c, a: AbilityData, mode: String, at: Vector3, dir: Vector3, seconds: float, radius: float) -> LaunchpadZone:
	var zone := LaunchpadZone.new()
	zone.mode = mode
	zone.dir = dir
	zone.setup(c, 0.0, radius, seconds, a)
	zone.fx_style = "launchpad:" + a.key
	zone.position = at
	Game.world.add_child(zone)
	return zone

func cast(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var dest := aim(c, point, a.cast_range)
	match a.kind:
		"flame_trench":
			var cone := ConeEffect.new()
			cone.setup(c, dir, AbilityRunner.scaled_damage(c, a), a)
			cone.position = c.global_position
			Game.world.add_child(cone)
			if a.trail_dps > 0.0:
				make_zone(c, a, "trench", c.global_position, dir, a.duration, a.cast_range)
		"pad_down":
			make_zone(c, a, "pad", dest, dir, a.duration, a.radius)
		"ignition":
			launch(c, c, dest, a)
		"go_for_launch":
			c.cancel_recall()
			c.stop_motion()
			countdown = make_zone(c, a, "countdown", c.global_position, dir, a.delay, a.field_radius)
			countdown.destination = dest
			Game.emit_fx("passive", c, c.global_position, {"effect": "countdown", "dur": a.delay, "r": a.field_radius})

func cancel_countdown() -> void:
	if is_instance_valid(countdown):
		countdown.cancel()
	countdown = null

func lift_group(c, a: AbilityData, dest: Vector3) -> void:
	countdown = null
	var riders: Array = []
	for u in Game.units:
		if u is Champion and u != c and eligible(u, c.team) and Game.flat_dist(u.global_position, c.global_position) <= a.field_radius:
			riders.append(u)
	launch(c, c, dest, a)
	if c.pad_flight.is_empty():
		return
	dest = c.pad_flight.end
	for i in riders.size():
		var angle := TAU * i / riders.size()
		var offset: Vector3 = Vector3(cos(angle), 0, sin(angle)) * (c.radius + riders[i].radius)
		launch(c, riders[i], dest + offset, a)
	make_zone(c, a, "impact", dest, Vector3.ZERO, a.flight_time, a.radius)

## Clear the Pad: the empowered attack after a landing slows its target.
## Only a hit that dealt damage slows, and it counts as crowd control.
static func passive_slow(c, target, p) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	target.apply_slow(p.slow_pct, p.launch_slow_duration)
	if target.is_slowed():
		target.mark_cc(c, p.launch_slow_duration, false)


static func eligible(u, team: int) -> bool:
	return is_instance_valid(u) and u is Champion and u.team == team and u.alive and u.targetable and not u.in_stasis() and not u.pad_locked()

static func launch(c, u, dest: Vector3, a: AbilityData) -> void:
	if not eligible(u, c.team):
		return
	u.cancel_recall()
	u.cancel_charge()
	u.cancel_dash()
	u.stop_motion()
	if not Construct.barriers.is_empty():
		dest = Construct.clip_dash(u.team, u.global_position, dest)
	u.knock_to(dest, 0.0, 0.0, false)
	if not u.knocked:
		return
	# A channel or wind-up ends at liftoff instead of pausing mid-air.
	if u.beam_channel_left > 0.0:
		u.end_beam_channel()
	if u.orbit_windup > 0.0:
		OrbitKit.cancel_windup(u, true)
	var end: Vector3 = u._knock_target
	u.pad_flight = {"caster": c, "ability": a, "start": u.global_position, "end": end, "left": a.flight_time, "total": a.flight_time}
	u.cc_immune_time = maxf(u.cc_immune_time, a.flight_time)
	if a.kind == "pad_down":
		if a.self_shield > 0:
			u.add_shield(a.self_shield + a.bonus_hp_ratio * c.bonus_health(), a.shield_duration, c)
		Game.emit_fx("passive", c, u.global_position, {"effect": "pad_launch", "target": u, "dur": a.flight_time})
	elif a.kind == "go_for_launch":
		Game.emit_fx("passive", c, u.global_position, {"effect": "liftoff", "target": u, "dur": a.flight_time})

static func tick_flight(u, delta: float) -> void:
	var f: Dictionary = u.pad_flight
	f.left = maxf(0.0, f.left - delta)
	u.global_position = f.start.lerp(f.end, 1.0 - f.left / f.total)
	if f.left > 0.0:
		return
	u.knocked = false
	u.pad_flight = {}
	var c = f.caster
	if not is_instance_valid(c):
		return
	var p: PassiveData = c.data.passive
	# Clear the Pad comes with Launchpad, not with his ultimate on tape.
	if p.effect == "clear_the_pad":
		u.apply_damage_cut(p.amount, p.duration)
		u.pad_attack_until = Game.match_time + p.duration
		u.pad_passive = p
	Game.emit_fx("passive", c, u.global_position, {"effect": "pad_land", "target": u})
	if f.ability.kind == "pad_down":
		LoreBondsV.pad_landed(c, u)
	if f.ability.kind == "ignition":
		impact(c, f.ability, u.global_position, "ignition_land")

static func impact(c, a: AbilityData, at: Vector3, effect: String) -> void:
	Game.emit_fx("passive", c, at, {"effect": effect, "px": at.x, "pz": at.z, "r": a.radius})
	for u in Game.enemies_of(c.team):
		if u.is_proc_target() and Game.flat_dist(at, u.global_position) <= a.radius:
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
			if u.apply_knockup(a.launch_knockup):
				u.mark_cc(c, a.launch_knockup, true)
