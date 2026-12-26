extends "res://entities/models/vela.gd"
## Solar Clipper, a skin for Vela: a rowboat with one sail, a clipper under gold
## canvas, then a ship of light. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). The sails themselves hang on _sails.

var _sail_tips: Array[Node3D] = []  ## Every form: the outer half of each sail, on _sails: right, then left. Turn on z to fold it.
var _boat: Node3D  ## Form 1: the rowboat on her back and its oars.
var _coat_l: Node3D  ## Forms 2 and 3: the two front skirts of the coat, at the belt.
var _coat_r: Node3D
var _coat_back: Node3D  ## Forms 2 and 3: its back skirt.
var _pennants: Array[Node3D] = []  ## Forms 2 and 3: long pennants from the mast: left, right.
var _pennant_ends: Array[Node3D] = []  ## Forms 2 and 3: the outer half of each.
var _sunrise: Node3D  ## Form 3: the half sun behind her shoulders. Turns about Z.
var _plume: Node3D  ## Form 2 and 3: what flies from the hat or helmet.


func _build() -> void:
	super()
	for i in _sails.size():
		_sail_tips.append(pivot(Vector3(-0.24 if i == 0 else 0.24, 0.24, 0), _sails[i]))
	_boat = pivot(Vector3(0, 0.4, -0.2), torso)
	_coat_l = pivot(Vector3(0.1, 0.08, 0.02), hips)
	_coat_r = pivot(Vector3(-0.1, 0.08, 0.02), hips)
	_coat_back = pivot(Vector3(0, 0.08, -0.13), hips)
	for s: float in [1.0, -1.0]:
		_pennants.append(pivot(Vector3(0.05 * s, 0.94, -0.22), torso))
		_pennant_ends.append(pivot(Vector3(0.1 * s, -0.14, -0.26), _pennants[-1]))
	_sunrise = pivot(Vector3(0, 0.62, -0.2), torso)
	_plume = pivot(Vector3(0, 0.16, -0.12), head)
	acts_recall = true
	motion_style({
		"breath_rate": 1.9, "breath": 0.46, "sway": 0.28,
		"fidget": "chest", "fidget_every": 6.1, "fidget_len": 1.8,
		"bounce": 0.09, "hip_roll": 0.19, "nod": 0.08, "crouch": 0.08, "tilt": 0.06,
		"atk_twist": -0.1, "atk_recoil": 1.2, "atk_follow": 5.2,
		"cast_snap": 2.7, "cast_accent": "recoil", "cast_amp": 0.38,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	if props.has("clipper"):
		props["clipper"].visible = false
		props["shroud"].visible = false
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var rest := idle_weight() * free
	var run := move_blend * free
	var sea := sin(time * 1.86)
	var tack := tanh(1.65 * sin(time * 2.13))
	var late := tanh(1.65 * sin(time * 2.13 - 0.68))
	var t := flourish_t()
	var f := smoothstep(0.01, 0.39, flourish())
	var lip := f * (1.0 - smoothstep(0.19, 0.32, t))
	var test := f * (smoothstep(0.19, 0.33, t) - smoothstep(0.48, 0.63, t))
	var trim := f * (smoothstep(0.48, 0.64, t) - smoothstep(0.66, 0.79, t))
	var fill := f * smoothstep(0.61, 0.78, t)
	var lean_pose := Vector3(0.04, -0.27, 0.12)
	var eyes := Vector3(-0.43, 1.18, 0.12)
	var sheet := Vector3(-1.09, 0.18, 0.55)
	if form == 2:
		lean_pose = Vector3(-0.18, 0.35, -0.09)
		eyes = Vector3(-0.18, -0.46, 0.03)
		sheet = Vector3(-0.38, -0.37, 0.18)
	elif form == 3:
		lean_pose = Vector3(0.34, -0.12, -0.2)
		eyes = Vector3(-0.53, 0.28, 0.17)
		sheet = Vector3(0.34, 0, 0.99)
	lean_pose.z += 0.06 * sea
	torso.rotation = torso.rotation.lerp(lean_pose, rest)
	head.rotation = head.rotation.lerp(eyes, rest)
	arm_l.rotation = arm_l.rotation.lerp(sheet, rest)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.86, -0.13, -0.32), rest)
	_rifle.rotation.x -= 0.23 * rest
	# A brief touch to the lips, then a high hand, a pull and the gust.
	head.rotation = head.rotation.lerp(Vector3(0.15, 0.21, 0), lip)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.02, -0.83, 0), lip)
	arm_l.scale.y = 1.0 - 0.45 * lip
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.75, 0.0, 0.62), test)
	head.rotation = head.rotation.lerp(Vector3(-0.51, 0.67, 0), test)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.24, 0.32, 0.41), trim + fill * 0.56)
	torso.rotation.y += 0.23 * trim
	torso.rotation.x -= 0.18 * fill
	var heel := (0.18 + 0.075 * form) * tack
	torso.rotation = torso.rotation.lerp(Vector3(0.1 * form, -0.44 * tack, heel), run)
	head.rotation = head.rotation.lerp(Vector3(-0.09 * form, 0.58 * tack, -0.57 * heel), run)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.03, 0.19, 0.89 + 0.37 * tack), run)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.91, -0.29, -0.49 + 0.24 * tack), run)
	var lag := gait_wave(-0.75)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_sails[i].rotation.y += 0.63 * late * run + s * (0.37 * trim - 0.19 * fill)
		_sails[i].rotation.z += s * (0.19 * trim - 0.47 * fill - 0.07 * (form - 1) * rest)
		_sail_tips[i].rotation = Vector3(-0.09 * sea, s * (0.13 * sea - 0.19 * cast_env()), s * (0.27 * trim - 0.34 * fill) + 0.24 * late * run)
		_pennants[i].rotation = Vector3(0.15 * sin(3.1 * time + i) + 0.28 * move_blend, 0.46 * late * run, 0.12 * sea)
		_pennant_ends[i].rotation = Vector3(0.24 * sin(3.1 * time + i - 1.1), -0.23 * lag, 0)
	_boat.rotation = Vector3(0.07 * lag, 0, 0.07 * sea + 0.11 * late * run)
	_coat_back.rotation = Vector3(0.05 + 0.38 * move_blend, 0.22 * late * run, 0.11 * lag)
	_coat_l.rotation = Vector3(-0.08 - 0.22 * lag, 0, 0.09 + 0.12 * late * run)
	_coat_r.rotation = Vector3(-0.08 + 0.22 * lag, 0, -0.09 + 0.12 * late * run)
	_sunrise.rotation.z = 0.14 * sea + 0.34 * late * run
	_plume.rotation = Vector3(0.15 * sea + 0.29 * move_blend, 0, 0.17 * late)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("clipper"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var sun := smoothstep(0.0, 0.09, p) - smoothstep(0.13, 0.26, p)
	var wave := smoothstep(0.09, 0.2, p) - smoothstep(0.32, 0.45, p)
	var hull := smoothstep(0.2, 0.48, p)
	var rope := smoothstep(0.39, 0.53, p)
	var hoist := smoothstep(0.53, 0.74, p)
	var wind := smoothstep(0.72, 0.88, p)
	var exit := 1.0 - smoothstep(0.0, 1.5, recall_left)
	var billow := sin(4.0 * recall_t) * wind
	var ship: Node3D = props["clipper"]
	var sail: Node3D = props["clipper/sail"]
	ship.visible = hull > 0.0
	ship.scale = Vector3.ONE * maxf(0.001, hull * w)
	ship.position = Vector3(-0.36, 0.74, 0.24) * exit * w
	ship.rotation = Vector3(-0.29 * exit, -0.83 * hull - 0.18 * exit, 0.05 * billow - 0.41 * exit) * w
	sail.scale = Vector3(1, maxf(0.001, hoist), 0.12 + 1.04 * wind + 0.12 * billow)
	sail.rotation.y = 0.69 * hoist + 0.35 * wind + 0.08 * billow
	var deck := Basis.from_euler(ship.rotation)
	hips.position = ship.position + deck * (hips.position + Vector3(0, 0.135, 0.09) * hull * w)
	hips.basis = deck * hips.basis
	torso.rotation = torso.rotation.lerp(Vector3(-0.15 * sun + 0.18 * rope - 0.4 * wind + 0.04 * billow, 0.45 * wave, 0.16 * exit), w)
	head.rotation = head.rotation.lerp(Vector3(-0.65 * sun - 0.28 * hoist + 0.26 * wind, 0.69 * wave - 0.45 * exit, 0), w)
	var salute := sin(TAU * smoothstep(0.18, 0.33, p))
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.78 - 1.93 * wave, 0, 0.48 + wave * (0.17 + 0.43 * salute)), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.71, 0, -0.34 - 1.09 * exit), w)
	_rifle.rotation.x = lerpf(_rifle.rotation.x, 0.81, w)
	# Reach back to the mast, hauling down as the canvas rises.
	var chest := hips.transform * torso.transform
	var hold := ship.position + deck * Vector3(0, 1.47 - 0.39 * hoist + 0.18 * wind, -0.3)
	var reach := chest.affine_inverse() * hold - arm_l.position
	var grip := Basis(Quaternion(Vector3.DOWN, reach.normalized()))
	arm_l.basis = arm_l.basis.orthonormalized().slerp(grip, rope * w)
	arm_l.scale.y = lerpf(1.0, clampf(reach.length() / 0.54, 0.62, 1.24), rope * w)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_sails[i].rotation = _sails[i].rotation.lerp(Vector3(-0.18, s * 0.34, -s * (0.19 + 0.68 * wind + 0.06 * billow)), w)
		_sail_tips[i].rotation.z += s * (0.32 * rope - 0.52 * wind) * w
		_pennants[i].rotation.x += 0.48 * wind * w


func _death_extra(d: float) -> void:
	var slack := smoothstep(0.0, 0.26, d)
	var drop := smoothstep(0.24, 0.63, d)
	var cover := smoothstep(0.41, 0.74, d)
	var fold := smoothstep(0.25, 0.48, d)
	position.y = 0.0
	rotation = Vector3.ZERO
	hips.position = Vector3(0, hip_height - 0.66 * drop - 0.13 * cover, -0.12 * drop)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.999 * cover)
	torso.rotation = Vector3(-0.19 * slack + 1.56 * drop, 0, 0)
	head.rotation = Vector3(-0.56 * slack + 0.79 * drop, 0.51 * (slack - drop), 0)
	leg_l.rotation = Vector3(1.39 * drop, 0, 0.11)
	leg_r.rotation = Vector3(1.39 * drop, 0, -0.11)
	arm_l.rotation = Vector3(-0.87 * (1.0 - slack), 0, 0.48)
	arm_r.rotation = Vector3(-0.86, 0, -0.33)
	_rifle.rotation.x = 1.19 - 1.64 * drop
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_sails[i].rotation = Vector3(-0.18 + 1.4 * fold, s * 0.19, -s * (0.15 + 1.13 * slack))
		_sail_tips[i].rotation = Vector3(0, 0, -s * 0.96 * slack)
		_pennants[i].rotation = Vector3(-0.7 * slack, 0, 0)
		_pennant_ends[i].rotation = Vector3.ZERO
	_plume.rotation = Vector3(-0.52 * slack, 0, 0)
	_boat.rotation = Vector3.ZERO
	_sunrise.rotation.z = 0.0
	if fx != null:
		fx.visible = cover < 0.95
	if not props.has("shroud"):
		return
	var cloth: Node3D = props["shroud"]
	var fall := smoothstep(0.32, 0.77, d)
	var ripple := sin(PI * smoothstep(0.75, 0.86, d)) + 0.39 * sin(PI * smoothstep(0.86, 0.97, d))
	cloth.visible = fold > 0.0
	cloth.scale = Vector3(maxf(0.001, fold), 1.0 + 0.93 * (1.0 - fall), maxf(0.001, fold))
	cloth.rotation = Vector3(-0.94 * (1.0 - fall) - 0.088 * ripple, 0, 0.17 * (1.0 - fall) + 0.135 * ripple)
	cloth.position = Vector3(0, 1.43 * (1.0 - fall) + 0.131 * ripple, -0.23 * (1.0 - fall))


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if props.has("shroud"):
		props["shroud"].visible = false
		props["shroud"].scale = Vector3.ONE
