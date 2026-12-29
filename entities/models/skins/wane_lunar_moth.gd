extends "res://entities/models/wane.gd"
## Lunar Moth, a skin for Wane: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Fore and hind wings, at the shoulder blades. rotation.y folds a wing back
## (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
## The long tails of the hind wings, three joints each, every joint a child of
## the one before and the first a child of its hind wing. They hang along -Y:
## rotation.x swings them forward and back, rotation.z sideways.
var _tail_l: Array[Node3D] = []
var _tail_r: Array[Node3D] = []
var _feeler_l: Node3D  ## Antennae, on the brow. rotation.x tips them forward.
var _feeler_r: Node3D
var _collar: Node3D  ## White fur and long feathers round her neck.

const TAIL := 0.25  ## Length of one tail joint.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.06, 0.62, -0.13), torso)
	_wing_r = pivot(Vector3(-0.06, 0.62, -0.13), torso)
	_hind_l = pivot(Vector3(0.05, 0.46, -0.13), torso)
	_hind_r = pivot(Vector3(-0.05, 0.46, -0.13), torso)
	for s in [1.0, -1.0]:
		var at: Node3D = _hind_l if s > 0.0 else _hind_r
		for i in 3:
			at = pivot(Vector3(0.205 * s, -0.385, -0.13) if i == 0 else Vector3(0, -TAIL, 0), at)
			(_tail_l if s > 0.0 else _tail_r).append(at)
	_feeler_l = pivot(Vector3(0.05, 0.13, 0.06), head)
	_feeler_r = pivot(Vector3(-0.05, 0.13, 0.06), head)
	_collar = pivot(Vector3(0, 0.70, 0), torso)
	acts_recall = true
	foot_lift = 0.025


func _wings(fold: float, high: float, trail: float, phase: float, w: float) -> void:
	for j in 2:
		var side := 1.0 if j == 0 else -1.0
		var fore := _wing_l if j == 0 else _wing_r
		var hind := _hind_l if j == 0 else _hind_r
		var feeler := _feeler_l if j == 0 else _feeler_r
		var tail := _tail_l if j == 0 else _tail_r
		fore.rotation = fore.rotation.lerp(Vector3(0, side * fold, side * high), w)
		hind.rotation = hind.rotation.lerp(Vector3(0, side * (0.82 * fold + 0.14 * sin(phase - 0.82)), side * 0.53 * high), w)
		feeler.rotation = feeler.rotation.lerp(Vector3(-0.34 * trail + 0.15 * sin(phase + side), 0, 0.085 * side * cos(phase)), w)
		for i in 3:
			var wave := phase - 0.81 * i - 0.94 + 0.27 * side
			tail[i].rotation = tail[i].rotation.lerp(Vector3((0.57 - 0.16 * i) * trail + 0.16 * sin(wave),
					0, side * (0.12 + 0.19 * cos(wave))), w)


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		hips.visible = true
	super(delta)
	if time <= 0.0 or _wing_l == null:
		return
	# The fallen wings have their own world-space pose. Re-seat all four
	# on their original shoulder pivots before posing the next frame.
	_wing_l.transform = Transform3D(Basis.IDENTITY, Vector3(0.06, 0.62, -0.13))
	_wing_r.transform = Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.62, -0.13))
	_hind_l.transform = Transform3D(Basis.IDENTITY, Vector3(0.05, 0.46, -0.13))
	_hind_r.transform = Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.46, -0.13))
	if dying:
		return
	var run := minf(stride_scale, 1.0)
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var free_w := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.25))
	var phase := time * 1.82
	var beat := lerpf(sin(phase), sin(time * 4.25), run)
	var drift := lerpf(sin(phase - 0.93), sin(time * 4.25 - 0.93), run)
	var lift := flourish()
	var ft := flourish_t()
	var watch := lift * ease01((ft - 0.28) / 0.39)
	hips.position = hips.position.lerp(Vector3(0.047 * sin(time * 1.13), hip_height + 0.135 + 0.066 * drift + 0.074 * run, 0), free_w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, free_w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.13 + 0.43 * run, 0, 0.045), free_w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.32 + 0.37 * run, 0, -0.04), free_w)
	leg_l.position.y *= 1.0 - free_w
	leg_r.position.y *= 1.0 - free_w
	torso.rotation = torso.rotation.lerp(Vector3(-0.06 + 0.35 * run + 0.045 * drift, -0.19 * lift, 0.055 * cos(phase)), free_w)
	head.rotation = head.rotation.lerp(Vector3(-0.07 - 0.24 * run - 0.27 * lift + 0.92 * watch, -0.61 * lift, 0.05 * beat), free_w)
	_arm(arm_r, Vector3(-0.46 - 1.65 * lift + 0.52 * watch + 0.65 * run, -0.3 * lift, -0.47 - 0.28 * lift), free_w)
	_arm(arm_l, Vector3(-0.33 + 0.62 * run, 0, 0.53 + 0.13 * drift), free_w)
	_wings(0.36 + 0.44 * beat + 0.17 * run - 0.25 * action, 0.18 * drift + 0.21 * action, run, phase, 1.0)
	_collar.scale = Vector3.ONE * (1.0 + 0.028 * drift)
	# Reuse the six orbiting motes as falling dust.
	var palm := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	for i in _motes.size():
		var drop := ease01((ft - 0.32 - 0.039 * i) / 0.38)
		var dust := palm.origin + Vector3(-0.18 * drop + 0.06 * sin(i * 3.7), -0.95 * drop, 0.13 * sin(i * 2.1) * drop)
		_motes[i].position = _motes[i].position.lerp(dust, ease01(lift * 1.8))


func _recall_pose(w: float) -> void:
	var root: Node3D = props["moon"]
	var moon: Node3D = props["moon/moon"]
	root.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		moon.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.2, -0.9))
		return
	var t := recall_t
	var rise := ease01(t / 1.25)
	var face := ease01((t - 0.37) / 1.33)
	# One circuit, behind the disc exactly two seconds from departure.
	var orbit := ease01((3.48 - recall_left) / 2.96)
	var angle := TAU * orbit
	var small := ease01((orbit - 0.02) / 0.43)
	var land := ease01((orbit - 0.76) / 0.24)
	var fold := ease01((1.04 - recall_left) / 0.6)
	var leave := ease01((0.68 - recall_left) / 0.68)
	var center := Vector3(0, 1.19 + 0.91 * leave, -0.46)
	moon.position = center - Vector3.UP * (1.0 - rise) * 1.52
	moon.scale = Vector3.ONE * maxf(0.001, w * (0.18 + 0.75 * rise))
	moon.rotation.x = -0.29 * w
	var circle := Vector3(1.035 * sin(angle), 0.29 * sin(angle * 2.0) - 0.15 * cos(angle), 0.62 * cos(angle))
	var at := center + circle.lerp(Vector3(0.12, 0.27, 0.31), land)
	var yaw := PI * face - TAU * orbit + PI * land
	hips.position = hips.position.lerp(at, w)
	hips.rotation = hips.rotation.lerp(Vector3(0, wrapf(yaw, -PI, PI), -0.33 * sin(angle)), w)
	hips.scale = Vector3.ONE * (1.0 - 0.76 * small * w)
	torso.rotation = torso.rotation.lerp(Vector3(0.18 * sin(PI * orbit), 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.36 + 0.58 * land, 0, 0), w)
	_arm(arm_l, Vector3(-0.51, 0, 0.91 - 0.77 * fold), w)
	_arm(arm_r, Vector3(-0.51, 0, -0.91 + 0.77 * fold), w)
	var flutter := sin(PI * orbit) * sin(11.0 * t)
	_wings(-0.09 + 0.57 * flutter + 1.46 * fold, 0.12 * flutter + 0.19 * fold, sin(PI * orbit), t * 4.0, w)
	hips.visible = not (w > 0.91 and orbit > 0.37 and orbit < 0.63)
	if fx != null:
		fx.visible = hips.visible
	for i in _motes.size():
		var a := i * TAU / _motes.size() + t * 0.66
		_motes[i].position = _motes[i].position.lerp(center + Vector3(0.96 * cos(a), 0.93 * sin(a), 0.12 - 0.27 * sin(a)), w)


func _death_extra(d: float) -> void:
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var kneel := ease01(d / 0.39)
	var fade := ease01((d - 0.28) / 0.39)
	var down := ease01((d - 0.59) / 0.4)
	hips.position = Vector3(0, 1.06 - 0.53 * kneel - 0.62 * fade, 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.984 * fade)
	leg_l.rotation = Vector3(-1.01 * kneel, 0, 0)
	leg_r.rotation = Vector3(1.01 * kneel, 0, 0)
	torso.rotation = Vector3(0.41 * kneel, 0, 0)
	head.rotation = Vector3(0.49 * kneel, 0, 0)
	arm_l.rotation = Vector3(-0.47, 0, 0.72 - 0.6 * kneel)
	arm_r.rotation = Vector3(-0.47, 0, -0.72 + 0.6 * kneel)
	_collar.scale = Vector3.ONE
	_wings(0.0, 0.0, 0.0, 0.0, 1.0)
	# Keep the wings full size after the body sinks. They drift down as
	# a matched pair with the trailing ribbons streaming out on the floor.
	var parent_inv := (hips.transform * torso.transform).affine_inverse()
	for j in 2:
		var side := 1.0 if j == 0 else -1.0
		var fore := _wing_l if j == 0 else _wing_r
		var hind := _hind_l if j == 0 else _hind_r
		var tail := _tail_l if j == 0 else _tail_r
		var flutter := 0.3 * sin(17.0 * d) * (1.0 - down)
		var pitch := -1.55 * down
		var hub := Vector3(side * (0.06 + 0.11 * down), 1.67 - 0.48 * kneel - 1.07 * down, -0.13)
		fore.transform = parent_inv * Transform3D(Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, side * (flutter - 0.21 * down)), hub)
		hind.transform = parent_inv * Transform3D(Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, side * (0.66 * flutter - 0.27 * down)),
				hub + Vector3(0, -0.16 * (1.0 - down), 0.16 * down))
		for i in 3:
			tail[i].rotation = Vector3(0.18 * sin(d * 8.1 - i) * (1.0 - down), 0, side * (0.18 + 0.16 * down))
	for i in _motes.size():
		var drop := ease01((d - 0.032 * i) / 0.48)
		_motes[i].position = Vector3((0.42 + 0.12 * (i % 3)) * (1.0 if i < 3 else -1.0), 1.61 - 1.58 * drop, 0.13 * sin(i + drop * 3.0))
		_motes[i].visible = drop < 1.0
	if fx != null:
		fx.visible = fade < 0.7


func on_revive() -> void:
	super()
	_recall_pose(0.0)
