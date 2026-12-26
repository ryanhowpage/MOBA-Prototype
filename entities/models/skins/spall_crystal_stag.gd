extends "res://entities/models/spall.gd"
## Crystal Stag, a skin for Spall: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _antler_l: Node3D  ## Crystal antlers, each from its root on the skull. They may break off.
var _antler_r: Node3D
var _ear_l: Node3D  ## Ears: rotation.z droops one (left: negative), rotation.y turns it to listen.
var _ear_r: Node3D
var _skirt: Array[Node3D] = []  ## Leaf panels on the hips: front, left, back, right.
var _tail: Node3D  ## The short white tail. rotation.x flicks it up (positive).


func _build() -> void:
	super()
	_antler_l = pivot(Vector3(0.075, 0.185, -0.02), head)
	_antler_r = pivot(Vector3(-0.075, 0.185, -0.02), head)
	_ear_l = pivot(Vector3(0.155, 0.12, -0.02), head)
	_ear_r = pivot(Vector3(-0.155, 0.12, -0.02), head)
	for at: Vector3 in [Vector3(0, 0.08, 0.13), Vector3(0.17, 0.08, 0), Vector3(0, 0.08, -0.13), Vector3(-0.17, 0.08, 0)]:
		_skirt.append(pivot(at, hips))
	_tail = pivot(Vector3(0, 0.12, -0.165), hips)
	acts_recall = true
	death_style = "power_down"
	stride = 0.73
	foot_lift = 0.22
	motion_style({
		"breath_rate": 1.52, "breath": 0.85, "sway_rate": 0.61, "sway": 0.5,
		"fidget": "look", "fidget_every": 7.0, "fidget_len": 2.45, "bounce": 0.0,
		"hip_roll": 0.0, "swagger": 0.9, "nod": 0.3, "tilt": 0.0, "atk_recoil": 0.0,
		"atk_follow": 3.4, "cast_snap": 2.3, "cast_accent": "sway", "cast_amp": 0.0,
	})


func _pose(delta: float) -> void:
	super(delta)
	var step := gait_wave(-0.45)
	var twitch := pow(maxf(sin(time * 1.3), 0.0), 30.0)
	_ear_l.rotation = Vector3(0, 0.35 * sin(time * 0.6), -0.1 - 0.35 * twitch)
	_ear_r.rotation = Vector3(0, 0.3 * sin(time * 0.5 + 1.4), 0.1 + 0.35 * pow(maxf(sin(time * 1.3 + 2.0), 0.0), 30.0))
	_skirt[0].rotation = Vector3(-0.2 * move_blend - 0.1 * absf(step) + 0.02 * sin(time * 1.4), 0, 0)
	_skirt[1].rotation = Vector3(0, 0, 0.08 * move_blend + 0.03 * sin(time * 1.2))
	_skirt[2].rotation = Vector3(0.24 * move_blend + 0.08 * step, 0, 0)
	_skirt[3].rotation = Vector3(0, 0, -0.08 * move_blend - 0.03 * sin(time * 1.2 + 0.7))
	_tail.rotation = Vector3(0.35 * move_blend + 0.5 * twitch, 0.2 * sin(time * 2.1), 0)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_antler_l.position = Vector3(0.075, 0.185, -0.02)
	_antler_r.position = Vector3(-0.075, 0.185, -0.02)
	_antler_l.scale = Vector3.ONE
	_antler_r.scale = Vector3.ONE
	var free := (1.0 - ease01(4.0 * maxf(attack_kick, windup_blend))) * (1.0 - cast_env())
	var still := idle_weight() * free
	var paw := smoothstep(0.44, 0.79, fmod(time, 7.0)) * (1.0 - smoothstep(1.4, 1.72, fmod(time, 7.0))) * still
	var u := flourish_t()
	var shake := flourish() * (1.0 - smoothstep(0.48, 0.71, u))
	var toss := sin(19.0 * u) * shake
	var ring := sin(28.0 * u - 0.8) * flourish() + 0.55 * (cast_env() + attack_kick)
	_antler_l.rotation = Vector3(0.055 * ring, 0, 0.085 * ring)
	_antler_r.rotation = Vector3(-0.055 * ring, 0, -0.085 * ring)
	_ear_l.rotation.y += 0.65 * paw - 0.5 * toss
	_ear_r.rotation.z += 0.47 * absf(toss) + 0.32 * move_blend
	_tail.rotation.x += 0.35 * absf(step) + 0.46 * paw
	_skirt[0].rotation.x -= 0.38 * absf(step) + 0.43 * paw
	_skirt[2].rotation.x += 0.37 * absf(step)
	_shed(_skirt[1], 1.0, (u - 0.24) / 0.62, flourish())
	_shed(_skirt[3], -1.0, (u - 0.36) / 0.55, flourish())
	if free <= 0.0 or dying:
		return
	hips.position.x -= 0.09 * paw
	leg_l.position.y += 0.11 * paw
	leg_l.rotation.x -= 0.55 * paw
	leg_l.rotation.z += 0.12 * paw
	# Only the airborne hoof tucks up. The supporting leg keeps its distance clock.
	var lift := 0.16 * (1.0 - move_blend) * free
	leg_l.position.y += lift * leg_pose().y
	leg_r.position.y += lift * leg_pose(PI).y
	var bound := cos(gait_phase) * cos(gait_phase) * move_blend * free
	hips.position.y += 0.105 * bound
	torso.rotation.y += 0.32 * still + 0.18 * toss
	torso.rotation.x += 0.09 * bound - 0.08 * still
	head.rotation += Vector3(-0.17 * still + 0.31 * shake - 0.13 * bound, -0.5 * still + 0.76 * toss, 0.32 * toss)
	_carry(Vector3(0.21 + 0.18 * bound, -0.91 + 0.24 * move_blend, -0.13), free)


func _carry(angle: Vector3, w: float) -> void:
	_gun.rotation = _gun.rotation.lerp(angle, w)
	_gun.position = _gun.position.lerp(Vector3(-0.02, 0.39, 0.37), w)
	_left = lerpf(_left, 1.0, w)
	_fit_shoulders(_left)
	hold_gun()


# The crown leaves are baked in. Borrow the two outer leaf fans at miniature scale.
func _shed(panel: Node3D, side: float, t: float, strength: float) -> void:
	panel.position = Vector3(0.17 * side, 0.08, 0)
	panel.scale = Vector3.ONE
	if strength <= 0.0:
		return
	if t <= 0.0 or t >= 1.0:
		panel.scale = Vector3.ONE * maxf(0.002, ease01(maxf(-t, t - 1.0) / 0.08))
		return
	var drift := Vector3(side * (0.31 + 0.48 * t + 0.1 * sin(11.0 * t)), 2.51 - 2.4 * t, 0.27 + 0.18 * sin(8.0 * t))
	panel.position = hips.transform.affine_inverse() * drift
	panel.rotation = Vector3(5.0 * t, 8.0 * t, side * sin(12.0 * t))
	panel.scale = Vector3.ONE * maxf(0.001, 0.48 * ease01(5.0 * strength) * sin(PI * t))


func _recall_pose(w: float) -> void:
	var trees: Node3D = props["trees"]
	trees.visible = w > 0.0
	props["flowers"].visible = false
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		_clear_grove()
		return
	var grow := ease01(recall_t / 0.83) * w
	var rise := ease01((1.0 - recall_left) / 1.0)
	trees.scale = Vector3(1.0, maxf(0.002, grow), 1.0)
	trees.position.y = 0.68 * rise * w
	var glance := ease01(recall_t / 0.64) * (1.0 - ease01((recall_t - 1.04) / 0.71))
	var bow := ease01((recall_t - 1.9) / 0.77) * ease01((recall_left - 3.0) / 0.68)
	var turn := ease01((3.19 - recall_left) / 0.82)
	var walk := clampf((2.64 - recall_left) / 1.64, 0.0, 1.0)
	var beat := TAU * 2.0 * walk
	var pace := sin(beat)
	var vanish := ease01((1.62 - recall_left) / 0.62)
	var size := lerpf(1.0, lerpf(1.0 - 0.42 * walk, 0.006, vanish), w)
	hips.scale = Vector3.ONE * size
	var height := (hip_height + 0.055 * absf(pace)) * (1.0 - 0.42 * walk) * (1.0 - vanish) + 0.68 * rise + 1.14 * vanish
	hips.position = hips.position.lerp(Vector3(0.045 * pace, height, -1.04 * walk), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.35 * glance + PI * turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.58 * bow, 0.68 * glance - 0.13 * pace, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.18 + 0.7 * bow + 0.045 * sin(recall_t * 4.0), 1.18 * glance + 0.34 * sin(PI * turn), -0.12 * glance), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.35 * pace, 0, 0.08), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.35 * pace, 0, -0.08), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.14 * maxf(pace, 0.0) + 0.12 * sin(PI * turn), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.14 * maxf(-pace, 0.0), w)
	_carry(Vector3(-0.46 - 0.66 * bow, -1.24, 0.0), w)
	# Let just the rack hang at its last height as the rest dwindles to a point.
	var rack := lerpf(size, 0.71, vanish * w) / size
	_antler_l.scale = Vector3.ONE * rack
	_antler_r.scale = Vector3.ONE * rack
	_antler_l.position.x *= rack
	_antler_r.position.x *= rack
	for puff in _dust:
		puff.scale *= maxf(0.001, 1.0 - walk * 1.8 * w)
	if fx != null:
		fx.visible = size > 0.1
	# The skin is one mesh. Wait until the body is gone to light the whole rack.
	if sculpted != null:
		if size < 0.025:
			sculpted.body.material_override = _crystal_mat
		elif walk * w > 0.52:
			sculpted.body.material_override = mat_trim
		else:
			_clear_grove()


func _clear_grove() -> void:
	if sculpted != null and (sculpted.body.material_override == mat_trim or sculpted.body.material_override == _crystal_mat):
		sculpted.body.material_override = null


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var front := ease01(d / 0.29)
	var fold := ease01((d - 0.1) / 0.32)
	var sink := ease01((d - 0.26) / 0.41)
	hips.position = Vector3(0, hip_height - 0.81 * fold, -0.14 * fold)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.41 * front, -0.28 * front, 0.11 * front)
	leg_r.rotation = Vector3(1.41 * fold, 0.28 * fold, -0.11 * fold)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	_plant_feet()
	torso.rotation = Vector3(0.36 * front + 0.82 * sink, 0, 0)
	head.rotation = Vector3(-0.24 * front + 0.68 * sink, 0, 0)
	_ear_l.rotation = Vector3(0, 0, -0.83 * sink)
	_ear_r.rotation = Vector3(0, 0, 0.83 * sink)
	_tail.rotation = Vector3.ZERO
	for panel in _skirt:
		panel.rotation = Vector3.ZERO
	_skirt[2].rotation.x = 1.42 * fold
	arm_l.rotation = Vector3(-1.74 * front, 0, 0.59 * fold)
	arm_r.rotation = Vector3(-1.74 * front, 0, -0.59 * fold)
	var carrier := hips.transform * torso.transform
	var drop := ease01(d / 0.36)
	var gun := carrier * _gun.transform
	gun.origin = gun.origin.lerp(Vector3(-0.85, 0.13, 0.59), drop)
	gun.basis = gun.basis.orthonormalized().slerp(Basis(Vector3.UP, 2.99) * Basis(Vector3.BACK, 1.44), drop)
	_gun.transform = carrier.affine_inverse() * gun
	_crystal.visible = d < 0.34
	for i in _dust.size():
		_dust[i].position = DUST_AT[i]
		_dust[i].scale = Vector3.ONE * 0.001
	_hang()
	_break_off(_antler_l, 1.0, d)
	_break_off(_antler_r, -1.0, d - 0.052)
	var flowers: Node3D = props["flowers"]
	flowers.visible = d > 0.76
	flowers.position = Vector3(0, 0, 0.96)
	flowers.scale = Vector3.ONE * maxf(0.002, 1.36 * ease01((d - 0.76) / 0.22))


func _break_off(horn: Node3D, side: float, d: float) -> void:
	var t := clampf((d - 0.53) / 0.26, 0.0, 1.0)
	var carrier := hips.transform * torso.transform * head.transform
	var horn_pose := carrier * Transform3D(Basis.IDENTITY, horn.position)
	var floor_pose := Basis(Vector3.UP, side * 0.88) * Basis(Vector3.RIGHT, 1.57)
	horn_pose.basis = horn_pose.basis.orthonormalized().slerp(floor_pose, ease01(t))
	horn_pose.origin = horn_pose.origin.lerp(Vector3(side * 0.13, 0.106, 0.95), t * t)
	horn_pose.origin.y += 0.18 * sin(PI * t) + 0.047 * sin(PI * ease01((d - 0.79) / 0.11))
	horn.transform = carrier.affine_inverse() * horn_pose


func on_revive() -> void:
	super()
	_clear_grove()
	props["flowers"].visible = false
	_crystal.visible = true
