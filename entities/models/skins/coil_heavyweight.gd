extends "res://entities/models/coil.gd"
## Heavyweight, a skin for Coil: a gym fighter, a contender, a champion of copper.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## back of the shorts is on Coil's own _flap, the drawstring or tassels on
## _tails, the skipping rope or medal on _chain.

var _towel_l: Node3D  ## Form 1 and 2: the towel's or robe's end in front of the left shoulder. Swings on rotation.x.
var _towel_r: Node3D  ## The right end.
var _robe: Node3D  ## Form 1 and 2: the hood (with the old gloves on it) or the robe down his back, from the shoulders. Trails on rotation.x.
var _belt: Node3D  ## Form 2 and 3: the plate of the champion's belt. It can lift off into his hands.
var _ropes: Array[Node3D] = []  ## Form 3: the three ropes round him, low to high, in his own space. They turn on rotation.y and bounce on position.y.
var _posts: Node3D  ## Form 3: the four corner posts that hold them.


func _build() -> void:
	super()
	_towel_l = pivot(Vector3(0.11, 0.66, 0.10), torso)
	_towel_r = pivot(Vector3(-0.11, 0.66, 0.10), torso)
	_robe = pivot(Vector3(0, 0.62, -0.19), torso)
	_belt = pivot(Vector3(0, 0.10, 0.20), hips)
	_posts = pivot(Vector3(0, 1.0, 0))
	for i in 3:
		_ropes.append(pivot(Vector3(0, 0.80 + 0.17 * i, 0)))
	acts_recall = true
	motion_style({
		"breath_rate": 2.1, "breath": 0.65, "sway_rate": 1.61, "sway": 0.36,
		"fidget": "bounce", "fidget_every": 6.4, "fidget_len": 2.04,
		"bounce": 0.7, "hip_roll": 0.58, "swagger": 0.9, "nod": 0.38,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 3.4,
		"cast_snap": 2.2, "cast_accent": "brace", "cast_amp": 1.4,
	})


func _beat(u: float, start: float, length: float) -> float:
	return sin(PI * ease01((u - start) / length))


func _ring_pose(y: float, yaw: float, wave: float) -> void:
	_posts.position.y = 1.0 + y
	_posts.rotation.y = yaw
	for i in _ropes.size():
		_ropes[i].position.y = 0.8 + 0.17 * i + y + wave * sin(16.0 * time - 0.76 * i)
		_ropes[i].rotation.y = yaw


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var champ := form == 3
	var loose := 1.0 if form == 2 else 0.0
	var beat := time * (4.6 if champ else (7.7 if form == 2 else 10.5))
	var free := 1.0 - maxf(cast_env(), ease01(2.7 * maxf(attack_kick, windup_blend)))
	var still := idle_weight() * free * (1.0 - recall_w)
	var up := (0.5 - 0.5 * cos(beat)) * still
	var slip := sin(beat * 0.5) * still
	var roll := gait_wave(-0.37)
	var u := flourish_t()
	var jab := _beat(u, 0.02, 0.136) * still
	var cross := _beat(u, 0.14, 0.16) * still
	var hook := _beat(u, 0.29, 0.17) * still
	var duck := _beat(u, 0.43, 0.23) * still
	var neck := _beat(u, 0.63, 0.36) * still
	var combo := jab - cross + hook
	var punch := jab + cross + hook
	var kick := cast_env() + sin(PI * attack_kick)
	hips.position.x += 0.067 * slip - 0.12 * duck
	hips.position.y += (0.046 if champ else 0.083) * up
	torso.rotation = torso.rotation.lerp(Vector3(0.18 - 0.23 * loose * still + 0.45 * duck + 0.18 * punch,
			-0.26 - 0.29 * roll + 0.19 * slip - 0.52 * combo, 0.13 * slip - 0.15 * roll + 0.28 * duck), free)
	head.rotation = head.rotation.lerp(Vector3(0.17 - 0.12 * up - 0.27 * neck * cos(TAU * (u - 0.63) / 0.36),
			0.22 + 0.38 * combo + 0.26 * roll, -0.12 * slip + 0.62 * neck * sin(TAU * (u - 0.63) / 0.36)), free)
	var guard := -1.97 + 0.49 * loose * still + 0.12 * up
	_arm(arm_l, Vector3(guard + 0.19 * roll, -0.08, -0.09 + 0.42 * loose * still), free)
	_arm(arm_r, Vector3(guard - 0.24 - 0.19 * roll, 0.12, 0.07 - 0.51 * loose * still), free)
	_arm(arm_l, Vector3(-1.56, 0.03, 0.05), jab)
	_arm(arm_r, Vector3(-1.59, 0, 0), cross)
	_arm(arm_l, Vector3(-1.77, -0.62, -0.39), hook)
	arm_l.scale = Vector3(1, 1.0 - 0.25 * free + 0.49 * jab + 0.34 * hook, 1)
	arm_r.scale = Vector3(1, 1.0 - 0.27 * free + 0.52 * cross, 1)
	_towel_l.rotation = Vector3(-0.15 - 0.22 * up - 0.42 * kick, 0, 0.12 * roll + 0.18 * punch)
	_towel_r.rotation = Vector3(-0.17 - 0.16 * up - 0.35 * kick, 0, 0.12 * roll - 0.18 * punch)
	_robe.rotation = Vector3(0.12 + 0.26 * move_blend + 0.3 * kick, 0.21 * combo, 0.13 * gait_wave(-1.3))
	_belt.rotation.x = -0.17 * loose * up
	_ring_pose(0.057 * up, 0.15 * slip + 0.18 * roll, 0.02 + 0.06 * kick + 0.064 * punch)
	_arc.visible = free < 0.99 or (champ and sin(time * 23.0) + sin(time * 37.0) > 0.43)
	if _arc.visible:
		_fit_bolt()


func _recall_pose(w: float) -> void:
	var mic: Node3D = props.get("mic")
	var stool: Node3D = props.get("stool")
	if stool != null:
		stool.visible = false
	if mic == null:
		return
	mic.visible = false
	if w <= 0.0:
		return
	var cord: Node3D = props["mic/cord"]
	# Keep the double tap quick in either arena. Stretch the two bows
	# and the microphone cue to fit the time before the final lift.
	var t := recall_t
	var tap := _beat(t, 0.39, 0.3) + _beat(t, 0.75, 0.32)
	var u := ease01((t - 1.08) / maxf(0.1, t + recall_left - 2.58))
	var crowd := _beat(u, 0, 0.24) - _beat(u, 0.24, 0.25)
	var lower := ease01((u - 0.43) / 0.19)
	var touch := _beat(u, 0.58, 0.15)
	var pull := ease01((u - 0.72) / 0.15)
	var salute := ease01((u - 0.75) / 0.24)
	var lift := ease01((1.5 - recall_left) / 1.29)
	var bob := sin(t * 9.5) * lift
	var sway := sin(t * 4.5) * salute
	hips.position = hips.position.lerp(Vector3(0.085 * crowd + 0.085 * sway, hip_height + 0.83 * lift + 0.055 * bob, 0), w)
	hips.rotation.y = lerpf(hips.rotation.y, 0.66 * crowd, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.21 * absf(crowd) - 0.14 * salute, 0.51 * crowd, 0.13 * sway), w)
	head.rotation = head.rotation.lerp(Vector3(0.26 * tap - 0.34 * salute - 0.14 * lower, 0.47 * crowd, 0), w)
	_arm(arm_l, Vector3(-0.42 - 1.19 * tap - 2.56 * salute, 0, 0.52 - 0.89 * tap + 0.17 * salute), w)
	_arm(arm_r, Vector3(-0.42 - 1.19 * tap - 1.26 * touch - 2.56 * salute, 0, -0.52 + 0.89 * tap + 1.02 * touch - 0.17 * salute), w)
	arm_l.scale.y = lerpf(arm_l.scale.y, 1, w)
	arm_r.scale.y = lerpf(arm_r.scale.y, 1.0 - 0.28 * touch, w)
	leg_l.rotation.x -= (0.44 * lift + 0.08 * bob) * w
	leg_r.rotation.x += (0.32 * lift + 0.08 * bob) * w
	_robe.rotation.x += 0.35 * lift * w
	_ring_pose(0.83 * lift * w, 0.26 * crowd * w, 0.026 * w)
	_arc.visible = false
	var drop := (lower - pull) * w
	mic.visible = drop > 0.001
	cord.position.y = 2.6 + 1.09 * (1.0 - drop)
	cord.scale = Vector3.ONE * maxf(0.004, drop)
	var swing := maxf(0, u - 0.655)
	cord.rotation = Vector3(-0.22 * sin(36 * swing), 0, 0.49 * sin(42 * swing) * exp(-9 * swing))


func _death_extra(d: float) -> void:
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var snap := _beat(d, 0.0, 0.21)
	var wobble := sin(24 * d) * _beat(d, 0.06, 0.51)
	var seat := ease01((d - 0.21) / 0.23)
	var sit := ease01((d - 0.38) / 0.27)
	var land := _beat(d, 0.65, 0.1)
	var slump := ease01((d - 0.65) / 0.32)
	var drop := ease01((d - 0.49) / 0.38)
	var stool: Node3D = props.get("stool")
	if stool != null:
		stool.visible = seat > 0.001
		stool.position = Vector3(0, 0, -0.9 + 0.56 * seat)
		stool.scale = Vector3.ONE * maxf(0.002, seat)
	hips.position = Vector3(0.15 * wobble, hip_height - 0.37 * sit + 0.032 * land, -0.34 * sit)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.18 - 0.54 * snap + 0.56 * slump, 0.19 * wobble, 0.34 * wobble)
	head.rotation = Vector3(0.13 - 0.96 * snap + 0.59 * slump, -0.8 * snap, 0.39 * wobble + 0.19 * slump)
	leg_l.rotation = Vector3(-1.035 * sit, 0, 0.35 * sit)
	leg_r.rotation = Vector3(-1.035 * sit, 0, -0.35 * sit)
	arm_l.rotation = Vector3(-2.13 + 0.28 * wobble + 1.31 * drop, 0, -0.08 + 0.26 * drop)
	arm_r.rotation = Vector3(-2.18 + 1.68 * ease01(d / 0.26) - 0.29 * slump, 0, -0.19)
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_towel_l.rotation = Vector3(-0.82 * slump, 0, 0.13 * land)
	_towel_r.rotation = Vector3(-0.91 * slump, 0, -0.17 * land)
	_robe.rotation = Vector3(-0.34 * slump, 0, 0)
	_belt.rotation = Vector3.ZERO
	_ring_pose(-0.68 * sit, 0.18 * wobble, 0.1 * (snap + land))
	_arc.visible = false


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_ring_pose(0, 0, 0)
