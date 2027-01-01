extends "res://entities/models/infall.gd"
## Nautilus, a skin for Infall: a brass diver who lives in a great striped
## shell. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/infall_nautilus.py) and rest at zero turn unless
## the line says otherwise. The four links of her `_tail` and the three of her
## `_cable` carry nothing here; `_rocks` holds the little fish bones that ride
## in the disc, and the disc is glowing sea dust.

var _shell: Node3D  ## The whole shell, hung from her waist. Turn x to swing it back (positive) or forward, z to tilt it sideways.
var _hatch: Node3D  ## The leathery hood at the back of the shell's mouth, hinged at its rear edge. At rest it stands open behind her; turn x forward (up to 1.5) to close it over the mouth.
var _feelers: Array[Node3D] = []  ## Six soft feelers from the collar, from her left (0) round the front to her right (5). Each rests with its y turn facing outward, so x lifts it out (negative) or tucks it in to the chest, z sways it.
var _feelers_low: Array[Node3D] = []  ## The lower half of each feeler, a child of the upper one: the same turns.
var _lamps: Array[Node3D] = []  ## The two lamps on the sides of the helmet, left (0) and right (1): turn y to aim, x to nod.

const FEELER_AT := [74.0, 44.0, 15.0, -15.0, -44.0, -74.0]
## The gas of the disc: sea green dust with a pearl edge.
const DUST := [Color("1f6f68"), Color("7fd9c4"), Color("fff3dc")]


func _build() -> void:
	super()
	_shell = pivot(Vector3(0, -0.02, 0), _body)
	_hatch = pivot(Vector3(0, 0.02, -0.215), _shell)
	for i in 6:
		var a := deg_to_rad(FEELER_AT[i])
		var up := pivot(Vector3(sin(a) * 0.235, 0.505, cos(a) * 0.19 + 0.004), torso)
		up.rotation.y = a
		_feelers.append(up)
		_feelers_low.append(pivot(Vector3(0, -0.17, 0.075), up))
	for s: float in [1.0, -1.0]:
		_lamps.append(pivot(Vector3(0.232 * s, 0.10, 0.03), head))
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], DUST[i])
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	if dying:
		# Infall captures the suit on the cut. Include the shell and soft joints
		# in the same fixed starting pose, even if she was banking or listening.
		if death_t == 0.0:
			_joints.append(_shell)
			_joints.append(_hatch)
			_joints.append_array(_feelers)
			_joints.append_array(_feelers_low)
			_joints.append_array(_lamps)
			_from.resize(_joints.size())
			_capture_pose()
		return
	var tide := _drift * 1.46
	var swim := _drag
	var stroke := _drift * 4.25
	var thrust := pow(maxf(0.0, sin(stroke)), 2.0)
	var bank := sin(stroke * 0.5)
	var breath := sin(tide - 0.48)
	var free := (1.0 - maxf(windup_blend, attack_kick)) * (1.0 - maxf(_clock_hold, _ring_hold))
	if cast_pulse > 0.0:
		free *= 1.0 - cast_env()
	if stunned:
		free = 0.0
	var listen := flourish() * free
	var knock := _knock(flourish_t() * 2.3, 0.78) * listen
	# Fill, squeeze, coast. The shell starts the stroke, the shoulders
	# follow and the trailing arms open again at the end of the glide.
	var lift := lerpf(0.115 * breath, 0.07 * sin(stroke - 0.7) + 0.05 * thrust, swim)
	var sway := lerpf(0.066 * sin(tide * 0.52), 0.135 * bank, swim)
	_body.position = _body.position.lerp(Vector3(sway, WAIST + 0.085 + lift, swim * (0.16 * thrust - 0.055)), free)
	_body.rotation = _body.rotation.lerp(Vector3(0.055 * breath + swim * (0.19 + 0.23 * thrust),
			-0.18 * bank * swim, -1.42 * sway), free)
	torso.rotation = torso.rotation.lerp(Vector3(-0.09 + 0.14 * swim, 0.17 * sin(tide * 0.55), 0.05 * breath), free)
	head.rotation = head.rotation.lerp(Vector3(0.10 - 0.26 * swim + 0.11 * cos(tide), 0.46 * sin(tide * 0.58), -0.12 * breath), free)
	var sweep := _tow * (0.77 + 0.36 * sin(stroke - 0.8))
	_limb(1.0, Vector3(-0.38 + sweep, 0.21, 0.86 + 0.16 * breath), Vector3(-0.86 + 0.57 * _tow, 0, -0.19), free)
	_limb(-1.0, Vector3(-0.84 + 1.33 * sweep, -0.24, -0.66 - 0.28 * swim), Vector3(-1.24 + 0.98 * _tow, 0, 0.22), free)
	_disc.rotation.z += free * (0.17 * sin(tide - 0.8) + 0.31 * bank * swim)
	_shell.rotation = Vector3(0.10 * cos(tide) + swim * (0.14 - 0.64 * thrust),
			0.21 * sin(tide * 0.55), 0.16 * sin(tide - 0.7) + 0.32 * swim * sin(stroke * 0.5 + 0.7))
	_hatch.rotation.x = 0.12 * breath + swim * (0.40 * thrust - 0.16)
	_listen(listen, knock)
	for i in 6:
		var lag := tide * 1.42 - i * 0.74
		var taste := pow(maxf(0.0, sin(lag)), 3.0)
		var side := sin(deg_to_rad(FEELER_AT[i]))
		var trail := _tow * (0.52 + 0.18 * cos(stroke - i * 0.27))
		_feelers[i].rotation = Vector3(-0.18 - 0.53 * taste + trail * (1.0 - absf(side)) - 0.42 * attack_kick,
				deg_to_rad(FEELER_AT[i]), 0.18 * cos(lag) + side * trail)
		_feelers_low[i].rotation = Vector3(0.36 * sin(lag - 1.1) + 0.25 * trail, 0, 0.24 * cos(lag - 0.93) + side * trail)
		_fold_feeler(i, listen * ease01((flourish_t() - 0.33) / 0.17))
	for i in 2:
		_lamps[i].rotation = Vector3(0.26 * sin(tide + i), 0.54 * sin(tide * 0.84 - i * 0.75), 0)


# Two little rebounds against the rim, followed by a longer pause.
func _knock(t: float, at: float) -> float:
	return exp(-pow((t - at) / 0.09, 2.0)) + 0.85 * exp(-pow((t - at - 0.32) / 0.09, 2.0))


func _listen(w: float, tap: float) -> void:
	torso.rotation = torso.rotation.lerp(Vector3(0.19, 0.31, -0.18), w)
	head.rotation = head.rotation.lerp(Vector3(0.54, 0.66, -0.39), w)
	_limb(1.0, Vector3(0.17, 0, 0.33), Vector3(-0.48, 0, -0.18 - 0.40 * tap), w)
	hand_l.rotation.z = -0.31 * w - 0.36 * tap
	_shell.rotation.z += 0.18 * w - 0.09 * tap
	_hatch.rotation.x += 0.26 * tap


func _fold_feeler(i: int, w: float) -> void:
	_feelers[i].rotation.x = lerpf(_feelers[i].rotation.x, 0.20, w)
	_feelers[i].rotation.z = lerpf(_feelers[i].rotation.z, 0.32 * cos(deg_to_rad(FEELER_AT[i])), w)
	_feelers_low[i].rotation = _feelers_low[i].rotation.lerp(Vector3(0.32, 0, 0.40), w)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("shell"):
		return
	var house: Node3D = props["shell"]
	var door: Node3D = props["shell/hatch"]
	house.visible = w > 0.0
	_body.visible = true
	_body.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		house.transform = Transform3D.IDENTITY
		door.rotation.y = 0.0
		return
	var t := recall_t
	var tap := _knock(t, 0.42)
	var answer := ease01((t - 0.59) / 0.89)
	var open := ease01((t - 1.15) / 0.95)
	var coil := ease01((3.68 - recall_left) / 2.24)
	var tuck := ease01((3.30 - recall_left) / 1.65)
	var inside := ease01((2.92 - recall_left) / 1.46)
	var shut := ease01((1.50 - recall_left) / 0.54)
	var spin := ease01((1.03 - recall_left) / 1.03)
	var ripple := sin(4.1 * t)
	var arc := coil * TAU
	var size := (0.68 + 0.025 * ripple + 0.09 * sin(PI * answer)) * answer * w
	house.scale = Vector3.ONE * maxf(0.002, size * (1.0 - 0.993 * spin))
	house.position = Vector3(0.53 * (1.0 - coil), 0.035 * (1.0 + ripple) + 0.18 * open + 0.72 * spin, -0.23 + 0.30 * coil)
	house.rotation = Vector3(-0.51 * open, 0.22 + 0.15 * ripple + TAU * spin, 0.09 * ripple - TAU * spin)
	door.rotation.y = (2.05 * open + 0.12 * ripple * open) * (1.0 - shut) * w
	# Turn an ear to the answer, back into the lit opening, then vanish
	# before the hatch sweeps across the team-coloured lip.
	_listen(w * (1.0 - open), tap * w)
	var perch := Vector3(-0.53 * answer, WAIST + 0.06 * ripple - 0.07 * tap, 0.31 * answer)
	var mouth := house.position + house.basis * Vector3(0, 0.82, 0.02)
	var at := perch.lerp(mouth, coil) + Vector3(0.14 * sin(arc), 0.23 * sin(PI * coil), 0.44 * sin(PI * coil))
	_body.position = _body.position.lerp(at, w)
	_body.rotation = _body.rotation.lerp(Vector3(-0.17 * open, -0.47 * open + arc, 0.20 * ripple + 0.46 * sin(arc)), w)
	head.rotation.y = lerpf(head.rotation.y, 1.08 - 1.0 * coil, open * w)
	_limb(-1.0, Vector3(-0.41 - 0.44 * open, 0, -0.57 - 0.68 * open + 1.05 * tuck), Vector3(-1.61 + 0.86 * open - tuck, 0, 0), w)
	_limb(1.0, Vector3(-1.05, 0, 1.28 - 1.05 * tuck), Vector3(-0.53 - tuck, 0, 0), open * w)
	_shell.rotation.x += w * (-0.34 * open + 0.72 * coil)
	_hatch.rotation.x += tuck * w
	for i in 6:
		_fold_feeler(i, w * maxf(tuck, answer * (1.0 - open)))
	_body.scale = Vector3.ONE * (1.0 - 0.998 * inside * w)
	_body.visible = inside * w < 0.985
	if fx != null:
		fx.visible = inside * w < 0.60


func _death_extra(d: float) -> void:
	# The buoyancy fails in two beats. Roll onto the flat side of the coil
	# so the helmet and the lower shoulder come to rest beside it.
	transform = Transform3D.IDENTITY
	var sink := ease01((d - 0.065) / 0.45)
	var roll := ease01((d - 0.20) / 0.43)
	var bump := sin(PI * ease01((d - 0.63) / 0.14))
	var hood := ease01((d - 0.65) / 0.23)
	var flash := sin(PI * ease01(d / 0.12)) + 0.8 * sin(PI * ease01((d - 0.16) / 0.10))
	_fade_glow((0.65 + 0.85 * flash) * (1.0 - ease01((d - 0.23) / 0.37)))
	_body.position = Vector3(0.08 * roll, WAIST + 0.04 - 0.16 * sink - 0.59 * roll + 0.045 * bump, 0.07 * sink)
	_body.rotation = Vector3(0.13 * sin(PI * roll), 0.31 * roll, 1.56 * roll - 0.08 * bump)
	torso.rotation = Vector3(0.28 * sink, -0.12 * roll, 0.04 * roll)
	head.rotation = Vector3(0.38 * sink, 0.28 * roll, -0.10 * bump)
	arm_l.rotation = Vector3(-0.41 - 0.77 * sink, 0, 0.75 - 1.29 * roll)
	_fore_l.rotation = Vector3(-0.92 + 0.34 * roll, 0, -0.53 * roll)
	arm_r.rotation = Vector3(-0.76 - 0.63 * sink, 0, -0.51 + 0.65 * roll)
	_fore_r.rotation = Vector3(-0.80 + 0.64 * roll, 0, 0.16)
	hand_l.rotation = Vector3(0, 0, -0.43 * hood)
	hand_r.rotation = Vector3.ZERO
	_shell.rotation = Vector3(0.42 * sin(PI * sink), 0.08 * roll, 0.29 * sin(PI * roll) + 0.09 * bump)
	_hatch.rotation.x = -0.22 * sink + 1.06 * hood + 0.14 * sin(PI * ease01((d - 0.87) / 0.12))
	for i in 6:
		var reach := ease01((d - 0.13 - 0.025 * i) / 0.27)
		var slack := ease01((d - 0.57 - 0.049 * i) / 0.17)
		var side := sin(deg_to_rad(FEELER_AT[i]))
		_feelers[i].rotation = Vector3(-0.62 * reach + 0.91 * slack, deg_to_rad(FEELER_AT[i]),
				-0.58 * reach + 0.31 * slack * side)
		_feelers_low[i].rotation = Vector3(-0.31 * reach + 0.72 * slack, 0, -0.61 * slack)
	for i in 2:
		_lamps[i].rotation = Vector3(0.38 * sink - 0.32 * flash, (0.5 - i) * (0.76 + 0.42 * flash), 0)
	var dark := ease01((d - 0.09) / 0.37)
	_disc.rotation = TILT * (1.0 - dark)
	_disc.position = Vector3.ZERO
	_disc.scale = Vector3.ONE * (1.0 - 0.995 * dark)
	_gas_mat.set_shader_parameter("power", (1.0 + flash) * (1.0 - dark))
	_blend_pose(ease01(d / 0.26))
	# Keep the fish bones at their captured positions as the dust goes out.
	var bones := _stone_start.interpolate_with(Transform3D(Basis(Vector3.UP, _turn + 0.5), Vector3.ZERO), dark)
	bones.origin.y = lerpf(_stone_start.origin.y, 0.035, dark * dark) + 0.07 * sin(PI * ease01((d - 0.46) / 0.12))
	_rocks.transform = (_body.transform * _disc.transform).affine_inverse() * bones


func on_revive() -> void:
	_turn = 0.0
	_joints.clear()
	_from.clear()
	super()
	_recall_pose(0.0)
