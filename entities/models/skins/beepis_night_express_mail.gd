extends "res://entities/models/beepis.gd"
## Night Express Mail, a skin for Beepis, in three forms: a postal flyer, a
## sleigh pulled by paper cranes, a comet with the mail behind it. Pivots of its
## own, for the animators (a form that has nothing on one leaves it empty):
##   _scarf       the loose ends of the scarf, from the back of the neck
##   _lantern     form 1: the lantern on its pole, hanging over the left shoulder
##   _wing_l, _wing_r   the wings on his back, from their roots; rotation.z flaps
##   _cranes[i]   form 2: a paper crane ahead of each shoulder (left, right) with
##                its ribbon; move the whole bird with it
##   _crane_wings[i]    its two wings (left of 0, right of 0, left of 1, right of
##                1), from the root; rotation.z flaps
##   _letters     form 3: six bright letters on a ring round him; turn it round Y

var _scarf: Node3D
var _lantern: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _cranes: Array[Node3D] = []
var _crane_wings: Array[Node3D] = []
var _letters: Node3D


func _build() -> void:
	super()
	_scarf = pivot(Vector3(0, 0.71, -0.13), _torso)
	_lantern = pivot(Vector3(0.36, 1.0, -0.06), _torso)
	_wing_l = pivot(Vector3(0.10, 0.60, -0.30), _torso)
	_wing_r = pivot(Vector3(-0.10, 0.60, -0.30), _torso)
	for side in [1.0, -1.0]:
		var crane := pivot(Vector3(0.52 * side, 0.84, 0.24), _torso)
		_cranes.append(crane)
		for s in [1.0, -1.0]:
			_crane_wings.append(pivot(Vector3(0.022 * s, 0.03, 0), crane))
	_letters = pivot(Vector3(0, 0.40, -0.05), _torso)
	acts_recall = true


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_mail()
	super(delta)
	if time <= 0.0 or dying:
		return
	var free := (1.0 - maxf(_aim, windup_blend)) * (1.0 - attack_kick) * (1.0 - cast_env())
	var run := move_blend
	var quiet := idle_weight() * free
	var sharp := 0.18 if form == 3 else 1.0
	var correction := pow(maxf(0.0, cos(time * 4.7)), 5.0) * sharp
	var flutter := sin(time * 21.0) * correction
	var bank := sin(time * 3.4) * run
	var ft := flourish_t()
	var up := smoothstep(0.04, 0.4, ft) - smoothstep(0.43, 0.51, ft)
	var hit := smoothstep(0.43, 0.52, ft) - smoothstep(0.53, 0.81, ft)
	var stamp := (0.16 * up - 0.22 * hit) * flourish()
	var bob := 0.071 * sin(time * 2.9) + 0.045 * correction
	_hips.position.y = lerpf(_hips.position.y, 1.24 + bob + stamp - 0.35 * run, free)
	_hips.rotation.z = -0.18 * bank * free
	_torso.rotation = _torso.rotation.lerp(Vector3(0.08 + 0.36 * run - 0.94 * stamp,
			0.18 * sin(time * 1.8) - 0.12 * bank, 0.08 * sin(time * 2.9)), free)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.42 + 0.65 * run + 0.17 * sin(time * 4.1), free)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.56 + 0.54 * run - 0.16 * sin(time * 4.1), free)
	_leg_l.position.y *= 1.0 - free
	_leg_r.position.y *= 1.0 - free
	_gun.rotation = _gun.rotation.lerp(Vector3(-0.19 + 0.13 * sin(time * 2.2) - stamp, 1.22, -0.19), quiet)
	_gun.position.y += (0.1 + 0.45 * stamp) * quiet
	_satchel.rotation.x += (0.15 + 0.79 * run + 0.24 * sin(time * 4.1 - 1.1)) * free
	_scarf.rotation = Vector3(0.19 * sin(time * 3.1) + 0.75 * run, 0.16 * sin(time * 2.7), -0.32 * bank)
	_lantern.rotation = Vector3(-0.4 * run - 0.25 * attack_kick, 0, 0.19 * sin(time * 3.0) + 0.28 * bank)
	var beat := 0.26 * flutter + 0.12 * sin(time * 4.0) - 0.1 * cast_pulse
	_wing_l.rotation.z = beat + 0.28 * bank
	_wing_r.rotation.z = -beat + 0.28 * bank
	for i in 2:
		var t := time * 5.7 + i * 1.9
		var peck := pow(maxf(0.0, sin(t * 0.49)), 6.0)
		_cranes[i].position.y = 0.84 + 0.061 * sin(t - 0.9)
		_cranes[i].rotation = Vector3(0.1 * run + 0.29 * peck, 0.23 * sin(t * 0.49), 0.12 * sin(t))
		for s in 2:
			_crane_wings[i * 2 + s].rotation.z = (0.49 * sin(t) + 0.08) * (1.0 if s == 0 else -1.0)
	_letters.position.z = -0.05 - 0.44 * run
	_letters.rotation = Vector3(0.18 * sin(time * 1.4), time * 0.88, 0.16 + 0.19 * bank)
	_hold_gun()
	if props.has("letters") and quiet > 0.01:
		# The parcel rail doubles as a writing desk. Present the seal to
		# the lantern, then flatten the letter on the parcel for the stamp.
		var paper: Node3D = props["letters/a"]
		props["letters"].visible = true
		paper.visible = true
		var read := _hips.transform * _torso.transform * Vector3(0.14, 0.67 + 0.09 * sin(time * 2.2), 0.47)
		var desk := _hips.transform * _torso.transform * _gun.transform * Vector3(0, 0.22, 0.42)
		paper.position = read.lerp(desk, hit)
		paper.rotation = Vector3(-0.29 + 1.86 * hit, -0.28 + 0.45 * sin(time * 2.2), 0.12 * sin(time * 2.9))
		paper.scale = Vector3.ONE * maxf(0.001, 1.44 * quiet)


func _reset_mail() -> void:
	_hips.rotation = Vector3.ZERO
	_grip_l.rotation = Vector3.ZERO
	_letters.scale = Vector3.ONE
	if props.has("letters"):
		props["letters"].visible = false
		props["letters/a"].visible = false
		props["letters/b"].visible = false
		props["letters/c"].visible = false
		props["postbox"].visible = false
		props["cranes"].visible = false


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("postbox"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var flip := smoothstep(0.09, 0.21, p)
	var drop := smoothstep(0.27, 0.47, p)
	var flag := smoothstep(0.51, 0.62, p)
	var lean := smoothstep(0.22, 0.4, p) - smoothstep(0.62, 0.79, p)
	var lift := 1.0 - smoothstep(0.04, 1.5, recall_left)
	var wave := sin(recall_t * 12.0) * smoothstep(0.04, 0.43, lift)
	_hips.position.y = lerpf(_hips.position.y, 1.16 - 0.29 * lean + 0.58 * lift, w)
	_torso.rotation = _torso.rotation.lerp(Vector3(0.13 + 0.47 * lean - 0.27 * lift, 0.31 * lean, 0.12 * wave), w)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.65 + 0.49 * lean - 0.53 * lift, w)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.56 + 0.53 * lean - 0.38 * lift, w)
	_gun.rotation = _gun.rotation.lerp(Vector3(-0.19 - 0.25 * flag - 0.21 * wave, 1.23 - 0.42 * lean + 0.59 * sin(PI * drop), -0.34 * wave), w)
	_gun.position.y += w * (0.13 * flag + 0.13 * lift)
	_grip_l.rotation.z = 0.79 * wave * w
	_hold_gun()

	var box_root: Node3D = props["postbox"]
	var appear := smoothstep(0.02, 0.18, p)
	box_root.visible = appear > 0.0
	box_root.scale = Vector3.ONE * maxf(0.001, 1.53 * appear * w * (1.0 - 0.98 * lift))
	box_root.position = Vector3(0.23, 0, -0.36) * appear
	props["postbox/flag"].rotation.x = PI * 0.5 * (1.0 - flag)
	var paper: Node3D = props["letters/a"]
	props["letters"].visible = true
	paper.visible = drop < 1.0 or w < 1.0
	var read := Vector3(0.13, 1.81 + 0.12 * sin(PI * flip), 0.54)
	var slot := box_root.transform * Vector3(0.12, 0.47, 0.62)
	var path := read.lerp(slot, drop) + Vector3(-0.13, 0.19, 0.28) * sin(PI * drop)
	paper.position = paper.position.lerp(path, w)
	paper.rotation = paper.rotation.lerp(Vector3(-0.19 + 1.76 * drop, PI * flip, 0.21 * sin(PI * flip)), w)
	paper.scale = paper.scale.lerp(Vector3.ONE * maxf(0.001, 1.69 * (1.0 - smoothstep(0.84, 1.0, drop))), w)
	props["cranes"].visible = p > 0.58
	_carry(props["cranes/l"], _wing_l, 1.0, p, w, lift)
	_carry(props["cranes/r"], _wing_r, -1.0, p - 0.045, w, lift)


func _carry(bird: Node3D, wing: Node3D, side: float, p: float, w: float, lift: float) -> void:
	var fly := smoothstep(0.58, 0.92, p)
	var catch := smoothstep(0.77, 0.94, p)
	wing.rotation.z = lerpf(wing.rotation.z, side * (0.44 + 0.24 * lift), catch * w)
	var perch := _hips.transform * _torso.transform * wing.transform * Vector3(0.47 * side, 0.17, -0.08)
	bird.position = Vector3(0.81 * side, 2.74, 0.03).lerp(perch, fly)
	bird.rotation = Vector3(-0.17 * lift, -0.37 * side, 0.17 * sin(time * 9.0 + side))
	bird.scale = Vector3.ONE * maxf(0.001, 1.37 * w * smoothstep(0.58, 0.72, p))


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var cough := sin(4.0 * PI * clampf(d / 0.24, 0.0, 1.0)) * (1.0 - smoothstep(0.12, 0.24, d))
	var land := smoothstep(0.17, 0.43, d)
	var skid := 1.0 - pow(1.0 - clampf((d - 0.43) / 0.28, 0.0, 1.0), 2.0)
	var bounce := sin(PI * clampf((d - 0.43) / 0.15, 0.0, 1.0))
	var tip := smoothstep(0.55, 0.74, d)
	_hips.position = Vector3(0, 1.19 + 0.073 * cough - 0.82 * land + 0.09 * bounce, -0.22 * land + 0.39 * skid)
	_hips.rotation = Vector3(1.42 * land - 0.16 * bounce, 0.14 * skid, -0.31 * tip)
	_torso.rotation = Vector3(0.12 + 0.23 * cough - 0.065 * land, 0, 0)
	_leg_l.rotation.x = 0.47 * (1.0 - land)
	_leg_r.rotation.x = 0.59 * (1.0 - land)
	_gun.rotation = Vector3(0, 1.52, 0)
	_gun.position = Vector3(-0.14, 0.25, 0.18)
	_hold_gun()
	_satchel.rotation = Vector3(0.61 * land, 0, 1.57 * tip)
	_wing_l.rotation.z = 0.23 * cough - 0.42 * tip
	_wing_r.rotation.z = -0.23 * cough + 0.13 * tip
	_scarf.rotation = Vector3(0.51 * land, 0.11 * skid, 0)
	_lantern.rotation = Vector3(-0.8 * land, 0, 0.14 * tip)
	_letters.rotation = Vector3(0, 1.46 * land, 0.16)
	_letters.position.z = -0.05
	_letters.scale = Vector3.ONE * (1.0 - 0.98 * land)
	for i in 2:
		_cranes[i].position.y = 0.84
		_cranes[i].rotation = Vector3(-0.44 * land, 0, 0)
		for s in 2:
			_crane_wings[i * 2 + s].rotation.z = (0.34 * cough + 0.08) * (1.0 if s == 0 else -1.0)
	if props.has("letters"):
		props["letters"].visible = true
		var bag := _hips.transform * _torso.transform * _satchel.transform * Vector3(0.07, 0, 0.02)
		_scatter(props["letters/a"], bag, Vector3(-0.63, 0.02, 0.78), d, 0.45, -1.0)
		_scatter(props["letters/b"], bag, Vector3(0.91, 0.02, 0.45), d, 0.55, 0.8)
		_scatter(props["letters/c"], bag, Vector3(0.59, 0.02, -0.23), d, 0.66, 0.31)


func _scatter(paper: Node3D, bag: Vector3, end: Vector3, d: float, delay: float, side: float) -> void:
	var t := clampf((d - delay) / 0.32, 0.0, 1.0)
	paper.visible = t > 0.0
	paper.scale = Vector3.ONE * (1.36 * smoothstep(0.0, 0.17, t) + 0.001)
	paper.position = bag.lerp(end, t) + Vector3(0.13 * side, 0.57 + 0.23 * absf(side), 0) * sin(PI * t)
	paper.rotation = Vector3(-PI * 0.5 + 1.91 * sin(PI * t), side * PI * t, 0.84 * side * sin(TAU * t))


func on_revive() -> void:
	super()
	if props.has("postbox"):
		props["postbox"].visible = false
		props["cranes"].visible = false
