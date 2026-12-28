extends "res://entities/models/ion.gd"
## Plasma Peacock, a skin for Ion: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/ion_plasma_peacock.py).

## The whole fan of tail feathers, at the small of the back. rotation.x tips
## it forward (positive) or lays it back (negative).
var _fan: Node3D
## The nine long feathers, each with a short one in front of it, from his
## right over the top to his left. They rest spread: set every rotation.z to 0
## to shut the fan, or move one down to drop it.
var _feathers: Array[Node3D] = []
var _crest: Node3D  ## The seven plumes on top of the hood.
var _train: Node3D  ## The feathers that hang down the front of the robe, at the belt.

const SPREAD := 25.0  ## Degrees between two long feathers.


func _build() -> void:
	super()
	_fan = pivot(Vector3(0, 0.4, -0.25), torso)
	for i in 9:
		var f := pivot(Vector3.ZERO, _fan)
		f.rotation.z = deg_to_rad(SPREAD * (4 - i))
		_feathers.append(f)
	_crest = pivot(Vector3(0, 0.33, -0.02), head)
	_train = pivot(Vector3(0, 0.1, 0.2), hips)
	foot_lift = 0.164
	stride = 0.54
	step_scale = 1.06
	acts_recall = true


func _pose(delta: float) -> void:
	# The last beat of recall shrinks the body inside the knot of the fan.
	if time > 0.0:
		hips.scale = Vector3.ONE
	super(delta)
	if dying:
		return
	if time <= 0.0:
		# Preserve the rest angles used by the sculpted mesh.
		var show := cast_env()
		_fan.rotation = Vector3(-0.1 - 0.2 * move_blend + 0.14 * show, 0, 0.02 * sin(time * 0.9))
		for i in _feathers.size():
			var side := float(4 - i)
			var open := 0.93 + 0.07 * show - 0.16 * move_blend + 0.012 * sin(time * 1.5)
			_feathers[i].rotation.z = deg_to_rad(SPREAD * side) * open + 0.018 * sin(time * 2.1 + i * 0.8)
		_crest.rotation.x = -0.16 * move_blend + 0.05 * sin(time * 2.3) + 0.2 * attack_kick
		_train.rotation.x = -0.28 * move_blend * absf(sin(gait_phase)) + 0.02 * sin(time * 1.6)
		return
	var run := minf(stride_scale, 1.0)
	var action := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var proud := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.26))
	var ft := flourish_t()
	var display := ease01(flourish() * 1.85)
	var shake := display * sin(PI * ease01((ft - 0.09) / 0.34))
	var pose := clampf(1.82 * gait_wave(-0.86), -1.0, 1.0)
	var thrust := run * clampf(1.7 * sin(2.0 * gait_phase - 0.93), -1.0, 1.0)
	hips.position.x += 0.051 * pose * proud
	torso.rotation = torso.rotation.lerp(Vector3(-0.16 + 0.19 * run + 0.13 * thrust, -0.21 * pose, 0.09 * pose), proud)
	head.rotation = head.rotation.lerp(Vector3(-0.14 - 0.2 * display - 0.17 * thrust,
			0.34 * (1.0 - run) + 0.18 * pose, -0.19 * display), proud)
	_arm(arm_l, Vector3(-0.57 - 0.39 * step, 0.2, 0.68 + 0.44 * display), proud)
	_arm(arm_r, Vector3(-0.84 + 0.41 * step, -0.35, -0.31 - 0.75 * display), proud)
	_fan.transform = Transform3D(Basis.from_euler(Vector3(-0.19 - 0.64 * run - 0.16 * display, 0.3 * gait_wave(-1.2),
			0.07 * sin(time * 1.45) + 0.085 * shake * sin(44.0 * ft))), Vector3(0, 0.4, -0.25))
	for i in _feathers.size():
		var wave := sin(time * 3.4 - 0.79 * i)
		var tremor := shake * sin(55.0 * ft - 0.53 * i)
		var span := lerpf(0.53 - 0.23 * run, 1.0, maxf(display, action))
		_feathers[i].position = Vector3.ZERO
		_feathers[i].rotation = Vector3(0.09 * wave + 0.17 * tremor, 0.21 * wave + 0.37 * tremor,
				deg_to_rad(SPREAD * (4 - i)) * span + 0.036 * wave + 0.06 * tremor)
	_crest.rotation = Vector3(-0.25 * run + 0.13 * thrust + 0.27 * action, 0, 0.22 * shake * sin(43.0 * ft))
	_train.rotation = Vector3(-0.34 * absf(step) - 0.15 * action, 0.23 * gait_wave(-1.16), 0.37 * gait_wave(-1.6))
	if proud > 0.0:
		_join_hands()


func _join_hands() -> void:
	if not is_inside_tree():
		return
	var a := hand_l.global_position
	var b := hand_r.global_position
	var span := a.distance_to(b)
	if span > 0.01:
		_arc.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
		_arc.rotate_object_local(Vector3.UP, PI * 0.5)
		_arc.scale.x = span


func _recall_pose(w: float) -> void:
	if dying:
		return
	_arc.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var turn := ease01((t - 1.02) / maxf(0.2, t + recall_left - 2.22))
	var yaw := wrapf(TAU * turn, -PI, PI)
	var sweep := ease01((1.2 - recall_left) / 0.62)
	var snap := ease01((0.8 - recall_left) / 0.26)
	var vanish := ease01((0.91 - recall_left) / 0.32)
	var lift := ease01((0.55 - recall_left) / 0.55)
	var shiver := (1.0 - sweep) * (0.28 + 0.72 * pow(sin(t * 3.1), 4.0))
	var pivot_y := 1.1 - 0.48 * sweep + 0.97 * lift
	# Capture the live hub in model space. The turn belongs to Ion alone.
	var hub := hips.transform * torso.transform * _fan.transform
	hips.rotation = hips.rotation.lerp(Vector3(0, yaw, 0), w)
	hips.position = hips.position.lerp(Vector3(0, lerpf(hip_height, pivot_y, vanish), 0.26 * vanish), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.14, 0, 0.06 * sin(TAU * turn)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.23, 0.49 * sin(TAU * turn + 0.4), -0.12), w)
	_arm(arm_l, Vector3(-0.43, 0, 1.07 - 0.94 * sweep), w)
	_arm(arm_r, Vector3(-0.73, 0, -0.72 + 0.61 * sweep), w)
	var high := sin(turn * TAU * 4.0)
	leg_l.position.y = lerpf(leg_l.position.y, 0.12 * maxf(high, 0.0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.12 * maxf(-high, 0.0), w)
	hips.scale = Vector3.ONE * (1.0 - 0.994 * vanish * w)
	var aim := Transform3D(Basis(Vector3.RIGHT, -0.48 + 0.64 * sweep - 0.26 * lift),
			Vector3(0, pivot_y, -0.47 + 0.73 * sweep))
	_fan.transform = (hips.transform * torso.transform).affine_inverse() * hub.interpolate_with(aim, w)
	for i in _feathers.size():
		var side := float(4 - i)
		var unfurl := ease01((t - 0.085 * i) / 0.43)
		var wave := sin(24.0 * t - 0.91 * i) * shiver
		var span := (0.47 + 0.51 * unfurl) * (1.0 - snap)
		var fold := -signf(side) * 1.38 * sweep * (1.0 - snap)
		_feathers[i].rotation = _feathers[i].rotation.lerp(Vector3(0.14 * wave, fold + 0.44 * wave,
				deg_to_rad(SPREAD * side) * span + 0.039 * wave), w)
		_feathers[i].position.z = 0.007 * side * snap * w
	_arc.visible = vanish * w < 0.74
	if fx != null:
		fx.visible = vanish * w < 0.74
	_join_hands()


func _death_extra(d: float) -> void:
	if fx != null:
		fx.visible = true
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var reel := sin(PI * ease01(d / 0.39))
	var brow := ease01((d - 0.05) / 0.21)
	var fall := ease01((d - 0.29) / 0.57)
	var settle := sin(PI * ease01((d - 0.86) / 0.13))
	hips.position = Vector3(0.19 * reel, hip_height - 0.12 * reel - 0.74 * fall + 0.046 * settle, 0.12 * fall)
	hips.rotation = Vector3(-1.53 * fall, -0.22 * reel, -0.23 * reel)
	torso.rotation = Vector3(-0.16 - 0.21 * reel + 0.16 * fall, 0.21 * reel, 0)
	head.rotation = Vector3(-0.38 * brow + 0.55 * fall, -0.34 * brow, 0.19 * reel)
	leg_l.rotation = Vector3(-0.43 * reel, 0, 0.16 * fall)
	leg_r.rotation = Vector3(0.46 * reel, 0, -0.1 * fall)
	arm_r.rotation = Vector3(-0.84 - 1.57 * brow, 0.59 * brow, -0.32 * (1.0 - brow))
	arm_l.rotation = Vector3(-0.52 + 0.52 * fall, 0, 0.69 + 0.74 * brow)
	_crest.rotation = Vector3(0.52 * fall, 0, -0.4 * reel)
	_train.rotation = Vector3(-0.25 * reel, 0, 0.2 * fall)
	# Keep the hub on the floor as each eye falls flat, outside in.
	var hub := Vector3(0.19 * reel, 1.22 - 1.14 * fall, -0.31 - 0.09 * fall)
	_fan.transform = (hips.transform * torso.transform).affine_inverse() * Transform3D(Basis.IDENTITY, hub)
	for i in _feathers.size():
		var side := float(4 - i)
		var order := 2.0 * (4.0 - absf(side)) + (1.0 if side < 0.0 else 0.0)
		var drop := ease01((d - 0.18 - 0.079 * order) / 0.16)
		var angle := deg_to_rad(side * (14.0 + 6.0 * drop))
		_feathers[i].position = Vector3(0, -0.035 * drop, 0)
		_feathers[i].basis = Basis(Vector3.RIGHT, -0.18 - 1.38 * drop) * Basis(Vector3.BACK, angle)
	_arc.visible = false


func on_revive() -> void:
	super()
	_recall_pose(0.0)
