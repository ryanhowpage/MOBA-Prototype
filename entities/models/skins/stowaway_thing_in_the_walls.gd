extends "res://entities/models/stowaway.gd"
## Thing In The Walls, a skin for Stowaway: a kid's drawing of a monster, then a
## beast of lost luggage, then a tall smiling shadow with doors for ribs. The
## pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/stowaway_thing_in_the_walls.py).

var _face: Node3D  ## The whole monster head, in every form.
var _jaw: Node3D  ## The lower jaw (second form: the open suitcase's bottom half). Opens about X.
var _doors_l: Array[Node3D] = []  ## Third form: the three left rib doors, top to bottom, hinged at the side. Open about Y (positive).
var _doors_r: Array[Node3D] = []  ## Third form: the three right ones. Open about Y (negative).


func _build() -> void:
	super()
	_face = pivot(Vector3(0, 0, 0), head)
	_jaw = pivot(Vector3(0, -0.05, -0.06), _face)
	for i in 3:
		_doors_l.append(pivot(Vector3(0.15 - 0.012 * i, 0.5 - 0.15 * i, 0.115), torso))
		_doors_r.append(pivot(Vector3(-0.15 + 0.012 * i, 0.5 - 0.15 * i, 0.115), torso))
	acts_recall = true
	motion_style({
		"breath_rate": 3.4, "breath": 0.9, "sway_rate": 1.9, "sway": 0.3,
		"fidget": "bob", "fidget_every": 5.2, "fidget_len": 1.3,
		"bounce": 0.2, "swagger": 0.9, "nod": 0.2, "crouch": 0.18, "tilt": 0.4,
		"atk_lean": 0.5, "atk_twist": -0.6, "atk_follow": 6.0,
		"cast_snap": 3.4, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_jaw.rotation.x = 0.05 + 0.04 * sin(time * 2.6) + 0.3 * attack_kick + 0.45 * spell
	_face.rotation.z = 0.05 * sin(time * 1.3)
	for i in 3:
		# They creak open a crack one after another, and fly open on a spell.
		var crack := 0.16 + 0.12 * sin(time * 1.1 + i * 1.9) + 1.1 * spell + 0.35 * attack_kick
		if dying:
			crack = 0.0
		_doors_l[i].rotation.y = crack
		_doors_r[i].rotation.y = -crack
	head.position.y = 0.68
	_face.rotation.x = 0.0
	arm_l.position = Vector3(0.2, 0.51, 0)
	arm_l.scale = Vector3.ONE
	_knife_l.rotation.z = 0.0
	if dying:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var calm := idle_weight() * free
	var tick := floorf(time * 2.0)
	var redraw := sin(2.42 * tick)
	var stride_beat := sin(gait_phase)
	var corner := clampf(2.8 * stride_beat, -1.0, 1.0) * move_blend
	var wave := flourish() * free
	var beat := flourish_t() * TAU * 2.0
	if form == 1:
		hips.position.x += 0.078 * redraw * calm
		leg_l.position.y += 0.065 * maxf(0, redraw) * calm
		leg_r.position.y += 0.065 * maxf(0, -redraw) * calm
		torso.rotation.z += 0.17 * sin(tick * 4.1) * calm
		_face.rotation.z = 0.19 * redraw * calm
		head.rotation.y = lerpf(head.rotation.y, 0.36 * sin(tick * 2.0), calm)
	elif form == 2:
		var gasp := 0.5 + 0.5 * sin(time * 3.6)
		_jaw.rotation.x += 0.67 * gasp * calm
		torso.rotation.x += 0.14 * gasp * calm
		_face.rotation.x = -0.21 * gasp * calm
	else:
		hips.position.y = lerpf(hips.position.y, 0.78, calm)
		torso.rotation = torso.rotation.lerp(Vector3(-0.08, 0, 0), calm)
		head.rotation = head.rotation.lerp(Vector3(0.16, 0, 0), calm)
		_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.08, calm)
		_face.rotation.z *= 1.0 - calm
		leg_l.position.y += 0.08 * leg_pose(0).y * free
		leg_r.position.y += 0.08 * leg_pose(PI).y * free
		head.position.y += (0.78 - hips.position.y) * move_blend * free
	var crook := 0.39 if form == 3 else 0.73
	torso.rotation.z += crook * 0.31 * corner * free
	head.rotation.z -= crook * 0.31 * corner * free
	_arm(arm_l, Vector3(-0.12 - crook * corner, 0, 0.29 + 0.35 * absf(corner)), free)
	_arm(arm_r, Vector3(-0.12 + crook * corner, 0, -0.29 - 0.35 * absf(corner)), free)
	_arm(arm_l, Vector3(-0.47, 0, 2.43 + 0.17 * sin(beat)), wave)
	hand_l.rotation.z += 0.64 * sin(beat - 0.68) * wave
	_knife_l.rotation.z = 0.63 * sin(beat - 1.31) * wave


func _recall_pose(w: float) -> void:
	var door: Node3D = props["door"]
	var leaf: Node3D = props["door/leaf"]
	var paper: Node3D = props["paper"]
	paper.visible = false
	paper.scale = Vector3.ONE
	door.visible = w > 0.0
	door.scale = Vector3.ONE
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var turn := ease01(t / 0.14)
	var tap: float = pow(maxf(0.0, sin(maxf(0.0, t - 0.1) * TAU / 0.078)), 2.0) * (1.0 - ease01((t - 0.27) / 0.05))
	var ear := sin(PI * ease01((t - 0.29) / 0.18))
	var peek := ease01((t - 0.43) / 0.13)
	var open := ease01((t - 0.54) / 0.19)
	var elbow := ease01((t - 0.57) / 0.16)
	var knee := ease01((t - 0.67) / 0.18)
	var fold := ease01((t - 0.75) / 0.23)
	var wave := ease01((1.5 - recall_left) / 0.18) * (1.0 - ease01((0.77 - recall_left) / 0.23))
	var close := ease01((0.93 - recall_left) / 0.41)
	var rise := ease01((0.54 - recall_left) / 0.54)
	door.position = Vector3(0, 0.86 * rise, -0.54)
	door.scale = Vector3.ONE * maxf(0.01, ease01(recall_t / 0.47) * w)
	leaf.rotation.y = (0.39 * peek + 1.08 * open) * (1.0 - close) * w
	hips.rotation.y = lerp_angle(hips.rotation.y, -2.87 * turn, w)
	hips.position = hips.position.lerp(Vector3(-0.41 * turn + 0.38 * fold, 0.78 - 0.13 * knee + 0.26 * fold, 0.14 - 0.18 * peek - 0.45 * fold), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.27 * ear + 0.35 * peek + 0.51 * knee, 0, 0.34 * ear + 0.46 * elbow), w)
	head.rotation = head.rotation.lerp(Vector3(-0.21 * peek, -1.2 * ear + 0.45 * peek, 0.55 * ear - 0.37 * peek), w)
	_arm(arm_r, Vector3(-1.13 * turn - 0.48 * tap - 0.72 * elbow, -0.23, -0.16), w)
	_arm(arm_l, Vector3(-0.69 * peek, 0.25, 0.34 + 1.39 * knee), w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.79 * knee, w)
	leg_l.rotation.z += 0.76 * fold * w
	hips.scale = Vector3.ONE * (1.0 - 0.978 * fold * w)
	hips.visible = fold * w < 0.975 or wave > 0.0
	if fx != null:
		fx.visible = fold * w < 0.87
	# The body is folded to a speck inside the frame. Put just the arm
	# back in model space, then follow the knob to the closing edge.
	if wave > 0.0:
		var phase := (1.5 - recall_left) * 15.0
		var knob := door.transform * leaf.transform * Vector3(-0.77, 0.82, 0.055)
		var start := Vector3(0, 0.83, -0.49)
		var wrist := Vector3(-0.23 + 0.18 * sin(phase), 1.34, 0.03).lerp(knob, ease01((1.03 - recall_left) / 0.23))
		var reach := wrist - start
		var aim := Basis(Quaternion(Vector3.DOWN, reach.normalized()))
		var target := Transform3D(aim.scaled(Vector3.ONE * (reach.length() / 0.5)), start)
		var parent := hips.transform * torso.transform
		arm_l.transform = arm_l.transform.interpolate_with(parent.affine_inverse() * target, wave * w)
		hand_l.rotation.z = 0.48 * sin(phase - 0.73) * wave * w
		_knife_l.rotation.z = 0.43 * sin(phase - 1.11) * wave * w


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	var waist := ease01(d / 0.29)
	var knees := ease01((d - 0.21) / 0.29)
	var neck := ease01((d - 0.39) / 0.24)
	var flat := ease01((d - 0.52) / 0.23)
	var offset := 0.078 * sin(2.42 * floorf((time - d * DEATH_TIME) * 2.0)) if form == 1 else 0.0
	hips.position = Vector3(offset * (1.0 - waist), lerpf(0.78 if form == 3 else hips.position.y, 0.78, waist) - 0.54 * knees - 0.2 * flat, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(1.29 * waist + 0.31 * knees, 0, 0)
	leg_l.rotation = Vector3(1.48 * sqrt(knees), 0, 0.11)
	leg_r.rotation = Vector3(1.53 * sqrt(knees), 0, -0.09)
	head.rotation = Vector3(-2.19 * neck, 0, 0)
	_face.rotation = Vector3.ZERO
	_jaw.rotation.x = 0.27 * (1.0 - neck)
	arm_l.rotation = Vector3(-0.34 * waist, 0, -0.41 * knees)
	arm_r.rotation = Vector3(-0.31 * waist, 0, 0.41 * knees)
	hips.scale = Vector3.ONE * (1.0 - 0.98 * flat)
	hips.visible = flat < 0.975
	if fx != null:
		fx.visible = hips.visible
	var paper: Node3D = props["paper"]
	var curl := sin(PI * ease01((d - 0.73) / 0.25))
	paper.visible = flat > 0.0
	paper.scale = Vector3.ONE * maxf(0.01, 1.82 * flat)
	paper.rotation = Vector3(0.11 * curl, 0.17, 0.16 * curl)
	paper.position.y = 0.095 * curl


func on_revive() -> void:
	super()
	_recall_pose(0.0)
