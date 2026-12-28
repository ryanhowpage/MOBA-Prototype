extends "res://entities/models/orrery.gd"
## Music Box Ballerina, a skin for Orrery: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## She stands on the music box's round lid, this high off the floor.
const LID := 0.07

var _skirt: Node3D  ## The layered skirt.
var _crown: Node3D  ## The small gold crown.
var _bow: Node3D  ## The bow at her back.
var _box: Node3D  ## The round lid under her feet. It turns.
var _crank: Node3D  ## The crank at its right side. It turns round X.


func _build() -> void:
	super()
	_skirt = pivot(Vector3(0, 0.1, 0), hips)
	_crown = pivot(Vector3(0, 0.2, 0.02), head)
	_bow = pivot(Vector3(0, 0.12, -0.2), torso)
	_box = pivot(Vector3.ZERO)
	_crank = pivot(Vector3(0.475, 0.04, 0))
	_lift()
	acts_recall = true
	death_style = "power_down"


func _turn(t: float) -> float:
	# A short catch at each tooth of the escapement.
	return -0.88 * t + 0.032 * sin(21.0 * t)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	if time == 0.0:
		_box.rotation.y = -time * 0.35
		_crank.rotation.x = time * 1.6
	if time > 0.0:
		var run := minf(stride_scale, 1.0)
		var bank := run * sin(gait_phase - 0.5)
		var action := maxf(maxf(windup_blend, ease01(attack_kick / 0.32)), cast_env())
		var dance := ease01(time / 0.35) * (1.0 - action)
		var change := smoothstep(-0.42, 0.42, -cos(time * 1.02))
		var sweep := flourish()
		var high := smoothstep(0.2, 0.57, flourish_t())
		var hop := sweep * sin(PI * smoothstep(0.32, 0.74, flourish_t()))
		var yaw := _turn(time)
		_box.rotation.y = yaw - gait_phase
		_crank.rotation.x = 2.5 * time + gait_phase
		# Carry the supporting toe round with the turntable. Bank in world
		# travel direction even as the dancer turns away from the camera.
		hips.rotation.y = lerp_angle(hips.rotation.y, yaw, dance)
		hips.position = hips.position.lerp(_balance(yaw, 0.15 * hop), dance)
		leg_l.rotation *= 1.0 - dance
		leg_l.position.y *= 1.0 - dance
		leg_r.position.y *= 1.0 - dance
		leg_r.rotation = leg_r.rotation.lerp(Vector3(0.93 - 0.64 * change, 0, -0.3 - 0.56 * change), dance)
		var pitch := 0.32 * run * cos(yaw)
		var roll := -0.32 * run * sin(yaw)
		torso.rotation = torso.rotation.lerp(Vector3(pitch + 0.16 - 0.25 * change, -0.22 + 0.41 * change, roll - 0.1), dance)
		head.rotation = head.rotation.lerp(Vector3(-0.17, 0.52 - 0.94 * change, 0.12), dance)
		var reach := 0.54 + 2.05 * high
		_arm(arm_l, Vector3(-0.29, 0, lerpf(1.42 + change, reach, sweep)), dance)
		_arm(arm_r, Vector3(-0.34, 0, -lerpf(2.5 - 1.23 * change, reach, sweep)), dance)
		_skirt.rotation = Vector3(0.54 * pitch + 0.11 * hop, 0, 0.52 * roll + 0.08 * bank)
		_bow.rotation.x = -0.25 * bank - 0.42 * hop - 0.21 * action
		_crown.rotation.z = 0.09 * bank + 0.1 * sweep
	_lift()


func _balance(yaw: float, rise: float) -> Vector3:
	return Vector3(-0.11, hip_height + rise, -0.078).rotated(Vector3.UP, yaw)


var _planet_turns := PackedFloat32Array()


func _recall_pose(w: float) -> void:
	var casing: Node3D = props["box"]
	var lid: Node3D = props["box/lid"]
	var left := recall_left
	var shut := smoothstep(0.0, 0.85, 2.45 - left)
	var fold := smoothstep(0.0, 0.98, 3.45 - left)
	var pack := smoothstep(0.0, 0.93, 2.68 - left) * w
	var size := 1.0 - 0.992 * pack
	var rise := smoothstep(0.0, 1.45, 1.5 - left)
	var wobble := 0.24 * sin(TAU * rise) * (1.0 - rise) * w
	var up := Vector3.UP * (0.82 * rise * w)
	_box.position = up
	_box.rotation.z = wobble
	_crank.position = up + Vector3(0.475, 0.04, 0).rotated(Vector3.BACK, wobble)
	_crank.rotation.z = wobble
	casing.visible = w > 0.0
	hips.visible = pack < 0.99
	hips.scale = Vector3.ONE * size
	if fx != null:
		fx.visible = pack < 0.1
	for o in _planets:
		o.visible = hips.visible
	if w <= 0.0:
		_planet_turns.clear()
		return
	casing.position = up + Vector3.UP.rotated(Vector3.BACK, wobble) * LID
	casing.rotation.z = wobble
	casing.scale = Vector3.ONE * (0.54 * w)
	lid.rotation.x = PI * 0.5 * shut
	# Decelerate to the nearest front-facing stop, then advance two teeth.
	var start := _turn(time - recall_t)
	var duration := maxf(0.25, recall_t + left - 3.55)
	var end := roundf((start - duration * 1.62) / TAU) * TAU
	var u := minf(recall_t / duration, 1.0)
	# The sound of her tipping over comes at 1.0 s.
	var ticks := 0.23 * smoothstep(0.0, 0.17, 3.65 - left) + 0.16 * smoothstep(0.0, 0.13, 3.32 - left)
	var angle := lerpf(start, end + 0.39, u * (2.0 - u)) - ticks
	_box.rotation.y = lerp_angle(_box.rotation.y, angle, w)
	_crank.rotation.x = lerp_angle(_crank.rotation.x, 2.5 * (time - recall_t) + 2.0 * (start - angle), w)
	hips.rotation.y = lerp_angle(hips.rotation.y, angle, w)
	# Lower the hips over vertical legs so the sculpted knees fold.
	var place := _balance(angle, 0.0).lerp(Vector3(0, 0.42, -0.13), fold)
	hips.position = hips.position.lerp(place * size + Vector3.UP * (LID + 0.026), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3.ZERO, w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.21, 0, -0.49) * (1.0 - fold), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.13 + 1.39 * fold, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.18 + 0.73 * fold, 0, 0), w)
	var fan := 2.58 - 1.05 * u - 1.26 * fold
	_arm(arm_l, Vector3(-0.3, 0, fan), w)
	_arm(arm_r, Vector3(-0.3, 0, -fan), w)
	_skirt.rotation.x = lerpf(_skirt.rotation.x, -0.46 * fold, w)
	for i in _planets.size():
		var o := _planets[i]
		var goal := angle + i * TAU / 3.0
		if _planet_turns.size() <= i:
			_planet_turns.append(snappedf(o.rotation.y - goal, TAU))
		elif w >= 1.0:
			_planet_turns[i] = snappedf(o.rotation.y - goal, TAU)
		o.rotation.y = lerpf(o.rotation.y, goal + _planet_turns[i], w)
		o.position.y = lerpf(o.position.y, LID + size * (1.15 + 0.22 * i - fold * 0.81), w)
		o.scale *= size * (1.0 - 0.6 * fold * w)


func on_revive() -> void:
	super()
	_recall_pose(0.0)


func _lift() -> void:
	hips.position.y += LID
	for o in _planets:
		o.position.y += LID


func _death_extra(d: float) -> void:
	# Leave the base upright. Only the figure seizes, pivoting at the toe.
	super(d)
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var ticks := 0.55 * smoothstep(0.0, 0.21, d) + 0.34 * smoothstep(0.26, 0.42, d)
	var tilt := 0.68 * smoothstep(0.44, 0.67, d) - 0.06 * smoothstep(0.67, 0.78, d)
	var yaw := _turn(_phase[0]) - ticks
	_box.rotation.y = yaw - gait_phase
	_crank.rotation.x = 2.5 * _phase[0] + gait_phase + 2.0 * ticks
	# Tip sideways, away from the extended leg, so the free toe stays up.
	var side := 1.0 if -0.53 * cos(yaw) - 0.8 * sin(yaw) >= 0.0 else -1.0
	hips.basis = Basis(Vector3.BACK, side * tilt) * Basis(Vector3.UP, yaw)
	hips.position = hips.basis * Vector3(-0.11, hip_height, -0.078)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3(0.8, 0, -0.47)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	torso.rotation = Vector3(-0.1, -0.22, 0)
	head.rotation = Vector3(0.15, 0.45, 0.14)
	arm_l.rotation = Vector3(-0.26, 0, 2.65)
	arm_r.rotation = Vector3(-0.23, 0, -1.44)
	_skirt.rotation = Vector3(0, 0, -0.24 * tilt)
	_bow.rotation.x = 0.34 * tilt
	_crown.rotation.z = -0.13 * tilt
	_lift()
