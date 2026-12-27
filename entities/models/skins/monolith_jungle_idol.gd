extends "res://entities/models/monolith.gd"
## Jungle Idol, a skin for Monolith: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _eye: Node3D  ## The jade eye. Turn it a little to look: at most 0.25 each way.
var _lid_t: Node3D  ## Upper lid, a stone shell. rotation.x 0 shuts it, -1.15 is wide open.
var _lid_b: Node3D  ## Lower lid. rotation.x 0 shuts it, 1.15 is wide open.
var _brow: Node3D  ## The heavy brow slab. rotation.x frowns (positive), position.y lifts it.
var _jaw: Node3D  ## Lower lip and teeth. position.y -0.09 opens the mouth, rotation.x drops it.
var _crown: Node3D  ## The stepped crown, plumes, moss and its team light: the top blocks.
var _vines: Array[Node3D] = []  ## Hanging vines: front right, front left, back left, back right.
var _bird: Node3D  ## The toucan on the crown. It turns its head by turning whole.


func _build() -> void:
	super()
	_eye = pivot(Vector3(0, 1.28, 0.335), _slab)
	_lid_t = pivot(Vector3(0, 1.28, 0.345), _slab)
	_lid_b = pivot(Vector3(0, 1.28, 0.345), _slab)
	_brow = pivot(Vector3(0, 1.56, 0.1), _slab)
	_jaw = pivot(Vector3(0, 0.75, 0.15), _slab)
	_crown = pivot(Vector3(0, 1.72, 0), _slab)
	for at: Vector3 in [Vector3(-0.47, 1.77, 0.385), Vector3(0.48, 1.77, 0.385), Vector3(0.42, 1.77, -0.35), Vector3(-0.44, 1.77, -0.35)]:
		_vines.append(pivot(at, _slab))
	_bird = pivot(Vector3(0.33, 1.963, 0.17), _slab)
	acts_recall = true
	motion_style({
		"breath": 0.0, "sway": 0.0, "fidget": "dip", "fidget_every": 11.0, "fidget_len": 2.8,
		"bounce": 0.0, "hip_roll": 0.0, "tilt": 0.0, "swagger": 1.0,
		"atk_lean": 0.8, "atk_follow": 2.2, "cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_idol()
	super(delta)
	var stare := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	for i in _debris.size():
		_debris[i].position.y -= 0.35 + 0.21 * i
	if time <= 0.0:
		# Preserve the original mesh bindings, including the resting lid angles.
		_lid_t.rotation.x = -1.15 * 0.72
		_lid_b.rotation.x = 1.15 * 0.72
		_jaw.position.y = 0.744
		for i in _vines.size():
			_vines[i].rotation = Vector3(0.05 if i > 1 else -0.05, 0, 0.06 * sin(i * 1.9))
		_bird.rotation.y = lerp_angle(_bird.rotation.y, 0.5, 0.2)
		return

	var grind := flourish() if not dying else 0.0
	var run := move_blend
	var free := (1.0 - stare) * (1.0 - windup_blend)
	var sway := cos(gait_phase) * run
	var land := pow(absf(sin(gait_phase - 0.12)), 8.0) * run
	var settle := pow(absf(sin(gait_phase - 0.56)), 6.0) * run
	_slab.position.y -= 0.008 * sin(time * 1.4) * idle_weight() + 0.065 * land
	_slab.position.x = -0.082 * sway * free
	_slab.rotation.z += 0.075 * sway * free
	_slab.rotation.y -= 0.14 * flourish()
	for i in 2:
		var lift := leg_pose(PI * i).y
		_legs[i].position.y += 0.084 * lift * free
	# Load the upper block, then let its weight catch up after the feet hit.
	var turn := 0.21 * grind + 0.065 * sin(gait_phase - 0.5) * run
	var shudder := 0.013 * sin(time * 27.0) * grind
	_crown.rotation = Vector3(0.046 * (land - settle), turn, shudder - 0.06 * sway)
	_crown.position = Vector3(0.035 * sway, 1.72 + 0.047 * (land - settle) + shudder, 0)
	_bird.position = _crown.position + _crown.basis * Vector3(0.33, 0.243, 0.17)
	_bird.rotation = Vector3(-0.15 * settle, 0.5 + turn, 0.05 * sway)
	_brow.position.y += 0.025 * grind - 0.027 * settle - 0.02 * stare
	_brow.rotation = Vector3(0.05 * stare, turn * 0.42, 0)
	_jaw.position.y -= 0.045 * stare + 0.065 * grind + 0.035 * land
	var t := fmod(time, 5.5)
	var open := smoothstep(0.12, 0.95, t) - smoothstep(4.62, 5.45, t)
	var glance := smoothstep(1.05, 1.38, t) - 2.0 * smoothstep(2.38, 2.89, t) + smoothstep(3.8, 4.25, t)
	_gaze(maxf(maxf(open, run), stare), 0.25 * glance * free * (1.0 - run))
	for i in _vines.size():
		var back := -1.0 if i > 1 else 1.0
		_vines[i].rotation = Vector3(-0.075 * back + 0.21 * run - 0.18 * stare,
				0, 0.12 * sin(time * 1.3 + i * 1.9) + 0.23 * sin(gait_phase - 0.7) * run)
		_stone(i, idle_weight() * free, grind)


func _gaze(open: float, look: float) -> void:
	_lid_t.rotation.x = -1.15 * open
	_lid_b.rotation.x = 1.15 * open
	_eye.rotation.y = look
	_eye.visible = open > 0.015


# The orbiting fragments double as stone chips released from the crown.
func _stone(i: int, quiet: float, grind: float) -> void:
	var rock := _debris[i]
	var u := clampf((flourish_t() - 0.11 * i - 0.1) / 0.41, 0.0, 1.0)
	var chip := sin(PI * u) * minf(1.0, grind * 4.0)
	var side := 1.0 if i % 2 == 0 else -1.0
	var radius := 0.9 + (i % 2) * 0.15
	var point := Vector3(side * (0.49 + 0.23 * u), 2.18 - 2.12 * u * u, 0.45 - 0.3 * i)
	rock.scale = Vector3.ONE * lerpf(1.0, 0.001 + 0.48 * chip, quiet)
	rock.position = rock.position.lerp(point - rock.basis.x * radius, quiet)
	rock.visible = quiet < 0.999 or chip > 0.01
	if not rock.visible:
		# Even a hidden bone can leave a dot of outline at its origin.
		rock.position = _slab.position + Vector3.UP * 0.55


func _reset_idol() -> void:
	_slab.scale = Vector3.ONE
	_slab.position.x = 0.0
	_brow.position = Vector3(0, 1.56, 0.1)
	_jaw.position = Vector3(0, 0.75, 0.15)
	_jaw.rotation = Vector3.ZERO
	for i in 2:
		_legs[i].scale = Vector3.ONE
		_legs[i].position.x = -0.3 if i == 0 else 0.3
		_legs[i].rotation.z = 0.0
	for rock in _debris:
		rock.scale = Vector3.ONE
		rock.visible = true
	_eye.visible = true
	if props.has("vines"):
		props["vines"].visible = false
		props["tree"].visible = false


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("vines"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.6), 0.0, 1.0)
	var scan := smoothstep(0.0, 0.07, p) - 2.0 * smoothstep(0.1, 0.18, p) + smoothstep(0.21, 0.26, p)
	_gaze(lerpf(_lid_b.rotation.x / 1.15, 1.0 - smoothstep(0.18, 0.36, p), w),
			lerpf(_eye.rotation.y, 0.25 * scan, w))
	var grip := smoothstep(0.46, 0.62, p)
	var sink := 0.28 * smoothstep(0.58, 0.64, p) + 0.32 * smoothstep(0.73, 0.79, p) + 0.4 * smoothstep(0.93, 1.0, p)
	var haul := 1.0 - smoothstep(0.05, 1.48, recall_left)
	var pull := sin(PI * sink * 3.0) * w
	var rise := (1.04 * haul - 0.085 * sin(TAU * haul)) * w
	_slab.position.y += rise - 0.43 * sink * w
	_slab.scale.y = 1.0 - 0.39 * sink * w
	_slab.rotation.z += 0.046 * pull
	_crown.rotation.y += 0.1 * pull
	_brow.position.y -= 0.07 * grip * w
	for leg in _legs:
		leg.position.y += rise - 0.43 * sink * w
		leg.scale.y = 1.0 - 0.96 * sink * w
	for rock in _debris:
		if not rock.visible:
			rock.position = _slab.position + Vector3.UP * 0.55
	var vines: Node3D = props["vines"]
	vines.visible = p > 0.04
	vines.position.y = rise
	var width := 1.0 + (0.24 - 0.29 * grip) * w
	vines.scale = Vector3(width, 1.0 - 0.47 * sink * w, width)
	_climb(props["vines/a"], p, grip, w)
	_climb(props["vines/b"], p - 0.065, grip, w)
	_climb(props["vines/c"], p - 0.09, grip, w)
	_climb(props["vines/d"], p - 0.025, grip, w)


func _climb(bundle: Node3D, p: float, grip: float, w: float) -> void:
	var length := smoothstep(0.04, 0.47, p)
	bundle.visible = length > 0.0
	bundle.scale = Vector3(1.0 + 0.28 * grip, maxf(0.001, length * (1.12 + 0.035 * sin(time * 4.7 + p * 32.0)) * w), 1.0)
	bundle.rotation.x = -0.075 * grip
	bundle.rotation.z = 0.1 * sin(PI * length) + 0.055 * grip


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	scale = Vector3.ONE
	var crack := smoothstep(0.03, 0.18, d)
	var split := smoothstep(0.18, 0.52, d)
	var stop := sin(PI * clampf((d - 0.52) / 0.1, 0.0, 1.0))
	_gaze(1.0 - smoothstep(0.08, 0.27, d), 0)
	# One solid slab. Break along its horizontal joints, dropping the upper
	# courses to the opposite side so the sapling has room in the seam.
	_slab.position = Vector3(-0.14 * split, 0.45 - 0.22 * split, 0)
	_slab.rotation = Vector3(0.08 * split, 0, 0.31 * split + 0.025 * stop)
	_crown.position = Vector3(0.13 * crack + 0.92 * split, 1.72 - 0.64 * split, 0.04 * split)
	_crown.rotation = Vector3(0, -0.22 * split, -0.96 * split - 0.08 * stop)
	_bird.position = _crown.position + _crown.basis * Vector3(0.33, 0.243, 0.17)
	_bird.rotation = Vector3(0, 0.5, -0.31 * split)
	_brow.position += Vector3(0.11 * crack + 0.56 * split, -0.25 * split, 0.05 * split)
	_brow.rotation = Vector3(0, 0, -0.89 * split)
	_jaw.position += Vector3(-0.14 * split, -0.09 * split, 0)
	_jaw.rotation.z = 0.17 * split
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_legs[i].position = Vector3(side * (0.30 + 0.16 * split), 0.45 - 0.18 * split, 0)
		_legs[i].rotation = Vector3(0, 0, -side * 0.29 * split)
	for i in _vines.size():
		_vines[i].rotation = Vector3(-0.12, 0, 0.25 * split)
		_debris[i].visible = false
		_debris[i].position = _slab.position + Vector3.UP * 0.55
	if props.has("tree"):
		var tree: Node3D = props["tree"]
		var grow := smoothstep(0.53, 0.94, d)
		tree.visible = grow > 0.0
		tree.position = Vector3(-0.09, 1.65, 0.18)
		tree.scale = Vector3.ONE * (0.001 + 1.19 * grow + 0.09 * sin(PI * smoothstep(0.81, 1.0, d)))
		tree.rotation.z = 0.08 * sin(TAU * grow)


func on_revive() -> void:
	super()
	_reset_idol()
