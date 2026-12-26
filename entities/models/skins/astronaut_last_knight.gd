extends "res://entities/models/astronaut.gd"
## The Last Knight From Home, a skin for Astronaut: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## right fist turns with the wrist, so the sword points where the arm means it
## to, and the shield keeps its face to the enemy. Momentum Shot throws the
## shield, so it leaves the arm until the throw comes back.

var _plume: Node3D  ## The red plume.
var _tabard: Node3D  ## The red cloth in front. It also gives way to the thighs.
var _cape: Node3D  ## The cape.
var _shield: Node3D  ## The star shield, on the left forearm.
var _fist_r: Node3D  ## The right gauntlet, closed round the sword's grip.
var _sword: Node3D  ## The longsword, at its grip; the blade runs along +Z.

## How the shield is turned on the arm, and the part of the cast it is away for.
const SHIELD_TURN := 0.62
const AWAY := [0.16, 0.84]


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.26, -0.01), head)
	_tabard = pivot(Vector3(0, 0.05, 0.22), hips)
	_cape = pivot(Vector3(0, 0.74, -0.16), torso)
	_shield = pivot(Vector3(0.11, 0.09, 0.085), hand_l)
	_shield.rotation.y = SHIELD_TURN
	_fist_r = pivot(Vector3(0, -0.035, 0), hand_r)
	_sword = pivot(Vector3.ZERO, _fist_r)
	acts_recall = true
	stride = 0.62
	foot_lift = 0.125
	lean = 0.075
	arm_swing = 0.22
	motion_style({
		"breath_rate": 1.55, "breath": 1.35, "sway_rate": 0.74, "sway": 0.65,
		"fidget": "chest", "fidget_every": 7.5, "fidget_len": 2.2,
		"bounce": 0.88, "swagger": 0.56, "nod": -0.32,
		"atk_lean": 0.25, "atk_twist": 0.31, "atk_recoil": 0.54, "atk_follow": 2.7,
		"cast_snap": 1.62, "cast_accent": "brace", "cast_amp": 0.38,
	})


func _pose(delta: float) -> void:
	super(delta)
	_fist_r.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.035, 0))
	_shield.position = Vector3(0.11, 0.09, 0.085)
	_shield.rotation = Vector3(0, SHIELD_TURN, 0)
	_shield.scale = Vector3.ONE
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var trail := sin(gait_phase - 0.55) * walk
	var breath := sin(time * 1.55)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var wind := ease01(windup_blend) * (1.0 - attack_kick)
	var cut := ease01(attack_kick / 0.9)
	var guard := (1.0 - cast) * (1.0 - ease01(3.0 * maxf(windup_blend, attack_kick)))
	var salute := flourish() if not dying else 0.0
	# The shield shoulder leads. Lift the hilt across the breastplate,
	# then dip the visor to the blade before letting its weight take it down.
	torso.rotation.y -= guard * (0.24 - 0.15 * walk - 0.22 * salute)
	torso.rotation.z += guard * (0.05 - 0.06 * trail - 0.05 * salute)
	head.rotation.y += guard * (0.17 - 0.1 * walk - 0.27 * salute)
	head.rotation.x += guard * (0.1 + 0.035 * breath + 0.19 * salute - 0.12 * walk)
	_arm(arm_l, Vector3(-0.43 - 0.42 * walk - 0.1 * trail, 0, 0.16), guard)
	_arm(arm_r, Vector3(-0.19 + 0.34 * trail - 0.04 * breath, 0, -0.23), guard)
	_arm(arm_r, Vector3(-1.45, 0.39, -0.04), salute * guard)
	var point := lerpf(0.96 - 0.42 * walk + 0.13 * trail, -1.49, salute)
	point = lerpf(lerpf(point, -2.1, wind), -0.1 - 0.5 * sin(PI * cut), cut)
	_fist_r.rotation.x = clampf(lerpf(point - arm_r.rotation.x, 0.35, cast), -1.0, 1.35)
	_shield.rotation.x = clampf(-arm_l.rotation.x * 0.85, -1.0, 1.6)
	# A raised forearm turns the fist toward the shield: hold it farther out.
	_shield.position += _shield.basis.z * 0.21 * clampf(-arm_l.rotation.x - 0.43, 0.0, 0.55) * guard
	if cast_key == "E" and cast_pulse > 0.0 and cast_t() > AWAY[0] and cast_t() < AWAY[1]:
		_shield.scale = Vector3.ONE * 0.001
	var rush := cast + attack_kick - 0.3 * wind
	_cape.rotation = Vector3(0.035 + 0.28 * walk + 0.08 * trail + 0.23 * rush,
			0.11 * trail - 0.18 * rush, 0.045 * sin(time * 1.55 - 0.8) - 0.08 * trail)
	_plume.rotation = Vector3(-0.08 * breath - 0.32 * walk - 0.24 * rush, 0, 0.16 * trail + 0.15 * salute)
	_tabard.rotation = Vector3(minf(0.0, minf(leg_l.rotation.x, leg_r.rotation.x)) - 0.06 * walk, 0, 0.1 * trail)


# Work in model space so neither the elbow bend nor a bow rolls the blade.
func _held(n: Node3D) -> Transform3D:
	return sculpted.drawn(n) if sculpted != null else BlendedBody.model_xform(self, n)


func _reach(arm: Node3D, target: Vector3, w: float) -> void:
	var v := (hips.transform * torso.transform).affine_inverse() * target - arm.position
	_arm(arm, Vector3(-atan2(Vector2(v.x, v.z).length(), -v.y), atan2(v.x, v.z), 0), w)


func _recall_pose(w: float) -> void:
	position.y = 0.0
	if w <= 0.0 or time <= 0.0:
		return
	var draw := ease01(recall_t / 0.56)
	var plant := ease01((recall_t - 0.48) / 0.36)
	var fold := ease01((recall_t - 0.65) / 0.92)
	var bow := ease01((recall_t - 1.12) / 0.66)
	var clasp := ease01((recall_t - 0.63) / 0.68)
	var lift := ease01(1.0 - recall_left / 1.5)
	var breathe := sin(3.2 * recall_t) * bow
	# Lift outside the leg solver, keeping the boots folded under the knight.
	position.y = 0.78 * lift * w
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.46 * fold, -0.055 * fold), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.83, 0, -0.14) * fold, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.25, 0, 0.19) * fold, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.17 * bow + 0.034 * breathe, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.13 * draw + 0.68 * bow + 0.055 * breathe, 0, 0), w)
	var grip := Vector3(0, 1.055 + 0.36 * (1.0 - plant), 0.59)
	_reach(arm_r, grip, draw * w)
	_reach(arm_l, grip + Vector3(0, 0.13, 0), clasp * w)
	var wrist := _held(hand_r)
	var down := wrist.basis.orthonormalized().transposed() * Basis(Vector3.RIGHT, PI / 2.0)
	_fist_r.basis = _fist_r.basis.orthonormalized().slerp(down, draw * w)
	# Correct the last few centimeters of reach as his shoulders settle.
	var lock_grip := ease01((recall_t - 0.8) / 0.57) * w
	_fist_r.position = _fist_r.position.lerp(wrist.affine_inverse() * grip, lock_grip)
	# Carry the shield on the outside of the forearm, clear of the visor.
	var forearm := _held(hand_l).orthonormalized()
	var side := Transform3D(Basis(Vector3.UP, 1.43), Vector3(0.41, 0.97, 0.38))
	_shield.transform = _shield.transform.interpolate_with(forearm.inverse() * side, clasp * w)
	_cape.rotation = _cape.rotation.lerp(Vector3(0.48 * fold + 0.32 * lift, 0, 0.08 * breathe), w)
	_tabard.rotation.x = lerpf(_tabard.rotation.x, -1.15 * fold, w)
	_plume.rotation.x = lerpf(_plume.rotation.x, 0.24 * bow - 0.52 * lift + 0.08 * breathe, w)


func _death_extra(d: float) -> void:
	super(d)
	var plant := ease01(d / 0.31)
	var lean_in := ease01((d - 0.16) / 0.29)
	var fall := ease01((d - 0.43) / 0.43)
	var land := sin(PI * ease01((d - 0.81) / 0.19))
	var brace := lean_in * (1.0 - fall)
	# Set the point of the shield into the ground. The gauntlet slips
	# off the rim as the body rolls away and lands on the pack.
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(0.13 * brace - 0.32 * fall, hip_height - 0.28 * plant - 0.36 * fall + 0.04 * land, -0.16 * fall)
	hips.rotation = Vector3(-1.53 * fall + 0.07 * land, 0, 0)
	torso.rotation = Vector3(0.28 * brace, -0.18 * (1.0 - fall), -0.37 * brace)
	head.rotation = Vector3(0.47 * brace + 0.12 * land, 0.44 * fall, 0)
	leg_l.rotation = Vector3(-0.64 * plant + 0.86 * fall, 0, 0.23 * fall)
	leg_r.rotation = Vector3(0.71 * plant - 0.53 * fall, 0, -0.36 * fall)
	arm_l.rotation = Vector3(-0.43 * (1.0 - fall) + 0.32 * fall, 0, 0.15 + 0.79 * fall)
	arm_r.rotation = Vector3(-0.22 + 0.57 * fall, 0, -0.23 - 0.91 * fall - 0.15 * land)
	var anchor := Transform3D(Basis(Vector3.UP, 0.52), Vector3(0.64, 0.46, 0.32))
	_shield.transform = _shield.transform.interpolate_with(_held(hand_l).affine_inverse() * anchor, plant)
	var blade := Basis(Vector3.UP, -0.69) * Basis(Vector3.RIGHT, 0.78 * (1.0 - fall))
	_fist_r.basis = _held(hand_r).basis.orthonormalized().transposed() * blade
	_cape.rotation = Vector3(0.19 * brace - 0.21 * fall, 0.18 * fall, 0.15 * land)
	_plume.rotation = Vector3(0.4 * brace + 0.5 * land, 0, -0.7 * fall)
	_tabard.rotation = Vector3(-0.66 * plant + 0.58 * fall, 0, 0.16 * fall)
