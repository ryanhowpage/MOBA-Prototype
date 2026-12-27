extends "res://entities/models/matriarch.gd"
## Never Forgets, a Flagship skin for Matriarch: an old stone statue, the
## statue mended with gold, and ivory with ears of light. The pivots hold parts
## of the skin's mesh (tools/voyager_meshes/skins/matriarch_never_forgets.py),
## are the same in all three forms and rest at zero turn. Her two lamps
## (_lamp_l, _lamp_r) are stone lanterns, then bronze ones, then oil lamps.

var _calves: Array[Node3D] = []  ## Two calves of light, at their own feet, nose to +Z: on her left (forms 2 and 3) and on her right (form 3).
var _calf_heads: Array[Node3D] = []  ## Their heads and trunks. x nods, y looks.
var _calf_a: Array[Node3D] = []  ## Left front and right back leg of each calf: swing x.
var _calf_b: Array[Node3D] = []  ## Right front and left back leg of each calf.
var _bells: Array[Node3D] = []  ## Four bronze bells on the seat (forms 2 and 3): front left, front right, back left, back right. They hang: x and z.
var _flames: Array[Node3D] = []  ## The small flames of the seat's two lamps (form 3). scale puts them out.
## The painted light of her ears in form 3 (it takes the mesh's own colors).
var _ear_mat: StandardMaterial3D
## The gold in the cracks (forms 2 and 3).
var _gold_mat: StandardMaterial3D


func _build() -> void:
	super()
	for s: float in [1.0, -1.0]:
		var c := pivot(Vector3(0.70 * s, 0, 0.34 if s > 0.0 else 0.12), self)
		_calves.append(c)
		_calf_heads.append(pivot(Vector3(0, 0.50, 0.20), c))
		_calf_a.append(pivot(Vector3(0, 0.30, 0), c))
		_calf_b.append(pivot(Vector3(0, 0.30, 0), c))
	for y: float in [-0.04, 0.72]:
		for s: float in [1.0, -1.0]:
			_bells.append(_joint(Vector3(0.40 * s, y, 2.19), _seat, Vector3(0, 0.34, 2.20)))
	for l: Node3D in [_lamp_l, _lamp_r]:
		_flames.append(pivot(Vector3(0, 0.05, 0), l))
	_ear_mat = StandardMaterial3D.new()
	_ear_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ear_mat.vertex_color_use_as_albedo = true
	_ear_mat.vertex_color_is_srgb = true
	_ear_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_gold_mat = DarkRelay.glow_mat(Color("FFC04A"), 1.1)
	acts_recall = true
	stride = 0.46
	foot_lift = 0.115
	motion_style({"breath": 0.0, "sway": 0.0, "fidget_every": 9.5, "fidget_len": 2.6,
			"atk_lean": 0.25, "atk_follow": 2.9, "cast_snap": 2.1, "cast_accent": "sway", "cast_amp": 0.05})


var _veil: StandardMaterial3D
var _nose_points: Array[Vector3] = []
var _links: Array[Vector3] = []


# Keep the rider's frame horizontal while the four feet take the weight.
func _level_seat(w: float) -> void:
	var rest := Transform3D(Basis.IDENTITY, at(0, 0.34, 2.20))
	var local := _body.transform.affine_inverse() * rest
	_seat.transform = Transform3D(Basis.IDENTITY, rest.origin - at(0, 0.15, 1.45)).interpolate_with(local, w)


func _pose(delta: float) -> void:
	if not dying:
		for i in 4:
			_legs[i].scale = Vector3.ONE
			_shins[i].scale = Vector3.ONE
		head.scale = Vector3.ONE
	super(delta)
	if time <= 0.0 or dying:
		return
	# The cracks use a named material rather than a baked glow surface.
	if sculpted != null and not sculpted.lights.has(_gold_mat):
		sculpted.lights.append(_gold_mat)
	_gold_mat.emission_energy_multiplier = 1.1 + 0.16 * sin(time * 1.4) + 0.8 * (cast_env() if cast_pulse > 0.0 else 0.0)
	_ear_mat.albedo_color = Color.WHITE
	var run := minf(stride_scale, 1.0)
	var life := 0.5 * (form - 1)
	var busy := maxf(maxf(attack_kick, windup_blend), _chase)
	if cast_pulse > 0.0:
		busy = maxf(busy, cast_env())
	var w := 0.0 if stunned else 1.0 - ease01(busy / 0.38)
	var memory := sin(PI * flourish_t()) if time >= motion.fidget_every * 0.5 else 0.0
	var read := ease01(memory * 1.23) * w * idle_weight() * (1.0 - recall_w)
	var nod := sin(time * 1.11) * life
	var shift := sin(TAU * flourish_t()) * read
	var swing := gait_wave(-0.36)
	var weight := Vector3(0.032 * shift, -0.02 - 0.055 * run + 0.013 * nod - 0.045 * read, 0)
	_body.position = _body.position.lerp(at(0, 0.15, 1.45) + weight, w)
	_body.rotation = _body.rotation.lerp(Vector3(0.026 * gait_wave(0.64), 0, 0.045 * shift + 0.034 * life * swing), w)
	_level_seat(w)
	if w > 0.0:
		_pose_legs(_lifts, _roll_foot, 0.0)
	_neck.rotation = _neck.rotation.lerp(Vector3(-0.09 * life + 0.053 * nod + 0.046 * swing, 0.12 * nod + 0.19 * read, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.19 * read + 0.07 * swing, 0.22 * read, -0.19 * read - 0.04 * swing), w)
	var fan := 0.28 - 0.46 * life + life * (0.20 * nod + 0.13 * swing)
	_ears(fan - 0.20 * read, life * (0.19 * sin(time * 1.1 - 0.7) + 0.17 * gait_wave(-1.1)), w)
	_eye_mat.emission_energy_multiplier *= 1.0 - ease01((read - 0.67) / 0.33)
	for i in 7:
		var lag := gait_wave(-0.37 * i)
		_trunk[i].rotation = _trunk[i].rotation.lerp(Vector3(0.015 + 0.068 * lag + 0.038 * nod, 0,
				0.076 * swing + 0.055 * life * sin(time * 0.86 - 0.25 * i)), w)
	if read > 0.0:
		var page := _ear_l.transform * _ear_tip_l.transform * Vector3(0.11, 0.06, 0.09)
		_touch(page, Vector3(0.18, 0.38, 1.0), read)
	for i in 2:
		_tail[i].rotation *= 1.0 - w * (1.0 - life) * (1.0 - run)
		_flames[i].scale = Vector3(1, 1.0 + 0.15 * sin(time * 9.0 + 2.0 * i), 1)
	for i in 4:
		_bells[i].rotation = Vector3(0.36 * gait_wave(-0.58 - 0.32 * i) + 0.09 * sin(time * 1.6 + i),
				0, 0.19 * gait_wave(0.42 * i) + 0.23 * shift)
	_family(run, idle_weight() * (0.53 + 0.39 * sin(time * 0.91)), 0.0)


func _ears(fan: float, lag: float, w: float) -> void:
	_ear_l.rotation = _ear_l.rotation.lerp(Vector3(0, fan, -0.06), w)
	_ear_r.rotation = _ear_r.rotation.lerp(Vector3(0, -fan, 0.06), w)
	_ear_tip_l.rotation = _ear_tip_l.rotation.lerp(Vector3(0, lag, 0), w)
	_ear_tip_r.rotation = _ear_tip_r.rotation.lerp(Vector3(0, -lag, 0), w)


func _family(run: float, lean: float, bow: float) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var step := sin(2.0 * gait_phase + i * PI) * run
		var c := _calves[i]
		c.position = Vector3(s * (0.73 - 0.085 * lean), 0.027 * absf(step), (0.30 if i == 0 else 0.12) + 0.049 * step - 0.14 * bow)
		c.rotation = Vector3(0, -0.23 * lean * s, 0.24 * lean * s)
		c.scale = Vector3.ONE
		_calf_a[i].rotation.x = 0.53 * step
		_calf_b[i].rotation.x = -0.53 * step
		_calf_heads[i].rotation = Vector3(-0.25 * lean + 0.15 * absf(step) + 0.31 * bow, -0.45 * lean * s, 0)


# Solve the seven links in head space. Seed each reach with a fresh arch
# so a dropped frame or a switch of form cannot change the contact point.
func _touch(goal: Vector3, arch: Vector3, w: float) -> void:
	if _links.is_empty():
		_nose_points.resize(8)
		for i in 6:
			_links.append(_trunk[i + 1].position)
		_links.append(Vector3(0.04, 0.12, 0.12) * S)
	var start := _trunk[0].position
	for i in 8:
		var u := float(i) / 7.0
		_nose_points[i] = start.lerp(goal, u) + arch * (0.53 * sin(PI * u))
	for pass_id in 9:
		_nose_points[7] = goal
		for i in range(6, -1, -1):
			var end := _nose_points[i + 1]
			_nose_points[i] = end + (_nose_points[i] - end).normalized() * _links[i].length()
		_nose_points[0] = start
		for i in 7:
			var p := _nose_points[i]
			_nose_points[i + 1] = p + (_nose_points[i + 1] - p).normalized() * _links[i].length()
	var parent := Basis.IDENTITY
	for i in 7:
		var aim := parent.transposed() * (_nose_points[i + 1] - _nose_points[i]).normalized()
		var joint := Basis(Quaternion(_links[i].normalized(), aim.normalized()))
		_trunk[i].basis = _trunk[i].basis.orthonormalized().slerp(joint, w)
		parent = parent * joint


func _tint_statue(color: Color) -> void:
	# The dummy renderer cannot release a mesh's material overlay cleanly.
	if sculpted == null or DisplayServer.get_name() == "headless":
		return
	if color.a <= 0.0:
		if _veil != null and sculpted.body.material_overlay == _veil:
			sculpted.body.material_overlay = null
		return
	if _veil == null:
		_veil = StandardMaterial3D.new()
		_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_veil.roughness = 1.0
	_veil.albedo_color = color
	_veil.emission_enabled = not dying
	if not dying:
		_veil.emission = Color(1.0, 0.49, 0.08)
		_veil.emission_energy_multiplier = 2.1
	sculpted.body.material_overlay = _veil


func _recall_pose(w: float) -> void:
	var lamps: Node3D = props["lamps"]
	if dying:
		return
	lamps.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		lamps.transform = Transform3D.IDENTITY
		_tint_statue(Color.TRANSPARENT)
		return
	# Five equal beats, including in the shorter Spire recall. The tip
	# lifts between wicks, then rests at the last name before drawing in.
	var beat := maxf(0.54, (recall_t + recall_left - 2.08) / 5.0)
	var count := recall_t / beat - 0.81
	var index := clampi(floori(count), 0, 4)
	var across := ease01((count - index - 0.09) / 0.83)
	var reach := ease01(recall_t / (0.81 * beat)) * (1.0 - ease01((2.34 - recall_left) / 0.86))
	var prayer := ease01((2.55 - recall_left) / 1.03)
	var fade := ease01((1.50 - recall_left) / 1.24)
	var out := ease01((0.47 - recall_left) / 0.34)
	lamps.position = Vector3(0, -0.19 * (1.0 - w + out), 0)
	for i in 5:
		var wick: Node3D = props["lamps/l%d" % (i + 1)]
		var lit := ease01((count - i + 0.045) / 0.13)
		wick.scale = Vector3.ONE * maxf(0.002, w * lit * (1.0 - out) * (1.0 + 0.44 * sin(PI * lit)))
	var a: Node3D = props["lamps/l%d" % (index + 1)]
	var b: Node3D = props["lamps/l%d" % mini(5, index + 2)]
	var goal := a.position.lerp(b.position, across)
	goal.y += 0.025 + 0.27 * sin(PI * across)
	_body.position = _body.position.lerp(at(0, 0.15, 1.45) + Vector3(0, -0.12 * reach, 0), w)
	_body.rotation = _body.rotation.lerp(Vector3(0.06 * reach, 0, 0), w)
	_pose_legs(_lifts, _roll_foot, 0.0)
	_neck.rotation = _neck.rotation.lerp(Vector3(0.14 * reach, 0.34 * goal.x * reach, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.17 * reach + 0.36 * prayer, 0.31 * goal.x * reach, 0), w)
	_ears(-0.12 + 0.48 * prayer, 0.16 * prayer, w)
	_family(0, 0.60 * w, w)
	var face := _body.transform * _neck.transform * head.transform
	_touch(face.affine_inverse() * goal, Vector3(0.0, 0.1, 1.0), reach * w)
	_eye_mat.emission_energy_multiplier *= 1.0 - prayer * w
	_gold_mat.emission_energy_multiplier += 2.5 * fade * w
	_tint_statue(Color(1.0, 0.67, 0.18, 0.85 * fade * w))
	var toes := 1.0 - 0.995 * ease01((1.5 - recall_left) / 0.70) * w
	for i in 4:
		_shins[i].scale = Vector3.ONE * toes
		_legs[i].scale = Vector3.ONE * (1.0 - 0.92 * fade * w)
	for c in _calves:
		c.scale = Vector3.ONE * toes
		c.position.y += (1.0 - toes) * 0.51
	var soul := ease01((1.09 - recall_left) / 0.86) * w
	_body.position.y += 0.68 * soul
	_body.scale = Vector3.ONE * (1.0 - 0.998 * soul)
	head.scale = Vector3.ONE * (1.0 + 0.72 * sin(PI * soul))
	if fx != null:
		fx.visible = soul < 0.54


func _death_extra(d: float) -> void:
	# Set both knees down, settle the haunches and keep the chin high.
	transform = Transform3D.IDENTITY
	var front := ease01((d - 0.02) / 0.44)
	var back := ease01((d - 0.24) / 0.48)
	var lean := ease01((d - 0.27) / 0.56)
	var stone := ease01((d - 0.31) / 0.62)
	_body.position = at(0, 0.15, 1.45) + Vector3(0, -0.02 - 0.24 * front - 0.27 * back, -0.04 * back)
	_body.rotation = Vector3(0.22 * (front - back), 0, 0)
	_body.scale = Vector3.ONE
	head.scale = Vector3.ONE
	_neck.rotation = Vector3(-0.26 * front, 0, 0)
	head.rotation = Vector3(-0.14 * back, 0, 0)
	_ears(0.12 + 0.38 * back, 0.19 * lean, 1.0)
	_pose_trunk(0, 0.53 * front, 0, -0.16 * back, 0)
	_tail[0].rotation = Vector3(0.28 * back, 0, 0.19 * back)
	_tail[1].rotation = Vector3(0.22 * back, 0, 0.32 * back)
	_lamp_l.rotation = Vector3.ZERO
	_lamp_r.rotation = Vector3.ZERO
	var inv := _body.transform.affine_inverse()
	for i in 4:
		_shins[i].scale = Vector3.ONE
		_legs[i].scale = Vector3.ONE
		var tuck := front if i < 2 else back
		var spot := _foot_rest[i] + Vector3(0, 0.025 * tuck, -0.32 * tuck)
		_reach(i, inv * spot, 1.09 * tuck - _body.rotation.x)
		_bells[i].rotation = Vector3(0.28 * sin(TAU * front) * (1.0 - back), 0, 0)
	_blend_pose(ease01(d / 0.21))
	_level_seat(0.0)
	_family(0.0, 0.46 + 0.54 * lean, back)
	for flame in _flames:
		flame.scale = Vector3.ONE * (1.0 - 0.998 * stone)
	_fade_glow(1.0 - stone)
	_gold_mat.emission_energy_multiplier = 1.10 * (1.0 - stone)
	_ear_mat.albedo_color = Color.WHITE.lerp(Color(0.24, 0.22, 0.20), stone)
	_tint_statue(Color(0.45, 0.44, 0.42, 0.82 * stone))
	# Keep one bronze bowl and its own amber wick. The middle wick shares
	# the team's saddle material and would relight the whole statue.
	var lamps: Node3D = props["lamps"]
	var last: Node3D = props["lamps/l2"]
	lamps.visible = d > 0.35
	lamps.position = Vector3(0.23 - last.position.x, -0.19 * (1.0 - lean), 1.11 - last.position.z)
	for part_node in lamps.get_children():
		part_node.visible = absf(part_node.position.x - last.position.x) < 0.09
	last.scale = Vector3.ONE * maxf(0.002, lean)
	for i in 3:
		var flame := last.get_child(i) as MeshInstance3D
		flame.material_override.emission_energy_multiplier = 3.2 * lean
		flame.scale = Vector3(1.42, 1.84, 1.42)
	if fx != null:
		fx.visible = d < 0.45


func on_revive() -> void:
	super()
	var lamps: Node3D = props["lamps"]
	for part_node in lamps.get_children():
		part_node.visible = true
	for i in 3:
		props["lamps/l2"].get_child(i).scale = Vector3.ONE
	for i in 5:
		props["lamps/l%d" % (i + 1)].scale = Vector3.ONE
	_ear_mat.albedo_color = Color.WHITE
	_recall_pose(0.0)
