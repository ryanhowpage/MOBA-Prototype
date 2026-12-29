extends "res://entities/models/salvor.gd"
## Davy's Locker, a skin for Salvor: a salvage diver, the chest on his back and
## the ship it came from. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins).

var _chest: Node3D  ## The whole sea chest on his back (every form; its lid is _lid).
var _lid: Node3D  ## The lid, hinged at the top against his back. - on X opens it further. Shut in form 1.
var _lights: Array[Node3D] = []  ## Three ghost lights over the open chest (forms 2 and 3).
var _coins: Node3D  ## Form 2 and 3: coins on a string that spill over the chest's edge.
var _bow: Node3D  ## Form 3: the ship's bow that rides over him. Nods on X.
var _lantern: Node3D  ## Form 3: the ship's lantern, hung from the bowsprit. Swings on X and Z.
var _sail: Node3D  ## Form 3: what is left of the sail, behind him.
var _hose: Node3D  ## Forms 1 and 2: the loose air hose at his side, on three joints that follow each other (empty in form 3).
var _hose_b: Node3D
var _hose_c: Node3D


func _build() -> void:
	super()
	_chest = pivot(Vector3(0, 0.46, -0.2), torso)
	_lid = pivot(Vector3(0, 0.17, -0.02), _chest)
	for at: Vector3 in [Vector3(-0.2, 0.34, -0.2), Vector3(0.06, 0.46, -0.26), Vector3(0.24, 0.3, -0.16)]:
		_lights.append(pivot(at, _chest))
	_coins = pivot(Vector3(0.16, 0.1, -0.36), _chest)
	_bow = pivot(Vector3(0, 0.6, -0.16), torso)
	_lantern = pivot(Vector3(0, 0.44, 0.62), _bow)
	_sail = pivot(Vector3(0, 0.3, -0.2), _bow)
	_hose = pivot(Vector3(0.24, 0.5, 0.1), torso)
	_hose_b = pivot(Vector3(0.12, -0.2, 0.06), _hose)
	_hose_c = pivot(Vector3(0.02, -0.22, 0.0), _hose_b)
	acts_recall = true
	stride = 0.61
	foot_lift = 0.13
	step_scale = 1.09
	motion_style({
		"breath_rate": 1.6, "breath": 1.3, "sway_rate": 0.9, "sway": 1.2,
		"fidget": "tap", "fidget_every": 7.0, "fidget_len": 1.8,
		"bounce": 0.88, "hip_roll": 1.3, "swagger": 0.55, "nod": 0.7, "crouch": 0.4, "tilt": 1.0,
		"atk_lean": 0.5, "atk_twist": 1.0, "atk_recoil": 0.1, "atk_follow": 3.0,
		"cast_snap": 2.0, "cast_accent": "brace", "cast_amp": 1.7,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.48) if dying else 1.0
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := live * (1.0 - spell) * (1.0 - windup_blend) * (1.0 - attack_kick)
	var f := flourish_t()
	var bite := flourish() * live
	var still := idle_weight() * free * (1.0 - bite)
	var sway := cos(gait_phase - 0.45) * move_blend
	var stamp := pow(absf(sin(gait_phase)), 8.0) * move_blend
	var load_w := 0.29 if form == 3 else 0.12 if form == 2 else 0.05
	torso.rotation.x += free * (load_w + 0.085 * stamp)
	torso.rotation.z += free * sway * (0.08 + load_w * 0.38)
	head.rotation.x -= free * load_w * 0.7
	_chest.rotation = Vector3(-0.18 * stamp, 0.13 * sway, -0.24 * sway)
	_bow.rotation = Vector3(0.06 * sin(time * 1.3) * live - 0.16 * stamp, -0.12 * sway, -0.23 * sway)
	_lantern.rotation = Vector3(0.22 * sin(time * 1.6) * live - 0.3 * attack_kick, 0, 0.38 * sin(gait_phase) * move_blend)
	_sail.rotation = Vector3(0.12 * sin(time * 1.3) * live + 0.3 * move_blend, -0.2 * sway, 0)
	_coins.rotation = Vector3(0.16 * sin(time * 1.5) * live, 0, 0.32 * sway)
	for i in 3:
		var a := time * 1.5 + i * 2.1
		_lights[i].rotation.y = a * live
		_lights[i].scale = Vector3.ONE * maxf(0.02, live * (0.89 + 0.24 * sin(a) + spell))
	var check := still * maxf(0.0, sin(2.2 * time)) if form == 1 else 0.0
	_hose.rotation = Vector3(-0.62 * check, 0, 0.33 * check + 0.15 * sway)
	_hose_b.rotation = Vector3(-0.28 * check + 0.25 * move_blend, 0, 0.19 * sin(2.2 * time - 0.6) * live)
	_hose_c.rotation = Vector3(0.45 * check + 0.26 * move_blend, 0, 0.3 * sin(2.2 * time - 1.2) * live)
	_arm(arm_l, Vector3(-0.66, 0, 0.23), check)
	head.rotation += Vector3(0.47, 0.59, -0.18) * check
	var t := fmod(time, 4.1)
	var peek := ease01((t - 0.35) / 1.25) - ease01((t - 1.94) / 0.13)
	var knock := still * (ease01((t - 1.21) / 0.62) - ease01((t - 2.08) / 0.58)) if form == 2 else 0.0
	_arm(arm_l, Vector3(2.84 - 1.06 * ease01((t - 1.84) / 0.22), 0, 0.36), knock)
	head.rotation.y += 1.08 * knock
	torso.rotation.y += 0.42 * knock
	_lid.rotation.x = 1.88 if form > 1 else 0.0
	var gape := 0.64 * peek * still if form == 2 else 0.0
	if form == 3:
		gape = 1.62 + 0.14 * sin(time * 1.6) * live
	_lid.rotation.x -= gape + 0.35 * spell + 0.24 * stamp
	# The grab, short bite, flip and snap are timed to the same flight.
	var toss := ease01((f - 0.35) / 0.19)
	var flight := clampf((f - 0.46) / 0.33, 0.0, 1.0)
	_arm(arm_l, Vector3(-2.03 - 0.97 * toss, -0.43 + 0.63 * toss, -0.49 + 0.89 * toss), bite)
	head.rotation.x += bite * (0.34 * sin(PI * ease01((f - 0.15) / 0.23)) - 0.53 * sin(PI * flight))
	head.rotation.y += bite * (0.38 + 0.62 * flight)
	var open := ease01((f - 0.43) / 0.22) - ease01((f - 0.76) / 0.065)
	_lid.rotation.x = lerpf(_lid.rotation.x, (1.88 if form > 1 else 0.0) - 2.03 * open, ease01(bite * 3.0))
	var heap: Node3D = props["coins"]
	var show_coin := bite > 0.01 and f < 0.79 and recall_w == 0.0 and not dying
	if show_coin != heap.visible and not dying:
		_heap_parts(not show_coin)
		heap.visible = show_coin
	if show_coin:
		var coin: Node3D = props["coins/one"]
		heap.transform = Transform3D.IDENTITY
		var body := hips.transform * torso.transform
		var palm := body * arm_l.transform * hand_l.position
		var lip := body * Vector3(0.12, 0.62, 0.28)
		var start := palm.lerp(lip, ease01(f / 0.23))
		coin.position = start.lerp(body * Vector3(0.1, 0.64, -0.41), flight)
		coin.position += Vector3(0.43, 0.7, 0) * sin(PI * flight)
		coin.rotation = Vector3(0, 1.2, TAU * 2.0 * flight)
		coin.scale = Vector3.ONE * 1.6 * ease01(bite * 3.0)


func _heap_parts(shown: bool) -> void:
	var heap: Node3D = props["coins"]
	for i in heap.get_child_count():
		var piece := heap.get_child(i) as Node3D
		if piece != props["coins/one"]:
			piece.visible = shown


func _recall_pose(w: float) -> void:
	var box_prop: Node3D = props["chest"]
	box_prop.visible = w > 0.0
	hips.scale = Vector3.ONE
	_chest.scale = Vector3.ONE
	_bow.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var land := ease01(t / 0.72)
	var impact := sin(PI * ease01((t - 0.72) / 0.21))
	var rub := ease01((t - 0.63) / 0.45) - ease01((t - 1.72) / 0.36)
	var dig := ease01((t - 1.73) / 0.56)
	var pull := ease01((t - 3.18) / 0.65)
	var end := 1.5 - recall_left
	var gulp := ease01(end / 0.43)
	var slam := ease01((end - 0.42) / 0.14)
	var lock := ease01((end - 0.56) / 0.22)
	var hop := sin(PI * clampf((end - 0.79) / 0.35, 0.0, 1.0))
	var rise := ease01((end - 1.14) / 0.36)
	var kick := sin(t * 16.0) * pull * (1.0 - gulp)
	var size := 1.68 * w * (0.42 + 0.58 * land)
	box_prop.scale = Vector3.ONE * maxf(0.001, size)
	box_prop.position = Vector3(0, 1.21 * (1.0 - land) + 0.69 * sin(PI * land) + 0.065 * impact + 0.29 * hop + 0.91 * rise, -0.33 + 1.19 * land - 0.69 * lock)
	box_prop.rotation = Vector3(-0.38 * sin(PI * land), 1.42 * (1.0 - lock) + 0.26 * hop, 0.064 * kick - 0.14 * hop)
	props["chest/lid"].rotation.x = -2.2 * (ease01((t - 0.62) / 0.37) - slam) - 0.12 * sin(PI * lock)
	props["chest/lock"].rotation = Vector3(0.96 * impact, 0, TAU * lock)
	_chest.scale = Vector3.ONE * (1.0 - 0.999 * w * ease01(t / 0.25))
	_bow.scale = Vector3.ONE * (1.0 - 0.999 * w * dig)
	var scoop := sin(t * 10.0) * dig * (1.0 - pull)
	var scratch := sin(t * 24.0) * rub
	var bend := 0.94 * dig + 0.12 * absf(scoop)
	hips.position = hips.position.lerp(Vector3(0.07 * kick, 0.75 - 0.1 * dig + 0.21 * pull + 0.29 * sin(PI * pull) - 0.44 * gulp, 0.86 * pull), w)
	hips.rotation = hips.rotation.lerp(Vector3(PI * pull, 0, 0.12 * kick), w)
	torso.rotation = torso.rotation.lerp(Vector3(bend * (1.0 - pull), 0.16 * scoop, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 * rub - 0.25 * dig, 0, 0), w)
	var reach := -0.44 - 0.94 * rub - 0.29 * dig
	_arm(arm_l, Vector3(reach + 0.24 * scratch + 0.55 * scoop, -0.59 * rub, 0.22 - 0.54 * rub), w)
	_arm(arm_r, Vector3(reach - 0.24 * scratch - 0.55 * scoop, 0.59 * rub, -0.22 + 0.54 * rub), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.78 * kick, 0, 0.32 * pull), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.78 * kick, 0, -0.32 * pull), w)
	hips.scale = Vector3.ONE * (1.0 - w * (0.29 * pull + 0.709 * gulp))
	if fx != null:
		fx.visible = w * pull < 0.9


func on_death() -> void:
	_heap_parts(true)
	super.on_death()


func _death_extra(d: float) -> void:
	# Fall around the hips so the spilled gold stays in floor space.
	var fall := ease01((d - 0.07) / 0.37)
	var clank := sin(PI * ease01((d - 0.44) / 0.12))
	rotation.x = 0.0
	position.y = 0.0
	hips.position.y += 0.25 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(0, 0.29 + 0.065 * clank, -0.19), fall)
	hips.rotation = hips.rotation.lerp(Vector3(-1.52 + 0.13 * clank, 0, 0), fall)
	torso.rotation = torso.rotation.lerp(Vector3(0.15, 0, 0), fall)
	head.rotation = head.rotation.lerp(Vector3(0.11, -0.3, 0), fall)
	leg_l.rotation = Vector3(-0.19 * fall, 0, 0.35 * fall)
	leg_r.rotation = Vector3(-0.22 * fall, 0, -0.23 * fall)
	_arm(arm_l, Vector3(-0.15, 0, 1.33), fall)
	_arm(arm_r, Vector3(-0.14, 0, -1.26), fall)
	_chest.scale = Vector3.ONE * (1.0 - 0.47 * fall)
	_bow.scale = Vector3.ONE * (1.0 - 0.54 * fall)
	super(d)
	var heap: Node3D = props["coins"]
	var fill := 0.44 * ease01((d - 0.38) / 0.16) + 0.34 * ease01((d - 0.55) / 0.13) + 0.22 * ease01((d - 0.69) / 0.14)
	heap.visible = fill > 0.0
	heap.position = Vector3(0.22 + 0.5 * fill, 0.22 * (1.0 - ease01(fill * 2.3)), -0.32 + 0.43 * fill)
	heap.rotation = Vector3.ZERO
	heap.scale = Vector3.ONE * maxf(0.001, 1.24 * fill)
	var coin: Node3D = props["coins/one"]
	# The prop has a mound followed by its 46 separate gold discs. Send
	# them from the collar in three showers to their original spiral.
	if fill > 0.0:
		var local := heap.transform.affine_inverse()
		for i in 46:
			var piece := heap.get_child(i + 1) as Node3D
			var arc := clampf((d - 0.38 - 0.121 * (i % 3) - 0.005 * floorf(i / 3.0)) / 0.19, 0.0, 1.0)
			var far := 0.5 * sqrt((i + 0.5) / 46.0)
			var y := 0.15 * sqrt(maxf(0.0, 1.0 - pow(far / 0.47, 2.0))) + 0.012
			var rest := Vector3(cos(i * 2.399) * far, y, sin(i * 2.399) * far * 0.88)
			var from := Vector3(0.19, 0.54, -0.56)
			var point := from.lerp(heap.transform * rest, arc)
			point.y += (0.18 + 0.075 * (i % 4)) * 4.0 * arc * (1.0 - arc)
			piece.position = local * point
			piece.scale = Vector3.ONE * maxf(0.001, ease01(arc * 7.0) / maxf(fill, 0.22))
	var roll := clampf((d - 0.54) / 0.37, 0.0, 1.0)
	var tip := ease01((d - 0.86) / 0.115)
	var path := Vector3(0.49 + 0.45 * sin(PI * roll), 0.105 - 0.09 * tip, 0.04 + 1.04 * roll)
	coin.position = heap.transform.affine_inverse() * path
	coin.scale = Vector3.ONE * (1.74 * maxf(0.001, ease01((d - 0.5) / 0.07)) / heap.scale.x)
	coin.rotation = Vector3(0, 1.04 * cos(PI * roll), PI * 0.5 * tip + 0.24 * sin(roll * 24.0) * (1.0 - tip))
	coin.rotate_object_local(Vector3.RIGHT, -15.0 * roll)


func on_revive() -> void:
	super()
	props["coins"].visible = false
	props["chest"].visible = false
	_chest.scale = Vector3.ONE
	_bow.scale = Vector3.ONE
	hips.scale = Vector3.ONE
