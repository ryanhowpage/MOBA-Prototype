extends "res://entities/models/stoker.gd"
## Walking Volcano, a skin for Stoker (Flagship): pivots of its own. They hold
## parts of the skin's meshes (tools/voyager_meshes/skins/stoker_walking_volcano.py).
## Every form has the same pivots; the palms come with form 2, crown and village
## with form 3.

var _rock_l: Node3D  ## The rocks on the shoulders.
var _rock_r: Node3D
var _lid: Node3D  ## The stone lid on the cone he carries (gone to the side from form 2 on).
var _crown: Node3D  ## The crater rim round the helm (form 3).
var _village: Node3D  ## The tiny village on the left shoulder (form 3).
var _palms: Node3D  ## The palms on the right shoulder (form 2 and 3).
## The molten rock in his cracks: legs, trunk and arms, helm and cone. On death
## they go dark in that order. Form 1 has none of it showing.
var _lava: Array[StandardMaterial3D] = []
var _crater: Node3D  ## The mouth of the cone: what it gives off starts here.


func _build() -> void:
	super()
	for i in 3:
		_lava.append(DarkRelay.glow_mat(Color("FF9A22"), 0.9))
	_rock_l = pivot(Vector3(0.03, 0.06, 0), arm_l)
	_rock_r = pivot(Vector3(-0.03, 0.06, 0), arm_r)
	_village = pivot(Vector3(0.02, 0.11, 0), _rock_l)
	_palms = pivot(Vector3(-0.02, 0.11, 0), _rock_r)
	_crown = pivot(Vector3(0, 0.1, -0.01), head)
	_crater = pivot(Vector3(0, 0.52, 0.0), _pack)
	_lid = pivot(Vector3(0, 0, -0.1), _crater)
	acts_recall = true
	motion_style({
		"breath_rate": 1.1, "breath": 0.18, "sway": 0.12, "fidget": "nod",
		"fidget_every": 5.6, "fidget_len": 2.6, "bounce": 0.32, "hip_roll": 0.22,
		"swagger": 0.65, "nod": 0.12, "tilt": 0.1, "atk_lean": 0.0, "atk_twist": 0.0,
		"atk_follow": 2.4, "cast_snap": 2.6, "cast_accent": "twist", "cast_amp": 0.3,
	})


func _level_village() -> void:
	var frame := hips.basis * torso.basis * arm_l.basis * _rock_l.basis
	var up := frame.orthonormalized().inverse() * Vector3.UP
	_village.basis = Basis(Quaternion(Vector3.UP, up.normalized()))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	# The mesh loader registers glow surfaces, but these three are
	# animated material variables. Register them on each new body too.
	if sculpted != null and form > 1 and not sculpted.lights.has(_lava[0]):
		sculpted.lights.append_array(_lava)
	var run := minf(stride_scale, 1.0)
	var quiet := ease01(time / 0.36) * (1.0 - maxf(windup_blend, attack_kick)) * (1.0 - cast_env())
	var guard := flourish()
	var heat := 0.0 if form == 1 else (0.55 if form == 2 else 1.0)
	var phase := time * (1.16 if form == 2 else 1.94)
	var heave := heat * sin(phase)
	var split := heat * (0.5 + 0.5 * sin(phase - 0.46))
	var grind := pow(maxf(0.0, sin(1.57 * time)), 12.0)
	# A short impact at each footfall. The upper rocks arrive later.
	var plant := pow(absf(sin(gait_phase)), 8.0) * run
	var slip := pow(absf(sin(gait_phase - 0.57)), 6.0) * run
	var roll := gait_wave(-0.33)
	var load := plant * (0.42 if form == 3 else 1.0)
	var side := -1.0 if form == 2 else 1.0
	hips.position.y += quiet * (0.034 * heave - 0.072 * load - 0.05 * guard)
	hips.position.x += 0.054 * roll * quiet
	torso.rotation = torso.rotation.lerp(Vector3(0.13 + 0.14 * run - 0.13 * heave + 0.11 * load, -0.24 * side * guard, 0.093 * roll - 0.08 * side * guard), quiet)
	head.rotation = head.rotation.lerp(Vector3(-0.08 - 0.11 * run + 0.21 * guard, 0.74 * side * guard, -0.06 * roll), quiet)
	_pack.position.y = lerpf(_pack.position.y, 0.5 + 0.05 * split - 0.044 * slip, quiet)
	_pack.rotation.z = lerpf(_pack.rotation.z, -0.10 * roll, quiet)
	_lay(Vector3(0.02 - 0.21 * guard, 0.31 + 0.05 * heave + 0.075 * run - 0.06 * slip, 0.37),
		Vector3(0.96 - 0.81 * guard, 0.24 + 0.74 * guard + 0.10 * roll, 0.03), Vector3.BACK, quiet)
	_free = lerpf(_free, guard, quiet)
	_free_at = _free_at.lerp(Vector3(0.51 if form != 2 else -0.16, 0.87, 0.19), quiet)
	_rock_l.rotation = Vector3(0.04 * heave, 0, 0.07 * grind + 0.05 * slip)
	_rock_r.rotation = Vector3(-0.13 * slip, 0, -0.16 * grind - 0.23 * split)
	_palms.rotation.z = 0.22 * sin(phase - 0.8) + 0.36 * roll + 0.22 * cast_env()
	_lid.rotation.x = -0.035 * grind if form == 1 else -0.35 * split - 0.19 * slip - 0.26 * attack_kick
	_crown.rotation.z = 0.046 * sin(21.0 * time) * split + 0.085 * slip
	for i in 3:
		_lava[i].emission_energy_multiplier = 0.9 + heat * (0.49 + 0.45 * sin(phase - 0.28 * i))
	# The base solve sees the ordinary shovel first. For the final
	# solve, use the new carry's pole directly outside casts and swings.
	if quiet >= 0.999 and recall_w <= 0.0:
		_elbow_side = Vector3.ZERO
	_level_village()


func _recall_pose(w: float) -> void:
	if not props.has("island"):
		return
	var island: Node3D = props.island
	var water: Node3D = props["island/water"]
	island.visible = w > 0.0
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		island.scale = Vector3.ONE
		island.position.y = 0.0
		water.position.y = 0.012
		water.scale = Vector3.ONE
		return
	var t := recall_t
	var sit := smoothstep(0.42, 2.07, t)
	var fold := smoothstep(1.37, 2.85, t)
	var tide := sin(t * 2.5)
	var sink := ease01(1.0 - recall_left / 1.5)
	var shore := maxf(0.001, w * (0.12 + 0.88 * ease01(t / 0.91)))
	island.scale = Vector3.ONE * shore
	island.position.y = -0.88 * sink * w
	var sea := maxf(0.001, w * ease01(t / 0.49) * (0.96 + 0.036 * tide) * ease01(recall_left / 0.29))
	water.scale = Vector3(sea, 1, sea) / shore
	water.position.y = (0.012 - island.position.y) / shore
	var gone := smoothstep(0.14, 0.86, sink) * w
	hips.position = hips.position.lerp(Vector3(0, 0.88 - 0.56 * sit + 0.013 * tide - 0.41 * sink, -0.08 * sit), w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * gone)
	hips.visible = gone < 0.97
	if fx != null:
		fx.visible = gone < 0.55
	torso.rotation = torso.rotation.lerp(Vector3(0.12 + 0.39 * fold, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.33 * fold, 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.36 * sit, 0.39 * sit, 0.23 * sit), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.36 * sit, -0.39 * sit, -0.23 * sit), w)
	_pack.rotation = _pack.rotation.lerp(Vector3(-torso.rotation.x, 0, 0), w)
	_pack.position.y = lerpf(_pack.position.y, 0.55 + 0.14 * fold + 0.02 * tide, w)
	_lay(Vector3(0.0, 0.27 - 0.1 * fold, 0.42), Vector3(1, 0.17 * (1.0 - fold), 0), Vector3.BACK, w)
	_free = lerpf(_free, fold, w)
	_free_at = _free_at.lerp(Vector3(-0.09, 0.27, 0.43), w)
	_level_village()


var _lit_stone: Array[Color] = []
var _lit_cracks: Array[Color] = []


func _death_extra(d: float) -> void:
	if _lit_stone.is_empty():
		for m in _lava:
			_lit_stone.append(m.albedo_color)
			_lit_cracks.append(m.emission)
	for i in 3:
		var cool := ease01((d - 0.19 * i) / 0.28)
		_lava[i].albedo_color = _lit_stone[i].lerp(Color.BLACK, cool)
		_lava[i].emission = _lit_cracks[i].lerp(Color.BLACK, cool)
	# The feet lock. One shoulder slips first, the other gives way under
	# the weight of the cone. Keep the mouth above the rubble.
	var side := death_side
	var lock := ease01(d / 0.24)
	var drop := smoothstep(0.21, 0.74, d)
	var left := smoothstep(0.41, 0.78, d)
	var right := smoothstep(0.28, 0.63, d)
	var crown := smoothstep(0.52, 0.86, d)
	var rock := sin(PI * smoothstep(0.66, 0.84, d))
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.position = Vector3(0.075 * side * sin(PI * drop), hip_height - 0.82 * drop + 0.039 * rock, 0)
	hips.rotation = Vector3(0, 0.13 * side * (1.0 - drop), 0)
	leg_l.rotation = Vector3(-0.49 + 0.31 * drop, 0, 0.35 * drop)
	leg_r.rotation = Vector3(0.32, 0, -0.37 * drop)
	torso.rotation = Vector3(-0.12 + 0.53 * left, 0, -0.23 * (right - left))
	head.rotation = Vector3(0.45 * crown, 0, -0.11 * side)
	_lay(Vector3(0, 0.37 - 0.28 * right, 0.37), Vector3(1, 0.47 * (1.0 - right), 0), Vector3.BACK)
	_blend_from(lock)
	_hold()
	_rock_l.position = Vector3(0.03 + 0.28 * left, 0.06 - 0.55 * left, 0.11 * left)
	_rock_r.position = Vector3(-0.03 - 0.23 * right, 0.06 - 0.53 * right, -0.08 * right)
	_rock_l.rotation = Vector3(0, 0, 0.86 * left)
	_rock_r.rotation = Vector3(0, 0, -0.7 * right)
	_crown.rotation = Vector3(0.67 * crown, 0, 0.26 * side)
	_palms.rotation = Vector3(0, 0, -0.62 * right)
	_level_village()
	_pack.rotation = Vector3(-torso.rotation.x, 0, 0)
	_pack.position = Vector3(0, 0.50 - 0.32 * crown + 0.034 * rock, -0.36 + 0.08 * crown)
	_door.rotation = Vector3.ZERO
	_lid.rotation = Vector3(-0.44 * left, 0, 0.29 * crown)
	head.scale = Vector3.ONE * (1.0 - 0.999 * crown)
	_shovel.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.55, 0.80, d))


func on_revive() -> void:
	if not dying:
		return
	_rock_l.position = Vector3(0.03, 0.06, 0)
	_rock_r.position = Vector3(-0.03, 0.06, 0)
	_lid.rotation = Vector3.ZERO
	_crown.rotation = Vector3.ZERO
	_palms.rotation = Vector3.ZERO
	_elbow_side = Vector3.ZERO
	head.scale = Vector3.ONE
	_shovel.scale = Vector3.ONE
	for i in _lit_stone.size():
		_lava[i].albedo_color = _lit_stone[i]
		_lava[i].emission = _lit_cracks[i]
	_lit_stone.clear()
	_lit_cracks.clear()
	super()
