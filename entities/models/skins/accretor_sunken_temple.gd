extends "res://entities/models/accretor.gd"
## Sunken Temple, a skin for Accretor: the temple's five columns ride his
## rubble disk, its small side temples are his shoulder plates (_plates) and
## the fallen blocks between the columns are his rocks (_rocks).
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const COLUMNS := 5
const COLUMN_FAR := 0.96

## The columns, standing on the disk. Each pivot is at its column's foot, so
## it can tip over, stack or sink by itself. y is up while the disk is level.
var _columns: Array[Node3D] = []
var _dome: Node3D  ## The copper dome of the round temple over his head, at its lower rim.
## Weed hanging from the shoulders, left and right: rotation.x swings it
## forward and back, rotation.z sideways.
var _kelp_l: Node3D
var _kelp_r: Node3D


func _build() -> void:
	super()
	for i in COLUMNS:
		var c := pivot(column_place(i), _disk)
		c.rotation = column_lean(i)
		_columns.append(c)
	_dome = pivot(Vector3(0, 0.12, 0), head)
	_kelp_l = pivot(Vector3(0.36, 0.78, 0.24), torso)
	_kelp_r = pivot(Vector3(-0.36, 0.78, 0.24), torso)
	acts_recall = true
	stride = 0.45
	foot_lift = 0.16
	arm_swing = 0.38
	lean = 0.26
	motion_style({
		"breath_rate": 0.94, "breath": 2.0, "sway_rate": 0.53, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 9.0, "fidget_len": 2.4, "bounce": 0.4,
		"hip_roll": 0.35, "swagger": 0.44, "nod": -0.32, "tilt": 0.5,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "rise", "cast_amp": 1.2,
	})


## Where column `i` stands on the disk, and how the sea left it leaning.
static func column_place(i: int) -> Vector3:
	var a := TAU * (i + 0.28) / COLUMNS
	return Vector3(sin(a) * COLUMN_FAR, -0.24, cos(a) * COLUMN_FAR)


static func column_lean(i: int) -> Vector3:
	return Vector3([0.12, -0.10, 0.07, -0.14, 0.09][i], i * 1.1, [-0.09, 0.13, -0.12, 0.06, 0.11][i])


# The five broken shafts have different heights. Their capitals meet
# the same roof when they stand, with the front entrance closing last.
const HEIGHTS := [0.46, 0.38, 0.52, 0.42, 0.36]
const ORDER := [4, 2, 0, 1, 3]
var _home_lean: Array[Vector3] = [column_lean(0), column_lean(1), column_lean(2), column_lean(3), column_lean(4)]


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	var run := minf(stride_scale, 1.0)
	var still := 1.0 - maxf(cast_env(), maxf(windup_blend, attack_kick))
	var swell := sin(time * 0.94)
	var drag := gait_wave(-1.32)
	var f := flourish()
	var u := flourish_t()
	var tap := smoothstep(0.25, 0.39, u) - smoothstep(0.46, 0.85, u)
	var ring := sin((u - 0.39) * 38.0) * (1.0 - smoothstep(0.39, 0.92, u)) if u > 0.39 else 0.0
	_dome.position = Vector3(0, 0.12 + 0.045 * absf(ring) * f, 0)
	_dome.rotation = Vector3(0, 0, (-0.22 * (1.0 - smoothstep(0.23, 0.4, u)) + 0.13 * ring) * f)
	_dome.scale = Vector3.ONE
	if f > 0.0:
		var palm := Vector3(0.91 - 0.59 * tap, 1.08 + 0.15 * tap, 0.18)
		reach_for(arm_l, palm, smoothstep(0.0, 0.76, f))
		head.rotation.z += 0.11 * ring * f
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var buoy := sin(time * 0.94 - 0.96 * i)
		_plates[i].position = Vector3(side * 0.38, 0.74 + (0.08 * buoy + 0.053 * side * drag + 0.043 * ring * f) * still, 0)
		if i == 1:
			_plates[i].position.z -= 0.22 * f
		_plates[i].rotation = Vector3(-0.13 * run, 0, side * (0.07 * buoy + 0.09 * drag)) * still
	torso.rotation.x += 0.067 * swell * still * (1.0 - run)
	torso.rotation.z += 0.085 * gait_wave(-0.48) * still
	arm_l.rotation.x += 0.26 * run * still
	arm_r.rotation.x += 0.26 * run * still
	_tilt.position.z -= 0.13 * run * still
	_tilt.rotation.z += 0.14 * drag * still
	for i in COLUMNS:
		var c := _columns[i]
		c.position = column_place(i) + Vector3(0, 0.08 * sin(time * 1.1 + i * 1.9) + 0.055 * gait_wave(-1.1 - i), 0)
		c.rotation = _home_lean[i] + Vector3(0.12 * drag, 0, 0.06 * sin(time + i))
		c.scale = Vector3.ONE
	var lash := 0.34 * sin(PI * attack_kick) + 0.29 * cast_env() * sin(PI * cast_t())
	_kelp_l.rotation = Vector3(0.42 * run + 0.18 * drag + 0.14 * swell + lash, 0, 0.16 * sin(time * 1.15))
	_kelp_r.rotation = Vector3(0.39 * run - 0.18 * drag + 0.13 * sin(time - 1.2) + lash, 0, 0.16 * sin(time * 1.15 + 0.9))


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var left := recall_left
	var span := maxf(1.0, recall_t + left - 1.8)
	var close := smoothstep(2.0, 1.35, left)
	var sink := smoothstep(1.49, 0.99, left)
	var rise := smoothstep(0.85, 0.0, left)
	var rock := sin(PI * 2.0 * smoothstep(1.18, 0.12, left))
	var altar := Transform3D(Basis(Vector3.BACK, 0.14 * rock), Vector3(0, -0.4 * sink + 1.21 * rise, 0))
	var settle := smoothstep(0.0, 0.89, recall_t)
	# Brake the orbit once, then carry the whole ring on the same frame
	# as the roof. Choose the nearest whole turn at the start of recall.
	var start := (time - recall_t) * 0.9
	var yaw := start + angle_difference(start, -TAU * 0.28 / COLUMNS) * settle
	_disk.rotation.y = lerp_angle(_disk.rotation.y, yaw, w)
	_disk.scale = _disk.scale.lerp(Vector3.ONE, w)
	_tilt.rotation = _tilt.rotation.lerp(Vector3(0, 0, 0.14 * rock), settle * w)
	_tilt.position = _tilt.position.lerp(altar * Vector3(0, 1.2 - 1.07 * close, 0), w)
	var orbit := _tilt.transform * _disk.transform
	var tremor := 0.0
	for i in COLUMNS:
		var t := clampf(5.0 * recall_t / span - ORDER[i], 0.0, 1.0)
		var seat := smoothstep(0.0, 0.84, t)
		var thud := sin(PI * smoothstep(0.78, 1.0, t))
		tremor += thud
		var a := TAU * i / COLUMNS
		var place := Vector3(0.57 * sin(a), 0.28 + 0.47 * sin(PI * seat) + 0.052 * thud, 0.57 * cos(a))
		var size := Vector3(2.18, 1.31 / (HEIGHTS[i] + 0.1), 2.18)
		var upright := Basis.from_euler(Vector3(0, a, thud * 0.1)) * Basis.from_scale(size)
		var target := orbit.affine_inverse() * altar * Transform3D(upright, place)
		_columns[i].transform = _columns[i].transform.interpolate_with(target, w * seat)
	var fold := smoothstep(2.44, 1.77, left)
	_arm(arm_l, Vector3(-1.31, 0, -0.57), w * fold)
	_arm(arm_r, Vector3(-1.38, 0, 0.57), w * fold)
	head.rotation.x += 0.31 * fold * w
	hips.position.y -= 0.046 * tremor * w
	hips.position = hips.position.lerp(altar * Vector3(0, 0.42, 0), close * w)
	hips.scale = Vector3.ONE * (1.0 - 0.91 * close * w)
	var chest := hips.transform * torso.transform
	var roof := altar * Transform3D(Basis.IDENTITY.scaled(Vector3(2.15, 1.55, 2.15)), Vector3(0, 1.46, 0))
	_dome.transform = _dome.transform.interpolate_with((chest * head.transform).affine_inverse() * roof, close * w)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var wing := altar * Transform3D(Basis.IDENTITY, Vector3(side * 0.57, 1.31, 0))
		_plates[i].transform = _plates[i].transform.interpolate_with(chest.affine_inverse() * wing, close * w)


func _death_extra(d: float) -> void:
	var cap := smoothstep(0.0, 0.36, d)
	var sit := smoothstep(0.19, 0.56, d)
	var jolt := sin(PI * smoothstep(0.54, 0.65, d))
	position.y = 0.0
	hips.position = Vector3(0, 0.86 - 0.62 * sit + 0.05 * jolt, -0.18 * sit)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.21 * cap + 0.54 * sit - 0.09 * jolt, 0, -0.11 * sit)
	head.rotation = Vector3(0.48 * cap, 0, 0)
	leg_l.rotation = Vector3(-1.29 * sit, 0, 0.49 * sit)
	leg_r.rotation = Vector3(-1.31 * sit, 0, -0.46 * sit)
	arm_l.rotation = Vector3(-0.56 * sit, 0, 0.23 + 0.52 * sit)
	arm_r.rotation = Vector3(-0.43 * sit, 0, -0.23 - 0.51 * sit)
	var chest := hips.transform * torso.transform
	var cap_at := Transform3D(Basis.from_euler(Vector3(0.29, 0, -0.64)), Vector3(0.44, 0.16 + 0.07 * jolt, 0.71))
	_dome.transform = _dome.transform.interpolate_with((chest * head.transform).affine_inverse() * cap_at, cap)
	for i in 2:
		var slide := smoothstep(0.09 + i * 0.09, 0.43 + i * 0.1, d)
		var side := -1.0 if i == 0 else 1.0
		var tumble := Basis.from_euler(Vector3(0.21, -0.36 * side, -1.33 * side))
		var at := Vector3(side * 0.81, 0.16 + 0.04 * jolt, -0.23 + i * 0.4)
		_plates[i].transform = _plates[i].transform.interpolate_with(chest.affine_inverse() * Transform3D(tumble, at), slide)
	# The parent stops updating the hanging gear on death. Settle it
	# from the same impact even if a recall interrupted a flourish.
	_boot.rotation = Vector3(-0.76 * sit, 0, 0.21 * jolt)
	_chain.rotation = Vector3(-0.38 * sit, 0, -0.25 * jolt)
	_tags.rotation = Vector3(-0.28 * sit, 0, 0.29 * jolt)
	_kelp_l.rotation = Vector3(-0.47, 0, 0.38) * sit
	_kelp_r.rotation = Vector3(-0.56, 0, -0.43) * sit
	# Collapse the ring in place, leaving an opening forward of the heap.
	var drop := smoothstep(0.12, 0.57, d)
	_tilt.position = Vector3(0, 1.2 - 1.11 * drop, 0)
	_tilt.rotation = Vector3(0.22, 0, 0.12) * (1.0 - drop)
	_disk.rotation.y = lerp_angle((time - d * DEATH_TIME) * 0.9, 0.0, drop)
	_disk.scale = Vector3.ONE
	for i in COLUMNS:
		var fall := smoothstep(0.12 + 0.037 * i, 0.49 + 0.032 * i, d)
		var a := TAU * (i + 0.29) / COLUMNS
		var foot := Vector3(0.82 * sin(a), 0.028, 0.72 * cos(a) - 0.15)
		_columns[i].position = _columns[i].position.lerp(foot, fall)
		_columns[i].rotation = _columns[i].rotation.lerp(Vector3(0, a, -1.54), fall)
	for i in _rocks.size():
		var a := TAU * i / _rocks.size()
		var at := Vector3(0.87 * sin(a), 0.01, 0.73 * cos(a))
		_rocks[i].position = _rocks[i].position.lerp(at, drop)
		_rocks[i].rotation = _rocks[i].rotation.lerp(Vector3(0, a, 0.16 * i), drop)
	_core_mat.emission_energy_multiplier = 2.4 * (1.0 - sit)
	if props.has("crab"):
		_scuttle(d, drop)


func _scuttle(d: float, drop: float) -> void:
	var crab: Node3D = props["crab"]
	var emerge := smoothstep(0.51, 0.69, d)
	var pinch := smoothstep(0.67, 0.75, d)
	var walk := smoothstep(0.74, 0.99, d)
	var beat := sin(TAU * 3.0 * walk)
	crab.visible = emerge > 0.0
	crab.position = Vector3(-0.08 - 0.91 * walk, 0.033 * absf(beat), 0.39 + 0.51 * emerge - 0.23 * walk)
	crab.scale = Vector3.ONE * maxf(0.01, 1.23 * emerge)
	crab.rotation = Vector3(0, 0.18 * beat, -0.12 * beat)
	var claw: Node3D = props["crab/claw_l"]
	var other: Node3D = props["crab/claw_r"]
	claw.rotation = Vector3(-0.8 * pinch, 0, 0.24 * beat)
	other.rotation = Vector3(-0.47 * beat, 0, -0.17 * beat)
	# One of the loose stones lands in front of the claw. Once pinched
	# it follows the claw instead of the ring, even on the little hops.
	var grip := crab.transform * claw.transform * Vector3(0.09, 0.036, 0.16)
	var block := Vector3(0.17, 0.075, 1.01).lerp(grip, pinch)
	var disk := _tilt.transform * _disk.transform
	_rocks[0].position = _rocks[0].position.lerp(disk.affine_inverse() * block, drop)
	_rocks[0].rotation.z = 0.31 * pinch + 0.13 * beat


func on_revive() -> void:
	super()
	if props.has("crab"):
		var crab: Node3D = props["crab"]
		crab.visible = false
		crab.transform = Transform3D.IDENTITY
		props["crab/claw_l"].rotation = Vector3.ZERO
		props["crab/claw_r"].rotation = Vector3.ZERO
