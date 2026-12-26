extends "res://entities/models/ballast.gd"
## Sleeping Giant, a Flagship skin for Ballast: a mossy boulder, a waking wood,
## a hill village. The hill rides on the container's pivot (_crate), so it
## shrugs, drops and flies as that does. The pivots hold parts of the skin's
## mesh (tools/voyager_meshes/skins). _hook is a sheep bell and _straps is ivy
## in every form; _ledger is a pouch, a birdhouse, then a lantern.

var _beard: Node3D  ## His mossy beard, at the chin. rotation.x 0.5 and position.y -0.03 open his yawn.
var _trees: Array[Node3D] = []  ## What stands on his left and right shoulders: waking trees (form 2), cottages (form 3).
var _woods: Array[Node3D] = []  ## The trees on the hill's left and right halves (a sapling in form 1, all in form 2, a few in form 3).
var _birds: Array[Node3D] = []  ## Three birds (forms 2 and 3), each at its own middle, circling the hill.
var _mill: Node3D  ## The windmill's sails (form 3). They turn round Z.
var _flock: Node3D  ## All the sheep (form 3).
## The village's lit windows in five groups that can go dark one by one: low
## houses left, low houses right and church, mill and front, upper houses, lanterns.
var _house_mats: Array[StandardMaterial3D] = []


func _build() -> void:
	super()
	_beard = pivot(Vector3(0, -0.06, 0.1), head)
	for s in [1.0, -1.0]:
		_trees.append(pivot(Vector3(0.3 * s, 0.93, 0), torso))
		_woods.append(pivot(Vector3(0.18 * s, -0.12, 0), _crate))
	for i in 3:
		_birds.append(pivot(Vector3(0.3, 0.6, 0), _crate))
	_mill = pivot(Vector3(0.235, 0.315, 0.115), _crate)
	_flock = pivot(Vector3(0, -0.15, 0), _crate)
	for i in 5:
		_house_mats.append(DarkRelay.glow_mat(Color("FFC868"), 2.2))
	acts_recall = true
	stride = 0.58
	foot_lift = 0.105
	arm_swing = 0.24
	lean = 0.095


func _clear_hill() -> void:
	hips.scale = Vector3.ONE
	_crate.scale = Vector3.ONE
	_beard.position.y = -0.06
	_flock.rotation = Vector3.ZERO
	for bird in _birds:
		bird.scale = Vector3.ONE
		bird.visible = true
	var hill: Node3D = props["hill"]
	hill.visible = false
	hill.transform = Transform3D.IDENTITY
	light_windows(1.0)


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_hill()
	super(delta)
	if not dying:
		light_windows(1.0)
	_mill.rotation.z = -time * 0.9
	for i in _birds.size():
		var a := time * (0.9 + 0.12 * i) + i * TAU / 3.0
		_birds[i].position = Vector3(sin(a) * 0.5, 0.42 + 0.12 * i + 0.04 * sin(time * 2.0 + i), cos(a) * 0.36)
		_birds[i].rotation = Vector3(0, a + PI * 0.5, 0.25 * sin(time * 9.0 + i * 2.0))
	for i in _trees.size():
		_trees[i].rotation.z = 0.05 * sin(time * 1.1 + i * 2.0) - _crate.rotation.z
	for i in _woods.size():
		_woods[i].rotation.z = 0.025 * sin(time * 0.9 + i * 1.3)
	_beard.rotation.x = 0.06 * sin(time * 1.2) + 0.25 * attack_kick
	if time <= 0.0:
		return
	# These window materials belong to the model, not the mesh's baked
	# glow surfaces. Register them once per village mesh for death and revive.
	if form == 3 and sculpted != null:
		for window in _house_mats:
			if not sculpted.lights.has(window):
				sculpted.lights.append(window)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var ft := motion.fidget_t(time)
	var sleepy := minf(1.0, 3.0 * flourish()) * free
	var nod := smoothstep(0.05, 0.39, ft) * (1.0 - smoothstep(0.43, 0.51, ft)) * sleepy
	var startle := sin(PI * smoothstep(0.42, 0.63, ft)) * sleepy
	var check := smoothstep(0.55, 0.73, ft) * sleepy if form == 3 else 0.0
	var run := minf(stride_scale, 1.0)
	var breath := sin(time * 1.24)
	var roll := gait_wave(-0.18)
	var sway := 0.059 * roll + 0.043 * sin(time * 0.78)
	var lean_in := 0.07 + 0.094 * run - 0.073 * breath + 0.31 * nod - 0.21 * startle
	hips.position.y += free * (0.044 * breath - 0.11 * nod + 0.078 * startle)
	hips.position.x += free * 0.046 * roll
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, 0.36 * check - 0.09 * roll, sway + 0.12 * check), free)
	head.rotation = head.rotation.lerp(Vector3(0.23 + 0.55 * nod - 0.54 * startle - 0.39 * check, 1.31 * check, -0.22 * nod - 0.13 * check), free)
	_arm(arm_l, Vector3(-0.34 - 0.31 * roll + 0.41 * check, 0, 0.22 + 0.24 * run + 0.63 * startle), free)
	_arm(arm_r, Vector3(-0.35 + 0.31 * roll - 0.66 * nod, 0, -0.24 - 0.26 * run - 0.57 * startle), free)
	_crate.position = _crate.position.lerp(CRATE_AT + Vector3(0, 0.051 * breath + 0.036 * startle, 0), free)
	_crate.rotation = _crate.rotation.lerp(Vector3(-0.79 * lean_in, -0.16 * check, -sway), free)
	_flock.rotation.y = 0.045 * sin(time * 0.86)
	for i in 2:
		var late := gait_wave(-0.73 - 0.36 * i)
		_trees[i].rotation = Vector3(-0.54 * lean_in * free, 0, -sway + 0.084 * late + 0.054 * sin(time * 1.61 + i))
		_woods[i].rotation = Vector3(0.046 * breath, 0, 0.15 * late + 0.24 * startle + 0.07 * sin(time * 1.53 + i))


# Keep the village on the uphill side of his shoulder as he rolls over.
func _shelter(roll: float, rest: float, w: float) -> void:
	var frame := hips.transform * torso.transform
	var ground := Transform3D(Basis(Vector3.UP, -0.24 * roll), Vector3(-0.31, 0.55 + rest, -0.43))
	_crate.transform = _crate.transform.interpolate_with(frame.affine_inverse() * ground, roll * w)
	for i in 2:
		_trees[i].rotation.z = lerpf(_trees[i].rotation.z, -1.42 * roll, w)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var yawn := sin(PI * smoothstep(0.0, 1.86, t))
	var turn := smoothstep(1.22, 2.78, t)
	var knee := smoothstep(2.36, 3.11, t)
	var curl := smoothstep(2.94, 3.87, t)
	var shut := smoothstep(3.11, 4.22, t)
	var cover := smoothstep(3.61, 4.49, t)
	var tuck := smoothstep(3.82, 4.43, t)
	var sleep := sin((t - 4.06) * 3.18)
	var rise := smoothstep(1.5, 0.0, left)
	var size := maxf(0.001, (1.0 - 0.999 * smoothstep(0.83, 0.01, left)) * cover * w)
	var hill: Node3D = props["hill"]
	hill.visible = size > 0.002
	hill.position.y = 1.74 * rise * rise
	hill.scale = Vector3(1.16, 1.14 + 0.095 * sleep, 1.02) * size
	light_windows(1.0 - shut * w)
	var steps := sin(TAU * 3.0 * turn) * sin(PI * turn)
	var at := Vector3(0.39 * curl, hip_height + 0.057 * yawn - 0.51 * knee + 0.096 * curl, 0)
	hips.position = hips.position.lerp(at * (1.0 - tuck), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, wrapf(TAU * turn, -PI, PI), 1.47 * curl), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.14 - 0.36 * yawn + 0.36 * knee, -0.05 * curl, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.57 * yawn + 0.24 * curl, 0, 0.19 * curl), w)
	_beard.rotation.x = lerpf(_beard.rotation.x, 0.53 * yawn + 0.06 * curl, w)
	_beard.position.y -= 0.03 * yawn * w
	_arm(arm_l, Vector3(-0.37 - 0.86 * yawn - 1.81 * curl, 0, 0.28 + 1.06 * yawn - 1.15 * curl), w)
	_arm(arm_r, Vector3(-0.37 - 0.86 * yawn - 1.92 * curl, 0, -0.28 - 1.06 * yawn + 0.64 * curl), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.43 * steps + 1.21 * knee - 2.02 * curl, 0, 0.13), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.43 * steps - 1.19 * knee, 0, -0.15), w)
	leg_l.position.y += 0.14 * maxf(0, steps) * w
	leg_r.position.y += 0.14 * maxf(0, -steps) * w
	_crate.rotation = _crate.rotation.lerp(Vector3(-torso.rotation.x, 0, 0), w)
	_shelter(curl, 0.025 * sleep, w)
	for bird in _birds:
		bird.scale = Vector3.ONE * (1.0 - 0.999 * shut * w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * tuck * w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var sit := smoothstep(0.05, 0.36, d)
	var impact := sin(PI * smoothstep(0.28, 0.46, d))
	var roll := smoothstep(0.39, 0.78, d)
	var sigh := sin(PI * smoothstep(0.22, 0.89, d))
	var settle := 1.0 - smoothstep(0.71, 1.0, d)
	hips.position = Vector3(0.43 * roll, hip_height - 0.59 * sit - 0.057 * impact + 0.18 * roll, 0)
	hips.rotation = Vector3(0, 0, 1.47 * roll)
	torso.rotation = Vector3(0.13 + 0.19 * impact - 0.18 * sigh + 0.16 * roll, 0, 0)
	head.rotation = Vector3(0.11 + 0.19 * sit - 0.25 * sigh, 0, 0.11 * roll)
	leg_l.rotation = Vector3(-1.33 * sit + 0.49 * roll, 0, 0.11 * sit)
	leg_r.rotation = Vector3(-1.41 * sit + 0.24 * roll, 0, -0.11 * sit)
	leg_l.position.y = 0
	leg_r.position.y = 0
	arm_l.rotation = Vector3(-0.41 + 2.16 * roll, 0, 0.19 + 0.33 * sit - 0.83 * roll)
	arm_r.rotation = Vector3(-0.39 - 1.19 * sit, 0, -0.19 + 0.36 * roll)
	_beard.rotation.x = 0.31 * sigh
	_crate.position = CRATE_AT
	_crate.rotation = Vector3(-torso.rotation.x, 0, 0.046 * impact)
	_shelter(roll, 0.064 * sigh, 1.0)
	light_windows(1.0 - smoothstep(0.14, 0.82, d))
	_mill.rotation.z = -2.31 * smoothstep(0.0, 0.79, d)
	_flock.rotation = Vector3.ZERO
	_hook.rotation = Vector3(-0.69 * roll, 0, 0)
	_ledger.rotation = Vector3(-0.61 * roll, 0, 0)
	_straps.rotation = Vector3(-0.46 * impact, 0, 0)
	for bird in _birds:
		bird.visible = d < 0.59
		bird.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.04, 0.59, d))
	for i in 2:
		var wind := sin(22.0 * d - i * 0.86) * settle
		_trees[i].rotation = Vector3(0, 0, -1.42 * roll + 0.12 * wind)
		_woods[i].rotation = Vector3(0.13 * wind, 0, 0.23 * wind)


func on_revive() -> void:
	super()
	_clear_hill()


## How many of the village's windows are lit: 1 all of them, 0 none.
func light_windows(share: float) -> void:
	for i in _house_mats.size():
		_house_mats[i].emission_energy_multiplier = 2.2 * clampf(share * _house_mats.size() - i, 0.0, 1.0)
