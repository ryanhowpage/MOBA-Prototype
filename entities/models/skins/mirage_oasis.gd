extends "res://entities/models/mirage.gd"
## Oasis, a skin for Mirage: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## skirt hangs on Mirage's own _robe, the lamp on _lantern (the staff's charm)
## and each copy of a form on _decoys. _tails and _hood_tip are empty.

var _gown_l: Node3D  ## Forms 2 and 3: the left half of the skirt. Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _pack: Node3D  ## Form 1: the backpack with its bedroll, from between the shoulders.
var _cloak_l: Node3D  ## Forms 1 to 3: the left tail of the scarf, then of the water cloak. Swings about X.
var _cloak_r: Node3D  ## The right one.
var _cloak_b: Node3D  ## Forms 2 and 3: the middle of the cloak, down the back.
var _palm_l: Node3D  ## Form 2: the palm that leans over the left shoulder, from its root at the back.
var _palm_r: Node3D  ## Form 2: the one over the right shoulder.
var _pool: Node3D  ## Forms 2 and 3: the ring of water round the hem. Turns about Y.
var _palace: Node3D  ## Form 3: the palace of heat haze close behind the shoulders. May fade in width (scale X).
var _halo: Node3D  ## Form 3: the crescent pool behind the head. Turns about Z.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_pack = pivot(Vector3(0, 0.6, -0.16), torso)
	_cloak_l = pivot(Vector3(0.13, 0.68, -0.15), torso)
	_cloak_r = pivot(Vector3(-0.13, 0.68, -0.15), torso)
	_cloak_b = pivot(Vector3(0, 0.68, -0.17), torso)
	_palm_l = pivot(Vector3(0.09, 0.5, -0.2), torso)
	_palm_r = pivot(Vector3(-0.09, 0.5, -0.2), torso)
	_pool = pivot(Vector3(0, -0.86, 0), hips)
	_palace = pivot(Vector3(0, 0.3, -0.3), torso)
	_halo = pivot(Vector3(0, 0.2, -0.2), head)
	acts_recall = true
	step_scale = 1.1
	foot_lift = 0.081


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_oasis()
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var breeze := sin(time * 1.29)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(maxf(windup_blend, attack_kick), spell))
	var tired := form == 1
	var float_high := form == 3
	var sway := 0.19 * breeze if form == 2 else 0.057 * breeze
	var tread := gait_wave(-0.34)
	var late := gait_wave(-1.17)
	var ft := motion.fidget_t(time)
	var wish := minf(1.0, 3.0 * flourish())
	var reach := wish * (1.0 - smoothstep(0.44, 0.67, ft))
	var shrug := sin(PI * smoothstep(0.55, 0.93, ft)) * wish
	var wipe := sin(PI * smoothstep(0.06, 1.61, fposmod(time, 7.5))) * idle_weight() * (1.0 - wish) if tired else 0.0
	var lean_in := 0.44 + 0.09 * tread if tired else (-0.08 if float_high else 0.04)
	hips.position.x += free * (sway * 0.46 + (0.082 * tread if tired else 0.023 * tread))
	if float_high:
		hips.position.y = lerpf(hips.position.y, 1.09 + 0.035 * breeze, free)
		hips.rotation = hips.rotation.lerp(Vector3.ZERO, free)
		leg_l.rotation *= 1.0 - 0.85 * free
		leg_r.rotation *= 1.0 - 0.85 * free
	torso.rotation = torso.rotation.lerp(Vector3(lean_in + 0.15 * reach, 0.16 * reach, sway - (0.14 if tired else 0.0)), free)
	head.rotation = head.rotation.lerp(Vector3(-0.29 * wipe - 0.21 * reach + 0.13 * shrug, -0.31 * reach, -sway + 0.31 * shrug), free)
	var carry := -1.12 if tired else -0.74 - 0.16 * breeze
	_arm(arm_l, Vector3(carry - 0.24 * tread - 0.66 * shrug, 0.14, 0.32 + 0.69 * shrug), free)
	_arm(arm_r, Vector3(-0.21 + 0.38 * tread - 0.83 * shrug, 0, -0.23 - 0.84 * shrug), free)
	var brow := Vector3(0.21 + 0.16 * breeze, 0.43, 0.34)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, brow.normalized()), wipe * free).normalized()
	_arm(arm_r, Vector3(-1.72 - lean_in + 0.29 * smoothstep(0.29, 0.44, ft), 0.25, -0.06), reach)
	if free > 0.0:
		var old := _lantern.transform
		_hang(0.15 * late + 0.11 * breeze, 0.06 * tread)
		_lantern.transform = old.interpolate_with(_lantern.transform, free)
	_pack.rotation = Vector3(0.17 * late + 0.07 * breeze, 0, 0.11 * tread)
	_cloak_l.rotation = Vector3(0.46 * run + 0.13 * breeze, 0, 0.11 * late)
	_cloak_r.rotation = Vector3(0.41 * run - 0.12 * breeze, 0, 0.14 * gait_wave(-1.51))
	_cloak_b.rotation = Vector3(0.37 * run + 0.081 * sin(time * 1.2), 0, 0.05 * late)
	_palm_l.rotation = Vector3(0.12 * breeze, 0, 0.23 * sin(time * 1.29 - 0.59) - 0.12 * run)
	_palm_r.rotation = Vector3(-0.12 * breeze, 0, 0.24 * sin(time * 1.29 - 1.1) + 0.12 * run)
	_pool.rotation.y = fmod(time * 0.53, TAU)
	_palace.position.y = 0.3 + 0.052 * sin(time * 1.7)
	_palace.scale.x = 0.96 + 0.04 * sin(4.3 * time)
	_halo.rotation.z = 0.18 * sin(time * 0.92)


func _clear_oasis() -> void:
	hips.scale = Vector3.ONE
	hips.visible = true
	_lantern.scale = Vector3.ONE
	_palace.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	for ghost in _decoys:
		ghost.visible = true
	for key in ["pool", "gate", "leaf"]:
		var prop: Node3D = props[key]
		prop.visible = false
		prop.transform = Transform3D.IDENTITY
	props["pool/palm"].rotation = Vector3.ZERO


func _quiet_copies(w: float) -> void:
	for i in _decoys.size():
		_decoy_mats[i].albedo_color.a *= 1.0 - w
		_decoys[i].visible = w < 0.995


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var spring := smoothstep(0.0, 0.72, t)
	var knee := smoothstep(0.32, 1.29, t) * smoothstep(1.51, 2.42, left)
	var dip := smoothstep(0.52, 1.43, t) * (1.0 - smoothstep(1.61, 2.43, t))
	var drink := smoothstep(1.55, 2.45, t) * (1.0 - smoothstep(2.84, 3.49, t))
	var ease_back := smoothstep(2.51, 3.64, t)
	var arch := smoothstep(2.66, 4.17, t)
	var walk := smoothstep(1.53, 0.46, left)
	var wave := sin(PI * walk)
	var rise := smoothstep(0.84, 0.0, left)
	var size := 1.0 - 0.999 * smoothstep(0.47, 0.01, left)
	var height := 0.91 * rise
	var pool: Node3D = props["pool"]
	pool.visible = spring * w > 0.001
	pool.position.y = height
	pool.scale = Vector3.ONE * maxf(0.001, spring * size * w)
	props["pool/palm"].rotation.z = 0.13 * sin(t * 2.1) + 0.53 * (1.0 - spring)
	var gate: Node3D = props["gate"]
	gate.visible = arch * w > 0.001
	gate.position = Vector3(0, height, -0.26)
	gate.scale = Vector3(1.18 + 0.035 * sin(16.0 * t), arch, 1.0) * maxf(0.001, arch * size * w)
	_quiet_copies(w)
	var lean_in := 0.31 + 0.85 * dip - 0.42 * ease_back
	var bob := 0.018 * sin(2.3 * t)
	var at := Vector3(0, height + (hip_height - 0.53 * knee + bob) * size, 0.06 - 0.91 * walk)
	hips.position = hips.position.lerp(at, w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, -0.14 * dip, 0.08 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(0.19 * dip + 0.24 * drink - 0.27 * ease_back, -0.37 * dip, 0.15 * wave), w)
	var feet := sin(2.0 * TAU * walk) * wave
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.99 * knee + 0.38 * feet, 0, 0.13), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.18 * knee - 0.38 * feet, 0, -0.19), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.09 * maxf(feet, 0.0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.09 * maxf(-feet, 0.0), w)
	_arm(arm_l, Vector3(-0.44 + 0.37 * dip, 0, 0.56), w)
	_arm(arm_r, Vector3(-0.29 + 1.27 * dip, 0, -0.24), w)
	var face := Vector3(0.23, 0.28, 0.39)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, face.normalized()), drink * w).normalized()
	_arm(arm_r, Vector3(-2.31, 0, -0.63 + 0.36 * sin(4.0 * PI * walk)), wave * w)
	var old := _lantern.transform
	_hang(0.09 * sin(2.1 * t), 0.09 * wave)
	_lantern.transform = old.interpolate_with(_lantern.transform, w)
	_palace.scale *= 1.0 - 0.999 * arch * w
	hips.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.48 * rise, 1.0, 1.0 - 0.39 * rise) * size, w)
	if fx != null:
		fx.visible = hips.scale.y > 0.45


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var reach := smoothstep(0.0, 0.32, d)
	var dry := smoothstep(0.16, 0.53, d)
	var right := smoothstep(0.32, 0.58, d)
	var left := smoothstep(0.45, 0.72, d)
	var sink := smoothstep(0.38, 0.79, d)
	_quiet_copies(smoothstep(0.0, 0.31, d))
	var pool: Node3D = props["pool"]
	pool.visible = d < 0.53
	pool.scale = Vector3.ONE * maxf(0.001, (0.46 + 0.24 * reach) * (1.0 - dry))
	pool.position = Vector3(-0.16, 0, 0.42 + 0.46 * dry)
	props["pool/palm"].rotation.z = -0.29 * dry
	hips.position = Vector3(0, lerpf(hip_height - 0.41 * reach, 0.065, sink), 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3(1.0 + 0.09 * sink, 1.0 - 0.94 * sink, 1.0)
	head.rotation = Vector3(-0.19 * reach + 0.37 * sink, 0, 0.19 * dry)
	torso.rotation = Vector3(0.24 + 0.64 * reach - 0.41 * sink, 0, -0.15 * reach)
	leg_l.rotation = Vector3(0.96 * reach, 0, 0.28)
	leg_r.rotation = Vector3(0.89 * reach, 0, -0.28)
	leg_l.position.y = 0
	leg_r.position.y = 0
	arm_r.rotation = Vector3(-0.16 - 0.24 * reach, 0, -0.22 - 0.97 * right)
	arm_l.rotation = Vector3(-0.82 + 0.61 * reach, 0, 0.21 + 0.91 * left)
	arm_r.scale.y = 1.0 - 0.29 * right
	arm_l.scale.y = 1.0 - 0.29 * left
	_lantern.rotation = Vector3(-0.23, 0, 1.31 * left)
	_palace.scale = Vector3.ONE * (1.0 - 0.999 * dry)
	_palace.position.y = 0.3
	_pack.rotation = Vector3.ZERO
	_cloak_l.rotation = Vector3(0.56 * left, 0, 0.75 * left)
	_cloak_r.rotation = Vector3(0.57 * right, 0, -0.62 * right)
	_cloak_b.rotation = Vector3(0.72 * sink, 0, 0)
	_palm_l.rotation = Vector3(0, 0, 0.7 * left)
	_palm_r.rotation = Vector3(0, 0, -0.7 * right)
	_halo.rotation = Vector3.ZERO
	_pool.rotation = Vector3.ZERO
	if fx != null:
		fx.visible = dry < 0.95
	var leaf: Node3D = props["leaf"]
	var drift := smoothstep(0.38, 0.99, d)
	var flutter := sin(3.6 * PI * drift) * (1.0 - drift)
	leaf.visible = d > 0.32
	leaf.position = Vector3(-0.05 - 0.49 * flutter, 0.14 + 1.52 * (1.0 - drift), 0.21 + 0.16 * flutter)
	leaf.rotation = Vector3(0.49 * flutter, 0.75 + 1.4 * flutter, 0.38 * flutter)
	leaf.scale = Vector3.ONE * maxf(0.001, smoothstep(0.32, 0.45, d))


func on_revive() -> void:
	super()
	_clear_oasis()
