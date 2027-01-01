extends "res://entities/models/capcom.gd"
## Mission Zero, a skin for Capcom: a desk operator, his whole control room, and
## a conductor of satellites. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/capcom_mission_zero.py). A pivot is empty in the
## forms that have no part for it.

var _tie: Node3D  ## Form 1: the tie, from its knot. Swings about X and Z.
var _desk_l: Node3D  ## Form 2: the console floating behind his left shoulder. Screen to +Z.
var _desk_r: Node3D  ## Form 2: the right one.
var _desk_b: Node3D  ## Form 2: the big screen behind his head.
var _cape: Node3D  ## Form 3: the planet map cape, from the shoulders. Swings about X.
var _cape_low: Node3D  ## Form 3: its lower half.
var _tails: Node3D  ## Forms 2 and 3: the coat's tails, from the back of the belt.
var _orbit_a: Node3D  ## Form 3: an orbit with two satellites. Turns about its own Y.
var _orbit_b: Node3D  ## Form 3: a second orbit, tilted the other way.

const TILT_A := Vector3(0.30, 0, 0.26)
const TILT_B := Vector3(-0.24, 0, -0.34)


func _build() -> void:
	super()
	_tie = pivot(Vector3(0, 0.645, 0.150), torso)
	_desk_l = pivot(Vector3(0.43, 0.60, -0.26), torso)
	_desk_r = pivot(Vector3(-0.43, 0.60, -0.26), torso)
	_desk_b = pivot(Vector3(0, 0.98, -0.36), torso)
	_cape = pivot(Vector3(0, 0.70, -0.16), torso)
	_cape_low = pivot(Vector3(0, -0.60, -0.14), _cape)
	_tails = pivot(Vector3(0, 0.12, -0.13), hips)
	_orbit_a = pivot(Vector3(0, 0.62, 0), torso)
	_orbit_b = pivot(Vector3(0, 0.62, 0), torso)
	acts_recall = true
	motion_style({
		"breath_rate": 1.62, "breath": 0.8, "sway_rate": 1.1, "sway": 0.51,
		"fidget": "nod", "fidget_every": 7.4, "fidget_len": 1.4,
		"bounce": 0.31, "hip_roll": 0.32, "swagger": 0.82, "nod": 0.24,
		"atk_lean": 0.25, "atk_recoil": 0.2, "atk_follow": 3.4, "atk_twist": 0.0,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.35,
	})


# Each sleeve is a single bone. Foreshorten it for close work but leave
# the glove, board and conductor's baton at their original size.
func _reach(arm: Node3D, hand: Node3D, to: Vector3, wrist: Vector3, w: float) -> void:
	if w <= 0.0:
		return
	var offset := to - arm.position
	var aim := Basis(Quaternion(Vector3.DOWN, offset.normalized()))
	var size := Vector3(1, maxf(0.26, offset.length() / 0.6), 1)
	var glove := arm.basis * hand.basis
	arm.basis = arm.basis.orthonormalized().slerp(aim, w) * Basis.from_scale(arm.basis.get_scale().lerp(size, w))
	hand.basis = arm.basis.inverse() * glove.orthonormalized().slerp(Basis.from_euler(wrist), w)


func _pose(delta: float) -> void:
	if time > 0.0:
		# Use the same clock before and after a revive, including the
		# first pose Capcom requests while rebuilding the skeleton.
		_drone_epoch = 0.0
		arm_l.basis = Basis.IDENTITY
		arm_r.basis = Basis.IDENTITY
		hand_l.basis = Basis.IDENTITY
		hand_r.basis = Basis.IDENTITY
		_boom.transform = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.03, 0.02))
		_tablet.scale = Vector3.ONE
		_crate.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		_orbit_a.rotation = TILT_A
		_orbit_b.rotation = TILT_B
		return
	var free := 1.0 - maxf(cast_env(), ease01(2.7 * maxf(windup_blend, attack_kick)))
	var still := idle_weight()
	var lag := gait_wave(-0.63)
	var wave := sin(time * 1.46)
	var flick := sin(6.6 * time)
	var tap := pow(maxf(0.0, sin(time * 9.8)), 4.0)
	var scan := clampf(1.6 * sin(time * 1.88), -1.0, 1.0) if form == 2 else 0.0
	var conduct := 1.0 if form == 3 else 0.0
	var u := flourish_t()
	var hush := (ease01(u / 0.2) - ease01((u - 0.77) / 0.22)) * still
	var yes := (ease01((u - 0.48) / 0.16) - ease01((u - 0.79) / 0.2)) * still
	var listen := still * (1.0 - hush) * (1.0 - conduct) * (1.0 - absf(scan) * 0.67)
	hips.position.x -= 0.044 * still * free
	torso.rotation = torso.rotation.lerp(Vector3((0.16 - 0.05 * conduct) * move_blend, 0.32 * scan * still - 0.1 * lag,
			0.084 * still - 0.07 * hush), free)
	head.rotation = head.rotation.lerp(Vector3(0.09 + 0.36 * move_blend - 0.1 * conduct + 0.2 * yes,
			0.74 * scan * still + 0.23 * move_blend - 0.24 * conduct * wave, 0.18 * listen + 0.13 * hush), free)
	var board := Vector3(0.17 + 0.06 * lag, 0.39 + 0.071 * move_blend + 0.038 * tap, 0.43)
	_reach(arm_l, hand_l, board, Vector3(-0.51 + 0.21 * tap, -0.2, -0.09 * lag), free)
	var right := Vector3(-0.36, 0.21 + 0.27 * conduct, 0.28 + 0.22 * lag + 0.13 * conduct)
	right += Vector3(-0.16 * wave, 0.1 * flick, 0.08 * wave) * conduct
	right = right.lerp(head.transform * Vector3(-0.21, 0.015, 0.055), listen)
	right = right.lerp(Vector3(-0.49 + 0.19 * yes, 0.93 - 0.1 * yes, 0.37 + 0.11 * yes), hush)
	var wrist := Vector3(-0.15 - 0.38 * flick * conduct, -0.28 * conduct * wave, 0.17 * lag)
	wrist = wrist.lerp(Vector3(-1.26, 0, -0.45), listen)
	wrist = wrist.lerp(Vector3(-2.46 + 1.38 * yes, 0.1, -0.18 + 1.21 * yes), hush)
	_reach(arm_r, hand_r, right, wrist, free)
	var accent := cast_env() + sin(PI * attack_kick)
	_tie.rotation = Vector3(-0.19 * absf(lag) - 0.14 * accent, 0, 0.16 * lag + 0.09 * wave)
	_desk_l.position = Vector3(0.5, 0.61 + 0.06 * wave, -0.31 - 0.23 * move_blend + 0.18 * scan * still)
	_desk_r.position = Vector3(-0.5, 0.61 - 0.06 * wave, -0.31 - 0.23 * move_blend - 0.18 * scan * still)
	_desk_b.position = Vector3(0.06 * lag, 1.06 + 0.04 * sin(time * 1.1), -0.47 - 0.19 * move_blend)
	_desk_l.rotation.y = -0.27 - 0.2 * scan
	_desk_r.rotation.y = 0.27 - 0.2 * scan
	_desk_b.rotation.y = -0.14 * scan
	_cape.rotation = Vector3(0.3 * move_blend + 0.06 * wave + 0.12 * accent - 0.5 * torso.rotation.x, 0, 0.07 * lag)
	_cape_low.rotation = Vector3(0.21 * move_blend + 0.09 * sin(time * 1.46 - 0.9), 0, 0.11 * lag)
	_tails.rotation = Vector3(0.27 * move_blend + 0.05 * wave + 0.13 * accent, 0, -0.09 * lag)
	_orbit_a.basis = Basis.from_euler(TILT_A + Vector3(0.14 * wave, 0, 0.08 * flick)) * Basis(Vector3.UP, time * 0.91 + accent * 1.2)
	_orbit_b.basis = Basis.from_euler(TILT_B - Vector3(0.09 * flick, 0, 0.14 * wave)) * Basis(Vector3.UP, -time * 0.68 - accent * 1.2)
	_crate.position += Vector3(-0.19, 0.24, -0.12) * free
	_pack(0.0)


func _pack(w: float) -> void:
	var size := Vector3.ONE * (1.0 - 0.997 * w)
	_desk_l.scale = size
	_desk_r.scale = size
	_desk_b.scale = size
	_orbit_a.scale = size
	_orbit_b.scale = size
	_crate.scale = size
	_crate.position = _crate.position.lerp(Vector3(0, 1.36, 0), w)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var desk: Node3D = props["desk"]
	var lamp: Node3D = props["desk/lamp"]
	desk.visible = false
	desk.transform = Transform3D.IDENTITY
	lamp.rotation = Vector3.ZERO
	(lamp.get_child(-1) as MeshInstance3D).visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var phase := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	var lift_hand := ease01(t / 0.36)
	var count := clampf((phase - 0.08) * 10.0, 0.0, 5.0)
	var beat := sin(PI * ease01(fposmod(count, 1.0)))
	var zero := ease01((phase - 0.56) / 0.055)
	var touch := ease01((phase - 0.64) / 0.06)
	var pull := ease01((phase - 0.71) / 0.1)
	var button := ease01((phase - 0.81) / 0.11)
	var fasten := sin(TAU * ease01((phase - 0.86) / 0.13))
	var attention := ease01((1.64 - recall_left) / 0.47)
	var lift := pow(clampf((1.24 - recall_left) / 1.24, 0.0, 1.0), 2.45)
	_pack(ease01(phase / 0.4) * w)
	_tablet.scale *= 1.0 - 0.997 * touch * w
	hips.position = hips.position.lerp(Vector3(0, 0.96 + 0.94 * lift, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.08 * beat - 0.1 * zero + 0.2 * button, -0.24 * lift_hand + 0.44 * touch, 0) * (1.0 - attention), w)
	head.rotation = head.rotation.lerp(Vector3(-0.16 * lift_hand - 0.29 * zero + 0.69 * touch - 0.43 * attention,
			-0.27 * lift_hand + 0.52 * touch - 0.25 * attention, 0), w)
	# The gloves are solid. Mark each count with a distinct downbeat,
	# then point clear of the helmet and hold on zero.
	var cue := Vector3(-0.65 + 0.05 * count, 1.03 - 0.22 * beat, 0.29 + 0.12 * beat)
	cue = cue.lerp(Vector3(-0.3, 1.22, 0.06), zero)
	cue = cue.lerp(Vector3(-0.06, 0.4 + 0.08 * fasten, 0.22), touch)
	cue = cue.lerp(Vector3(-0.29, 0.055, 0.04), attention)
	var angle := Vector3(-0.68 + 0.43 * beat - 0.63 * zero, 0, -0.31 + 0.12 * count)
	# Ease the glove position, then solve for its direction. The idle
	# pose can be almost opposite the overhead count.
	var weight := lift_hand * w
	var from := arm_r.transform * hand_r.position
	var wrist := (arm_r.basis * hand_r.basis).orthonormalized().get_euler()
	_reach(arm_r, hand_r, from.lerp(cue, weight), wrist.lerp(angle.lerp(Vector3.ZERO, touch), weight), 1.0)
	var ear := head.transform * Vector3(0.19, -0.02, 0.08)
	var put := Vector3(0.76, 0.42, 0.24)
	var left := ear.lerp(put, pull) + Vector3(0, 0.18 * sin(PI * pull), 0)
	left = left.lerp(Vector3(0.07, 0.33 - 0.06 * fasten, 0.22), button)
	left = left.lerp(Vector3(0.29, 0.055, 0.04), attention)
	_reach(arm_l, hand_l, left, Vector3(-0.78, 0, 0.25) * (1.0 - attention), touch * w)
	# Only the microphone separates from the helmet. Park it in model
	# space so it stays behind as he straightens and launches.
	var frame := hips.transform * torso.transform * head.transform
	var park := Transform3D(Basis.from_euler(Vector3(-0.35, -0.78, 0.24)).scaled(Vector3.ONE * 1.67), Vector3(0.78, 1.38, 0.12))
	_boom.transform = _boom.transform.interpolate_with(frame.affine_inverse() * park, pull * w)
	_boom.position.y += 0.18 * sin(PI * pull) * w


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var listen := ease01(d / 0.14)
	var loss := ease01((d - 0.24) / 0.16)
	var off := ease01((d - 0.35) / 0.19)
	var kneel := ease01((d - 0.4) / 0.28)
	var fold := ease01((d - 0.55) / 0.29)
	var arrive := ease01((d - 0.26) / 0.22)
	var dark := ease01((d - 0.84) / 0.14)
	var desk: Node3D = props["desk"]
	var lamp: Node3D = props["desk/lamp"]
	desk.visible = arrive > 0.001
	desk.scale = Vector3.ONE * maxf(0.002, arrive)
	desk.position = Vector3(0, 0, 0.18 + 0.49 * (1.0 - arrive))
	lamp.rotation.x = -0.58 * dark
	(lamp.get_child(-1) as MeshInstance3D).visible = dark < 0.64
	_pack(arrive)
	_desk_l.position = Vector3(0.5, 0.61 - 0.2 * arrive, -0.32)
	_desk_r.position = Vector3(-0.5, 0.61 - 0.2 * arrive, -0.32)
	_desk_b.position = Vector3(0, 1.06 - 0.2 * arrive, -0.48)
	_desk_l.rotation = Vector3.ZERO
	_desk_r.rotation = Vector3.ZERO
	_desk_b.rotation = Vector3.ZERO
	_orbit_a.rotation = TILT_A
	_orbit_b.rotation = TILT_B
	_crate.position = Vector3(-0.81, 1.79, -0.17).lerp(Vector3(0, 0.63, 0), arrive)
	_crate_spin.rotation = Vector3(0, 1.1 * arrive, 0)
	_tablet.scale = Vector3.ONE * (1.0 - 0.997 * arrive)
	hips.position = Vector3(0, 0.96 - 0.46 * kneel, -0.14 * fold)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.08 * kneel, 0, 0.12 * kneel)
	leg_r.rotation = Vector3(1.08 * kneel, 0, -0.12 * kneel)
	torso.rotation = Vector3(0.23 * loss + 1.0 * fold, 0, -0.08 * loss * (1.0 - fold))
	head.rotation = Vector3(0.3 * loss + 0.18 * fold, 0, -0.22 * listen * (1.0 - off))
	_tie.rotation = Vector3(-0.17 * loss, 0, 0.12 * fold)
	_cape.rotation = Vector3(-0.78 * fold, 0, 0)
	_cape_low.rotation = Vector3(0.56 * fold, 0, 0)
	_tails.rotation = Vector3(0.67 * kneel, 0, 0)
	_badge.rotation = Vector3.ZERO
	_jacket.rotation = Vector3(0.47 * kneel, 0, 0)
	_antenna.rotation = Vector3.ZERO
	_dish_arm.rotation = Vector3.ZERO
	var frame := hips.transform * torso.transform
	var ear := head.transform * Vector3(0.2, 0, 0.066)
	var left := Vector3(0.17, 0.4, 0.43).lerp(ear, listen)
	left = left.lerp(frame.affine_inverse() * Vector3(0.52, 0.56, 0.45), off)
	var right := Vector3(-0.22, 0.82, 0.07).lerp(Vector3(-0.34, 0.09, 0.17), loss)
	right = right.lerp(frame.affine_inverse() * Vector3(-0.35, 0.51, 0.56), kneel)
	_reach(arm_l, hand_l, left, Vector3(-0.61, 0, 0), 1.0)
	_reach(arm_r, hand_r, right, Vector3(0, -0.61, 0), 1.0)
	var mic := Transform3D(Basis.from_euler(Vector3(0.08, 0.68, 0)), Vector3(0.52, 0.56 - 0.53 * fold, 0.45))
	_boom.transform = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.03, 0.02)).interpolate_with(
			(frame * head.transform).affine_inverse() * mic, off)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
