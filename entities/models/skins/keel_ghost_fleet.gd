extends "res://entities/models/keel.gd"
## Ghost Fleet, a Flagship skin for Keel. First a young deckhand, then an
## admiral with torn sails for a cape, then the figurehead of a ghost fleet
## with three thin masts behind him. The anchor stays on _anchor.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

## The masts' feet, in the torso's space: middle, his left, his right. The outer
## two lean out by SPLAY.
const MASTS := [Vector3(0, 0.12, -0.34), Vector3(0.27, 0.12, -0.28), Vector3(-0.27, 0.12, -0.28)]
const SPLAY := 0.20

var _hat: Node3D  ## The sailor's cap, the bicorne, then the figurehead's crown.
var _scarf: Node3D  ## Form 1: the ends of his neckerchief, at the throat.
var _sail: Node3D  ## Form 2: the sail he wears for a cape, on its yard, and the lower half of it.
var _sail_low: Node3D
var _masts: Array[Node3D] = []  ## Form 3: three masts. Each leans from its foot.
var _canvas: Array[Node3D] = []  ## Their sails, at the top yard. rotation.x fills them.
var _flag: Node3D  ## Form 3: the pennant on the middle mast. rotation.y swings it.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0.0), head)
	_scarf = pivot(Vector3(0, 0.60, 0.15), torso)
	_sail = pivot(Vector3(0, 0.66, -0.20), torso)
	_sail_low = pivot(Vector3(0, -0.52, -0.04), _sail)
	for at: Vector3 in MASTS:
		var m := pivot(at, torso)
		m.rotation.z = -SPLAY * signf(at.x)
		_masts.append(m)
		_canvas.append(pivot(Vector3(0, 1.0 if at.x == 0.0 else 0.78, 0), m))
	_flag = pivot(Vector3(0, 1.17, 0), _masts[0])
	acts_recall = true
	stride = 0.53
	step_scale = 1.045
	foot_lift = 0.106
	motion_style({
		"breath_rate": 1.56, "breath": 1.1, "sway_rate": 0.93, "sway": 1.15,
		"fidget": "scan", "fidget_every": 9.0, "fidget_len": 2.6,
		"hip_roll": 1.3, "swagger": 0.7, "nod": 0.45, "crouch": 0.24, "tilt": 0.8,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_follow": 2.8,
		"cast_snap": 2.0, "cast_accent": "dip",
	})


func _glove(arm: Node3D, at: Vector3, w: float) -> void:
	var offset := at - arm.position
	arm.quaternion = arm.quaternion.slerp(Quaternion(Vector3.DOWN, offset.normalized()), w)
	arm.scale.y = lerpf(arm.scale.y, clampf(offset.length() / 0.6, 0.55, 1.14), w)


# One square of pale canvas doubles as the muster roll.
func _rig(full: bool) -> void:
	var sails: Node3D = props["ship/sails"]
	if sails.get_child(0).visible == full:
		return
	props["ship/a"].visible = full
	props["ship/b"].visible = full
	props["ship/c"].visible = full
	for i in sails.get_child_count():
		sails.get_child(i).visible = full or i == 1


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.34) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := (1.0 - spell) * (1.0 - attack_kick) * (1.0 - windup_blend) * live
	var still := idle_weight() * free
	var sea := sin(time * 1.34) * live
	var turn := cos(gait_phase) * walk
	var lag := cos(gait_phase - 0.68) * walk
	var f := flourish_t()
	var read := flourish() * live
	var line := ease01((f - 0.24) / 0.51)
	var open := ease01((f - 0.08) / 0.2) - ease01((f - 0.75) / 0.18)
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_sail.scale = Vector3.ONE
	_sail_low.scale = Vector3.ONE
	_flag.position = Vector3(0, 1.17, 0)
	_flag.scale = Vector3.ONE
	var roll := sea * still * (0.153 if form == 1 else 0.046) + 0.15 * turn * free
	torso.rotation.z += roll
	torso.rotation.y += 0.14 * turn * free
	head.rotation.z -= roll * 0.68
	if form == 1:
		head.rotation.y += 0.66 * sin(time * 0.77) * still
		_glove(arm_l, Vector3(0.14, 0.81, 0.24), still * (0.72 + 0.28 * sea))
	elif form == 2:
		torso.rotation.x -= 0.1 * still
		_glove(arm_l, Vector3(0.04, 0.12, -0.29), still)
		_glove(arm_r, Vector3(-0.04, 0.15, -0.31), still)
	else:
		torso.rotation.x += 0.31 * still
		head.rotation.x -= 0.49 * still
		_arm(arm_l, Vector3(0.54, 0, 0.29), still)
		_arm(arm_r, Vector3(0.26, 0, -0.07), still)
	_hat.rotation = Vector3(0.042 * sea + 0.05 * walk * sin(gait_phase * 2.0), 0, -0.09 * roll)
	_scarf.rotation = Vector3(-0.14 * sea - 0.31 * walk, 0, 0.19 * sin(time * 1.4) * live + 0.22 * lag)
	_sail.rotation = Vector3(0.17 + 0.32 * walk + 0.14 * sea + 0.18 * spell + 0.12 * attack_kick, 0, -0.26 * lag)
	_sail_low.rotation = Vector3(0.21 * sin(time * 1.34 - 0.8) * live + 0.23 * walk + 0.2 * spell, 0, -0.22 * turn)
	for i in 3:
		var sway := sin(time * 1.21 - 0.5 * i) * live
		_masts[i].scale = Vector3.ONE
		_masts[i].rotation = Vector3(0.06 * sway + 0.13 * walk, 0, 0.075 * sway - 0.29 * lag - SPLAY * signf(MASTS[i].x))
		_canvas[i].rotation = Vector3(0.13 * sway + 0.16 * spell + 0.22 * walk, 0, 0)
	_flag.rotation = Vector3(0, 0.58 * sin(time * 2.2) * live + 0.32 * lag, 0)
	var ship: Node3D = props["ship"]
	var list_out := read > 0.02 and open > 0.002 and not dying and recall_w == 0.0
	if list_out:
		_rig(false)
		ship.visible = true
		ship.transform = Transform3D.IDENTITY
		var sails: Node3D = props["ship/sails"]
		var sheet := sails.get_child(1) as Node3D
		var top := Vector3(0, 0.64, 0.49)
		var width := 0.59 * open
		var page := Transform3D(Basis(Vector3.RIGHT, -0.58) * Basis.from_scale(Vector3(width, 0.79, 0.18)), top)
		sails.transform = hips.transform * torso.transform * page * sheet.transform.affine_inverse()
	elif ship.visible and recall_w <= 0.0:
		ship.visible = false
		_rig(true)
	_glove(arm_l, Vector3(0.19 * open, 0.59, 0.51), read)
	_glove(arm_r, Vector3(-0.08, 0.62 - 0.26 * line, 0.48 + 0.14 * line), read)
	head.rotation = head.rotation.lerp(Vector3(0.4 + 0.47 * line, -0.13, 0), read)
	# Sling the anchor while both hands are occupied.
	var sling := maxf(read, still if form == 2 else 0.0)
	_anchor.position = _anchor.position.lerp(Vector3(-0.37, 0.36, -0.26), sling)
	_anchor.rotation = _anchor.rotation.lerp(Vector3(-0.22, 0, -0.19), sling)


func _recall_pose(w: float) -> void:
	var ship: Node3D = props["ship"]
	if w <= 0.0:
		if props["ship/a"].visible:
			ship.visible = false
		return
	_rig(true)
	ship.visible = true
	var t := recall_t
	var aft := ease01(t / 0.72)
	var port := ease01((t - 0.65) / 0.73)
	var starboard := ease01((t - 1.32) / 0.73)
	var steer := ease01((t - 1.97) / 0.51)
	var fill := ease01((t - 2.65) / 0.89)
	var launch := ease01((1.5 - recall_left) / 1.5)
	var lean := ease01((1.5 - recall_left) / 0.76)
	var sea := sin(t * 2.31)
	var rudder := 1.12 * sin((t - 2.41) * 2.62) * steer
	var departure := Vector3(0.07 * sea * fill, 0.92 * launch, 0.83 * launch)
	ship.position = departure
	ship.rotation = Vector3(-0.14 * launch, 0, 0.068 * sea * fill)
	ship.scale = Vector3.ONE * maxf(0.001, w)
	props["ship/a"].scale = Vector3(1, maxf(0.001, aft), 1)
	props["ship/b"].scale = Vector3.ONE * maxf(0.001, port)
	props["ship/c"].scale = Vector3.ONE * maxf(0.001, starboard)
	var sails: Node3D = props["ship/sails"]
	sails.position = Vector3(0, 1.05, -0.32)
	sails.rotation = Vector3(0.046 * sea, 0, 0)
	sails.scale = Vector3(1, 1, 1.2 + 0.29 * sea) * maxf(0.001, fill)
	var look := 1.22 * (aft - port) + 0.91 * (port - starboard) - 1.21 * (starboard - steer)
	var gaze := sin(PI * aft) + sin(PI * port) + sin(PI * starboard)
	hips.position += (departure + Vector3(0, 0.04 * sea * fill, 0.24 * lean)) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.12 * steer + 0.41 * lean, 0.67 * look + 0.26 * rudder * (1.0 - lean), 0.09 * sea * fill), w)
	head.rotation = head.rotation.lerp(Vector3(-0.59 * gaze - 0.31 * (1.0 - steer) - 0.65 * lean, look, 0), w)
	var wheel := Vector3(0.31 * cos(rudder), 0.31 * sin(rudder), 0)
	var hub := Vector3(0, 0.38, 0.51)
	_glove(arm_l, hub + wheel, w * steer)
	_glove(arm_r, hub - wheel, w * steer)
	_arm(arm_l, Vector3(0.46, 0, 0.85), lean * w)
	_arm(arm_r, Vector3(0.46, 0, -0.85), lean * w)
	_anchor.position = _anchor.position.lerp(Vector3(-0.36, 0.34, -0.25), w)
	_anchor.rotation = _anchor.rotation.lerp(Vector3(-0.29, 0, -0.21), w)
	for mast in _masts:
		mast.scale = Vector3.ONE * (1.0 - 0.999 * aft * w)
	_sail.scale = Vector3.ONE * (1.0 - 0.999 * fill * w)


func _death_extra(d: float) -> void:
	var salute := ease01(d / 0.18)
	var kneel := ease01((d - 0.24) / 0.34)
	var sink := ease01((d - 0.49) / 0.39)
	var lower := ease01((d - 0.8) / 0.18)
	position.y = 0.0
	rotation.x = 0.0
	hips.position.y += 0.25 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(0, 0.95 - 0.54 * kneel - 0.18 * sink, -0.33 * kneel), salute)
	hips.rotation = Vector3(-0.12 * kneel - 1.19 * sink, 0, 0)
	leg_l.rotation = Vector3(-1.18 * kneel + 0.89 * sink, 0, 0.08 * kneel)
	leg_r.rotation = Vector3(-1.18 * kneel + 0.89 * sink, 0, -0.08 * kneel)
	torso.rotation = Vector3(-0.14 * salute + 0.25 * sink, 0, 0)
	head.rotation = Vector3(-0.22 * salute + 0.38 * lower, 0, 0)
	_arm(arm_l, Vector3(-0.04, 0, 0.08), salute)
	_glove(arm_r, head.position + Vector3(-0.14, 0.087, 0.17), salute)
	super(d)
	_scarf.rotation.x -= 1.16 * (sink - lower)
	_sail_low.scale = Vector3.ONE * (1.0 - 0.997 * kneel)
	_sail.scale = Vector3.ONE * (1.0 - 0.96 * sink)
	for i in 3:
		var under := ease01((d - (0.55 if i == 0 else 0.17 + 0.127 * i)) / 0.24)
		_masts[i].scale = Vector3.ONE * (1.0 - 0.993 * under)
	# Keep the pennant at full size as the mainmast disappears beneath it.
	var stay := ease01((d - 0.44) / 0.16)
	var rig := hips.transform * torso.transform * _masts[0].transform
	var over := hips.transform * torso.transform * Vector3(0.22, 0.59, 0.256)
	var high := Vector3(0.53, 1.99 - 0.75 * sink, -0.46)
	var last := Transform3D(Basis.from_euler(Vector3(0.08 * lower, -1.22 - 0.35 * lower, -1.42 * lower)).scaled(Vector3.ONE * 2.05), high.lerp(over, lower))
	_flag.transform = rig.affine_inverse() * (rig * _flag.transform).interpolate_with(last, stay)


func on_revive() -> void:
	super()
	props["ship"].visible = false
	_rig(true)
	_flag.scale = Vector3.ONE
	_sail.scale = Vector3.ONE
	_sail_low.scale = Vector3.ONE
	for mast in _masts:
		mast.scale = Vector3.ONE
