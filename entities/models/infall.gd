extends ChampionModel
## Infall, Mage (Ouros): a diver who fell toward a black hole and climbed back
## stretched. From the chest up she is a person in a heavy black pressure suit
## with a round, closed helmet, one narrow orange window and two air tanks.
## Below the ribs her body is drawn out into a long twisting cone that never
## quite touches the ground. A tilted disc of hot gas (infall_disc.gdshader)
## turns round her waist with bits of dark rock in it, and the cut end of a
## steel cable trails from her back.
##
## She hovers, so she has no legs and no humanoid() joints: `_body` carries
## everything, `_tail` is the cone in four links and `_cable` the cable in
## three. Arms have their own elbows (`_fore_l`, `_fore_r`).
## Idle: a slow bob, one palm resting on the gas, the disc always turning.
## Attack: hauls the right arm back and rakes a handful of gas across.
## Each spell has its own pose:
##   Q Tear Off: the right arm drags a strip of the disc from behind her hip
##               across the front; the disc shows the gap for a moment.
##   W Slow Clock: both hands snap up beside the helmet and she freezes; while
##                 it lasts, the disc, the rocks and the cable crawl.
##   E Drop In: she tips over and falls head first, the cone streaming behind.
##   R Point Of No Return: both arms rise and the disc spreads wide.
## Death: the disc is swallowed, the rocks drop, the cone folds and she comes
## down on her back.

const WAIST := 1.02
const SHOULDER := Vector3(0.262, 0.45, 0.0)
const TILT := Vector3(-0.244, 0.0, 0.175)
const TAIL_Y := [1.0, 0.78, 0.54, 0.30]
const CABLE_AT := [Vector3(0, 1.24, -0.27), Vector3(0.03, 0.90, -0.55), Vector3(-0.09, 0.60, -0.655)]
## Gas radii at rest (m): the inner edge and where it fades out.
const DISC_IN := 0.33
const DISC_OUT := 0.76
## The default look's gas (deep, middle, hot) and window, then Blue Shift's.
const HOT := [Color("a23c06"), Color("ff9a1e"), Color("ffe8b0"), Color("ffa22e")]
const BLUE := [Color("2f63b8"), Color("8fc6ff"), Color("f2faff"), Color("2f7dff")]

var _body: Node3D
var _fore_l: Node3D
var _fore_r: Node3D
## The tilted carrier of the disc, and what turns with it (the rocks).
var _disc: Node3D
var _rocks: Node3D
var _gas: MeshInstance3D
var _gas_mat: ShaderMaterial
var _tail: Array[Node3D] = []
var _cable: Array[Node3D] = []
var _window_mat: StandardMaterial3D
var _strand_mat: StandardMaterial3D
## How far the disc has turned, and how fast it is turning (1 is normal).
var _turn := 0.0
var _pace := 1.0
## Seconds of Slow Clock left and of Point Of No Return left, read from the kit.
var _slow := 0.0
var _wide := 0.0

static var _ring_mesh: ArrayMesh


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "infall"
	hip_height = WAIST
	motion_style({
		"breath_rate": 1.15, "breath": 0.8, "sway_rate": 0.7, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 9.4, "fidget_len": 2.3,
		"swagger": 0.8, "nod": 0.0,
		"atk_lean": 0.35, "atk_twist": 0.3, "atk_recoil": 0.0, "atk_follow": 2.9,
		"cast_snap": 1.9, "cast_accent": "dip", "cast_amp": 0.35,
	})
	var look: Array = BLUE if skin_id == "infall_blue_shift" else HOT
	_window_mat = DarkRelay.glow_mat(look[3], 2.0)
	_strand_mat = DarkRelay.glow_mat(look[1], 1.5)
	_body = pivot(Vector3(0, WAIST, 0))
	motion_body = _body
	# The suit: bellows waist, corselet, tanks.
	torso = pivot(Vector3.ZERO, _body)
	part(cyl(0.2, 0.17, 0.42, 14), mat_hull, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3(1, 1, 0.8), torso)
	part(cyl(0.19, 0.25, 0.2, 14), mat_hull, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1, 1, 0.78), torso)
	part(torus(0.15, 0.2, 18), mat_trim, Vector3(0, 0.54, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.035, 8), mat_team, Vector3(0, 0.41, 0.21), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(cyl(0.062, 0.062, 0.34, 10), mat_hull, Vector3(0.075 * s, 0.34, -0.215), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.06, 0.04, 0.02), mat_team, Vector3(0, 0.34, -0.285), Vector3.ZERO, Vector3.ONE, torso)
	# The helmet.
	head = pivot(Vector3(0, 0.70, 0.01), torso)
	part(sphere(0.186, 18), mat_hull, Vector3(0, 0.055, -0.01), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.07, 0.06), _window_mat, Vector3(0, 0.065, 0.15), Vector3.ZERO, Vector3.ONE, head)
	# Arms with elbows.
	for s in [-1.0, 1.0]:
		var arm := pivot(Vector3(SHOULDER.x * s, SHOULDER.y, 0), torso)
		part(cyl(0.085, 0.07, 0.31, 10), mat_hull, Vector3(0, -0.155, 0), Vector3.ZERO, Vector3.ONE, arm)
		var fore := pivot(Vector3(0, -0.31, 0), arm)
		part(cyl(0.07, 0.062, 0.29, 10), mat_hull, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, fore)
		var hand := pivot(Vector3(0, -0.31, 0), fore)
		part(sphere(0.06, 8), mat_trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, hand)
		if s > 0.0:
			arm_l = arm
			_fore_l = fore
			hand_l = hand
		else:
			arm_r = arm
			_fore_r = fore
			hand_r = hand
	# The drawn-out cone, in four links.
	var up: Node3D = _body
	var y0 := WAIST
	for i in 4:
		var link := pivot(Vector3(0, TAIL_Y[i] - y0, 0), up)
		var low: float = TAIL_Y[i + 1] if i < 3 else 0.08
		var r0 := 0.2 * pow(1.0 - (1.0 - TAIL_Y[i]) / 0.94, 1.25) + 0.015
		var r1 := 0.2 * pow(maxf(1.0 - (1.0 - low) / 0.94, 0.0), 1.25) + 0.012
		part(cyl(r0, r1, TAIL_Y[i] - low, 12), mat_hull if i < 2 else mat_trim, Vector3(0, (low - TAIL_Y[i]) * 0.5, 0), Vector3.ZERO, Vector3.ONE, link)
		_tail.append(link)
		up = link
		y0 = TAIL_Y[i]
	part(torus(0.05, 0.07, 12), _strand_mat, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _tail[2])
	# The cut cable, in three links.
	up = torso
	var at := Vector3(0, WAIST, 0)
	for i in 3:
		var link := pivot(CABLE_AT[i] - at, up)
		var to: Vector3 = CABLE_AT[i + 1] if i < 2 else Vector3(-0.04, 0.36, -0.74)
		part(cyl(0.016, 0.016, (to - CABLE_AT[i]).length(), 6), mat_trim, (to - CABLE_AT[i]) * 0.5, Vector3.ZERO, Vector3.ONE, link)
		_cable.append(link)
		up = link
		at = CABLE_AT[i]
	# The disc: gas drawn by its own shader, and the rocks that ride in it.
	_disc = pivot(Vector3.ZERO, _body)
	_disc.rotation = TILT
	_rocks = pivot(Vector3.ZERO, _disc)
	for i in 5:
		var a := TAU * i / 5.0
		part(box(0.04, 0.03, 0.035), mat_trim, Vector3(cos(a) * 0.58, 0, sin(a) * 0.58), Vector3(20 * i, 40 * i, 0), Vector3.ONE, _rocks)
	_gas_mat = ShaderMaterial.new()
	_gas_mat.shader = preload("res://visuals/shaders/infall_disc.gdshader")
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], look[i])
	_gas = part(_ring(), null, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _disc)
	_gas.material_override = _gas_mat
	_gas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The flat ring the gas is drawn on (see infall_disc.gdshader), shared.
static func _ring() -> ArrayMesh:
	if _ring_mesh != null:
		return _ring_mesh
	const N := 72
	const BANDS := 3
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in N + 1:
		var a := TAU * i / N
		for j in BANDS + 1:
			var t := float(j) / BANDS
			var r := lerpf(DISC_IN, DISC_OUT, t)
			v.append(Vector3(sin(a) * r, 0, cos(a) * r))
			n.append(Vector3.UP)
			uv.append(Vector2(float(i) / N, t))
	for i in N:
		for j in BANDS:
			var a := i * (BANDS + 1) + j
			var b := a + BANDS + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	_ring_mesh = ArrayMesh.new()
	_ring_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _ring_mesh


func on_revive() -> void:
	super.on_revive()
	_pace = 1.0


## Aims arm `side` (1 left, -1 right): the shoulder's and elbow's turn.
func _limb(side: float, shoulder: Vector3, elbow: Vector3, w: float) -> void:
	var a := arm_l if side > 0.0 else arm_r
	var f := _fore_l if side > 0.0 else _fore_r
	a.rotation = a.rotation.lerp(shoulder, clampf(w, 0.0, 1.0))
	f.rotation = f.rotation.lerp(elbow, clampf(w, 0.0, 1.0))


# Keep a pose only at a cut. The rest of the transition is evaluated
# against that fixed pose, including when death interrupts a lunge.
var _joints: Array[Node3D] = []
var _from: Array[Transform3D] = []
var _stone_start := Transform3D.IDENTITY
var _last_cast := ""
var _cut := false
var _drift := 0.0
var _still := 1.0
var _drag := 0.0
var _tow := 0.0
var _clock_hold := 0.0
var _ring_hold := 0.0


func _capture_pose() -> void:
	if _joints.is_empty():
		_joints.assign([_body, torso, head, arm_l, arm_r, _fore_l, _fore_r, hand_l, hand_r, _disc])
		_joints.append_array(_tail)
		_joints.append_array(_cable)
		_from.resize(_joints.size())
	for i in _joints.size():
		_from[i] = _joints[i].transform


func _blend_pose(weight: float) -> void:
	if weight < 1.0:
		for i in _joints.size():
			_joints[i].transform = _from[i].interpolate_with(_joints[i].transform, weight)


func _pose(delta: float) -> void:
	_read_kit()
	if dying:
		if death_t == 0.0:
			_capture_pose()
			_stone_start = _body.transform * _disc.transform * _rocks.transform
		return
	if time == 0.0 or delta == 0.0:
		_drag = 0.0
		_tow = 0.0
		_drift = 0.0
		_clock_hold = 0.0
		_ring_hold = 0.0
		_last_cast = ""
		_cut = false
	if cast_pulse > 0.0 and cast_key != _last_cast:
		_cut = _last_cast != ""
		if _cut:
			_capture_pose()
	_last_cast = cast_key if cast_pulse > 0.0 else ""
	_clock_hold = move_toward(_clock_hold, _slow, delta * 5.0)
	_ring_hold = move_toward(_ring_hold, _wide, delta * 3.4)
	# A stun drops the idle weight at once. Let her settle into it.
	_still = move_toward(_still, idle_weight(), delta * 7.0) if delta > 0.0 and time > 0.0 else idle_weight()
	var still := _still
	var sc := minf(stride_scale, 1.0)
	var t := cast_t()
	var w := cast_env() if cast_pulse > 0.0 and not dying else 0.0
	var clock := ease01(_clock_hold)
	var ring := ease01(_ring_hold)
	var drift_delta := delta * (1.0 - 0.88 * clock)
	_drift += drift_delta
	_drag = lerpf(_drag, move_blend, 1.0 - exp(-drift_delta * 8.5))
	_tow = lerpf(_tow, _drag, 1.0 - exp(-drift_delta * 6.0))
	# Everything loose on her crawls while Slow Clock runs.
	var pace := lerpf(1.0, 0.12, clock) + 0.5 * move_blend + 1.4 * attack_kick
	if w > 0.0 and cast_key == "Q":
		pace += 5.0 * w
	if w > 0.0 and cast_key == "R" or _wide > 0.0:
		pace += 1.2 * (1.0 - clock)
	pace *= 1.0 - 0.8 * clock
	_pace = lerpf(_pace, pace, 1.0 - exp(-delta * 9.0))
	_turn = fposmod(_turn + delta * 1.5 * _pace, TAU * 100.0)
	var beat := _drift * 1.6
	var bob := sin(beat) * still
	# Hovering: she leans into the way she moves and the cone trails after.
	_body.position = Vector3(0, WAIST + 0.03 + 0.03 * bob * (1.0 - 0.8 * clock) - 0.02 * sc, 0.0)
	_body.rotation = Vector3(0.20 * move_blend, 0, 0.02 * sin(time * 0.8) * still)
	torso.rotation = Vector3(0.05 * move_blend + 0.02 * bob, 0.05 * still * sin(time * 0.55), 0)
	head.rotation = Vector3(-0.16 * move_blend, 0.16 * still * sin(time * 0.55 + 0.6) * (1.0 - clock), 0)
	var tail_x := 0.30 * move_blend
	var tail_z := 0.0
	var tail_sway := 0.055 * (still + sc) * (1.0 - 0.9 * clock)
	var disc_tilt := TILT + Vector3(0.05 * sin(time * 0.9), 0, 0.04 * cos(time * 0.7)) * (1.0 - clock) * (1.0 if time > 0.0 else 0.0)
	var disc_size := 1.0 + 0.02 * sin(time * 2.3)
	var disc_y := 0.0
	var power := 1.0 + 0.6 * attack_kick + 0.35 * windup_blend
	var gap := 0.0
	var gap_at := 0.0
	var glow := 1.5
	var cable_x := 0.45 * move_blend
	var cable_z := 0.0
	# One palm rests on the gas, the other is held up in front.
	arm_l.rotation = Vector3(-0.10 + 0.04 * bob + 0.30 * move_blend, 0, 0.62)
	_fore_l.rotation = Vector3(-0.95 - 0.05 * bob + 0.35 * move_blend, 0, -0.35)
	arm_r.rotation = Vector3(-0.45 + 0.05 * bob + 0.55 * move_blend, 0, -0.50)
	_fore_r.rotation = Vector3(-1.15 + 0.06 * bob + 0.35 * move_blend, 0, 0.30)
	hand_l.rotation = Vector3(0.35, 0, 0)
	hand_r.rotation = Vector3(0.25, 0, 0)
	if time > 0.0:
		var look := flourish() * (1.0 - clock) * (1.0 - ring)
		var bank := sin(beat * 1.24) * _drag
		var curl := sin(beat * 0.68)
		var wake := 1.0 - 0.8 * clock
		torso.rotation.y = 0.05 * still * sin(beat * 0.34)
		_body.position.x = 0.045 * curl * still + 0.12 * bank
		_body.position.y += 0.045 * bob + 0.048 * sin(beat * 1.45) * _drag - 0.042 * look
		_body.rotation = Vector3(0.40 * move_blend * wake, -0.16 * bank, -0.16 * bank + 0.048 * curl * still)
		torso.rotation += Vector3(0.24, 0.42, -0.16) * look
		head.rotation = Vector3(0.08 * bob - 0.36 * move_blend * wake, 0.32 * sin(beat * 0.39) * still, 0.05 * curl)
		head.rotation += Vector3(0.62, 0.21, 0.28) * ease01(look * 1.5)
		arm_l.rotation += Vector3(-0.15 * look, 0.0, 0.12 * curl + 0.33 * _drag)
		_fore_l.rotation.x -= 0.48 * look
		arm_r.rotation += Vector3(-0.55 * look, 0.16 * look, -0.45 * look - 0.18 * _tow)
		disc_tilt = TILT + Vector3(0.08 * sin(beat * 0.56) - 0.16 * _drag, 0, 0.085 * cos(beat * 0.44) + 0.21 * look) * ease01(time / 0.32)
		disc_size = 1.0 + 0.024 * sin(beat * 1.42)
		tail_x = 0.64 * _drag - 1.04 * (_tow - _drag)
		tail_z = 0.30 * curl * still + 0.36 * bank
		cable_x = 0.65 * _tow - 0.45 * (_drag - _tow) + 0.12 * sin(beat - 0.8) * ease01(time / 0.32)
		cable_z = -0.16 * cos(beat - 0.9) * _tow
		tail_sway = 0.17 * (1.0 - 0.42 * _drag) * ease01(time / 0.32)
	# The held forms survive the cast pulse. Give a new action both hands.
	var hold := (1.0 - maxf(attack_kick, windup_blend)) * (1.0 - w * ease01(t / 0.16))
	var open := ring * hold
	var suspended := clock * hold
	if open > 0.0:
		var tide := sin(beat * 1.3)
		_limb(1.0, Vector3(-1.82 + 0.24 * tide, 0, 1.22), Vector3(-0.78, 0, 0.24), open)
		_limb(-1.0, Vector3(-1.82 - 0.24 * tide, 0, -1.22), Vector3(-0.78, 0, -0.24), open)
		_body.position.y += (0.14 + 0.05 * tide) * open
		_body.rotation.z += 0.11 * tide * open
		disc_tilt = disc_tilt.lerp(Vector3(-0.14, 0, -0.14 * tide), open)
		disc_size += (0.49 + 0.055 * tide) * open
		head.rotation.x -= 0.24 * open
	if suspended > 0.0:
		_limb(1.0, Vector3(-1.38, 0, 0.97), Vector3(-1.98, 0, -0.06), suspended)
		_limb(-1.0, Vector3(-1.38, 0, -0.97), Vector3(-1.98, 0, 0.06), suspended)
		_body.position.y += 0.10 * suspended
		disc_tilt = disc_tilt.lerp(Vector3(-0.05, 0, 0.02), suspended)
	# Attack: the arm goes back into the gas, then rakes it across.
	var kick := attack_kick
	var free := 1.0 - ease01(t / 0.16) * w
	var wind := ease01(windup_blend) * (1.0 - ease01(kick / 0.32)) * free
	var hit := ease01(kick / 0.74) * free
	var sweep := ease01((1.0 - kick) / 0.57)
	var rake := ease01((kick - 0.36) / 0.49) * free
	_limb(-1.0, Vector3(0.86, 0.12, -0.94), Vector3(-0.86, 0, 0.23), wind)
	_limb(-1.0, Vector3(-1.21, -0.12 + 0.74 * sweep, 0.20), Vector3(-0.16 - 0.46 * sweep, 0, 0.06), hit)
	_limb(1.0, Vector3(-0.96, 0, 0.32), Vector3(-1.34, 0, -0.35), wind)
	_limb(1.0, Vector3(0.68, 0, 1.04), Vector3(-0.42, 0, 0), hit)
	torso.rotation.y += -0.76 * wind + (0.36 + 0.72 * sweep) * hit
	torso.rotation.x += 0.38 * hit - 0.08 * wind
	head.rotation.y -= 0.64 * torso.rotation.y
	head.rotation.x -= 0.24 * hit
	_body.position.z += (-0.09 * wind + 0.39 * hit) * (1.0 - move_blend)
	_body.position.y += 0.065 * wind - 0.048 * hit
	disc_tilt += Vector3(0.18, 0, -0.46) * wind + Vector3(0.20, 0, 0.38) * hit
	tail_x += -0.21 * wind + 0.46 * hit
	tail_z += -0.24 * wind + 0.32 * hit
	cable_x += 0.44 * hit
	if w > 0.0:
		match cast_key:
			"Q":
				# Tear Off: from behind the right hip, low through the gas and
				# out across the front, the whole body unwinding after it.
				var reach := ease01(t / 0.10)
				var rip := ease01((t - 0.065) / 0.16)
				var unwind := ease01((t - 0.12) / 0.31)
				_limb(-1.0, Vector3(lerpf(0.87, -1.38, rip), lerpf(0.15, 0.51, rip), lerpf(-0.94, 0.44, rip)),
						Vector3(lerpf(-0.55, -0.22, rip), 0, 0), reach * w)
				_limb(1.0, Vector3(0.55, 0, 0.95), Vector3(-0.45, 0, 0), reach * w)
				torso.rotation.y += lerpf(-0.83, 1.12, unwind) * reach * w
				torso.rotation.x += 0.32 * rip * w
				_body.rotation.z += (0.23 - 0.51 * unwind) * reach * w
				_body.position.x += (-0.13 + 0.32 * unwind) * reach * w
				head.rotation.y -= lerpf(-0.48, 0.67, unwind) * reach * w
				_body.position.y -= 0.06 * reach * w
				disc_tilt += Vector3(0.26 * rip, 0, lerpf(-0.42, 0.34, rip)) * reach * w
				tail_z += lerpf(0.24, -0.52, unwind) * reach * w
				gap = ease01((t - 0.12) / 0.12) * (1.0 - ease01((t - 0.55) / 0.45))
				gap_at = lerpf(-1.9, 1.1, rip)
				power += 1.1 * w
				glow += 1.6 * w
				hand_r.rotation = Vector3(-0.35, 0, 0) * w
			"W":
				# Slow Clock: hands snap up and stop dead, with not a tremble.
				var snap := ease01(t / 0.16)
				_limb(1.0, Vector3(-1.45, 0, 0.92), Vector3(-2.22, 0, -0.14), snap * w)
				_limb(-1.0, Vector3(-1.45, 0, -0.92), Vector3(-2.22, 0, 0.14), snap * w)
				hand_l.rotation = Vector3(-0.5, 0, 0) * snap * w
				hand_r.rotation = Vector3(-0.5, 0, 0) * snap * w
				torso.rotation.x -= 0.10 * snap * w
				head.rotation.x += 0.20 * snap * w
				_body.position.y += 0.10 * snap * w
				disc_tilt = disc_tilt.lerp(Vector3.ZERO, snap * w)
				disc_size -= 0.10 * snap * w
				glow += 0.6 * w
			"E":
				# Drop In: she tips over and falls head first, then swings
				# upright as she lands.
				var tip := ease01(t / 0.20) * (1.0 - ease01((t - 0.47) / 0.36))
				var land := ease01((t - 0.62) / 0.12) * (1.0 - ease01((t - 0.76) / 0.24))
				_body.rotation.x += (1.38 + 0.29 * ease01(t / 0.55)) * tip - 0.24 * land
				_body.position.y += (0.24 - 0.38 * ease01(t / 0.60)) * tip - 0.08 * land
				_body.position.z += 0.30 * tip * (1.0 - move_blend)
				_body.rotation.z -= 0.22 * tip
				_limb(1.0, Vector3(-2.55, 0, 0.35), Vector3(-0.30, 0, 0), tip)
				_limb(-1.0, Vector3(-2.55, 0, -0.35), Vector3(-0.30, 0, 0), tip)
				_limb(1.0, Vector3(-0.35, 0, 1.15), Vector3(-0.55, 0, 0), land)
				_limb(-1.0, Vector3(-0.35, 0, -1.15), Vector3(-0.55, 0, 0), land)
				head.rotation.x -= 0.62 * tip
				tail_x += 0.08 * tip - 0.68 * land
				disc_tilt = disc_tilt.lerp(Vector3(-0.55, 0, 0), tip)
				disc_size -= 0.18 * tip
				disc_size += 0.28 * land
				cable_x += -0.28 * tip - 0.45 * land
				power += 0.5 * tip + 0.9 * land
				glow += 1.2 * tip
			"R":
				# Point Of No Return: a slow gather, then both arms go up and
				# the disc spreads flat and wide.
				var gather := ease01(t / 0.18) * (1.0 - ease01((t - 0.20) / 0.16))
				var rise := ease01((t - 0.06) / 0.34)
				var spread := ease01((t - 0.035) / 0.17) * w
				_limb(1.0, Vector3(-0.85, 0, -0.35), Vector3(-1.45, 0, -0.2), gather)
				_limb(-1.0, Vector3(-0.85, 0, 0.35), Vector3(-1.45, 0, 0.2), gather)
				_limb(1.0, Vector3(-2.77, 0, 0.95 - 0.46 * rise), Vector3(-0.28, 0, 0), rise * w)
				_limb(-1.0, Vector3(-2.77, 0, -0.95 + 0.46 * rise), Vector3(-0.28, 0, 0), rise * w)
				torso.rotation.x += 0.30 * gather - 0.20 * rise * w
				head.rotation.x += 0.25 * gather - 0.30 * rise * w
				_body.position.y += -0.12 * gather + 0.22 * rise * w
				disc_tilt = disc_tilt.lerp(Vector3.ZERO, rise * w)
				disc_size += -0.14 * gather + 0.90 * spread
				power += 1.0 * rise * w
				glow += 1.8 * rise * w
				tail_x -= 0.10 * rise * w
	if ring > 0.0:
		disc_size += 0.12 * ring
		power += 0.35 * ring
	if stunned:
		head.rotation += Vector3(0.24, 0, sin(time * 6.0) * 0.10)
		torso.rotation.x += 0.10
		disc_tilt.z += 0.18 * sin(time * 5.0)
	# The leading rim is her weapon. Draw the carrier out around the
	# trailing edge so the gas still passes through her palm on contact.
	_disc.position = Vector3(0, disc_y, 0)
	if rake > 0.0:
		var arc := 0.68 * sweep
		disc_tilt = disc_tilt.lerp(Vector3(-_body.rotation.x - 0.035, arc, 0.06), rake)
		_disc.position += Vector3(sin(arc), 0, cos(arc)) * (1.16 * rake)

	_disc.rotation = disc_tilt
	_disc.scale = Vector3.ONE * maxf(disc_size, 0.01)
	_disc.scale.z += 1.61 * rake
	_rocks.transform = Transform3D(Basis(Vector3.UP, _turn), Vector3.ZERO)
	_gas_mat.set_shader_parameter("turn", _turn)
	_gas_mat.set_shader_parameter("power", power)
	_gas_mat.set_shader_parameter("gap", gap)
	_gas_mat.set_shader_parameter("gap_at", gap_at)
	_window_mat.emission_energy_multiplier = 2.0 + 0.8 * windup_blend + 1.2 * w
	_strand_mat.emission_energy_multiplier = glow
	# Each link of the cone and the cable follows a little later than the last.
	for i in 4:
		var lag := beat * 0.9 - i * 0.75
		var run := beat * 1.24 - i * 0.7
		_tail[i].rotation = Vector3(tail_x * (0.55 if i == 0 else 0.4) + tail_sway * (0.6 * cos(lag) if time > 0.0 else 0.0),
				0, tail_z * 0.4 + tail_sway * (sin(lag) * still + sin(run) * sc if time > 0.0 else 0.0))
	for i in 3:
		var lag := beat * 0.7 - i * 0.9
		var loose := ease01(time / 0.32) if time > 0.0 else 0.0
		_cable[i].rotation = Vector3(cable_x * (0.7 if i == 0 else 0.35) + 0.05 * sin(lag) * loose,
				0, cable_z + (0.15 * cos(lag) + 0.14 * sin(beat * 1.24 - 0.5 * i) * _tow) * loose)
	if _cut and cast_pulse > 0.0:
		_blend_pose(ease01(t / 0.18))


## Seconds left of the two timed abilities (0 on a model with no Voyager).
func _read_kit() -> void:
	_slow = 0.0
	_wide = 0.0
	var c = get_parent()
	if dying or not c is Champion or not c.kit is InfallKit:
		return
	_slow = 1.0 if c.kit.clock_left > 0.0 else 0.0
	for z in KitZone.active:
		if z is InfallRing and z.caster == c and z.left > 0.0:
			_wide = 1.0


func _death_pose(_d: float) -> void:
	pass


## The black hole takes the disc back: it is pulled in and goes out, the rocks
## drop, the cone folds under her and she comes down on her back.
func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var seize := ease01(d / 0.14) * (1.0 - ease01((d - 0.16) / 0.20))
	var sink := ease01((d - 0.10) / 0.34)
	var fall := ease01((d - 0.28) / 0.34)
	var bounce := sin(PI * clampf((d - 0.62) / 0.14, 0.0, 1.0))
	var gone := ease01((d - 0.06) / 0.34)
	_body.position = Vector3(0, lerpf(WAIST + 0.03, 0.255, minf(sink * 0.45 + fall * 0.55, 1.0)) + 0.045 * bounce + 0.06 * seize, 0.30 * fall)
	_body.rotation = Vector3(0.22 * seize - 1.50 * fall + 0.05 * bounce, 0.18 * fall * death_side, 0)
	torso.rotation = Vector3(0.22 * seize - 0.02 * fall, 0, 0)
	head.rotation = Vector3(0.35 * seize - 0.05 * fall, 0.42 * fall * death_side, 0)
	arm_l.rotation = Vector3(-0.6, 0, 0.5).lerp(Vector3(-1.5, 0, 0.9), seize).lerp(Vector3(0.26, 0, 1.12), fall)
	arm_r.rotation = Vector3(-0.6, 0, -0.5).lerp(Vector3(-1.5, 0, -0.9), seize).lerp(Vector3(0.26, 0, -0.80), fall)
	_fore_l.rotation = Vector3(-1.0, 0, 0).lerp(Vector3(-0.16, 0, 0.25), fall)
	_fore_r.rotation = Vector3(-1.0, 0, 0).lerp(Vector3(-0.16, 0, -0.35), fall)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	# The cone buckles, then lies out along the floor in a slack curl.
	for i in 4:
		var buckle := sin(PI * clampf((d - 0.12 - i * 0.03) / 0.40, 0.0, 1.0))
		_tail[i].rotation = Vector3((0.98 if i % 2 == 0 else -1.32) * buckle + (0.025 + 0.015 * i) * fall, 0, 0.42 * fall * death_side * (1.0 if i > 0 else 0.2))
	for i in 3:
		_cable[i].rotation = Vector3(0.55 if i == 0 else 0.22, 0, 0.30 * death_side) * fall
	_disc.position = Vector3.ZERO
	_disc.rotation = TILT.lerp(Vector3.ZERO, gone)
	_disc.scale = Vector3.ONE * maxf(1.0 + 0.22 * seize - 0.96 * gone, 0.02)
	_gas_mat.set_shader_parameter("power", (1.0 + 1.4 * seize) * (1.0 - gone))
	_window_mat.emission_energy_multiplier = 2.0 * (1.0 - 0.85 * ease01((d - 0.35) / 0.4))
	_strand_mat.emission_energy_multiplier = 1.5 * (1.0 - ease01((d - 0.1) / 0.5))
	_blend_pose(ease01(d / 0.19))
	# Release the stones in model space before the carrier contracts.
	# They bounce once and stay scattered around the fallen suit.
	var drop := clampf((d - 0.09) / 0.31, 0.0, 1.0)
	var scatter := _stone_start.interpolate_with(Transform3D(Basis(Vector3.UP, _turn + 0.45), Vector3.ZERO), ease01(drop))
	scatter.origin.y = lerpf(_stone_start.origin.y, 0.036, drop * drop)
	scatter.origin.y += 0.11 * sin(PI * clampf((d - 0.40) / 0.13, 0.0, 1.0))
	_rocks.transform = (_body.transform * _disc.transform).affine_inverse() * scatter
