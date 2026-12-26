extends "res://entities/models/corvid.gd"
## Murder Of Crows (Flagship), a skin for Corvid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## eight _shells carry small crows in place of the drones.

var _cloak: Node3D  ## All forms: the feather cloak, under the collar. Turn x to blow it back (positive swings it out).
var _cloak_l: Node3D  ## All forms: its sides, over the arms. rotation.z lifts the left one with a positive turn, the right one with a negative.
var _cloak_r: Node3D
var _cloak_low: Node3D  ## All forms: the lower half of each, a joint of its own (a child of the upper half; the same turns).
var _cloak_low_l: Node3D
var _cloak_low_r: Node3D
var _sleeve_l: Node3D  ## All forms: the feathers round each cuff. Scale or turn x to ruffle them.
var _sleeve_r: Node3D
var _crows: Array[Node3D] = []  ## Form 2 on: six crows that come out of the cloak. Each pivot is the middle of the bird, which faces +Z.
var _crow_wings: Array[Node3D] = []  ## Form 2 on: their wings, left then right for each bird. Turn z to flap (left up: positive).
var _crown: Node3D  ## Form 3: the crown. It falls off when she dies.
var _hood: Node3D  ## All forms: the hood, which lands empty on the ground when she dies.

## Where the six crows are: behind her left and right shoulder, at the hips, and low behind.
const CROWS := [Vector3(0.42, 0.98, -0.16), Vector3(-0.42, 0.92, -0.2), Vector3(0.5, 0.42, -0.22),
		Vector3(-0.52, 0.34, -0.16), Vector3(0.24, 0.08, -0.5), Vector3(-0.22, 0.2, -0.54)]
const TURNS := [Vector3(-0.35, 0.5, 0), Vector3(-0.25, -0.6, 0), Vector3(-0.1, 0.9, 0), Vector3(-0.2, -0.8, 0), Vector3(0.15, 0.3, 0), Vector3(-0.3, -0.35, 0)]


func _build() -> void:
	super()
	_hood = pivot(Vector3.ZERO, head)
	_crown = pivot(Vector3(0, 0.15, -0.015), head)
	_cloak = pivot(Vector3(0, 0.6, -0.13), torso)
	_cloak_l = pivot(Vector3(0.14, 0.66, -0.02), torso)
	_cloak_r = pivot(Vector3(-0.14, 0.66, -0.02), torso)
	_cloak_low = pivot(Vector3(0, -0.45, -0.15), _cloak)
	_cloak_low_l = pivot(Vector3(0.15, -0.5, 0), _cloak_l)
	_cloak_low_r = pivot(Vector3(-0.15, -0.5, 0), _cloak_r)
	_sleeve_l = pivot(Vector3(0, -0.32, 0), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.32, 0), arm_r)
	for i in 6:
		var c := pivot(CROWS[i], torso)
		c.rotation = TURNS[i]
		_crows.append(c)
		for side in [1.0, -1.0]:
			_crow_wings.append(pivot(Vector3(0.025 * side, 0.02, 0.0), c))
	acts_recall = true
	motion_style({
		"breath_rate": 3.4, "breath": 0.4, "sway": 0.1,
		"fidget": "twitch", "fidget_every": 5.5, "fidget_len": 1.2,
		"bounce": 0.1, "hip_roll": 0.12, "swagger": 0.3, "nod": -0.2, "crouch": 0.12,
		"atk_lean": 0.8, "atk_twist": 0.9, "atk_follow": 6.5, "cast_snap": 3.8,
		"cast_accent": "recoil", "cast_amp": 0.9,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_reset_coat()
	if dying:
		return
	var free := (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - cast_env())
	var idle := idle_weight() * free
	var walk := move_blend * free
	var king := form == 3
	var shrug := pow(maxf(0.0, sin(time * 3.27)), 9.0) * idle
	var twitch := pow(maxf(0.0, sin(time * 4.7 - 0.6)), 12.0) * idle
	var t := flourish_t()
	var caw := sin(PI * smoothstep(0.08, 0.39, t)) * flourish()
	var knock := (smoothstep(0.27, 0.48, t) - smoothstep(0.67, 0.97, t)) * flourish()
	var tap := sin(PI * smoothstep(0.45, 0.6, t)) * knock
	var glance := tanh(4.1 * sin(1.76 * time))
	if king:
		hips.position.y -= 0.24 * idle
		leg_l.rotation.x -= 0.85 * idle
		leg_r.rotation.x -= 0.85 * idle
		torso.rotation.x -= 0.17 * idle
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.14, 0, 0.48), idle)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.14, 0, -0.48), idle)
	else:
		arm_l.rotation.z += 0.4 * idle + 0.47 * shrug
		arm_r.rotation.z -= 0.32 * idle + 0.49 * twitch
		torso.rotation.z += 0.15 * shrug - 0.1 * twitch
	head.rotation.y = lerpf(head.rotation.y, glance * (0.67 if king else 1.47), idle * (1.0 - knock))
	head.rotation.x -= 0.48 * caw - 0.28 * knock
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.32, 0.47 + 0.71 * tap, 0.29), knock)
	arm_r.scale.y = 1.0 - 0.38 * tap
	torso.rotation.x -= 0.19 * tap
	var hop := pow(maxf(0.0, sin(gait_phase + 0.39)), 2.0) * walk
	hips.position.y += 0.135 * hop
	leg_l.rotation.x += 0.36 * hop
	leg_r.rotation.x += 0.31 * hop
	var flap := sin(1.93 * gait_phase - 0.71) * walk
	_cloak.rotation.x = 0.43 * walk + 0.16 * flap + 0.27 * cast_env()
	_cloak_low.rotation.x = 0.25 * walk + 0.32 * gait_wave(-1.3)
	_cloak_l.rotation.z = 0.16 + 0.29 * walk + 0.43 * shrug + 0.18 * flap + 0.4 * caw
	_cloak_r.rotation.z = -0.19 - 0.31 * walk - 0.27 * twitch + 0.14 * flap - 0.4 * caw
	_cloak_low_l.rotation.z = 0.18 * sin(time * 4.6) + 0.27 * flap
	_cloak_low_r.rotation.z = 0.15 * sin(time * 3.4) - 0.24 * flap
	_sleeve_l.rotation.x = 0.34 * shrug + 0.18 * flap
	_sleeve_r.rotation.x = -0.53 * twitch - 0.45 * attack_kick
	for i in 6:
		var beat := sin(time * 13.0 - i * 1.61)
		_crows[i].position.y += 0.045 * beat + 0.18 * caw
		_crows[i].rotation.y += 0.36 * sin(time * 3.1 + i)
		_flap(i, beat * (0.27 + 0.52 * caw + 0.49 * walk + 0.44 * cast_env()))


func _reset_coat() -> void:
	hips.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	arm_l.position = Vector3(0.245, 0.59, 0)
	arm_r.position = Vector3(-0.245, 0.59, 0)
	_hood.transform = Transform3D.IDENTITY
	_crown.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.015))
	_cloak.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -0.13))
	_cloak_l.transform = Transform3D(Basis.IDENTITY, Vector3(0.14, 0.66, -0.02))
	_cloak_r.transform = Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.66, -0.02))
	for part_node in [_cloak_low, _cloak_low_l, _cloak_low_r, _sleeve_l, _sleeve_r]:
		part_node.rotation = Vector3.ZERO
	for i in 6:
		_crows[i].transform = Transform3D(Basis.from_euler(TURNS[i]), CROWS[i])
		_flap(i, 0.0)
	for i in 8:
		var shell: Node3D = _shells[i]
		shell.position.x = (float(i % 3) - (1.0 if i < 6 else 0.5)) * 0.13
		shell.position.y = 0.5 - 0.18 * floorf(float(i) / 3.0)
		shell.rotation = Vector3(deg_to_rad(-12.0), 0, 0)
		shell.scale = Vector3.ONE
	if props.has("crows"):
		props["crows"].visible = false
	if fx != null:
		fx.visible = true


func _flap(i: int, angle: float) -> void:
	_crow_wings[i * 2].rotation.z = angle
	_crow_wings[i * 2 + 1].rotation.z = -angle


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("crows"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var offer := smoothstep(0.0, 0.16, p)
	var shake := smoothstep(0.68, 1.0, p) * smoothstep(1.14, 1.5, recall_left)
	var burst := 1.0 - smoothstep(0.19, 1.5, recall_left)
	var empty := 1.0 - smoothstep(0.72, 1.36, recall_left)
	var pull := 1.0 - smoothstep(0.0, 0.76, recall_left)
	var tremble := shake * sin(39.0 * recall_t)
	var size := lerpf(1.0, (1.0 - 0.963 * empty) * (1.0 - 0.96 * pull), w)
	var up := 1.18 * pull * w
	hips.position.y = lerpf(hips.position.y, hip_height - 0.105 * shake, w) + up
	torso.rotation = torso.rotation.lerp(Vector3(0.07 * tremble, 0.15 * offer, 0.11 * tremble), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.52, 0, 0.25 + 1.16 * offer), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.31, 0, -0.32 - 0.68 * shake), w)
	var watch := 0.87 * offer - 1.61 * smoothstep(0.24, 0.42, p) + 0.74 * smoothstep(0.51, 0.66, p)
	head.rotation = head.rotation.lerp(Vector3(-0.57 * smoothstep(0.49, 0.76, p), watch, -0.13 * watch), w)
	_cloak_l.rotation.z = lerpf(_cloak_l.rotation.z, 1.09 * offer + 0.15 * tremble, w)
	_cloak_r.rotation.z -= (0.33 * shake + 0.19 * tremble) * w
	var chest := hips.transform * torso.transform
	var palm := chest * arm_l.transform * Vector3(0, -0.46, 0)
	var shoulder := chest * Vector3(-0.285, 0.69, 0.025)
	var hat := chest * head.position + Vector3(0, 0.24 if form != 3 else 0.36, 0)
	props["crows"].visible = true
	for i in 4:
		var bird: Node3D = props["crows/" + "abcd"[i]]
		var start := 0.035 + i * 0.21
		var land := smoothstep(start, start + 0.19, p)
		var appear := smoothstep(start, start + 0.06, p) if i < 3 else smoothstep(0.0, 0.13, burst)
		var here: Vector3 = [palm, shoulder, hat, chest.origin][i]
		var side := 1.0 if i % 2 == 0 else -1.0
		var from := Vector3(1.03 * side, 2.47, -0.38)
		var perch := here + Vector3(0, 0.09, 0)
		var flight := from.lerp(perch, land)
		flight.y += 0.17 * sin(PI * land)
		var a := i * PI * 0.5 + 1.42 * TAU * burst
		var spiral := Vector3(0.94 * cos(a), 1.31 + 1.54 * burst + i * 0.076, 0.91 * sin(a))
		bird.position = flight.lerp(spiral, smoothstep(0.0, 0.42, burst)) if appear > 0.0 and burst < 1.0 else chest.origin
		bird.rotation = Vector3(-0.2 * burst, lerp_angle(-side * 0.65, -a, burst), 0.29 * sin(30.0 * recall_t + i) * (1.0 - land + burst))
		bird.scale = Vector3.ONE * maxf(0.001, w * 1.17 * appear * (1.0 - smoothstep(0.71, 1.0, burst)))
	hips.scale = Vector3.ONE * size
	# Leave a hollow coat at full length until the last birds are clear.
	for panel in [_cloak, _cloak_l, _cloak_r]:
		panel.position /= size
		panel.scale = Vector3.ONE * (1.0 - 0.994 * pull * w) / size
	_scatter(hips.transform * torso.transform, burst * w, false)
	if fx != null:
		fx.visible = empty * w < 0.77


# The eight chest birds are present even under the plain first coat.
func _scatter(chest: Transform3D, burst: float, outward: bool) -> void:
	if burst <= 0.0:
		return
	var inv := chest.affine_inverse()
	var size := chest.basis.x.length()
	for i in 14:
		var bird: Node3D = _shells[i] if i < 8 else _crows[i - 8]
		var fly := smoothstep(0.025 * (i % 5), 1.0, burst)
		var a := i * 2.4 + (0.66 if outward else TAU * 1.28) * fly
		var r := (1.1 if outward else 0.82) * (0.72 + 0.28 * sin(3.0 * fly + i))
		var up := (0.71 if outward else 1.48) * fly
		var sky := Vector3(r * cos(a), 1.13 + up + 0.17 * (i % 4), r * sin(a))
		var release := smoothstep(0.0, 0.4, fly)
		bird.position = bird.position.lerp(inv * sky, release)
		bird.rotation = bird.rotation.lerp(Vector3(-0.53, -a + (PI * 0.5 if outward else 0.0), 0.29 * sin(i + 18.0 * fly)), release)
		var fade := 1.0 - smoothstep(0.55, 0.98, fly)
		bird.scale = Vector3.ONE * maxf(0.001, (1.0 + 0.45 * release) * fade / size)
		# The ink outline can still draw a pixel on a tiny distant bird.
		if fade <= 0.001:
			bird.position = Vector3.ZERO
		if i >= 8:
			_flap(i - 8, 0.86 * sin(29.0 * fly + i))


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	_wing_l.rotation = Vector3.ZERO
	_wing_r.rotation = Vector3.ZERO
	_tail.rotation = Vector3.ZERO
	_scout.rotation = Vector3.ZERO
	var burst := smoothstep(0.13, 0.62, d)
	var sink := smoothstep(0.23, 0.55, d)
	var sleeves := smoothstep(0.38, 0.65, d)
	var hood := smoothstep(0.46, 0.71, d)
	var settle := smoothstep(0.68, 0.80, d)
	var tip := smoothstep(0.33, 0.63, d)
	var size := 1.0 - 0.984 * sink
	var throne := 0.24 if form == 3 else 0.0
	hips.position = Vector3(0, lerpf(hip_height - throne, 0.105, sink), 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * size
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-3.5 * throne, 0, 0)
	leg_r.rotation = leg_l.rotation
	_cloak.rotation.x = 0.94 * sink
	_cloak_l.rotation.z = 0.28 + 0.94 * sink
	_cloak_r.rotation.z = -0.28 - 0.94 * sink
	for panel in [_cloak, _cloak_l, _cloak_r]:
		panel.scale = Vector3(1.0, 1.0 - 0.66 * sink, 1.0 - 0.71 * sink) / size
		panel.position *= (1.0 - 0.85 * sink) / size
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		arm.position.x = side * (0.245 - 0.14 * sleeves) / size
		arm.position.y = (lerpf(hip_height - throne + 0.59, 0.13, sleeves) - hips.position.y) / size
		arm.rotation = Vector3(-0.18 - 0.58 * sleeves, 0, side * (0.38 + 1.12 * sleeves))
		arm.scale = Vector3.ONE * (1.0 - 0.22 * sleeves) / size
		_blades[i].scale.y = 1.0 - 0.97 * sleeves
	var chest := hips.transform * torso.transform
	_scatter(chest, burst, true)
	var skull := chest * head.transform
	var at := Vector3(0, lerpf(hip_height - throne + 0.78, 0.28, hood), 0.06 * hood)
	_hood.position = skull.affine_inverse() * at
	_hood.scale = Vector3.ONE / size
	_hood.rotation = Vector3(0.51 * hood, -0.89 * settle, 0.27 * hood)
	_crown.position = skull.affine_inverse() * Vector3(-0.73 * tip, lerpf(hip_height - throne + 0.93, 0.1, tip), -0.015 - 0.2 * tip)
	_crown.scale = Vector3.ONE / size
	_crown.rotation = Vector3(0.25 * tip, 2.65 * tip, 0.17 * tip)
	if fx != null:
		fx.visible = sink < 0.75
	if not props.has("crows"):
		return
	var land := smoothstep(0.66, 0.86, d)
	props["crows"].visible = land > 0.0
	for i in 4:
		var bird: Node3D = props["crows/" + "abcd"[i]]
		bird.scale = Vector3.ONE * maxf(0.001, 1.32 * smoothstep(0.0, 0.32, land) if i == 0 else 0.001)
		bird.position = Vector3(0.86, 1.53, -0.36).lerp(Vector3(0, 0.52, 0.05), land) if i == 0 else Vector3(0, 0.1, 0)
		bird.rotation = Vector3(-0.16 * (1.0 - land), -0.91 + 1.83 * smoothstep(0.85, 0.93, d) - 1.3 * smoothstep(0.94, 1.0, d), 0)


func on_revive() -> void:
	if not dying:
		return
	super()
	_reset_coat()
	_pose(0.0)
