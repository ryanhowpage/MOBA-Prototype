extends "res://entities/models/torpor.gd"
## Ghost Orchid (Deep Space): Torpor. Pivots of the skin's own, for the
## animators. The four petals are the base model's `_wing_f` and `_wing_h`
## (0 left, 1 right), the tendrils its `_ant_l` and `_ant_r`, the dew drop its
## `_key`. The lower body is a root skirt in place of the abdomen (`_tail`).

## The outer part of each petal; the petal bends softly between the two.
## rotation.y curls it back (left: positive), rotation.z lifts it (left: positive).
var _tip_f: Array[Node3D] = []
var _tip_h: Array[Node3D] = []
var _skirt: Node3D  ## The skirt of hanging roots, at her waist. rotation.x swings it.


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		_tip_f.append(pivot(Vector3(0.5 * s, 0.42, -0.06), _wing_f[_tip_f.size()]))
		_tip_h.append(pivot(Vector3(0.36 * s, -0.36, -0.05), _wing_h[_tip_h.size()]))
	_skirt = pivot(Vector3(0, 0.1, 0), torso)
	acts_recall = true


const PETALS := ["bud/p1", "bud/p2", "bud/p3", "bud/p4"]
var _shed: Array[Transform3D] = []
var _curls: Array[Vector3] = []
var _hinges: Array[Vector3] = []
var _roots_start := Vector3.ZERO


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		# Take the petals out of the falling torso's space. Each will land
		# independently, without moving the joints in the exported rest pose.
		_hinges.clear()
		_shed.clear()
		_curls.clear()
		_roots_start = _skirt.rotation
		for j in 4:
			var wing := _petal(j)
			_hinges.append(wing.position)
			_shed.append(hips.transform * torso.transform * wing.transform)
			_curls.append(_outer(j).rotation)
	super(delta)
	if time <= 0.0 or dying:
		return
	hips.scale = Vector3.ONE
	var glide := clampf(move_blend, 0.0, 1.0)
	var calm := 1.0 - maxf(cast_env(), maxf(attack_kick, windup_blend))
	if stunned:
		calm = 0.0
	var tide := time * 1.85
	var breath := time * 1.28
	var ft := flourish_t()
	var show := flourish() * ease01(ft / 0.27) * ease01((0.98 - ft) / 0.32)
	var drift := sin(tide) * glide
	var float_at := Vector3(0.14 * drift, HIP + glide * (0.18 + 0.065 * cos(tide * 1.5)), 0)
	hips.position = hips.position.lerp(float_at, calm)
	hips.rotation = hips.rotation.lerp(Vector3(0, -0.18 * drift, 0.075 * drift), calm)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.29 * glide, 0, 0.08 * glide), calm)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.48 * glide, 0, -0.06 * glide), calm)
	leg_l.position.y *= 1.0 - calm
	leg_r.position.y *= 1.0 - calm
	torso.rotation = torso.rotation.lerp(Vector3(0.04 + 0.025 * sin(breath), 0.22 * show, -0.11 * show - 0.04 * drift), calm)
	head.rotation = head.rotation.lerp(Vector3(0.13 - 0.22 * show, 0.45 * show + 0.1 * sin(breath * 0.6), 0.12 * show), calm)
	# Hands cupped under the dew drop. Only the near arm opens with the blossom.
	_arm(arm_l, Vector3(-0.29, 0, 0.28 + 0.85 * show + 0.24 * glide), calm)
	_arm(arm_r, Vector3(-0.32, 0, -0.27 - 0.26 * glide), calm)
	_arm(_fore_l, Vector3(-1.47 + 0.62 * show, -0.39, -0.7), calm)
	_arm(_fore_r, Vector3(-1.51, 0.4, 0.67), calm)
	_ant_l.rotation = _ant_l.rotation.lerp(Vector3(0.21 * sin(breath) - 0.32 * glide, 0.19 * cos(breath), -0.17 * cos(breath)), calm)
	_ant_r.rotation = _ant_r.rotation.lerp(Vector3(0.21 * sin(breath - 0.65) - 0.32 * glide, -0.19 * cos(breath - 0.65), 0.17 * cos(breath - 0.65)), calm)
	_key.rotation.z += calm * (0.24 * sin(tide - 0.55) + 0.18 * drift)
	_skirt.rotation = Vector3(0.48 * glide - 0.65 * hips.rotation.x, 0, 0.2 * glide * sin(tide - 1.05))
	for j in 4:
		var s := 1.0 if j % 2 == 0 else -1.0
		var high := j < 2
		var lag := tide - 0.62 - 0.21 * j
		var flinch := clampf((ft - 0.51 - 0.055 * j) / 0.32, 0.0, 1.0)
		var shiver := sin(TAU * 1.6 * flinch) * sin(PI * flinch) * flourish()
		var spread := show if j == 0 else 0.0
		var fold := (0.57 if high else 0.77) + 0.088 * sin(breath - 0.41 * j) - 0.73 * spread
		fold += glide * (0.31 + 0.12 * sin(lag)) + 0.23 * shiver
		var tip := 0.16 * sin(breath - 0.65 - 0.42 * j) + 0.15 * glide * cos(lag) - 0.16 * spread
		var wing := _petal(j)
		var lift := 0.15 * spread + 0.13 * shiver + 0.095 * glide * cos(lag)
		wing.rotation = wing.rotation.lerp(Vector3(0, s * fold, s * lift + 0.13 * glide * sin(lag)), calm)
		_outer(j).rotation = Vector3(0, s * (tip * calm + 0.19 * sin(PI * cast_t()) * cast_env()), 0.21 * s * shiver)


func _petal(j: int) -> Node3D:
	return _wing_f[j] if j < 2 else _wing_h[j - 2]


func _outer(j: int) -> Node3D:
	return _tip_f[j] if j < 2 else _tip_h[j - 2]


func _recall_pose(w: float) -> void:
	if not props.has("bud"):
		return
	var bud: Node3D = props["bud"]
	bud.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		bud.position.y = 0.0
		bud.scale = Vector3.ONE
		return
	var t := recall_t
	var close := ease01((1.5 - recall_left) / 0.79)
	var sink := ease01((0.76 - recall_left) / 0.75)
	var hide_body := ease01((1.59 - recall_left) / 0.69)
	var progress := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	var bow := ease01((progress - 0.58) / 0.41)
	var cross := ease01((progress - 0.42) / 0.35)
	bud.position.y = -2.1 * sink
	bud.scale = Vector3.ONE * maxf(0.001, w * ease01(t / 0.32))
	for j in 4:
		var p: Node3D = props[PETALS[j]]
		var grow := ease01((t - 0.15 * (3 - j)) / 0.86)
		p.scale.y = maxf(0.001, grow)
		p.rotation.x = (0.56 + 0.22 * (1.0 - grow) + 0.04 * sin(t * 2.3 - j)) * (1.0 - close)
		var s := 1.0 if j % 2 == 0 else -1.0
		var fold := ease01((progress - 0.08 - j * 0.155) / 0.23)
		var wing := _petal(j)
		var tip := _outer(j)
		wing.rotation = wing.rotation.lerp(Vector3(0, s * (1.32 + 0.06 * j), -s * (0.46 if j < 2 else 0.1)), fold * w)
		tip.rotation = tip.rotation.lerp(Vector3(0, s * 0.58, -s * 0.43), fold * w)
	_arm(arm_l, Vector3(-0.64, 0, 0.18), w * cross)
	_arm(arm_r, Vector3(-0.84, 0, -0.16), w * cross)
	_arm(_fore_l, Vector3(-1.68, -0.54, -1.33), w * cross)
	_arm(_fore_r, Vector3(-1.55, 0.48, 1.38), w * cross)
	_mid_l.rotation.z = lerpf(_mid_l.rotation.z, -0.55, cross * w)
	_mid_r.rotation.z = lerpf(_mid_r.rotation.z, 0.55, cross * w)
	torso.rotation.x += 0.26 * bow * w
	head.rotation.x += 0.78 * bow * w
	_ant_l.rotation.z -= 0.38 * bow * w
	_ant_r.rotation.z += 0.38 * bow * w
	_skirt.rotation.x -= 0.24 * bow * w
	var size := 1.0 - w * (0.2 * bow + 0.799 * hide_body)
	hips.scale = Vector3.ONE * size
	hips.position.y *= size
	if fx != null:
		fx.visible = size > 0.12


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	scale = Vector3.ONE
	var kneel := ease01((d - 0.08) / 0.33)
	var fall := ease01((d - 0.35) / 0.42)
	var settle := ease01((d - 0.69) / 0.2)
	var cushion := sin(PI * ease01((d - 0.63) / 0.2))
	hips.scale = Vector3.ONE
	hips.position = Vector3(0, HIP - 0.44 * kneel - 0.36 * fall + 0.04 * cushion, 0.09 * fall)
	hips.rotation = Vector3(0.21 * kneel + 1.29 * fall, -0.17 * fall, 0)
	leg_l.rotation = Vector3(-0.69 * kneel + 0.50 * fall, 0, 0.16 * fall)
	leg_r.rotation = Vector3(-0.51 * kneel + 0.33 * fall, 0, -0.1 * fall)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	torso.rotation = Vector3(0.28 * kneel * (1.0 - fall), 0, 0)
	head.rotation = Vector3(0.45 * kneel - 0.72 * fall, 0.66 * settle, 0)
	arm_l.rotation = Vector3(-0.56 - 1.47 * fall, 0, 0.52 + 0.44 * fall)
	arm_r.rotation = Vector3(-0.45 - 1.26 * fall, 0, -0.58 - 0.41 * fall)
	_fore_l.rotation = Vector3(-0.85 + 0.46 * fall, 0, 0)
	_fore_r.rotation = Vector3(-1.18 + 0.67 * fall, 0, 0)
	_ant_l.rotation = Vector3(-0.38 * fall, 0, -0.51 * settle)
	_ant_r.rotation = Vector3(-0.38 * fall, 0, 0.51 * settle)
	_tail.rotation = Vector3.ZERO
	_key.rotation = Vector3(-1.2 * fall, 0, 0.32 * settle)
	_skirt.rotation = _roots_start.lerp(Vector3(-0.23 * fall, 0, 0.13 * fall), kneel)
	_crossfade(ease01(d / 0.26))

	# The narrow ribbons drop first, the two broad petals rock on the air.
	# Interpolate in model space so the torso can settle onto them.
	var local := (hips.transform * torso.transform).affine_inverse()
	for j in 4:
		var s := 1.0 if j % 2 == 0 else -1.0
		var high := j < 2
		var order := (j + 2) % 4
		var u := ease01((d - order * 0.081) / (0.29 + 0.025 * order))
		var float_out := sin(PI * u)
		var start := _shed[j]
		var at := Vector3(0.08 * s, 0.094 + 0.014 * j, 0.03 if high else -0.03)
		at = start.origin.lerp(at, u) + Vector3(0.22 * s, 0.04, 0.15 * sin(TAU * u)) * float_out
		var flat := Basis.from_euler(Vector3(PI * 0.5, 0.14 * s if high else -0.18 * s, 0))
		var basis_from := start.basis.orthonormalized()
		var turn := basis_from.slerp(flat, u) * Basis(Vector3.UP, 0.33 * s * sin(TAU * u) * float_out)
		_petal(j).transform = local * Transform3D(turn, at)
		_outer(j).rotation = _curls[j].lerp(Vector3(0, 0.06 * s, 0), u) + Vector3(0, 0.42 * s * float_out, 0)
	if props.has("sprout"):
		var sprout: Node3D = props["sprout"]
		var grow := ease01((d - 0.68) / 0.29)
		sprout.visible = grow > 0.0
		sprout.position = Vector3(0.94, 0, -0.19)
		sprout.scale = Vector3.ONE * maxf(0.001, grow + 0.13 * sin(PI * grow))
		sprout.rotation.z = -0.26 * sin(PI * grow)


func on_revive() -> void:
	for j in _hinges.size():
		_petal(j).position = _hinges[j]
		_petal(j).scale = Vector3.ONE
	_hinges.clear()
	super()
	if props.has("sprout"):
		props["sprout"].visible = false
