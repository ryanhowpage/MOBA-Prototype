extends "res://entities/models/launchpad.gd"
## Turtle Island, a Deep Space skin for Launchpad: a great sea turtle with a
## beach on its back. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _deck       the shell with the beach, both coconuts, the palm's trunk and the lookout
##   head        the beach hut
##   _tower_arm  the driftwood boom, and _pad the woven raft that hangs from it
##   _legs/_rods the shoulder and the wrist of each flipper: the skin between
##               them stretches, so _jack() still walks it

var _neck: Node3D  ## The neck, where it leaves the shell. -Z pulls the head in (0.3 hides it).
var _face: Node3D  ## The turtle's head on the end of the neck. +X nods down.
var _lid_l: Node3D  ## Its left eyelid. rotation.x 0 is open, 1.35 is shut.
var _lid_r: Node3D  ## Its right eyelid, the same way.
## The four paddles in the order of the legs, each hinged at its wrist, 8 cm off
## the floor. rotation.z lifts the tip, rotation.y sweeps it.
var _paddles: Array[Node3D] = []
var _palm: Node3D  ## The palm's crown, on top of its trunk.
var _flag: Node3D  ## The lookout's flag, hinged on its pole (flies toward -X).
var _hammock: Node3D  ## The hammock at the back of the beach. rotation.x swings it.


func _build() -> void:
	super()
	_neck = pivot(Vector3(0, -0.02, 0.44), _deck)
	_face = pivot(Vector3(0, 0.17, 0.16), _neck)
	_lid_l = pivot(Vector3(0.1254, 0.0794, 0.224), _face)
	_lid_r = pivot(Vector3(-0.1254, 0.0794, 0.224), _face)
	for i in 4:
		_paddles.append(pivot(Vector3(0, -0.2, 0), _rods[i]))
	_palm = pivot(Vector3(-0.565, 1.2, -0.505), _deck)
	_flag = pivot(Vector3(-0.68, 1.16, -0.36), _deck)
	_hammock = pivot(Vector3(-0.1, 0.44, -0.545), _deck)
	acts_recall = true
	motion_style({
		"breath_rate": 1.25, "breath": 0.2, "sway_rate": 0.64, "sway": 0.28,
		"fidget": "scan", "fidget_every": 11.6, "fidget_len": 3.2,
		"bounce": 0.1, "hip_roll": 0.15, "swagger": 0.75, "nod": -0.45,
		"atk_lean": 0.5, "atk_recoil": 0.45, "atk_follow": 2.35,
		"cast_snap": 2.1, "cast_accent": "recoil", "cast_amp": 0.5,
	})


var _last_shell: Transform3D
var _last_neck: Transform3D
var _last_face: Vector3
var _last_lid: float
var _last_feet: Array[Vector3] = []
var _last_fins: Array[Vector3] = []


func _wrist_floor(i: int) -> Vector3:
	return _legs[i].transform * _rods[i].transform * Vector3(0, -0.28, 0)


func _eyes(amount: float) -> void:
	_lid_l.rotation.x = 1.35 * amount
	_lid_r.rotation.x = 1.35 * amount


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_last_shell = _deck.transform
		_last_neck = _neck.transform
		_last_face = _face.rotation
		_last_lid = _lid_l.rotation.x / 1.35
		_last_feet.clear()
		_last_fins.clear()
		for i in 4:
			_last_feet.append(_wrist_floor(i))
			_last_fins.append(_paddles[i].rotation)
	if time > 0.0:
		_deck.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var swim := minf(1.0, stride_scale)
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var free := 1.0 - ease01(5.0 * action) if not stunned else 0.0
	var phase := time * 1.33
	var breath := sin(phase)
	var check := minf(1.0, 1.45 * flourish())
	var turn := ease01(check)
	var look := flourish_t()
	var blink := ease01((look - 0.45) / 0.045) * (1.0 - ease01((look - 0.54) / 0.05))
	var doze := ease01((-breath - 0.38) / 0.34) * (1.0 - swim)
	_eyes(lerpf(doze, blink, turn) * free)
	_neck.position = Vector3(-0.13 * turn, -0.02 + 0.13 * turn, 0.44 + 0.13 * turn + 0.16 * swim * free)
	_neck.rotation = Vector3(-0.15 * breath - 0.26 * turn, -1.04 * turn, 0.0)
	_face.rotation = Vector3(0.24 * doze - 0.15 * swim + 0.2 * action, 0.24 * sin(phase - 0.8) - 1.22 * turn, -0.16 * turn)
	_palm.rotation = Vector3(0.23 * sin(phase - 1.0) - 0.32 * swim, 0, 0.18 * sin(phase - 1.6) + 0.31 * action)
	_hammock.rotation.x = 0.23 * sin(phase - 0.65) + 0.28 * action
	_flag.position = Vector3(-0.68, 1.16, -0.36)
	_flag.rotation = Vector3(0, -0.64 * swim + 0.23 * sin(time * 4.1), 0.12 * sin(time * 3.5))
	if free <= 0.0:
		for fin in _paddles:
			fin.rotation = Vector3.ZERO
		return
	var height := HIP + 0.063 * breath + 0.086 * swim
	_deck.position.y = lerpf(_deck.position.y, height, free)
	_deck.rotation *= 1.0 - free
	_tower_arm.rotation *= 1.0 - free
	if free == 1.0:
		_hoist(0.08 * sin(phase - 1.3), 0.0)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var side := signf(spot.x)
		var offset := 0.0 if i == 0 or i == 3 else 0.5
		# Recover high, pull back low, then coast with the blades trailing.
		var cycle := fposmod(time * 0.56 + offset, 1.0)
		var reach := ease01(cycle / 0.29) - ease01((cycle - 0.31) / 0.31)
		var lift := sin(PI * minf(1.0, cycle / 0.32))
		var drift := sin(phase + offset * TAU)
		var sweep := lerpf(0.09 * drift, 0.64 * reach - 0.34, swim)
		var foot := spot + Vector3(side * (0.09 + 0.15 * swim), 0.04 + 0.03 * drift + swim * (0.08 + 0.19 * lift), sweep)
		_jack(i, _legs[i].position.lerp(_deck.transform * spot, free), _wrist_floor(i).lerp(foot, free))
		_paddles[i].rotation = Vector3(0, -side * sweep * 1.95, side * (0.13 + 0.12 * drift + 0.48 * lift * swim)) * free


func _recall_pose(w: float) -> void:
	var sea: Node3D = props.get("sea")
	if sea == null:
		return
	sea.visible = w > 0.0
	if w <= 0.0:
		sea.scale = Vector3.ONE
		return
	var foam: Node3D = props["sea/foam"]
	var spread := ease01(recall_t / 1.45) * ease01(recall_left / 0.36)
	var radius := 0.05 + 0.95 * spread * w
	sea.scale = Vector3(radius, 1, radius)
	foam.rotation.y = recall_t * 0.56
	foam.scale = Vector3.ONE * (0.97 + 0.055 * sin(recall_t * 4.3))
	var inhale := ease01((recall_t - 0.35) / 3.4)
	var dive := ease01((1.5 - recall_left) / 1.12)
	var tuck := ease01((1.95 - recall_left) / 1.22)
	var swell := 0.04 * sin(recall_t * 3.2)
	_deck.position.y = lerpf(_deck.position.y, HIP + 0.17 * inhale + swell, w)
	_deck.rotation.x = w * (0.42 * tuck - 0.08 * inhale)
	_neck.rotation = _neck.rotation.lerp(Vector3(-0.66 * inhale + tuck, 0, 0), w)
	_neck.position.z = lerpf(_neck.position.z, 0.48 + 0.09 * inhale - 0.22 * tuck, w)
	_face.rotation = _face.rotation.lerp(Vector3(-0.23 * inhale + 0.32 * tuck, 0, 0), w)
	_eyes(lerpf(_lid_l.rotation.x / 1.35, tuck, w))
	_palm.rotation.x -= 0.66 * tuck * w
	_hoist(0.0, 0.0)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var side := signf(spot.x)
		var fold := ease01((recall_t - 0.9 - i * 0.16) / 2.8)
		var foot := spot + Vector3(side * (0.19 - 0.45 * fold), 0.12 + 0.16 * fold + swell, -0.16 * fold)
		_jack(i, _deck.transform * spot, _wrist_floor(i).lerp(foot, w))
		_paddles[i].rotation = _paddles[i].rotation.lerp(Vector3(0, side * fold * 1.43, side * 0.22), w)
	# Sink the whole rig together. Collapse underwater to clear the team outline.
	var size := 1.0 - 0.999 * w * ease01((0.91 - recall_left) / 0.54)
	var sink := Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.DOWN * 1.48 * dive * w)
	_deck.transform = sink * _deck.transform
	for leg in _legs:
		leg.transform = sink * leg.transform


func _death_extra(d: float) -> void:
	super(d)
	var settle := ease01(d / 0.92)
	var release := ease01(d / 0.61)
	_deck.position = _last_shell.origin.lerp(Vector3(0, HIP, 0), release) - Vector3.UP * 0.30 * settle
	_deck.basis = _last_shell.basis.orthonormalized().slerp(Basis.IDENTITY, release)
	_neck.position = _last_neck.origin.lerp(Vector3(0, -0.14, 0.49), release)
	_neck.basis = _last_neck.basis.orthonormalized().slerp(Basis(Vector3.RIGHT, 0.87), release)
	_face.rotation = _last_face * (1.0 - release) + Vector3(-0.61, 0, 0.23) * settle
	_eyes(lerpf(_last_lid, 1.0, ease01(d / 0.37)))
	_palm.rotation = Vector3(-0.45, 0, 1.17) * ease01(d / 0.72)
	_hammock.rotation.x = 0.32 * sin(d * TAU) * (1.0 - settle)
	head.rotation = Vector3.ZERO
	_tower_arm.rotation = Vector3(0.19, -0.38, 0) * settle
	_hoist(0.0, 0.0)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var foot := spot + Vector3(signf(spot.x) * 0.27, 0, -0.11)
		_jack(i, _deck.transform * spot, _last_feet[i].lerp(foot, release))
		_paddles[i].rotation = _last_fins[i].lerp(Vector3(0, signf(spot.x) * 0.43, 0), release)
	# The pale pennant doubles as the feather, rocking down to the beach.
	var fall := ease01((d - 0.09) / 0.89)
	var flutter := sin(d * TAU * 2.2) * sin(PI * fall)
	_flag.position = Vector3(-0.68, 1.16, -0.36).lerp(Vector3(-0.11, 0.193, 0.21), fall)
	_flag.position += Vector3(0.18 * flutter, 0.33 * sin(PI * fall), 0)
	_flag.rotation = Vector3(1.56 * fall, 0.58 * flutter, 0.66 * flutter)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
