class_name SapperKit
extends RefCounted

var hammer_left := 0.0
var attack_count := 0
var sticky: Array[Dictionary] = []
var plant_left := 0.0
var plant_pos := Vector3.ZERO
var plant_dir := Vector3.ZERO
var mat_left := 0.0
var demo_left := 0.0
var demo_target: Unit
var demo_pos := Vector3.ZERO
var demo_active := false

## The blasts drawn at their ability's radius: event -> ability key.
const BLASTS := {"cone_blow": "Q", "blast_jump_land": "W", "mat_blow": "E", "demo_blow": "R"}

static func facing(c) -> Vector3:
	return Vector3(sin(c.rotation.y), 0, cos(c.rotation.y))

static func available(u) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and not u.in_stasis()

static func structure(u) -> bool:
	return u is Tower or u is LaneGate or u is CoreStructure or u is TrussBuild

static func damageable(u, include_structures := false) -> bool:
	return is_instance_valid(u) and ((include_structures and structure(u)) or (u.is_proc_target() and not u is ScanProbe))

static func in_demo_range(c, u) -> bool:
	return Game.flat_dist(c.global_position, u.global_position) <= c.abilities.R.cast_range + u.radius

static func minion_near(c, u) -> bool:
	for ally in Game.units:
		if ally is Minion and ally.team == c.team and ally.alive and Game.flat_dist(ally.global_position, u.global_position) <= c.abilities.R.sapper_minion_range:
			return true
	return false

static func pick(c, point: Vector3) -> Unit:
	var best: Unit
	var nearest := INF
	for u in Game.visible_enemies_of(c.team):
		if not available(u) or not (u.is_champion or structure(u)):
			continue
		var dist := Game.flat_dist(point, u.global_position)
		if dist < nearest and in_demo_range(c, u):
			best = u
			nearest = dist
	return best

## `back` (optional) is a point behind `pos` along the blast's direction, so
## clients draw a cone facing the way it was cast ("sx", "sz").
static func emit(c, effect: String, u = null, pos = null, duration := 0.0, back = null) -> void:
	var info := {"effect": effect}
	# How far each blast really reached, talents included.
	if BLASTS.has(effect):
		info.r = c.abilities[BLASTS[effect]].radius
	if back is Vector3:
		info.sx = back.x
		info.sz = back.z
	if is_instance_valid(u):
		info.target = u
		if pos == null:
			pos = u.global_position
	if pos is Vector3:
		info.point = pos
		info.px = pos.x
		info.pz = pos.z
	if duration > 0 or effect == "demo_tick":
		info.dur = duration
	Game.emit_fx("passive", c, pos, info)

## A new cast replaces the pending hammer blow.
func arm(c) -> void:
	if c.is_borrower():
		return
	hammer_left = c.data.passive.duration
	emit(c, "hammer_ready")

func attack(c, u) -> void:
	if not available(u) or u.team == c.team or not damageable(u, true):
		return
	if hammer_left > 0:
		hammer_left = 0
		var damage: float = c.data.passive.amount_for(c) + c.data.passive.sapper_kin_ratio * c.bonus_attack_damage()
		var dealt: float = u.take_damage(damage * (c.data.passive.sapper_structure_mult if structure(u) else 1.0), c)
		if u.is_champion:
			c.heal(dealt * c.data.passive.heal_share, c)
		emit(c, "hammer", u)
	shorten(c, u)
	if c.is_borrower():
		return
	if c.ranks.get("Q", 0) == 0:
		return
	var q: AbilityData = c.abilities.Q
	var threshold := q.sapper_structure_count if structure(u) else q.sapper_count
	# A full counter survives hits on a target already carrying a charge.
	attack_count = mini(q.sapper_count, attack_count + 1)
	if attack_count < threshold or not available(u):
		return
	for charge in sticky:
		if charge.target == u:
			return
	attack_count = 0
	sticky.append({"target": u, "left": q.sapper_sticky_time})
	emit(c, "charge_stuck", u, null, q.sapper_sticky_time)

func shorten(c, u) -> void:
	if not demo_active or u != demo_target or not available(u):
		return
	demo_left = maxf(0, demo_left - c.abilities.R.sapper_fuse_step)
	emit(c, "demo_tick", u, null, demo_left)
	if demo_left == 0:
		detonate(c)

func cast(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	arm(c)
	match a.kind:
		"shaped_charge":
			plant_dir = dir
			plant_pos = c.global_position + dir * a.cast_range
			plant_left = a.duration
		"blast_jump":
			var dest: Vector3 = c.global_position.move_toward(point, a.cast_range)
			c.start_leap(HawserKit.clear_destination(c, dest, true), a.leap_seconds, land.bind(c, a))
		"blast_mat":
			mat_left = a.duration
		"controlled_demolition":
			demo_target = pick(c, point)
			if demo_target != null:
				demo_pos = demo_target.global_position
				demo_left = a.duration
				demo_active = true
				emit(c, "demo_plant", demo_target, null, demo_left)

func land(c, a: AbilityData) -> void:
	if not c.alive:
		return
	emit(c, "blast_jump_land", null, c.global_position)
	if a.self_shield > 0:
		c.add_shield(a.self_shield + a.bonus_hp_ratio * c.bonus_health(), a.self_shield_duration, c)
	for u in Game.enemies_of(c.team):
		if available(u) and damageable(u) and Game.flat_dist(c.global_position, u.global_position) <= a.radius:
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)

func blow(c, a: AbilityData) -> bool:
	var mat := a.kind == "blast_mat"
	if (mat and mat_left <= 0) or (not mat and plant_left <= 0):
		return false
	var pos: Vector3 = c.global_position if mat else plant_pos
	var dir := facing(c) if mat else plant_dir
	if mat:
		mat_left = 0
	else:
		plant_left = 0
	c._recast_until.erase(a.key)
	emit(c, "mat_blow" if mat else "cone_blow", null, pos, 0.0, pos - dir)
	for u in Game.enemies_of(c.team):
		if not available(u) or not damageable(u):
			continue
		var offset: Vector3 = u.global_position - pos
		offset.y = 0
		if offset.length() <= a.radius and (offset.is_zero_approx() or dir.dot(offset.normalized()) >= cos(deg_to_rad(a.sapper_cone * 0.5))):
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
			if mat and available(u) and not structure(u) and u.belay_time <= 0 and u.cc_immune_time <= 0:
				var push := dir if offset.is_zero_approx() else offset.normalized()
				var dest: Vector3 = u.global_position + push * a.sapper_push
				u.knock_to(HawserKit.clear_destination(u, dest), a.speed)
	return true

func incoming(c, source, amount: float) -> float:
	if mat_left <= 0 or not is_instance_valid(source):
		return amount
	var offset: Vector3 = source.global_position - c.global_position
	offset.y = 0
	var a: AbilityData = c.abilities.E
	if facing(c).dot(offset.normalized()) >= cos(deg_to_rad(a.sapper_guard_arc * 0.5)):
		return amount * (1 - a.sapper_guard_cut)
	return amount

func detonate(c) -> void:
	# Clear first because the explosion itself passes through the ability-hit hook.
	demo_active = false
	var a: AbilityData = c.abilities.R
	var target = demo_target if available(demo_target) else null
	demo_target = null
	if target != null:
		demo_pos = target.global_position
	emit(c, "demo_blow", target, demo_pos if target == null else null)
	var base := AbilityRunner.scaled_damage(c, a)
	if target != null:
		var damage := base + a.sapper_hp_share * float(target.max_hp)
		if structure(target):
			damage = a.sapper_structure_damage
		AbilityRunner.hit(c, target, damage, a)
	for u in Game.enemies_of(c.team):
		if u != target and available(u) and damageable(u) and Game.flat_dist(demo_pos, u.global_position) <= a.radius:
			AbilityRunner.hit(c, u, base * a.splash_share, a)

func tick(c, delta: float) -> void:
	hammer_left = maxf(0, hammer_left - delta) if c.alive else 0.0
	if plant_left > 0:
		if delta >= plant_left:
			blow(c, c.abilities.Q)
		else:
			plant_left -= delta
	if not c.alive:
		mat_left = 0
	if mat_left > 0:
		if delta >= mat_left:
			blow(c, c.abilities.E)
		else:
			mat_left -= delta
	if demo_active:
		if available(demo_target):
			demo_pos = demo_target.global_position
		else:
			if is_instance_valid(demo_target):
				demo_pos = demo_target.global_position
				emit(c, "demo_drop", demo_target, demo_pos, demo_left)
			demo_target = null
		demo_left -= delta
		if demo_left <= 0:
			detonate(c)
	for charge in sticky.duplicate():
		charge.left -= delta
		if not available(charge.target):
			sticky.erase(charge)
		elif charge.left <= 0:
			sticky.erase(charge)
			var u = charge.target
			var q: AbilityData = c.abilities.Q
			var damage: float = q.sapper_sticky_damage + c.bonus_attack_damage() * q.sapper_sticky_ratio
			var hit := q.duplicate() as AbilityData
			hit.slow_pct = 0
			hit.slow_duration = 0
			AbilityRunner.hit(c, u, damage * (q.sapper_structure_mult if structure(u) else 1.0), hit)
			emit(c, "charge_blow", u)
