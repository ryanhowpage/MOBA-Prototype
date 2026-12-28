extends "res://entities/models/zerus.gd"
## Plague Doctor, a skin for Zerus: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The closed coat of Shroud Form hangs on `_coat`, which already billows. What
## belongs to one form hangs under that form's roots, so it goes with it.

## Condensed Form burns ember orange, not the lamp green of Shroud Form.
const EMBER := Color("FF9A2E")

var _hat: Node3D  ## The wide black hat.
var _cane: Node3D  ## The cane, by its handle in the right fist (Shroud Form).
var _bottles: Node3D  ## The three bottles on the coat's belt (Shroud Form).
var _tail_l: Node3D  ## The two long tails of the open coat (Condensed Form).
var _tail_r: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, -0.02), head)
	_cane = pivot(Vector3(0, -0.622, 0.004), _s_roots[4])
	_bottles = pivot(Vector3(0, 0.172, 0.17), _s_roots[1])
	_tail_l = pivot(Vector3(0.1, 0.16, -0.1), _c_roots[0])
	_tail_r = pivot(Vector3(-0.1, 0.16, -0.1), _c_roots[0])
	acts_recall = true
	motion_style({
		"breath_rate": 1.85, "breath": 1.2, "sway_rate": 1.5, "sway": 1.9,
		"fidget": "tilt", "fidget_every": 8.5, "fidget_len": 2.0,
		"hip_roll": 0.0, "bounce": 0.0, "swagger": 0.6, "nod": -0.9, "tilt": 0.0,
		"atk_lean": 0.2, "atk_twist": 0.6, "atk_recoil": 0.5, "atk_follow": 4.0,
		"cast_snap": 2.6, "cast_accent": "lean", "cast_amp": 0.7,
	})


func _pose(delta: float) -> void:
	if _crack_mat.emission != EMBER:
		for mat in [_crack_mat, _burst_mat]:
			mat.emission = EMBER
			mat.albedo_color = Color(EMBER, mat.albedo_color.a)
	super(delta)
	if time <= 0.0:
		return
	# The three vials share one belt clip. Lift it by the centre clasp.
	_hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.13, -0.02))
	_bottles.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.172, 0.17))
	_cane.basis = Basis.IDENTITY
	hips.scale = Vector3.ONE
	var run := minf(stride_scale, 1.0)
	var kick := sin(PI * attack_kick)
	_tail_pose(_tail_l, 1.0, run, kick)
	_tail_pose(_tail_r, -1.0, run, kick)
	var quiet := ease01(time / 0.32) * (1.0 - ease01(maxf(windup_blend, attack_kick) * 4.0))
	if cast_pulse > 0.0:
		quiet *= 1.0 - cast_env()
	var crouched := ease01(_form)
	var shroud := quiet * (1.0 - crouched)
	var still := quiet * crouched * idle_weight()
	var twitch := pow(maxf(0.0, sin(time * 3.7)), 12.0) * sin(time * 17.0)
	torso.rotation.x += still * (0.15 + 0.08 * twitch)
	head.rotation.y += still * (0.32 * sin(time * 3.7) + 0.36 * twitch)
	head.rotation.z += still * (0.2 - 0.25 * twitch)
	arm_l.rotation.z += still * (0.28 + 0.18 * twitch)
	arm_r.rotation.x -= still * (0.24 - 0.22 * twitch)
	_hat.rotation.z = -0.07 * kick + 0.05 * gait_wave(-0.6)
	if shroud > 0.0:
		_doctor(shroud, run)


func _tail_pose(tail: Node3D, side: float, run: float, kick: float) -> void:
	var sway := sin(time * 2.3 + 0.9 * side) * (0.05 + 0.07 * run)
	tail.rotation = Vector3(0.10 + 0.72 * run + 0.35 * kick + sway, 0, side * (0.05 + 0.12 * kick) + 0.6 * sway)


func _doctor(w: float, run: float) -> void:
	var lean_in := sin(time * 1.85)
	var foot := leg_pose()
	var other := leg_pose(PI)
	var wave := gait_wave()
	var peer := sin(time * 1.27) * (1.0 - run)
	var lift := ease01(flourish() * 1.6)
	var shake := sin(flourish_t() * TAU * 4.0) * ease01((flourish() - 0.72) / 0.28)
	hips.position = hips.position.lerp(Vector3(-0.04 * (1.0 - run) + 0.035 * run * cos(gait_phase), gait_hip(), 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(foot.x, 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(other.x, 0, 0), w)
	leg_l.position.y = lerpf(leg_l.position.y, foot.y * foot_lift, w)
	leg_r.position.y = lerpf(leg_r.position.y, other.y * foot_lift, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.34 + 0.045 * lean_in - 0.19 * lift, 0.14 * wave, 0.14 - 0.09 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(-0.22 + 0.12 * lean_in - 0.16 * lift, 0.51 * peer + 0.63 * lift, -0.12 + 0.34 * peer - 0.22 * lift), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.59 + 0.37 * wave, 0, -0.21), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.24 - 0.55 * wave, 0, 0.31).lerp(Vector3(-2.15 + 0.17 * shake, 0.6, 0.24), lift), w)
	_coat.rotation.x = lerpf(_coat.rotation.x, 0.12 + 0.22 * run + 0.08 * gait_wave(-0.9), w)
	_bottles.position = _bottles.position.lerp(arm_l.transform * hand_l.position, lift * w)
	_bottles.rotation.z = w * (0.12 * gait_wave(-0.7) + lift * (0.32 + 0.28 * shake))
	# Follow the planted left boot through stance, then lift the ferrule on recovery.
	_plant(Vector3(-0.48, 0.012 + 0.18 * foot.y, 0.34 - hip_height * sin(foot.x)), w)


func _plant(tip: Vector3, w: float) -> void:
	var shoulder := hips.transform * torso.transform * arm_r.transform
	var grip := shoulder * _cane.position
	# The shaft starts 62 mm ahead of the fist. Keep the handle in the palm.
	var up := (grip + Vector3(0, 0, 0.062) - tip) / 0.775
	var shaft := Basis(Vector3.RIGHT, up, Vector3.BACK)
	var local := shoulder.basis.inverse() * shaft
	_cane.basis = Basis(Vector3.RIGHT.lerp(local.x, w), Vector3.UP.lerp(local.y, w), Vector3.BACK.lerp(local.z, w))


func _recall_pose(w: float) -> void:
	if time <= 0.0 or props.is_empty():
		return
	var watch: Node3D = props["watch"]
	var bag: Node3D = props["bag"]
	watch.visible = false
	bag.visible = false
	watch.scale = Vector3.ONE
	bag.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	# Keep the opening brisk. Spend any extra time admiring the watch.
	# Keep the watch open before packing it even on a shortened recall.
	# Only the pose clock scales. The actual departure stays authoritative.
	var speed := maxf(1.0, 6.0 / maxf(0.01, recall_t + recall_left))
	var t := recall_t * speed
	var left := recall_left * speed
	var draw := smoothstep(0.04, 0.84, t)
	var bend := smoothstep(4.35, 3.42, left) - smoothstep(2.99, 2.25, left)
	var tuck := smoothstep(4.24, 3.29, left)
	var nod := sin(PI * smoothstep(0.93, 1.54, t))
	var tip := smoothstep(2.43, 1.94, left) - smoothstep(1.48, 1.06, left)
	var bow := sin(PI * smoothstep(2.06, 1.15, left))
	var breath := sin(t * 3.8)
	var vanish := smoothstep(1.0, 0.16, left) * w
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.125 * bend, 0), w)
	hips.rotation *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.09 + 1.18 * bend + 0.32 * bow + 0.025 * breath, 0.18 * draw, -0.18 * bend), w)
	head.rotation = head.rotation.lerp(Vector3(0.32 * nod - 0.51 * bend + 0.17 * bow, (0.47 + 0.12 * breath) * (1.0 - tuck), -0.18 * draw + 0.21 * tip), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.54 - 0.66 * bend, 0, -0.36), w)
	var inspect := Vector3(-1.93 + 0.07 * breath, 0.39, 0.13)
	var reach := Vector3(-0.44, 0, 0.38).lerp(inspect, draw)
	reach = reach.lerp(Vector3(-0.24 - 1.05 * bend, 0, 0.29), tuck)
	arm_l.rotation = arm_l.rotation.lerp(reach.lerp(Vector3(-2.26, -0.28, 0.08), tip), w)
	_hat.rotation.x += 0.39 * tip * w
	_hat.position += Vector3(0.05, 0.095, 0.07) * tip * w
	_plant(Vector3(-0.53, 0.01, 0.46), w * (1.0 - ease01(_form)))
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.position
	var packed := smoothstep(3.54, 3.26, left)
	var opening := smoothstep(4.32, 3.81, left) - smoothstep(3.22, 3.02, left)
	var bag_size := w * smoothstep(4.66, 4.19, left) * smoothstep(0.025, 0.31, left)
	bag.position = Vector3(0.56, 0, 0.65)
	bag.visible = bag_size > 0.001
	bag.scale = Vector3.ONE * maxf(0.001, bag_size)
	props["bag/flap_l"].rotation.x = 1.79 * opening
	props["bag/flap_r"].rotation.x = -1.79 * opening
	watch.visible = packed < 1.0
	watch.position = (palm + Vector3(0, 0.086, 0.04)).lerp(bag.position + Vector3.UP * 0.24, packed)
	watch.rotation = Vector3(-0.58 + 0.14 * breath, -0.35, -0.2 + 0.1 * breath)
	watch.scale = Vector3.ONE * maxf(0.001, 1.38 * w * (1.0 - packed))
	props["watch/cover"].rotation.y = -2.58 * smoothstep(0.38, 0.71, t) * (1.0 - tuck)
	hips.position.y *= 1.0 - vanish
	hips.scale = Vector3.ONE * maxf(0.001, 1.0 - vanish)
	if fx != null:
		fx.visible = vanish < 0.98


func _death_extra(d: float) -> void:
	var fall := smoothstep(0.08, 0.63, d)
	var land := smoothstep(0.29, 0.89, d)
	var bounce := sin(PI * smoothstep(0.89, 1.0, d))
	# Flatten both forms in floor space. The hat escapes the collapsing rig.
	rotation.x = 0.0
	position.y = 0.0
	hips.position = hips.position.lerp(Vector3(0, 0.075, -0.08), fall)
	hips.rotation = hips.rotation.lerp(Vector3(PI * 0.5, 0.18, 0), fall)
	torso.rotation *= 1.0 - fall
	head.rotation *= 1.0 - fall
	leg_l.rotation *= 1.0 - fall
	leg_r.rotation *= 1.0 - fall
	arm_l.rotation = arm_l.rotation.lerp(Vector3(0, 0, 1.14), fall)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0, 0, -0.83), fall)
	_coat.rotation *= 1.0 - fall
	_tail_l.rotation *= 1.0 - fall
	_tail_r.rotation *= 1.0 - fall
	_bottles.rotation *= 1.0 - fall
	_cane.basis = Basis.from_euler(Vector3(0, 0, -0.52 * fall))
	hips.basis = hips.basis.scaled(Vector3(1.0 + 0.27 * fall, 1.0 - 0.84 * fall, 1.0))
	var neck := hips.transform * torso.transform * head.transform
	var free := smoothstep(0.0, 0.23, d)
	var height := 1.76 + 0.095 * sin(PI * smoothstep(0.0, 0.56, d)) - 1.59 * land
	var air := Vector3(-0.11 + 0.32 * sin(PI * land), height + 0.08 * bounce, 0.3)
	var spin := Basis.from_euler(Vector3(0.42 * sin(PI * land), TAU * smoothstep(0.05, 0.97, d), 0.39 * sin(TAU * land) - 0.14 * bounce))
	_hat.transform = neck.affine_inverse() * (neck * _hat.transform).interpolate_with(Transform3D(spin, air), free)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
