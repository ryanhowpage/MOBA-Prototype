extends "res://entities/models/torque.gd"
## Drill Dragon, a skin for Torque: the rig is a stone dragon now, and what was
## his flywheel turns three drills. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). Drills point along +Y and turn round it.

var _nose: Node3D  ## The drill on his snout.
var _tail: Array[Node3D] = []  ## His tail, four joints from root to tip.
var _tail_bit: Node3D  ## The drill at the end of the tail.
var _bit: Node3D  ## The drill on the end of his spanner.


func _build() -> void:
	super()
	_nose = pivot(Vector3(0, 0.13, 0.405), head)
	_nose.rotation_degrees.x = 38.0
	_tail.append(pivot(Vector3(0, 0.03, -0.17), hips))
	_tail.append(pivot(Vector3(0.04, -0.245, -0.31), _tail[0]))
	_tail.append(pivot(Vector3(0.06, -0.155, -0.16), _tail[1]))
	_tail.append(pivot(Vector3(0.1, -0.08, -0.17), _tail[2]))
	_tail_bit = pivot(Vector3(0.12, 0.03, -0.145), _tail[3])
	_tail_bit.basis = Basis(Quaternion(Vector3.UP, Vector3(0.62, 0.22, -0.75).normalized()))
	_bit = pivot(Vector3(0, 0.93, 0.25), _spanner)
	_bit.rotation_degrees.x = 15.0
	acts_recall = true
	foot_lift = 0.14
	lean = 0.23
	step_scale = 1.09


var _idle_drill := 0.0
var _drill_delta := Vector3.ZERO


func _drills(angle: float, offset := Vector3.ZERO) -> void:
	_nose.basis = Basis(Vector3.RIGHT, deg_to_rad(38.0)) * Basis(Vector3.UP, angle * 1.4 + offset.x)
	_bit.basis = Basis(Vector3.RIGHT, deg_to_rad(15.0)) * Basis(Vector3.UP, angle + offset.y)
	_tail_bit.basis = Basis(Quaternion(Vector3.UP, Vector3(0.62, 0.22, -0.75).normalized())) * Basis(Vector3.UP, -angle * 1.2 + offset.z)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var quiet := 1.0 - run
	var hit := maxf(attack_kick, windup_blend)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free_w := (1.0 - _stun_blend) * (1.0 - ease01(maxf(hit, cast) / 0.22))
	var ft := flourish_t()
	var rev := flourish()
	var snort := sin(PI * ease01((ft - 0.59) / 0.26)) * rev
	var swing := gait_wave(-1.23)
	var stomp := pow(absf(step), 6.0) * run
	var scan := sin(time * 1.18) * quiet
	# Wind up, then brake abruptly. Five shaft turns return all three bits
	# to the same orientation, without unwinding during recovery.
	var turns := TAU * 5.0 * ease01((ft - 0.04) / 0.58)
	_idle_drill = _spin + (turns - TAU * 5.0 if ft > 0.62 else turns) * quiet * free_w
	_drills(_idle_drill)
	hips.position.x += (0.098 * swing + 0.045 * scan) * free_w
	hips.position.y -= (0.035 * quiet + 0.046 * stomp + 0.04 * snort) * free_w
	hips.rotation.y += 0.18 * step * free_w
	torso.rotation.x += (0.29 * quiet + 0.18 * run - 0.26 * rev + 0.52 * snort) * free_w
	torso.rotation.y += (0.21 * scan - 0.34 * step) * free_w
	torso.rotation.z += (-0.27 * swing + 0.07 * scan) * free_w
	head.rotation += Vector3(-0.16 - 0.27 * rev + 0.43 * snort + 0.12 * stomp,
			0.51 * sin(time * 1.18 + 0.59) * quiet + 0.13 * step, 0.15 * swing - 0.14 * scan) * free_w
	_arm(arm_l, Vector3(-0.71 - 0.46 * step + 0.44 * snort, 0, 0.49 + 0.16 * rev), free_w)
	_arm(arm_r, Vector3(-1.52 + 0.34 * step - 0.35 * rev, 0, -0.56 - 0.18 * swing), free_w)
	_jaw.rotation.x += (0.48 * snort + 0.15 * stomp) * free_w
	for i in _tail.size():
		var lag := i * 0.52
		var scrape := 0.26 * sin(1.18 * time - lag - 0.7) * quiet
		var counter := 0.32 * gait_wave(-1.16 - lag)
		_tail[i].rotation = Vector3((-0.25 if i == 0 else 0.06) * quiet + 0.13 * hit + 0.07 * cast + 0.08 * stomp,
				0.1 + scrape + counter, 0.09 * sin(time * 2.1 - lag))


func _recall_pose(w: float) -> void:
	if dying:
		return
	var hole: Node3D = props["rubble"]
	var stones: Node3D = props["rubble/stones"]
	hole.visible = w > 0.0
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		_drill_delta = Vector3.ZERO
		hole.transform = Transform3D.IDENTITY
		stones.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var bow := ease01(t / 0.86)
	# The middle of the bore stretches to fit both channel lengths.
	var u := clampf((t - 0.82) / maxf(0.1, t + recall_left - 2.12), 0.0, 1.0)
	var dive := ease01(u / 0.68)
	var tip := ease01((u - 0.66) / 0.34)
	var lift := ease01((1.3 - recall_left) / 1.2)
	var yaw := TAU * (0.5 * u + 3.5 * u * u)
	var roll := 0.87 * bow + 1.37 * dive
	var shake := sin(t * 28.0) * bow * (1.0 - tip)
	var depth := 0.72 - 0.13 * bow - 0.98 * dive - 1.04 * tip
	hips.position = hips.position.lerp(Vector3(0.024 * shake, depth, -0.54 * bow * (1.0 - dive)).rotated(Vector3.UP, yaw), w)
	hips.basis = hips.basis.orthonormalized().slerp(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, roll), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.55 * bow - 0.46 * dive, 0, 0.04 * shake), w)
	head.rotation = head.rotation.lerp(Vector3(0.77 * bow - 0.41 * dive, 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.35 * bow, 0, 0.17 * (1.0 - dive)), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.94 * bow + 0.71 * dive, 0, -0.17 * (1.0 - dive)), w)
	_arm(arm_l, Vector3(-1.68 * bow, 0, 0.45 - 0.32 * dive), w)
	_arm(arm_r, Vector3(-1.85 * bow, 0, -0.51 + 0.38 * dive), w)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.18 + 0.07 * shake, w)
	for i in _tail.size():
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(-0.13 * dive, 0.14 + 0.17 * sin(t * 4.2 - i) * (1.0 - dive), 0), w)
	var bore := _spin + 6.0 * bow + 18.0 * maxf(t - 0.45, 0.0)
	# Idle drops five whole turns at the brake. Keep each bit's relative
	# angle continuous across that wrap while either fade is visible.
	var gap := Vector3(1.4, 1.0, -1.2) * (bore - _idle_drill)
	var previous := Vector3.ZERO if w >= 1.0 else _drill_delta
	_drill_delta = gap + (previous - gap).snapped(Vector3.ONE * TAU)
	_drills(_idle_drill, _drill_delta * w)
	hips.visible = tip * w < 0.997
	if fx != null:
		fx.visible = dive * w < 0.63
	var burst := sin(PI * ease01((t - 0.46) / 0.75))
	hole.scale = Vector3.ONE * maxf(0.001, w * (ease01((t - 0.24) / 0.65) + 0.1 * burst))
	stones.position.y = w * (0.34 * burst + 0.08 * absf(shake) + 0.91 * lift)
	stones.rotation.y = w * (0.65 * yaw + 4.7 * lift)
	stones.rotation.z = 0.13 * lift * w


func _death_extra(d: float) -> void:
	hips.visible = true
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var turn := ease01(d / 0.58)
	var down := ease01((d - 0.31) / 0.38)
	var curl := ease01((d - 0.44) / 0.33)
	var rock := sin(3.0 * TAU * turn) * (1.0 - down)
	hips.position = Vector3(-0.2 * curl, hip_height - 0.39 * down, -0.24 * curl)
	hips.rotation = Vector3(0, TAU * turn, 0.11 * rock)
	leg_l.rotation = Vector3(-0.46 * rock - 1.24 * down, -0.6 * curl, 0)
	leg_r.rotation = Vector3(0.46 * rock - 1.28 * down, -0.94 * curl, 0)
	leg_l.position.y = 0.14 * maxf(rock, 0.0)
	leg_r.position.y = 0.14 * maxf(-rock, 0.0)
	torso.rotation = Vector3(0.33 + 1.13 * down, 0.84 * curl, -0.77 * curl)
	head.rotation = Vector3(-0.14 + 0.32 * down, 0.45 * sin(PI * turn) + 1.34 * curl, 0.32 * curl)
	arm_l.rotation = Vector3(-0.76 - 1.52 * down, -0.4 * curl, 0.42 - 0.35 * down)
	arm_r.rotation = Vector3(-1.55 - 0.72 * down, 0.52 * curl, -0.49 + 0.4 * down)
	# Fold the tool back across the forepaws with its drill facing the snout.
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var across := grip.inverse() * Vector3(-0.94, -0.06, 0.32).normalized()
	var shaft := Vector3(0, 0.93, 0.25).normalized()
	_spanner.basis = Basis.IDENTITY.slerp(Basis(Quaternion(shaft, across)), down)
	for i in _tail.size():
		var wrap := ease01((d - 0.34 - 0.035 * i) / 0.29)
		_tail[i].rotation = Vector3((0.66 if i == 0 else -0.08) * down, 0.41 * sin(PI * turn) - (1.22 if i == 0 else 0.58) * wrap, 0)
	_drills(_wheel.rotation.x)
	_fade_glow(1.0 - ease01((d - 0.44) / 0.4))
	if fx != null:
		fx.visible = d < 0.68
	_shed_scale(d)


# The plates are part of the torso mesh. Use one loose chip of the same
# rock from the rubble ring, leaving its local transform untouched.
func _shed_scale(d: float) -> void:
	var hole: Node3D = props["rubble"]
	var stones: Node3D = props["rubble/stones"]
	var chip := stones.get_child(0) as Node3D
	var fall := clampf((d - 0.7) / 0.21, 0.0, 1.0)
	var bounce := sin(PI * ease01((d - 0.91) / 0.08))
	hole.transform = Transform3D.IDENTITY
	hole.visible = d > 0.7
	for i in hole.get_child_count():
		var part_node := hole.get_child(i) as Node3D
		part_node.visible = part_node == stones
	for i in stones.get_child_count():
		(stones.get_child(i) as Node3D).visible = i == 0
	var at := Vector3(0.04 - 0.41 * fall, 0.73 - 0.66 * fall * fall + 0.09 * bounce, 0.29 + 0.59 * fall)
	stones.basis = Basis(Vector3.FORWARD, 3.8 * fall + 0.33 * bounce).scaled(Vector3(1.25, 0.58, 1.05))
	stones.position = at - stones.basis * chip.position


func on_revive() -> void:
	# The inherited shaft accumulates turns over a life. Reset it before
	# the parent poses the revived mesh, so all three drills restart together.
	if dying:
		_spin = 0.0
	super()
	var hole: Node3D = props["rubble"]
	var stones: Node3D = props["rubble/stones"]
	for i in hole.get_child_count():
		(hole.get_child(i) as Node3D).visible = true
	for i in stones.get_child_count():
		(stones.get_child(i) as Node3D).visible = true
	_recall_pose(0.0)
