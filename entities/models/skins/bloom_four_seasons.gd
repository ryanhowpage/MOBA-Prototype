extends "res://entities/models/bloom.gd"
## Four Seasons, a skin for Bloom, in three forms: spring blossom, high summer,
## autumn with the first frost. Pivots of its own, for the animators (a form
## that has nothing on one leaves it empty):
##   _branch_l, _branch_r   the branches that grow out of the dome's base, from
##                their roots
##   _crown       what the hood wears: blossoms, a straw hat, a crown of frost
##   _hang_l, _hang_r   what hangs at the hips: a spray of blossom, ripe fruit, a
##                lantern plant; they swing

var _branch_l: Node3D
var _branch_r: Node3D
var _crown: Node3D
var _hang_l: Node3D
var _hang_r: Node3D


func _build() -> void:
	super()
	_branch_l = pivot(Vector3(0.20, 0.42, -0.34), torso)
	_branch_r = pivot(Vector3(-0.20, 0.42, -0.34), torso)
	_crown = pivot(Vector3(0, 0.16, -0.02), head)
	_hang_l = pivot(Vector3(0.23, 0.26, 0.06), torso)
	_hang_r = pivot(Vector3(-0.23, 0.26, 0.06), torso)
	acts_recall = true
	motion_style({
		"breath_rate": 1.7, "breath": 0.2, "sway": 0.0,
		"fidget": "nod", "fidget_every": 6.0, "fidget_len": 1.6, "bounce": 0.1,
		"hip_roll": 0.16, "swagger": 0.5, "nod": 0.15, "crouch": 0.04, "tilt": 0.1,
		"atk_lean": 0.3, "atk_twist": -0.3, "atk_follow": 3.2, "cast_snap": 2.2,
		"cast_accent": "sway", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_put_away()
	if dying:
		return
	var light := 0.5 * (3 - form)
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var still := idle_weight() * free
	var walk := move_blend * free
	var sway := sin(time * 1.65) * light
	var lag := gait_wave(-0.78)
	var nod := pow(absf(sin(gait_phase - 0.49)), 4.0) * walk
	var offer := smoothstep(0.09, 0.76, flourish())
	var left := Vector3(-0.34, 0, 0.61 + 0.18 * sway)
	var right := Vector3(-0.47, 0, -0.66 + 0.22 * sway)
	var lean_pose := Vector3(-0.11, 0.16 * sway, 0.18 * sway)
	var look := Vector3(-0.49 + 0.07 * sway, -0.32 * sway, -0.08 * sway)
	if form == 2:
		hips.position.x += 0.12 * still
		hips.rotation.z += 0.14 * still
		leg_l.rotation.z -= 0.14 * still
		leg_r.rotation.z -= 0.28 * still
		left = Vector3(-0.72, 0.13, 0.18)
		right = Vector3(-0.21, -0.31, -0.53)
		lean_pose = Vector3(0.08, -0.29, -0.34 + 0.06 * sway)
		look = Vector3(-0.12, 0.33, 0.23)
	elif form == 3:
		left = Vector3(-1.89, -0.61, -0.37)
		right = Vector3(-1.77, 0.64, 0.36)
		lean_pose = Vector3(0.06, 0, 0)
		look = Vector3(0.18, 0, 0)
		_hood.rotation.x += 0.31 * still
	torso.rotation = torso.rotation.lerp(lean_pose, still)
	head.rotation = head.rotation.lerp(look.lerp(Vector3(0.22, 0.73, -0.14), offer), still)
	arm_l.rotation = arm_l.rotation.lerp(left.lerp(Vector3(-1.52, 0.16, 0.36), offer), still)
	arm_r.rotation = arm_r.rotation.lerp(right, still)
	hand_l.rotation.x = -0.57 * offer
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * light, -0.14 * step * light, 0.07 * lag * light), walk)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.24 - step * 0.42 * light, 0, 0.37 + 0.29 * light), walk)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.24 + step * 0.42 * light, 0, -0.37 - 0.29 * light), walk)
	_coat_l.rotation.x += (0.13 + 0.21 * lag) * walk
	_coat_r.rotation.x += (0.13 - 0.21 * lag) * walk
	_apron.rotation.x -= 0.17 * absf(step) * walk
	var dip := nod * (0.19 + 0.12 * light)
	_branch_l.rotation = Vector3(dip + 0.15 * lag, 0, 0.13 * sway - 0.15 * cast_pulse)
	_branch_r.rotation = Vector3(dip - 0.15 * lag, 0, 0.13 * sway + 0.15 * cast_pulse)
	_crown.rotation = Vector3(0.08 * lag, 0, 0.07 * sway)
	_hang_l.rotation = Vector3(-0.35 * lag + 0.2 * attack_kick, 0, 0.16 * sway)
	_hang_r.rotation = Vector3(0.35 * lag, 0, -0.16 * sway)
	if offer > 0.0:
		_catch_season(offer)


func _put_away() -> void:
	hips.scale = Vector3.ONE
	hand_l.rotation.x = 0.0
	_hang_l.position = Vector3(0.23, 0.26, 0.06)
	_hang_l.scale = Vector3.ONE
	_spores[2].rotation = Vector3.ZERO
	if props.has("tree"):
		props["tree"].visible = false
		props["bud"].visible = false


# The grape cluster is one piece. The other forms use a drifting puff
# of pollen, a long petal in spring and a flat turning flake in frost.
func _catch_season(offer: float) -> void:
	var t := flourish_t()
	var down := smoothstep(0.13, 0.44, t)
	var release := smoothstep(0.61, 0.88, t)
	var chest := hips.transform * torso.transform
	var palm := chest * arm_l.transform * hand_l.position
	var spot := palm + Vector3(0.2 * release, 0.106 + 0.56 * (1.0 - down) + 0.29 * release, 0.17 * release)
	if form == 2:
		_hang_l.position = _hang_l.position.lerp(chest.affine_inverse() * spot + Vector3(-0.05, 0.115, -0.02), offer)
		_hang_l.scale = Vector3.ONE * (1.0 - 0.18 * offer)
		_spores[2].position.y += 0.44 * offer
	else:
		var petal := _spores[2]
		petal.position = petal.position.lerp(spot, offer)
		var shape := Vector3(1.88, 0.46, 0.94) if form == 1 else Vector3(1.58, 1.58, 0.3)
		petal.scale = petal.scale.lerp(shape, offer)
		petal.rotation = Vector3(0.34, 0.55 * sin(TAU * t), TAU * t) * offer


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("tree"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var spring := smoothstep(0.0, 0.19, p) - smoothstep(0.19, 0.34, p)
	var summer := smoothstep(0.18, 0.31, p) - smoothstep(0.51, 0.69, p)
	var turn := smoothstep(0.2, 0.57, p)
	var autumn := smoothstep(0.51, 0.7, p) - smoothstep(0.75, 0.91, p)
	var winter := smoothstep(0.73, 0.96, p)
	var curl := 1.0 - smoothstep(0.58, 1.5, recall_left)
	var lift := 1.0 - smoothstep(0.0, 1.09, recall_left)
	var growth := smoothstep(0.0, 0.24, p) * (1.0 - curl)
	var canopy := smoothstep(0.07, 0.35, p) - 0.84 * smoothstep(0.57, 0.92, p)
	var tree: Node3D = props["tree"]
	tree.visible = growth > 0.0
	tree.scale = Vector3.ONE * maxf(0.001, 1.18 * growth * w)
	tree.position.x = 0.32 * growth * w
	var crown: Node3D = props["tree/crown"]
	crown.scale = Vector3(0.09 + canopy, 0.55 + 0.51 * canopy, 0.09 + canopy)
	crown.rotation.y = -TAU * p
	hips.rotation.y = lerp_angle(hips.rotation.y, TAU * turn, w)
	hips.position.y += (0.115 * spring - 0.14 * autumn + 0.83 * lift) * w
	hips.scale = Vector3.ONE * (1.0 - 0.43 * curl * w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.16 * spring + 0.76 * autumn + 0.19 * winter + 0.79 * curl, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.34 * spring + 0.29 * autumn + 0.46 * winter, -0.36 * summer, 0), w)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		var sleeve := _coat_l if i == 0 else _coat_r
		var branch := _branch_l if i == 0 else _branch_r
		var reach := -0.36 - 2.37 * spring - 1.46 * winter + 0.77 * curl
		arm.rotation = arm.rotation.lerp(Vector3(reach, -0.59 * side * winter, side * (0.42 + 1.09 * summer - 0.84 * winter)), w)
		leg.rotation = leg.rotation.lerp(Vector3(-0.61 * autumn - 1.24 * curl + 0.13 * spring, 0, 0.1 * side * summer), w)
		sleeve.rotation = sleeve.rotation.lerp(Vector3(0.33 * summer - 0.36 * curl, -0.5 * winter * side, 0.21 * side * summer), w)
		branch.rotation = branch.rotation.lerp(Vector3(0.22 * autumn, 0, side * (0.44 * winter - 0.26 * summer)), w)
	_apron.rotation.x -= 0.48 * (autumn + curl) * w
	_hood.rotation.x += 0.29 * winter * w
	for i in _spores.size():
		var a := TAU * (float(i) / _spores.size() + turn)
		var orbit := Vector3(0.84 * cos(a), 1.31 + 0.32 * sin(2.0 * a), 0.84 * sin(a))
		_spores[i].position = _spores[i].position.lerp(orbit.lerp(hips.position, curl), w)
		_spores[i].scale *= 1.0 - 0.94 * curl * w


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	super(d)
	var shed := smoothstep(0.0, 0.23, d)
	var kneel := smoothstep(0.14, 0.53, d)
	var fold := smoothstep(0.35, 0.74, d)
	var sprout := smoothstep(0.68, 0.95, d)
	var offset := 0.12 * (1.0 - shed) if form == 2 else 0.0
	hips.position = Vector3(offset, hip_height - 0.54 * kneel, -0.17 * fold)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(1.39 * fold, 0, 0)
	head.rotation = Vector3(0.57 * fold, 0, 0)
	leg_l.rotation = Vector3(-1.24 * kneel, 0, 0.33 * kneel)
	leg_r.rotation = leg_l.rotation * Vector3(1, 1, -1)
	_branch_l.rotation = Vector3(0.46 * shed, 0, -1.02 * shed)
	_branch_r.rotation = Vector3(0.46 * shed, 0, 1.02 * shed)
	_hang_l.rotation = Vector3(-0.73 * fold, 0, 0.52 * shed)
	_hang_r.rotation = Vector3(-0.73 * fold, 0, -0.52 * shed)
	_crown.rotation = Vector3(0.43 * shed, 0, 0)
	_hood.rotation.x = 0.78 * shed
	arm_l.rotation = Vector3(-0.28, 0, 0.67 * (1.0 - shed))
	arm_r.rotation = arm_l.rotation * Vector3(1, 1, -1)
	var chest := hips.transform * torso.transform
	_place_hand(arm_l, chest, 0.105, fold)
	_place_hand(arm_r, chest, -0.105, fold)
	if props.has("bud"):
		var bud: Node3D = props["bud"]
		var hands := chest * ((arm_l.transform * hand_l.position + arm_r.transform * hand_r.position) * 0.5)
		bud.visible = sprout > 0.0
		bud.position = Vector3(hands.x, 0.012, hands.z + 0.061)
		bud.rotation.x = 0.62 - 0.23 * sprout
		bud.scale = Vector3.ONE * maxf(0.001, 2.46 * sprout)


func _place_hand(arm: Node3D, chest: Transform3D, x: float, fold: float) -> void:
	var reach := chest.affine_inverse() * Vector3(x, 0.075, 0.91) - arm.position
	var aim := Basis(Quaternion(Vector3.DOWN, reach.normalized()))
	arm.basis = arm.basis.orthonormalized().slerp(aim, fold)



func on_revive() -> void:
	super()
	if props.has("bud"):
		props["bud"].visible = false
		props["bud"].scale = Vector3.ONE
		props["bud"].rotation = Vector3.ZERO
