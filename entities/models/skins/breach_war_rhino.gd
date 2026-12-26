extends "res://entities/models/breach.gd"
## War Rhino, a skin for Breach: a siege engine and the beast that pulled it.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ears: Array[Node3D] = []  ## His ears, left then right: they turn and flick.
var _tower_l: Node3D  ## The castle tower on his left shoulder, turning at its foot: it can topple.
var _tower_r: Node3D  ## The same on his right shoulder.
var _banner_l: Node3D  ## The pennant on his left tower, hanging from its rod.
var _banner_r: Node3D  ## The same on his right tower.


func _build() -> void:
	super()
	_ears.append(pivot(Vector3(0.115, 0.185, -0.075), head))
	_ears.append(pivot(Vector3(-0.115, 0.185, -0.075), head))
	_tower_l = pivot(Vector3(0.49, 0.855, -0.01), torso)
	_tower_l.rotation_degrees.z = -7.0
	_tower_r = pivot(Vector3(-0.49, 0.855, -0.01), torso)
	_tower_r.rotation_degrees.z = 7.0
	_banner_l = pivot(Vector3(0, 0.235, 0.31), _tower_l)
	_banner_r = pivot(Vector3(0, 0.235, 0.31), _tower_r)
	acts_recall = true
	death_style = "forward"
	stride = 0.37
	foot_lift = 0.115
	motion_style({
		"breath_rate": 1.6, "breath": 1.2, "sway": 0.12,
		"fidget": "chest", "fidget_every": 7.4, "fidget_len": 2.0,
		"bounce": 0.65, "hip_roll": 0.34, "swagger": 0.52, "crouch": 0.65,
		"atk_lean": 0.9, "atk_twist": -0.7, "atk_recoil": 0.2, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "twist", "cast_amp": 0.45,
	})


# The forward swing clears the floor. The return drags the toe through it.
func _paw(t: float, w: float) -> void:
	if t <= 0.0 or t >= 1.0:
		return
	var lift := sin(PI * smoothstep(0.0, 0.45, t))
	var reach := smoothstep(0.0, 0.37, t) - 1.85 * smoothstep(0.37, 0.78, t) + 0.85 * smoothstep(0.78, 1.0, t)
	var load := sin(PI * t) * w
	hips.position.x -= 0.1 * load
	leg_l.position.y += 0.18 * lift * w
	leg_l.rotation.x -= 0.44 * reach * w
	torso.rotation.z -= 0.1 * load
	arm_r.rotation.x -= 0.27 * reach * w
	head.rotation.x += 0.13 * load


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	var action := maxf(cast_env(), maxf(windup_blend, attack_kick))
	var loose := 1.0 - smoothstep(0.0, 0.86, action)
	var run := move_blend
	var snort := smoothstep(0.58, 1.0, sin(2.1 * time)) * (1.0 - run)
	var shudder := snort * sin(time * 24.0)
	var stamp := absf(gait_wave(-0.38))
	var heave := 0.17 * snort - 0.13 * stamp
	_brace(0.23 * (1.0 - run) * loose)
	hips.position.y -= loose * (0.035 * run + 0.019 * stamp)
	torso.rotation = torso.rotation.lerp(Vector3(0.25 - heave + 0.16 * run, -0.12 * gait_wave(), -0.105 * gait_wave(-0.52)), loose)
	head.rotation = head.rotation.lerp(Vector3(0.22 - 0.14 * run + 0.07 * shudder, 0.07 * gait_wave(), 0), loose)
	_arm(arm_l, Vector3(-0.54 - 0.38 * gait_wave(), 0.18, 0.24), loose)
	_arm(arm_r, Vector3(-0.34 + 0.54 * gait_wave(), -0.1, -0.22), loose)
	_ram.rotation.x = lerpf(_ram.rotation.x, 0.36 + 0.19 * gait_wave(), loose)
	var u := flourish_t()
	var paw := smoothstep(0.0, 0.45, flourish())
	_paw((u - 0.05) / 0.43, paw)
	_paw((u - 0.5) / 0.43, paw)
	var kick := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()
	_ears[0].rotation = Vector3(-0.56 * action - 0.3 * run, 0.48 * snort, -0.58 * snort)
	_ears[1].rotation = Vector3(-0.51 * action - 0.37 * run, -0.24 * snort, 0.46 * smoothstep(0.73, 1.0, sin(2.1 * time - 0.38)))
	var shake := 0.075 * shudder + 0.08 * gait_wave(-0.62) + 0.21 * kick
	_tower_l.position = Vector3(0.49, 0.855, -0.01)
	_tower_r.position = Vector3(-0.49, 0.855, -0.01)
	_tower_l.rotation = Vector3(shake, 0, -0.122 + shake * 0.63)
	_tower_r.rotation = Vector3(-0.8 * shake, 0, 0.122 + shake * 0.71)
	_banner_l.rotation = Vector3(-0.23 + 0.56 * run - 0.39 * kick, 0.27 * gait_wave(-1.0), 0.21 * shudder)
	_banner_r.rotation = Vector3(-0.23 + 0.55 * run - 0.43 * kick, 0.28 * gait_wave(-1.54), -0.14 * shudder)


# The jambs part at the hit. The lintel follows a higher arc, then
# tumbles over the far edge of the opening.
func _gate(w: float, hit: float) -> void:
	var wall: Node3D = props["wall"]
	var rise := smoothstep(0.0, 0.82, recall_t) * w
	var crumble := smoothstep(0.27, 0.91, hit)
	wall.visible = rise > 0.0 and crumble < 1.0
	wall.position.y = -1.92 * (1.0 - rise) + 0.047 * sin(PI * smoothstep(0.68, 0.96, recall_t)) * w if w > 0.0 else 0.0
	var top: Node3D = props["wall/top"]
	var arc := 4.0 * hit * (1.0 - hit)
	top.position = Vector3(-0.97 * hit, 1.5 + 0.76 * arc - 1.31 * hit * hit, 0.9 - 0.75 * hit)
	top.rotation = Vector3(3.7 * hit, 1.35 * hit, -1.9 * hit)
	top.scale = Vector3.ONE * (1.0 - 0.99 * crumble)
	# Four capstones follow the masonry courses and precede the two
	# light strips. Send them spinning clear of the lintel in pairs.
	for i in 4:
		var stone := top.get_child(top.get_child_count() - 6 + i) as Node3D
		var spread := float(i) - 1.5
		stone.position = Vector3(spread * (0.48 + 0.33 * hit), 0.3 + (0.31 + 0.12 * i) * arc, 0.23 * spread * arc)
		stone.rotation = Vector3(spread, 2.6, -4.1 * spread) * hit
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var post: Node3D = props["wall/left" if i == 0 else "wall/right"]
		post.position = Vector3(side * (0.6 + 0.52 * hit), 0.65 + (0.31 + side * 0.1) * arc - 0.59 * hit * hit, 0.9 - 0.75 * hit)
		post.rotation = Vector3(1.7 * hit, side * 2.25 * hit, -side * 1.56 * hit)
		post.scale = Vector3.ONE * (1.0 - 0.99 * crumble)


func _recall_pose(w: float) -> void:
	if not props.has("wall"):
		return
	if w <= 0.0:
		if props["wall"].visible or props["wall/top"].scale.x < 1.0:
			_gate(0.0, 0.0)
		return
	var t := recall_t
	var left := recall_left
	var study := smoothstep(0.14, 0.96, t) - smoothstep(1.64, 2.52, t)
	var back := smoothstep(3.35, 2.05, left)
	var prime := smoothstep(2.85, 1.52, left)
	var rush := clampf((1.5 - left) / 1.05, 0.0, 1.0)
	var hit := clampf((1.12 - left) / 0.89, 0.0, 1.0)
	var fly := smoothstep(0.84, 0.0, left)
	var stomp := sin(4.0 * PI * rush) * sin(PI * rush)
	var hop := sin(PI * back)
	var ready := sin(t * 5.4) * prime * (1.0 - rush)
	_gate(w, hit * w)
	hips.scale = Vector3.ONE * (1.0 - 0.982 * fly * w)
	hips.position.z += (-0.22 * study - 0.57 * back + 1.7 * ease01(rush)) * w
	hips.position.y += (0.065 * hop - 0.13 * prime + 0.053 * absf(stomp) + 0.91 * fly + 0.15 * sin(PI * fly)) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.22 - 0.29 * study + 0.41 * prime + 0.22 * rush - 0.59 * fly + 0.025 * ready,
			0.2 * study - 0.17 * stomp, -0.14 * hop), w)
	head.rotation = head.rotation.lerp(Vector3(0.13 - 0.46 * study + 0.2 * prime - 0.53 * hit, -0.26 * study, 0.22 * study), w)
	_arm(arm_l, Vector3(-0.14 + 0.5 * prime - 0.47 * stomp, 0.02, 0.31), w)
	_arm(arm_r, Vector3(-0.22 + 0.46 * prime + 0.56 * stomp, 0, -0.33), w)
	_ram.rotation.x = lerpf(_ram.rotation.x, -0.15 - 0.31 * prime, w)
	leg_l.rotation.x += w * (0.34 * hop + 0.68 * stomp + 0.52 * fly)
	leg_r.rotation.x += w * (-0.28 * hop - 0.68 * stomp + 1.08 * fly)
	leg_l.position.y += w * (0.15 * hop + 0.13 * maxf(0.0, stomp))
	leg_r.position.y += w * 0.13 * maxf(0.0, -stomp)
	_paw((t - 1.59) / 0.85, w)
	_banner_l.rotation.x += w * (0.39 * prime + 0.7 * rush)
	_banner_r.rotation.x += w * (0.31 * prime + 0.86 * rush)


# A tower turns around its middle once the foot shears off. Resolve the
# roll in the ground frame so neither the bounce nor the final rest drifts.
func _topple(tower: Node3D, side: float, t: float) -> void:
	var chest := hips.transform * torso.transform
	var at := Vector3(0.49 * side, 0.855, -0.01)
	var pivot_at := Vector3(0, 0.14, 0)
	var base := Transform3D(Basis(Vector3.BACK, -side * 0.122), at)
	var start := chest * base
	var release := smoothstep(0.0, 0.39, t)
	var drop := smoothstep(0.14, 0.68, t)
	var bounce := sin(PI * smoothstep(0.68, 0.94, t))
	var centre := Vector3(side * (0.51 + 0.58 * ease01(t)), 1.32 - 1.11 * drop + 0.12 * bounce, 0.32 + 0.46 * t)
	centre = (start * pivot_at).lerp(centre, release)
	var spin := Basis(Vector3.RIGHT, 4.8 * ease01(t)) * Basis(Vector3.BACK, -side * PI * 0.5)
	var turn := start.basis.orthonormalized().slerp(spin, release)
	tower.transform = chest.affine_inverse() * Transform3D(turn, centre - turn * pivot_at)


func _death_extra(d: float) -> void:
	# One knee gives. A last effort takes his weight off it just long
	# enough to tip his centre of gravity past the planted boot.
	var kneel := smoothstep(0.0, 0.24, d)
	var push := smoothstep(0.32, 0.51, d)
	var fall := smoothstep(0.49, 0.79, d)
	var land := sin(PI * smoothstep(0.79, 0.93, d))
	var brace := (kneel - 0.72 * push) * (1.0 - fall)
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(-0.12 * brace, 0.9 - 0.37 * brace - 0.59 * fall + 0.065 * land, -0.18 * fall)
	hips.rotation = Vector3(1.54 * fall - 0.09 * land, 0, 0)
	leg_l.rotation = Vector3(-1.03 * brace, 0, 0.21)
	leg_r.rotation = Vector3(0.4 * brace, 0, -0.21)
	torso.rotation = Vector3((0.25 + 0.31 * kneel - 0.49 * push) * (1.0 - fall), 0, 0.17 * brace)
	head.rotation = Vector3(0.22 + 0.12 * kneel - 0.37 * push - 1.27 * fall, -0.54 * fall, 0)
	arm_l.rotation = Vector3(-0.54 + 0.41 * brace + 0.53 * fall, 0, 0.24 + 0.92 * fall)
	arm_r.rotation = Vector3(-0.34 - 0.14 * brace + 0.34 * fall, 0, -0.22 - 0.73 * fall)
	_ram.rotation = Vector3(0.36 - 0.19 * brace - 1.88 * fall, 0, 0)
	_apron.rotation = Vector3(-0.43 * brace, 0, 0)
	_tags.rotation = Vector3(0, 0, -0.39 * fall)
	_tow.rotation = Vector3(0.16 * fall, 0, 0.36 * fall)
	_ears[0].rotation = Vector3(-1.15 * fall, 0, -0.54 * kneel)
	_ears[1].rotation = Vector3(-1.09 * fall, 0, 0.57 * kneel)
	_topple(_tower_l, 1.0, clampf((d - 0.53) / 0.45, 0.0, 1.0))
	_topple(_tower_r, -1.0, clampf((d - 0.61) / 0.39, 0.0, 1.0))
	_banner_l.rotation = Vector3(-0.23 + 0.9 * fall, 0.16 * land, 0)
	_banner_r.rotation = Vector3(-0.23 + 0.84 * fall, -0.16 * land, 0)
	_ring_mat.emission_energy_multiplier = 1.2 * (1.0 - kneel)
	_vent_mat.emission_energy_multiplier = (0.8 + 1.7 * push) * (1.0 - fall)


func on_revive() -> void:
	super()
	if props.has("wall"):
		_gate(0.0, 0.0)
