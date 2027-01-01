extends "res://entities/models/hawser.gd"
## Spider Rig, a skin for Hawser: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The eight cable legs on her back, top pair first, left (even) then right.
## Each is three joints: _legs8 at the root, _knees8 at the top of the arch and
## _tips8 where the foot starts. rotation.z curls one in (left: negative).
var _legs8: Array[Node3D] = []
var _knees8: Array[Node3D] = []
var _tips8: Array[Node3D] = []
var _abdomen: Node3D  ## The spider's body behind her. rotation.x lifts it (positive).
var _fang_l: Node3D  ## Jaws under the mask. rotation.z opens one (left: positive).
var _fang_r: Node3D

## Root, knee and ankle of each left leg.
const LEGS := [
	[Vector3(0.075, 0.655, -0.3), Vector3(0.3, 1.2, -0.36), Vector3(0.52, 1.1, -0.25)],
	[Vector3(0.095, 0.605, -0.32), Vector3(0.46, 1.02, -0.38), Vector3(0.8, 0.86, -0.26)],
	[Vector3(0.095, 0.545, -0.33), Vector3(0.52, 0.78, -0.4), Vector3(0.9, 0.54, -0.28)],
	[Vector3(0.08, 0.49, -0.32), Vector3(0.46, 0.54, -0.4), Vector3(0.8, 0.22, -0.3)],
]


func _build() -> void:
	super()
	for leg in LEGS:
		for s: float in [1.0, -1.0]:
			var flip := Vector3(s, 1, 1)
			var root := pivot(leg[0] * flip, torso)
			var knee := pivot((leg[1] - leg[0]) * flip, root)
			_legs8.append(root)
			_knees8.append(knee)
			_tips8.append(pivot((leg[2] - leg[1]) * flip, knee))
	_abdomen = pivot(Vector3(0, 0.44, -0.27), torso)
	_fang_l = pivot(Vector3(0.05, -0.06, 0.17), head)
	_fang_r = pivot(Vector3(-0.05, -0.06, 0.17), head)
	acts_recall = true
	stride = 0.64
	foot_lift = 0.068
	step_scale = 0.9
	motion_style({
		"breath_rate": 1.3, "breath": 0.32, "sway_rate": 0.78, "sway": 0.22,
		"fidget": "glance", "fidget_every": 7.2, "fidget_len": 1.8,
		"bounce": 0.12, "hip_roll": 0.21, "swagger": 0.49, "nod": 0.1,
		"atk_lean": 0.3, "atk_twist": 0.08, "atk_recoil": 0.2, "atk_follow": 3.4,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_rest_cables()
		return
	var flare := maxf(attack_kick, cast_env())
	var free := (1.0 - flare) * (1.0 - windup_blend) if not dying else 0.0
	var walk := move_blend * free
	var still := idle_weight() * free
	var listen := _flourish() * free
	var pluck := listen * sin(PI * ease01((flourish_t() - 0.12) / 0.39))
	var tick := time if not dying else 0.0
	hips.position.y += walk * (0.068 + 0.022 * cos(2.0 * gait_phase))
	leg_l.rotation.x *= 1.0 - 0.6 * walk
	leg_r.rotation.x *= 1.0 - 0.6 * walk
	torso.rotation.z *= 1.0 - 0.76 * walk
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.04, -0.15, -0.38), listen)
	_arm(arm_l, Vector3(-1.19, -0.95, 0.07), listen)
	arm_l.rotation.z += 0.58 * pluck
	head.rotation.z += 0.47 * (listen - pluck)
	head.rotation.y = lerpf(head.rotation.y, -0.52, listen)
	_direct_line(Vector3(-0.16 + 0.55 * pluck, -1, 0.16), still)
	_grapnel.rotation.y = tick * 2.3
	_abdomen.rotation = Vector3(0.073 * sin(tick * 1.1) + 0.21 * walk, 0.07 * gait_wave(), 0)
	_fang_l.rotation.z = 0.09 * sin(tick * 2.6) + 0.36 * flare + 0.19 * listen
	_fang_r.rotation.z = -_fang_l.rotation.z
	for i in 8:
		var s := 1.0 if i % 2 == 0 else -1.0
		var row := floori(i * 0.5)
		var wave := sin(tick * 1.3 + i * 1.1)
		var feel := sin(PI * clampf(fposmod(tick * 1.22 - (i * 3) % 8, 8.0), 0.0, 1.0))
		var tap := still * ease01(feel * 1.36)
		_legs8[i].basis = Basis(Vector3.BACK, s * (0.043 * wave + 0.1 * flare))
		_knees8[i].basis = Basis(Vector3.BACK, s * (0.065 * wave + 0.14 * flare))
		_tips8[i].basis = Basis(Vector3.BACK, s * (0.083 * wave - 0.1 * flare + 0.21 * pluck))
		if walk + tap > 0.0:
			var phase := gait_phase - row * 1.51 + (PI if s < 0 else 0.0)
			var lift := maxf(0.0, sin(phase)) * walk
			var z := 0.65 - 0.46 * row - 0.36 * cos(phase) * walk
			var toe := Vector3(s * (0.67 + 0.16 * sin(row) + 0.08 * lift), 0.013 + 0.24 * lift, z)
			_step_cable(i, s, toe, clampf(walk + tap, 0.0, 1.0))


# Extend the three cable sections along an arch. Each joint gets the
# relative basis so the extension of its parent is counted just once.
func _step_cable(i: int, s: float, toe: Vector3, weight: float) -> void:
	var frame := hips.transform * torso.transform
	var root := frame * _legs8[i].position
	var bend := Vector3(0.46 * s, 0.2, (toe.z + 0.3) * 0.16)
	var knee := root.lerp(toe, 0.33) + bend
	var ankle := root.lerp(toe, 0.63) + bend * 0.72
	_arch(i, s, root, knee, ankle, toe, weight)


func _arch(i: int, s: float, root: Vector3, knee: Vector3, ankle: Vector3, toe: Vector3, weight: float) -> void:
	var frame := hips.transform * torso.transform
	var needle := Vector3(0.08 * s, -0.38, 0.15)
	match i >> 1:
		1: needle = Vector3(0.12 * s, -0.44, 0.17)
		2: needle = Vector3(0.14 * s, -0.48, 0.18)
		3: needle = Vector3(0.12 * s, -0.5, 0.18)
	var a := _section(_knees8[i].position, knee - root)
	var b := _section(_tips8[i].position, ankle - knee)
	var c := _section(needle, toe - ankle)
	_legs8[i].basis = Transform3D(_legs8[i].basis, Vector3.ZERO).interpolate_with(Transform3D(frame.basis.inverse() * a, Vector3.ZERO), weight).basis
	_knees8[i].basis = Transform3D(_knees8[i].basis, Vector3.ZERO).interpolate_with(Transform3D(a.inverse() * b, Vector3.ZERO), weight).basis
	_tips8[i].basis = Transform3D(_tips8[i].basis, Vector3.ZERO).interpolate_with(Transform3D(b.inverse() * c, Vector3.ZERO), weight).basis


func _section(rest: Vector3, span: Vector3) -> Basis:
	return Basis(Quaternion(rest.normalized(), span.normalized())).scaled(Vector3.ONE * span.length() / rest.length())


func _silk(at: Vector3, length: float, width: float) -> void:
	var line: Node3D = props["thread/line"]
	props["thread"].visible = length > 0.001 and width > 0.001
	line.position = at + Vector3.UP * length
	line.scale = Vector3(width, maxf(0.001, length / 5.0), width)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or dying:
		return
	props["thread"].visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var shoot := ease01(t / 0.42)
	var pull := sin(PI * ease01((t - 0.76) / 0.82))
	var flip := ease01((t - 2.31) / 1.21)
	var climb := ease01((t - 3.3) / 0.55)
	var exit := ease01((1.5 - recall_left) / 1.5)
	var haul := sin((t - 3.3) * 4.8) * climb
	var height := 0.26 * pull + 0.45 * flip + climb * (0.075 * absf(haul) + 0.11 * (t - 3.3)) + 2.08 * exit
	hips.position = hips.position.lerp(Vector3(0, hip_height + height, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0, PI * flip), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.12 * pull, 0.14 * haul, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.49 * shoot + 0.76 * flip, 0, 0), w)
	_arm(arm_r, Vector3(-0.29 - 2.41 * shoot + 1.32 * pull + 2.02 * flip + 0.57 * haul, 0.38, -0.18), w)
	_arm(arm_l, Vector3(-0.4 - 2.16 * ease01((t - 0.42) / 0.39) + 0.83 * pull + 1.84 * flip - 0.57 * haul, -0.38, 0.18), w)
	_direct_line(Vector3(0.04, 1.0 - 2.0 * flip, 0.14), w)
	_set_line(lerpf(0.42, 0.16, w * shoot))
	var grip := hips.transform * torso.transform * arm_r.transform * hand_r.transform * _line.position
	var base := grip.lerp(Vector3(0, hip_height + height - 0.65, 0.27), ease01((t - 1.56) / 0.72))
	_silk(base, maxf(0.01, 5.0 - base.y) * ease01((t - 0.24) / 0.39), 1.32 * w)
	for i in 8:
		var fold := ease01((t - 1.37 - 0.129 * i) / 0.63)
		var work := climb * sin(4.8 * (t - 3.3) - i * 1.14)
		_curl(i, fold * w, work, flip)


func _curl(i: int, amount: float, work: float, flip: float) -> void:
	var s := 1.0 if i % 2 == 0 else -1.0
	var row := floori(i * 0.5)
	var frame := hips.transform * torso.transform
	var root := frame * _legs8[i].position
	var high := 0.9 - 0.22 * row
	var reach := flip * (0.63 + 0.16 * work)
	var knee := Vector3(s * (0.51 + 0.08 * sin(row)), high - 0.64 * reach, -0.18)
	var ankle := Vector3(s * (0.45 + 0.07 * work), high - 1.12 * reach, 0.26)
	var toe := Vector3(s * (0.16 - 0.135 * flip), high - 0.18 - 1.26 * reach, 0.17 + 0.12 * flip)
	_arch(i, s, root, frame * knee, frame * ankle, frame * toe, amount)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var drop := ease01((d - 0.11) / 0.22)
	var catch := sin(PI * clampf((d - 0.33) / 0.24, 0.0, 1.0))
	var spin := ease01((d - 0.31) / 0.42)
	var sink := ease01((d - 0.63) / 0.34)
	var slack := ease01((d - 0.86) / 0.13)
	var pitch := -0.88 * drop + 0.21 * catch - 0.68 * sink
	hips.position = Vector3(0, hip_height + 0.28 * sin(PI * clampf(d / 0.29, 0.0, 1.0)) - 0.22 * drop + 0.19 * catch, 0)
	hips.position.y = lerpf(hips.position.y, 0.37, sink)
	hips.rotation = Vector3(pitch, PI * spin, 0.12 * catch)
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3(0.34 * drop, 0, 0.19 * sink)
	leg_l.rotation = Vector3(-0.46 * drop + 0.51 * sink, 0, 0.19 * drop)
	leg_r.rotation = Vector3(-0.23 * drop + 0.27 * sink, 0, -0.24 * drop)
	arm_l.rotation = Vector3(-0.52 * drop, 0, 0.69 * drop + 0.29 * sink)
	arm_r.rotation = Vector3(-2.86 * drop + 2.71 * sink, 0, -0.35 * drop)
	for i in 8:
		_curl(i, ease01((d - 0.059 * (i >> 1)) / 0.27), 0.0, 0.0)
	var wrist := hips.transform * torso.transform * arm_r.transform * hand_r.transform * _line.position
	_direct_line(Vector3(0, 1, 0.01), drop)
	_set_line(lerpf(0.42, 0.14, drop))
	_silk(wrist, 5.0 - wrist.y, 1.36 * ease01(d / 0.12) * (1.0 - slack))
	_anchor.visible = false


func on_revive() -> void:
	super()
	props["thread"].visible = false


# The baked mesh includes the original phase offsets at time zero.
func _rest_cables() -> void:
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var flare := maxf(attack_kick, cast)
	for i in _legs8.size():
		var s := 1.0 if i % 2 == 0 else -1.0
		var wave := sin(time * 1.3 + i * 1.1)
		var walk := sin(time * 9.0 + i * 1.7) * move_blend
		_legs8[i].rotation = Vector3(0.05 * walk, 0, s * (0.035 * wave + 0.1 * flare))
		_knees8[i].rotation = Vector3(0.06 * walk, 0, s * (0.04 * wave + 0.07 * walk + 0.14 * flare))
		# Now and then one foot taps the air, feeling for the line.
		var tap := pow(maxf(sin(time * 0.9 + i * 2.3), 0.0), 20.0) * absf(sin(time * 11.0))
		_tips8[i].rotation = Vector3(0, 0, s * (0.06 * wave + 0.1 * walk + 0.25 * tap - 0.1 * flare))
	_abdomen.rotation = Vector3(0.05 * sin(time * 1.1) - 0.1 * move_blend, 0.05 * sin(time * 0.7), 0)
	var chew := 0.5 + 0.5 * sin(time * 2.6)
	_fang_l.rotation.z = 0.1 * chew + 0.35 * flare
	_fang_r.rotation.z = -0.1 * chew - 0.35 * flare
