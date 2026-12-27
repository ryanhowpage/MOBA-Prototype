extends "res://entities/models/maser.gd"
## Electric Eel (Deep Space), a skin for Maser: a long-jawed eel mask over the
## sealed helmet, a wet dark skin with a yellow belly, a fin down the back and
## a long tail. The fork is an eel of its own: two long jaws with a spark
## between them.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins):
##   _jaw            the mask's lower jaw, in the head: rotation.x opens it (positive)
##   _fin[0..2]      the back fin's three parts from the neck down, one soft skin: rotation.y leans each to a side
##   _tail[0..4]     the tail, each a child of the one before: rotation.x lifts it (negative), rotation.y sways it
##   _prong_u, _prong_d   the fork's upper and lower jaw: rotation.x opens the upper one with a negative turn, the lower one with a positive turn; keep it under 0.2
## The base's _cape and _dish are empty here.

const GOLD := Color("FFD873")
const TAIL: Array[Vector3] = [Vector3(0, 1.0, -0.12), Vector3(0, 0.80, -0.34), Vector3(0, 0.55, -0.52), Vector3(0, 0.32, -0.70), Vector3(0, 0.24, -0.94)]
const FIN: Array[Vector3] = [Vector3(0, 0.56, -0.13), Vector3(0, 0.40, -0.13), Vector3(0, 0.24, -0.12)]

var _jaw: Node3D
var _fin: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _prong_u: Node3D
var _prong_d: Node3D


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, 0.07, -0.02), head)
	for at in FIN:
		_fin.append(pivot(at, torso))
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3(0, hip_height, 0)), _tail[i - 1] if i > 0 else hips))
	_prong_u = pivot(Vector3(0, 0.03, 0.34), _fork)
	_prong_d = pivot(Vector3(0, -0.03, 0.34), _fork)
	acts_recall = true
	step_scale = 0.88
	foot_lift = 0.12
	lean = 0.19


var _coil_start: Array[Vector3] = []
var _gape_start := 0.0


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_coil_start.clear()
		for joint in _tail:
			_coil_start.append(joint.rotation)
		_gape_start = _jaw.rotation.x
	if time > 0.0 and not dying:
		hips.scale = Vector3.ONE
	super(delta)
	if time <= 0.0 or dying:
		return
	var white := clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8)
	_rod_mat.emission = GOLD.lerp(Color.WHITE, white)
	_slit_mat.emission = GOLD
	var relaxed := 0.0 if stunned else 1.0 - maxf(maxf(cast_env(), ease01(_stock * 6.0)), maxf(ease01(windup_blend), ease01(attack_kick / 0.48)))
	var run := minf(stride_scale, 1.0)
	var breath := sin(time * 1.85)
	var look := sin(time * 1.21)
	var beat := flourish_t()
	var spark := flourish() * _pulse(beat, 0.29, 0.045, 0.062)
	var jolt := flourish() * _pulse(beat, 0.38, 0.075, 0.21)
	var hide := flourish() * smoothstep(0.36, 0.62, beat)
	var rest := relaxed * idle_weight()
	# Pull the chin in, peep over one shoulder, then recoil from the fork.
	hips.position.x += 0.048 * rest
	hips.position.y -= (0.032 + 0.028 * hide) * rest
	torso.rotation.x += (0.23 + 0.035 * breath - 0.52 * jolt + 0.18 * hide) * rest
	torso.rotation.y += (0.23 - 0.84 * hide) * rest
	torso.rotation.z += (0.12 + 0.22 * jolt) * rest
	head.rotation = head.rotation.lerp(Vector3(-0.13 + 0.08 * breath - 0.28 * jolt,
		0.28 + 0.54 * look * look * look + 0.65 * hide, -0.13 - 0.26 * jolt), rest)
	# The nose leads the turn. Leave the foot cycle tied to distance travelled.
	var swim := run * relaxed
	head.rotation.y += 0.24 * sin(gait_phase + 0.8) * swim
	torso.rotation.y += 0.23 * sin(gait_phase) * swim
	torso.rotation.z += 0.18 * cos(gait_phase - 0.3) * swim
	var carry := Vector3(-0.16, 0.29 + 0.035 * breath, 0.24).lerp(Vector3(-0.17, 0.38, 0.18), run)
	carry += Vector3(-0.09, -0.13, -0.14) * hide
	var turn := Vector3(0.34 - 0.22 * run - 0.54 * jolt, 0.32 - 0.04 * run - 2.43 * hide, 0.42 + 0.63 * hide)
	turn.y += 0.16 * sin(gait_phase - 0.6) * run
	_fork_at = _fork_at.lerp(carry, relaxed)
	_place_fork(_fork_at, _barrel_turn.lerp(turn, relaxed))
	_rod_mat.emission_energy_multiplier += 14.0 * spark
	_slit_mat.emission_energy_multiplier *= 1.0 - jolt
	_jaw.rotation.x = 0.09 + 0.075 * breath + 0.26 * jolt + 0.12 * cast_env()
	_spread(0.024 + 0.018 * breath + 0.14 * spark + 0.05 * windup_blend + 0.10 * charge)
	for i in _fin.size():
		_fin[i].rotation.y = 0.31 * sin(time * 3.3 - i) + 0.32 * run * sin(gait_phase - i) + 0.37 * jolt
	for i in _tail.size():
		var ripple := sin(time * 1.9 - i * 0.67)
		var coil := Vector3(0.015 + 0.025 * ripple, 0.67 + 0.08 * ripple, 0)
		var stream := Vector3(0.075, 0.37 * sin(gait_phase - 0.84 * i - 0.9), 0)
		_tail[i].rotation = coil.lerp(stream, run)
		_tail[i].rotation.x += 0.13 * jolt + 0.06 * attack_kick + 0.08 * cast_env()


func _pulse(t: float, peak: float, rise: float, fall: float) -> float:
	return smoothstep(peak - rise, peak, t) * (1.0 - smoothstep(peak, peak + fall, t))


func _spread(amount: float) -> void:
	_prong_d.rotation.x = minf(amount, 0.19)
	_prong_u.rotation.x = -_prong_d.rotation.x


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var cave := props.get("cave") as Node3D
	if cave == null:
		return
	var weed := props["cave/weed"] as Node3D
	var t := recall_t
	var back := smoothstep(0.75, 3.45, t)
	var tuck := smoothstep(1.35, 3.65, t)
	var blink := _pulse(recall_left, 0.92, 0.13, 0.10)
	var flash := _pulse(recall_left, 1.21, 0.15, 0.07)
	var gone := 1.0 - smoothstep(0.52, 0.94, recall_left)
	var show_cave := w * smoothstep(0.05, 0.8, t) * smoothstep(0.03, 0.54, recall_left)
	cave.visible = show_cave > 0.001
	cave.scale = Vector3.ONE * (maxf(0.002, show_cave) if cave.visible else 1.0)
	cave.position = Vector3(0, 0, -0.74) if cave.visible else Vector3.ZERO
	weed.rotation = Vector3(0.52 * _pulse(t, 2.7, 1.0, 1.2) + 0.11 * sin(t * 3.0), 0, 0.17 * sin(t * 2.4) + 0.33 * flash) * w
	hips.visible = gone * w < 0.98
	if fx != null:
		fx.visible = tuck * w < 0.94
	_fork.visible = tuck * w < 0.82
	hips.scale = Vector3.ONE
	if w <= 0.0:
		return
	# Check both shoulders, lead with the tail and shuffle under the arch.
	var check := _pulse(t, 0.4, 0.39, 0.46) - _pulse(t, 1.07, 0.35, 0.65)
	var step_back := sin(9.0 * t) * _pulse(t, 2.0, 1.35, 1.4)
	var peek := sin(2.8 * t)
	hips.position = hips.position.lerp(Vector3(0.08 * step_back + 0.058 * peek * tuck,
		hip_height - 0.67 * tuck + 0.04 * absf(step_back) - 0.21 * gone, -0.81 * back + 0.27 * tuck - 0.46 * gone), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.28 + 0.62 * tuck, -0.26 + 0.6 * check + 0.26 * tuck, 0.13 * step_back), w)
	head.rotation = head.rotation.lerp(Vector3(-0.25 - 1.08 * tuck + 0.36 * blink - 0.22 * flash, 0.92 * check + 0.48 * peek, 0.14 * peek), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.43 * step_back + 1.1 * tuck, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.43 * step_back + 1.1 * tuck, w)
	_place_fork(_fork.position.lerp(Vector3(-0.1, 0.25, 0.24), w), _barrel_turn.lerp(Vector3(0.22, 1.25, 0.6), w))
	hips.scale = Vector3.ONE * (1.0 - w * (0.46 * tuck + 0.52 * gone))
	for i in _tail.size():
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(0.13, 0.18 * sin(t * 3.2 - i), 0), w * smoothstep(0.3, 1.6, t))
	_jaw.rotation.x = lerpf(_jaw.rotation.x, (0.23 + 0.055 * peek + 0.32 * flash) * (1.0 - blink), w)
	_slit_mat.emission_energy_multiplier = lerpf(_slit_mat.emission_energy_multiplier, (5.0 + 48.0 * flash) * (1.0 - blink), w)


func _death_extra(d: float) -> void:
	# Catch the fork across the knees and follow it down, curled to one side.
	var sink := smoothstep(0.04, 0.59, d)
	var fold := smoothstep(0.17, 0.61, d)
	var land := _pulse(d, 0.73, 0.06, 0.12)
	var last := _pulse(d, 0.86, 0.045, 0.085)
	var shock := _discharge(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	hips.transform = _start_hips.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0, 0.19, -0.23)), sink)
	torso.rotation = _start_torso.basis.get_euler().lerp(Vector3(1.47, 0.48, -0.18), fold)
	torso.rotation.x += 0.065 * land - 0.12 * shock
	head.rotation = _start_head.basis.get_euler().lerp(Vector3(-0.35, 0.84, 0.28), fold)
	leg_l.rotation = _start_l.basis.get_euler().lerp(Vector3(1.5, -0.64, 0.1), sqrt(sink))
	leg_r.rotation = _start_r.basis.get_euler().lerp(Vector3(1.49, -0.22, -0.14), sqrt(sink))
	var chest := hips.transform * torso.transform
	var floor_fork := Transform3D(Basis(Vector3.UP, -1.23) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.15, 0.078, 0.34))
	var start := _start_hips * _start_torso * _start_fork
	start.basis = start.basis.orthonormalized()
	_fork.transform = chest.affine_inverse() * start.interpolate_with(floor_fork, smoothstep(0.08, 0.58, d))
	# Keep both handles reachable as the shoulders catch up with the fork.
	var reach := UPPER + FORE + SHOULDER_GIVE - 0.006
	for pass_index in 2:
		var front := _fork.transform * GRIP_L - arm_l.position
		_fork.position += front.limit_length(reach) - front
		var rear := _fork.transform * GRIP_R - arm_r.position
		_fork.position += rear.limit_length(reach) - rear
	hold_gun()
	var previous := Basis.IDENTITY
	for i in _tail.size():
		var wave := _discharge(d - 0.035 * (i + 1))
		var curl := smoothstep(0.045 + i * 0.045, 0.46 + i * 0.038, d)
		# Pitch each descending link level in model space before turning it.
		var pitch := 0.49 if i == 0 else (0.91 if i < 3 else (0.33 if i == 3 else 0.0))
		var flat := Basis(Vector3.UP, 1.38 + 0.72 * i) * Basis(Vector3.RIGHT, pitch)
		_tail[i].rotation = _coil_start[i].lerp((previous.inverse() * flat).get_euler(), curl)
		previous = flat
		_tail[i].rotation.y -= 0.28 * wave
	for i in _fin.size():
		_fin[i].rotation.y = 0.52 * _discharge(d - 0.023 * i) + 0.38 * fold
	_jaw.rotation.x = lerpf(_gape_start, 0.18, fold) + 0.21 * shock
	_spread(0.04 + 0.14 * last)
	mat_team.emission_energy_multiplier += 7.0 * _discharge(d - 0.09)
	_slit_mat.emission_energy_multiplier = 2.6 * (1.0 - sink) + 8.0 * shock
	_rod_mat.emission_energy_multiplier = _start_rod * (1.0 - sink) + 13.0 * last


func _discharge(t: float) -> float:
	return _pulse(t, 0.095, 0.085, 0.11) + 0.52 * _pulse(t, 0.345, 0.065, 0.1)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
