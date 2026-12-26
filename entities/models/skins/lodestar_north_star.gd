extends "res://entities/models/lodestar.gd"
## North Star, a skin for Lodestar: a street lamp keeper, then a lantern saint,
## then a star child. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/lodestar_north_star.py). Her star (_star) is the
## light in the lantern, and in the third form the light inside her face.

var _cape: Node3D  ## What hangs down her back: the keeper's coat cape, the saint's veil, the child's train (every form has something here). Swings about X.
var _cape_low: Node3D  ## The lower half of the veil and the train (second and third form), a child of `_cape`. Swings about X.
var _crown: Node3D  ## The ring of candles (second form). Turns about Y.
var _wicks: Array[Node3D] = []  ## The eight candle tops, from the front toward her left (second form). Scale one to nothing to put its flame out.
var _rays: Node3D  ## The eight long rays behind her, facing +Z (third form). Turn about Z, scale to fold them in.
var _ray: Array[Node3D] = []  ## Each ray, on the middle of `_rays`, growing along its own +Y: scale Y to draw it in.
var _scarf_end: Node3D  ## The loose end of the keeper's knitted scarf (first form). Swings about X.


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.7, -0.15), torso)
	_cape_low = pivot(Vector3(0, -0.7, -0.14), _cape)
	_crown = pivot(Vector3(0, 0.2, 0), head)
	for i in 8:
		var a := TAU * i / 8.0
		_wicks.append(pivot(Vector3(sin(a) * 0.205, 0.14, cos(a) * 0.205), _crown))
	_rays = pivot(Vector3(0, 0.92, -0.2), torso)
	for i in 8:
		var ray := pivot(Vector3.ZERO, _rays)
		ray.rotation.z = TAU * i / 8.0
		_ray.append(ray)
	_scarf_end = pivot(Vector3(0.12, 0.7, 0.12), torso)
	acts_recall = true
	stride = 0.51
	foot_lift = 0.16
	arm_swing = 0.36
	step_scale = 0.94


func _reset_lights() -> void:
	hips.scale = Vector3.ONE
	_star.visible = true
	for i in 8:
		_wicks[i].scale = Vector3.ONE
		_ray[i].scale = Vector3.ONE
	var post: Node3D = props["post"]
	post.visible = false
	post.transform = Transform3D.IDENTITY
	props["post/rays"].scale = Vector3.ONE
	props["post/rays"].rotation = Vector3.ZERO


func _aim_light(arm: Node3D, target: Vector3, weight: float) -> void:
	var local := (hips.transform * torso.transform).affine_inverse() * target - arm.position
	var aim := Quaternion(Vector3.DOWN, local.normalized())
	arm.quaternion = arm.quaternion.slerp(aim, weight).normalized()


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_lights()
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var pace := minf(stride_scale, 1.0)
	var step := gait_wave(-0.22)
	var late := gait_wave(-1.02)
	var skip := pow(maxf(0.0, gait_wave(0.12)), 3.0)
	var breath := sin(time * 1.66)
	var child := form == 3
	var keeper := form == 1
	var ft := motion.fidget_t(time)
	var scent := minf(1.0, 2.9 * flourish())
	var sniff := scent * (0.5 + 0.5 * sin(ft * TAU * 3.0))
	var turn := scent * smoothstep(0.29, 0.59, ft)
	var yawn := sin(PI * smoothstep(0.17, 2.1, fposmod(time, 8.9))) * idle_weight() * (1.0 - scent) if keeper else 0.0
	var lean_in := (0.21 if keeper else -0.05) + 0.09 * pace - 0.42 * yawn + 0.18 * turn
	var tilt := 0.081 * step + 0.064 * breath - 0.12 * turn
	hips.position.y += free * (0.091 * skip + 0.03 * sniff)
	hips.position.x += free * (0.047 * step - 0.071 * turn)
	if child:
		hips.position.y = lerpf(hips.position.y, 1.16 + 0.084 * breath + 0.045 * skip, free)
		leg_l.rotation = leg_l.rotation.lerp(Vector3(0.23 + 0.28 * pace, 0, 0.17), free)
		leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.14 + 0.39 * pace, 0, -0.21), free)
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, -0.47 * turn + 0.12 * late, tilt), free)
	head.rotation = head.rotation.lerp(Vector3(0.19 * float(keeper) - 0.51 * yawn - 0.24 * scent - 0.16 * sniff, -0.64 * turn, -tilt - 0.18 * yawn), free)
	var open := 0.16 if keeper else (1.18 if child else 0.77)
	_arm(arm_l, Vector3(-0.27 - 0.52 * step - 0.61 * yawn, 0, open + 0.83 * yawn + 0.21 * skip), free)
	_arm(arm_r, Vector3(-0.56 + 0.41 * step - 0.28 * scent, 0, -open - 0.17 * breath - 0.28 * skip), free)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, Vector3(0.29, 0.083, 0.43).normalized()), yawn * free).normalized()
	_cape.rotation = Vector3(0.11 + 0.37 * pace + 0.11 * breath + 0.18 * spell, 0, 0.12 * late)
	_cape_low.rotation = Vector3(0.16 * pace + 0.15 * sin(time * 1.66 - 0.73), 0, 0.15 * gait_wave(-1.55))
	_scarf_end.rotation = Vector3(-0.28 * pace + 0.14 * late, 0, -0.11 * breath)
	_crown.rotation.y = time * 0.39 - 0.21 * late
	_rays.rotation.z = 0.15 * sin(time * 1.2) - 0.19 * late
	_rays.scale = Vector3.ONE * (1.0 + 0.08 * breath + 0.1 * spell)
	for i in 8:
		_ray[i].scale.y = 1.0 + 0.092 * sin(time * 2.1 - 0.79 * i) + 0.09 * gait_wave(-0.4 * i)
		_wicks[i].scale.y = 1.0 + 0.23 * sin(time * 5.1 - 1.7 * i)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var grow := smoothstep(0.0, 0.8, t)
	var spark := smoothstep(0.5, 1.11, t)
	var warm := smoothstep(1.15, 1.78, t) * (1.0 - smoothstep(2.66, 3.39, t))
	var look := smoothstep(2.56, 3.24, t)
	var point := smoothstep(3.12, 3.68, t)
	var grasp := smoothstep(3.59, 4.4, t)
	var fold := smoothstep(1.5, 0.52, left)
	var fly := smoothstep(0.76, 0.0, left)
	var vanish := 1.0 - 0.999 * smoothstep(0.36, 0.01, left)
	var scale_post := maxf(0.001, w * grow * (1.0 + 0.56 * look - 1.4 * fold) * vanish)
	var bulb := Vector3((-0.72 + 0.1 * grasp) * (1.0 - fold), 1.32 * grow + 0.74 * look - 0.64 * fold + 1.48 * fly, (0.39 - 0.08 * grasp) * (1.0 - fold))
	var post: Node3D = props["post"]
	var beams: Node3D = props["post/rays"]
	post.visible = scale_post > 0.002
	post.position = bulb - Vector3.UP * 1.32 * scale_post
	post.scale = Vector3.ONE * scale_post
	var flash := sin(PI * smoothstep(0.95, 1.55, t))
	var spread := 0.54 * flash + 0.17 * spark + 0.86 * point
	beams.scale = Vector3.ONE * maxf(0.001, spread * (1.0 + 2.4 * fold))
	beams.rotation.z = (1.0 - grasp) * 0.44 * t + 1.57 * fold
	var rub := 0.071 * warm * sin(13.0 * t)
	var at := Vector3(-0.14 * warm, hip_height - 0.17 * warm + 0.11 * grasp, 0)
	hips.position = hips.position.lerp(at.lerp(bulb, fold), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.19 * warm - 0.12 * look, -0.65 * warm - 0.16 * spark, 0.06 * warm), w)
	head.rotation = head.rotation.lerp(Vector3(0.25 * warm - 0.55 * look, -0.49 * spark + 1.03 * point, -0.14 * warm), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.48 * warm + 0.22 * grasp, 0, 0.14), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.52 * warm, 0, -0.14), w)
	_arm(arm_l, Vector3(-0.31, 0, 0.24), w)
	_arm(arm_r, Vector3(-0.42, 0, -0.22), w)
	_aim_light(arm_r, bulb + Vector3(0.04 * warm, rub, -0.21 * warm), spark * w)
	_aim_light(arm_l, bulb + Vector3(0.24, -rub, 0.12), warm * w)
	_arm(arm_l, Vector3(-2.22, 0.64, 0.62), point * w)
	_aim_light(arm_r, bulb + Vector3(0, -0.71, 0), grasp * w)
	_rays.scale *= 1.0 - 0.79 * point * w
	_star.scale *= 1.0 + 0.45 * flash * w
	hips.scale = Vector3.ONE * (1.0 - 0.999 * fold * w)


func on_death() -> void:
	if not dying:
		set_meta(&"_fall_from", hips.position)
	super()


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var sit := smoothstep(0.0, 0.36, d)
	var lie := smoothstep(0.44, 0.84, d)
	var settle := sin(PI * smoothstep(0.76, 0.94, d))
	var dim := smoothstep(0.91, 1.0, d)
	hips.position = Vector3(0.45 * lie, 1.0 - 0.79 * sit + 0.049 * lie - 0.035 * settle, 0)
	if form == 3 and d * DEATH_TIME < 0.15:
		var start: Vector3 = get_meta(&"_fall_from", hips.position)
		hips.position = start.lerp(hips.position, ease01(d * DEATH_TIME / 0.15))
	hips.rotation = Vector3(0, 0, 1.5 * lie)
	torso.rotation = Vector3(0.15 + 0.24 * sit - 0.11 * lie, 0, 0.09 * lie)
	head.rotation = Vector3(0.39 * sit, 0, 0.14 * lie)
	leg_l.rotation = Vector3(-1.43 * sit + 0.57 * lie, 0, 0.17 * sit)
	leg_r.rotation = Vector3(-1.38 * sit + 0.31 * lie, 0, -0.16 * sit)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	arm_l.rotation = Vector3(-0.76, 0, 0.24 - 0.64 * sit)
	arm_r.rotation = Vector3(-0.72, 0, -0.23 + 0.63 * sit)
	_star.position = STAR_REST.lerp(head.transform.affine_inverse() * Vector3(0, 0.32, 0.43), sit)
	_star.rotation.z = _star_at_fall + 0.74 * sit
	_star.scale = Vector3.ONE * (1.0 + 0.34 * sit - 1.339 * dim)
	_crown.rotation.y = 0.49 * sit
	_rays.rotation.z = -0.35 * sit
	_rays.scale = Vector3.ONE * (1.0 - 0.999 * dim)
	_cape.rotation = Vector3(0.77 * sit, 0, -0.22 * lie)
	_cape_low.rotation = Vector3(0.37 * sit, 0, -0.38 * lie)
	_scarf_end.rotation = Vector3(-0.36 * sit, 0, 0.57 * lie)
	for i in 8:
		var start := 0.89 if i == 7 else 0.22 + 0.078 * i
		var light := 1.0 - 0.999 * smoothstep(start, start + 0.094, d)
		_ray[i].scale = Vector3.ONE * light
		_wicks[i].scale = Vector3.ONE * light


func on_revive() -> void:
	super()
	_reset_lights()
