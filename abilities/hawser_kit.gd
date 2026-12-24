class_name HawserKit
extends RefCounted

var snagged: Unit
var snag_left := 0.0
var _snag_death: Callable
var snag_in_flight := false
var shot_serial := 0
var used_mode := ""
var windup := 0.0
var fling_dir := Vector3.ZERO
var warning: AreaEffect
var last_attack_at := -INF
const BELAY_BIT := 1
const SNAG_BIT := 2
const FLIGHT_BIT := 4


static func reach(c, key: String) -> float:
	var base: float
	match key:
		"attack":
			base = c.data.attack_range + c.abilities.Q.cast_range - c.base_abilities.Q.cast_range
		"E":
			base = c.abilities.E.radius
		_:
			base = c.abilities[key].cast_range
	return base


static func distance(c, target) -> float:
	return maxf(0.0, Game.flat_dist(c.global_position, target.global_position) - c.radius - target.radius)


static func tipped(c, d: float, length: float) -> bool:
	return not c.is_borrower() and d >= length - c.data.passive.tip_width and d <= length + 0.0001


static func tip_mult(c) -> float:
	return 1.0 + c.passive_value("amount")


static func tip_effect(c, target, healed: bool) -> bool:
	Game.emit_fx("passive", c, null, {"effect": "tip", "target": target})
	if not healed and (target.is_champion or target is RelayBeast or target is SalvageHauler or (target is Monster and target.is_lead())):
		c.heal(c.data.passive.tip_heal_ratio * c.max_hp, c)
		return true
	return healed


## Stop at the first blocked part of the cable's path, even if the point
## beyond a thin wall is clear. Blast Walls use the normal dash clip.
static func clear_destination(u, dest: Vector3, include_structures := false) -> Vector3:
	var origin: Vector3 = u.global_position
	dest = Construct.clip_dash(u.team, origin, Game.clamp_near(origin, dest))
	var steps := maxi(1, ceili(Game.flat_dist(origin, dest) / maxf(0.05, u.radius * 0.5)))
	var clear := origin
	for i in range(1, steps + 1):
		var p := origin.lerp(dest, float(i) / steps)
		if not Game.push_out_of_rocks(p, u.radius, clear, include_structures).is_equal_approx(p):
			break
		clear = p
	return clear


static func in_arc(c, target, dir: Vector3, key: String, angle: float) -> bool:
	var offset: Vector3 = target.global_position - c.global_position
	offset.y = 0.0
	return distance(c, target) <= reach(c, key) and (offset.is_zero_approx() or dir.dot(offset.normalized()) >= cos(deg_to_rad(angle * 0.5)))


func attack(c, main, dmg: float) -> float:
	last_attack_at = Game.match_time
	var sweep: bool = c.belay_time > 0.0
	var length := reach(c, "E" if sweep else "attack")
	var main_tip := tipped(c, distance(c, main), length)
	var healed := false
	var main_parried: bool = main.can_parry_hit(c)
	if main_tip and not main_parried:
		healed = tip_effect(c, main, false)
	if sweep:
		var dir: Vector3 = c.global_position.direction_to(main.global_position)
		for u in Game.enemies_of(c.team):
			if u == main or u.is_structure or u.is_ward or not in_arc(c, u, dir, "E", c.abilities.E.cone_angle):
				continue
			var tip := tipped(c, distance(c, u), length)
			var parried: bool = u.can_parry_hit(c)
			if tip and not parried:
				healed = tip_effect(c, u, healed)
			u.take_damage_as(c.abilities.E, dmg * (tip_mult(c) if tip else 1.0), c, Unit.DMG_KINETIC)
			if not parried and c.abilities.E.slow_pct > 0.0:
				u.apply_slow(c.abilities.E.slow_pct, c.abilities.E.slow_duration)
		if not main_parried and c.abilities.E.slow_pct > 0.0:
			main.apply_slow(c.abilities.E.slow_pct, c.abilities.E.slow_duration)
	return dmg * (tip_mult(c) if main_tip else 1.0)


func cast(c, a: AbilityData, dir: Vector3) -> void:
	match a.kind:
		"whipcrack":
			var healed := false
			for u in Game.enemies_of(c.team):
				if u.is_structure or u.is_ward or not in_arc(c, u, dir, "Q", a.cone_angle):
					continue
				var tip := tipped(c, distance(c, u), reach(c, "Q"))
				if tip and not u.can_parry_hit(c):
					healed = tip_effect(c, u, healed)
					u.apply_slow(a.cable_rules.tip_slow, a.cable_rules.slow_seconds)
				AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a) * (tip_mult(c) if tip else 1.0), a)
		"snag":
			shot_serial += 1
			var shot := Skillshot.new()
			shot.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, reach(c, "W"), a.width, a)
			Game.world.add_child(shot)
			shot.global_position = c.global_position + Vector3.UP
			snag_in_flight = true
			c.cooldowns.W = 0.0
		"belay":
			c.belay_time = a.duration
			c.leash_by = null
			c.leash_time = 0.0
		"hard_over":
			fling_dir = dir
			c.stop()
			windup = a.delay
			warning = AreaEffect.new()
			warning.setup(c, 0.0, reach(c, "R"), windup, null)
			warning.fx_style = FxCatalog.key_for(c, a)
			warning.visual_only = true
			warning.show_all = true
			Game.world.add_child(warning)
			warning.global_position = c.global_position


func snag_hit(c, u, traveled: float, dmg: float, a: AbilityData) -> void:
	if not c.alive or not snag_in_flight:
		return
	var tip := tipped(c, traveled, reach(c, "W"))
	var parried: bool = u.can_parry_hit(c)
	if tip and not parried:
		tip_effect(c, u, false)
	AbilityRunner.hit(c, u, dmg * (tip_mult(c) if tip else 1.0), a)
	if parried or not u.alive or not u.targetable or u.in_stasis():
		return
	snag_in_flight = false
	snagged = u
	_snag_death = func(_victim, _killer): end_snag(c)
	u.died.connect(_snag_death)
	snag_left = a.duration
	Game.emit_fx("passive", c, null, {"effect": "snag", "target": u, "dur": snag_left})
	used_mode = ""
	u.hawser_lines[c.get_instance_id()] = true
	if a.slow_pct > 0.0:
		u.proximity_slows[c.get_instance_id()] = a.slow_pct
	c._recast_until.W = Game.match_time + snag_left


func end_snag(c) -> void:
	if is_instance_valid(snagged):
		if _snag_death.is_valid() and snagged.died.is_connected(_snag_death):
			snagged.died.disconnect(_snag_death)
		Game.emit_fx("passive", c, null, {"effect": "snag_end", "target": snagged})
		snagged.hawser_lines.erase(c.get_instance_id())
		snagged.proximity_slows.erase(c.get_instance_id())
	_snag_death = Callable()
	snagged = null
	snag_left = 0.0
	snag_in_flight = false
	used_mode = ""
	c._recast_until.erase("W")
	c.cooldowns.W = c.cooldown_after_haste(c.abilities.W) * ItemPassivesD.start_mult(c, c.abilities.W)


func snag_recast(c, mode := "") -> bool:
	if not is_instance_valid(snagged) or not snagged.alive or not snagged.targetable or snagged.in_stasis() or Game.flat_dist(c.global_position, snagged.global_position) > c.abilities.W.cable_rules.break_range:
		end_snag(c)
		return false
	var dir: Vector3 = c.global_position.direction_to(snagged.global_position)
	if mode == "":
		var movement := Vector2(c.velocity.x, c.velocity.z)
		var toward := Vector2(dir.x, dir.z).normalized()
		mode = "reel" if movement.length() > 0.5 and movement.normalized().dot(toward) > 0.3 else "yank"
	if mode == used_mode or mode not in ["reel", "yank"]:
		return false
	if mode == "reel" and (c.is_grounded() or c.is_rooted()):
		return false
	ReactorPage.on_ability_cast(c, c.abilities.W)
	if mode == "yank":
		var dest := snagged.global_position.move_toward(c.global_position, c.abilities.W.pull_distance)
		snagged.knock_to(clear_destination(snagged, dest), c.abilities.W.cable_rules.yank_speed)
	else:
		var travel := maxf(0.0, Game.flat_dist(c.global_position, snagged.global_position) - float(c.abilities.W.cable_rules.reel_gap))
		c.start_dash(clear_destination(c, c.global_position + dir * travel), c.abilities.W.cable_rules.reel_speed)
	Game.emit_fx("passive", c, null, {"effect": mode, "target": snagged})
	if used_mode != "" or c.abilities.W.max_hits < 2:
		end_snag(c)
	else:
		used_mode = mode
	return true


func cancel_windup() -> void:
	windup = 0.0
	if is_instance_valid(warning):
		warning.queue_free()
	warning = null


func tick(c, dt: float) -> void:
	c.belay_time = maxf(0.0, c.belay_time - dt)
	if snag_left > 0.0:
		snag_left -= dt
		if snag_left <= 0.0 or not is_instance_valid(snagged) or not snagged.alive or not snagged.targetable or snagged.in_stasis() or Game.flat_dist(c.global_position, snagged.global_position) > c.abilities.W.cable_rules.break_range:
			end_snag(c)
	if windup > 0.0:
		if c.is_stunned() or c.in_stasis() or c.knocked:
			cancel_windup()
			return
		windup -= dt
		if windup <= 0.0:
			cancel_windup()
			fling(c)


func fling(c) -> void:
	var rules: Dictionary = c.abilities.R.cable_rules
	var victims := []
	for u in Game.enemies_of(c.team):
		if u.is_champion and not u.in_stasis() and u.cc_immune_time <= 0.0 and u.belay_time <= 0.0 and distance(c, u) <= reach(c, "R"):
			victims.append(u)
	victims.sort_custom(func(x, y): return c.global_position.distance_squared_to(x.global_position) < c.global_position.distance_squared_to(y.global_position))
	victims.resize(mini(victims.size(), c.abilities.R.max_hits))
	for u in victims.duplicate():
		if u.can_parry_hit(c):
			u.take_damage_as(c.abilities.R, AbilityRunner.scaled_damage(c, c.abilities.R), c, AbilityRunner.damage_type_of(c.abilities.R))
			victims.erase(u)
	var healed := false
	for i in victims.size():
		var u: Unit = victims[i]
		var tip := tipped(c, distance(c, u), reach(c, "R"))
		if tip:
			healed = tip_effect(c, u, healed)
		var side := Vector3(-fling_dir.z, 0, fling_dir.x)
		var dest: Vector3 = c.global_position + fling_dir * float(rules.throw_distance) + side * (i - (victims.size() - 1) * 0.5) * float(rules.spacing)
		var clipped := clear_destination(u, dest)
		u.knock_to(clipped, Game.flat_dist(u.global_position, dest) / float(rules.flight_seconds), 0.001)
		if u.knocked:
			var bonus := victims.size() > 1 or Game.flat_dist(u._knock_target, dest) > 0.05
			var damage := AbilityRunner.scaled_damage(c, c.abilities.R)
			damage += (float(rules.collision_damage) if bonus else 0.0) + c.abilities.R.target_max_hp_ratio * u.max_hp
			u.hawser_landing = {"caster": weakref(c), "a": c.abilities.R, "damage": damage * (tip_mult(c) if tip else 1.0), "stun": float(rules.landing_stun) + (float(rules.collision_stun) if bonus else 0.0), "wall": bonus}


static func land(u) -> void:
	var hit: Dictionary = u.hawser_landing
	u.hawser_landing = {}
	var c = hit.caster.get_ref()
	if c != null and u.alive:
		Game.emit_fx("passive", c, null, {"effect": "hard_over_land", "target": u, "wall": hit.wall})
		var parried: bool = u.can_parry_hit(c)
		AbilityRunner.hit(c, u, hit.damage, hit.a)
		if parried:
			return
		u.apply_stun(hit.stun)
		u.mark_cc(c, hit.stun, true)
