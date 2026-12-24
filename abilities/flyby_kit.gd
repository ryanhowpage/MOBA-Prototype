class_name FlybyKit
extends RefCounted

var assist_left := 0.0
var dash_assisted := false
var last_pos := Vector3.ZERO
var pass_target: Unit
var orbit_target: Unit
var kick_dir := Vector3.ZERO
var loop_left := 0.0
var second_until := 0.0
var last_kick_at := -INF
var loop_radius := 0.0
var pass_hit := false
var approach: AbilityData
var cast_origin := Vector3.ZERO
var cast_facing := Vector3.ZERO

static func eligible(u) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and not u.in_stasis()

static func pick(c, a: AbilityData, point: Vector3) -> Unit:
	var best: Unit
	var gap := INF
	for u in Game.visible_enemies_of(c.team):
		if not eligible(u) or not (u.is_champion or (a.kind == "close_pass" and (u is Minion or u.is_monster))):
			continue
		var distance := Game.flat_dist(point, u.global_position)
		if distance < gap and Game.flat_dist(c.global_position, u.global_position) <= a.cast_range:
			best = u
			gap = distance
	return best

func prime_assist(c, target = null) -> void:
	if c.is_borrower():
		return
	assist_left = c.data.passive.flyby_attack_window
	c.apply_haste(c.passive_value("move_speed_pct"), 0, c.data.passive.duration, true)
	Game.emit_fx("passive", c, null, {"effect":"assist", "target":target})


func sweep(c, end: Vector3, orbiting := false) -> void:
	if not dash_assisted:
		for u in Game.enemies_of(c.team):
			if not u.is_champion or not eligible(u):
				continue
			# The R approach and orbit follow the surface of the target collider.
			var reach: float = c.rules().radius + (u.radius if orbiting and u == orbit_target else 0.0)
			if AbilityRunner._seg_dist(last_pos, end, u.global_position) <= reach:
				dash_assisted = true
				prime_assist(c, u)
				break
	if not pass_hit and eligible(pass_target) and AbilityRunner._seg_dist(last_pos, end, pass_target.global_position) <= c.radius + pass_target.radius:
		pass_hit = true
		AbilityRunner.hit(c, pass_target, AbilityRunner.scaled_damage(c, c.abilities.Q), c.abilities.Q)
	last_pos = end

func attack(c, u) -> void:
	if assist_left <= 0 or not eligible(u) or u.team == c.team or not u.is_proc_target():
		return
	assist_left = 0
	var damage: float = c.data.passive.amount_for(c) + c.data.passive.flyby_kin_ratio * c.bonus_attack_damage()
	u.take_damage(damage, c)
	Game.emit_fx("passive", c, u.global_position, {"effect":"assist_hit", "target":u})

func cast(c, a: AbilityData, point: Vector3, dir: Vector3, facing: Vector3) -> void:
	match a.kind:
		"delta_v":
			c.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
			if a.damage_cut_pct > 0:
				c.apply_damage_cut(a.damage_cut_pct, a.duration)
		"retroburn":
			c.start_dash(HawserKit.clear_destination(c, c.global_position - dir * a.cast_range), a.speed)
		"close_pass", "escape_velocity":
			var u := pick(c, a, point)
			if u == null:
				return
			approach = a
			cast_origin = c.global_position
			cast_facing = facing
			pass_target = u if a.kind == "close_pass" else null
			pass_hit = false
			dash_assisted = false
			last_pos = c.global_position
			if a.kind == "escape_velocity":
				orbit_target = u
				loop_radius = c.radius + u.radius
			c.start_dash(approach_destination(c, u), a.speed, arrive.bind(c, a))
			c.dash_step = dash_sample.bind(c)

func approach_destination(c, u: Unit) -> Vector3:
	var path: Vector3 = u.global_position - cast_origin
	path.y = 0
	var heading := path.normalized() if not path.is_zero_approx() else cast_facing
	var dest := u.global_position
	if approach.kind == "close_pass":
		dest += heading * approach.flyby_overshoot
	else:
		kick_dir = cast_facing if path.length() < approach.flyby_facing_distance else heading
		dest -= heading * minf(loop_radius, path.length())
	return HawserKit.clear_destination(c, dest)

func dash_sample(c) -> void:
	sweep(c, c.global_position, approach != null and approach.kind == "escape_velocity")

func arrive(c, a: AbilityData) -> void:
	approach = null
	sweep(c, c.global_position, a.kind == "escape_velocity")
	pass_target = null
	c.dash_step = Callable()
	if a.kind != "escape_velocity":
		return
	if not eligible(orbit_target):
		orbit_target = null
		return
	if Game.flat_dist(c.global_position, orbit_target.global_position) > loop_radius + 0.15:
		orbit_target = null
		return
	loop_left = a.duration
	dash_assisted = false
	c.enter_stasis(loop_left)
	Game.emit_fx("passive", c, null, {"effect":"orbit_loop", "target":orbit_target, "dur":loop_left})

func tick(c, dt: float) -> void:
	assist_left = maxf(0, assist_left - dt)
	if not c.alive:
		assist_left = 0
		approach = null
		loop_left = 0
		second_until = 0
		orbit_target = null
		return
	if approach != null:
		var u := pass_target if approach.kind == "close_pass" else orbit_target
		if not c.dashing or not eligible(u):
			if c.dashing:
				c.cancel_dash()
			if approach.kind == "escape_velocity":
				orbit_target = null
			pass_target = null
			approach = null
		elif not pass_hit:
			c._dash_target = approach_destination(c, u)
	if loop_left > 0:
		if not eligible(orbit_target):
			if c.stasis_time <= loop_left + 0.0001:
				c.stasis_time = 0
				c.targetable = true
			orbit_target = null
			loop_left = 0
			return
		var a: AbilityData = c.abilities.R
		loop_left = maxf(0, loop_left - dt)
		var angle := PI * (1.0 - loop_left / a.duration)
		var offset := (-kick_dir).rotated(Vector3.UP, angle) * loop_radius
		var dest := HawserKit.clear_destination(c, orbit_target.global_position + offset)
		c.global_position = dest
		sweep(c, dest, true)
		if loop_left == 0:
			kick(c, a, false)
			if a.flyby_second_window > 0 and eligible(orbit_target):
				second_until = Game.match_time + a.flyby_second_window
				c._recast_until.R = second_until
			else:
				orbit_target = null
	elif second_until > 0 and (Game.match_time >= second_until or not eligible(orbit_target)):
		second_until = 0
		c._recast_until.erase("R")
		orbit_target = null

func recast(c, a: AbilityData) -> bool:
	if second_until <= Game.match_time or not eligible(orbit_target):
		return false
	second_until = 0
	# An early recast still delivers two complete kicks.
	var flight: Dictionary = orbit_target.flyby_flight
	if orbit_target.knocked and not flight.is_empty() and flight.caster.get_ref() == c and not flight.second:
		flight.followup = true
	else:
		kick(c, a, true)
	return true

func kick(c, a: AbilityData, second: bool) -> void:
	var u := orbit_target
	if second:
		orbit_target = null
	if not eligible(u):
		return
	last_kick_at = Game.match_time
	var damage := AbilityRunner.scaled_damage(c, a)
	if not second:
		AbilityRunner.hit(c, u, damage, a)
	if not eligible(u) or u.belay_time > 0 or u.cc_immune_time > 0:
		return
	var distance := a.flyby_second_distance if second else a.flyby_kick_distance
	var wanted := u.global_position + kick_dir * distance
	u.knock_to(HawserKit.clear_destination(u, wanted), a.flyby_kick_speed)
	if not u.knocked:
		return
	var wall := Game.flat_dist(u._knock_target, wanted) > 0.05
	u.flyby_flight = {"caster":weakref(c), "ability":a, "hit":{}, "damage":damage, "wall":wall, "second":second}
	Game.emit_fx("passive", c, u.global_position, {"effect":"kick", "target":u, "dur":Game.flat_dist(u.global_position, u._knock_target) / a.flyby_kick_speed, "px":u._knock_target.x, "pz":u._knock_target.z, "point":u._knock_target})

static func flight_step(u, start: Vector3) -> void:
	var flight: Dictionary = u.flyby_flight
	var c = flight.caster.get_ref()
	if not is_instance_valid(c) or not u.alive:
		u.flyby_flight.clear()
		return
	var a: AbilityData = flight.ability
	if not flight.second:
		for other in Game.enemies_of(c.team):
			if other == u or not eligible(other) or not other.is_proc_target() or flight.hit.has(other.get_instance_id()):
				continue
			if AbilityRunner._seg_dist(start, u.global_position, other.global_position) <= a.radius:
				flight.hit[other.get_instance_id()] = true
				AbilityRunner.hit(c, other, flight.damage * a.splash_share, a)
				if other.belay_time <= 0 and other.cc_immune_time <= 0:
					other.apply_stun(a.flyby_pass_stun)
					other.mark_cc(c, a.flyby_pass_stun, true)
				Game.emit_fx("passive", c, other.global_position, {"effect":"kick_hit", "target":other})
	if not u.knocked:
		var stun := a.flyby_wall_stun if flight.wall and not flight.second else a.flyby_land_stun
		if u.belay_time <= 0 and u.cc_immune_time <= 0:
			u.apply_stun(stun)
			u.mark_cc(c, stun, true)
		Game.emit_fx("passive", c, u.global_position, {"effect":"kick_land", "target":u, "wall":flight.wall})
		u.flyby_flight = {}
		if flight.get("followup", false) and c.alive and c.flyby != null and c.flyby.orbit_target == u:
			c.flyby.kick(c, a, true)
