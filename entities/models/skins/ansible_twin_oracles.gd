extends "res://entities/models/ansible.gd"
## Twin Oracles, a skin for Ansible: one mask over her sealed helmet, a second
## held up on a stick in her left hand, and a bronze bowl of light on each side
## in place of the orbs (_orb_l, _orb_r). The light that joins them arcs over
## her head. The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const EYES := Vector3(0, 0.05, 0.13)
const MASK_EYES := Vector3(0, 0.335, 0.045)

var _mask: Node3D  ## Her own mask with its laurel. It slides off forward (+Z).
var _laurel: Node3D  ## The gold leaves round that mask. Turns about Z.
var _eyes: Node3D  ## That mask's lit eyes. Scale Y to 0.1 and they close.
var _twin: Node3D  ## The second mask on its stick, in the left fist. Stands up along Y, face to +Z.
var _twin_eyes: Node3D  ## The second mask's lit eyes, half closed by nature. Scale Y to close.
var _apron_f: Node3D  ## Front cloth. Hangs from the belt, swings about X.
var _apron_b: Node3D  ## Back cloth.
var _sash: Node3D  ## The loose end of the sash behind her left shoulder. Swings about X and Z.
var _arc: Node3D  ## The light between the bowls: 1 m wide at rest, X follows the gap, Y is its height.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0, 0.02), head)
	_laurel = pivot(Vector3(0, 0.05, 0.0), _mask)
	_eyes = pivot(EYES, _mask)
	_twin = pivot(Vector3(0, -0.055, 0.02), hand_l)
	_twin_eyes = pivot(MASK_EYES, _twin)
	_apron_f = pivot(Vector3(0, 0.1, 0.12), hips)
	_apron_b = pivot(Vector3(0, 0.1, -0.12), hips)
	_sash = pivot(Vector3(-0.13, 0.66, -0.14), torso)
	_arc = pivot(Vector3.ZERO, _orbs)
	acts_recall = true
	death_style = "power_down"
	stride = 0.39
	lean = 0.02
	arm_swing = 0.12
	foot_lift = 0.06
	motion_style({
		"breath_rate": 1.7, "breath": 0.55, "sway_rate": 0.82, "sway": 0.4,
		"fidget": "tilt", "fidget_every": 6.8, "fidget_len": 2.32,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.6, "nod": -0.2, "tilt": 0.15,
		"atk_lean": 0.15, "atk_twist": 0.25, "atk_recoil": 0.2, "atk_follow": 4.5,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.9,
	})


func _pose(delta: float) -> void:
	super(delta)
	_orb_line.visible = false
	var gap := absf(_orb_l.position.x) * 1.36
	_orb_l.position.x = gap
	_orb_r.position.x = -gap
	_arc.scale = Vector3(gap * 2.0, 1.0, 1.0)
	if time <= 0.0:
		return
	_mask.position = Vector3(0, 0, 0.02)
	_mask.rotation = Vector3.ZERO
	_orbs.scale = Vector3.ONE
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var busy := maxf(spell, maxf(windup_blend, attack_kick))
	var free := 1.0 - ease01(busy * 3.0)
	var still := idle_weight() * free
	var lag := gait_wave(-0.68)
	var u := flourish_t()
	var whisper := ease01(flourish() * 2.7) * (1.0 - smoothstep(0.53, 0.76, u))
	var answer := smoothstep(0.55, 0.75, u) * ease01(flourish() * 3.8)
	var murmur := whisper * sin(32.0 * u)
	var listen := sin(time * 1.6) * still * (1.0 - answer)
	var balance := 0.33 * lag + 0.14 * listen
	_orbs.rotation.y += -time * 1.2 + 0.2 * sin(time * 0.7)
	_orbs.position.y -= 0.3 * (1.0 - spell)
	_orbs.rotation.z = balance
	_orb_l.rotation = Vector3(0, 0, -0.76 * balance)
	_orb_r.rotation = _orb_l.rotation
	_bridge(gap, 1.04 + 0.07 * cos(time * 3.2), 0.24 * sin(time * 3.2), 1.0)
	if cast_pulse <= 0.0:
		arm_l.rotation.x -= 0.62 * (1.0 - 0.75 * busy) * (1.0 - 0.45 * move_blend)
		arm_l.rotation.z += 0.14
	# The feet keep their distance-based stride, the belt glides level above them.
	hips.position.y += (hip_height + 0.055 - hips.position.y) * move_blend * free
	hips.rotation.y *= 1.0 - 0.84 * move_blend * free
	torso.rotation.y -= 0.17 * still
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.25 - 0.26 * whisper + 0.1 * listen, -0.22 * whisper, 0.42 - 0.22 * whisper), free)
	arm_r.rotation.z -= (0.28 + 0.1 * lag) * free
	head.rotation.x += -0.29 * still - 0.24 * listen + 0.29 * answer + 0.32 * whisper + 0.09 * murmur
	head.rotation.y += 0.85 * whisper + 0.17 * still
	_laurel.rotation.z = 0.11 * listen - 0.13 * murmur + 0.14 * busy
	_eyes.scale.y = 1.0 - 0.88 * pow(maxf(0.0, sin(time * 2.1)), 55.0)
	_twin_eyes.scale.y = 1.0 - 0.87 * pow(maxf(0.0, sin(time * 2.1 - 0.73)), 46.0)
	_hold_twin(Vector3(-0.15 + 0.23 * listen - 0.13 * murmur + 0.15 * answer, 0.32 * (1.0 - answer) - 2.4 * whisper, 0.12 * lag + 0.17 * whisper), 1.0)
	_apron_f.rotation = Vector3(-0.12 * absf(lag) - 0.03 * sin(time * 1.4), 0, 0.03 * lag)
	_apron_b.rotation = Vector3(0.14 * move_blend + 0.04 * sin(time * 1.4 + 1.0), 0, -0.03 * lag)
	_sash.rotation = Vector3(0.12 + 0.42 * move_blend + 0.06 * sin(time * 1.6), 0, 0.22 * lag)


func _hold_twin(angle: Vector3, w: float) -> void:
	var held := (torso.basis * arm_l.basis * hand_l.basis).orthonormalized()
	var target := held.transposed() * Basis.from_euler(angle)
	_twin.quaternion = _twin.quaternion.normalized().slerp(target.get_rotation_quaternion(), w)


# Shear the crown of the arch toward the receiving bowl while keeping its feet fixed.
func _bridge(gap: float, height: float, flow: float, width: float) -> void:
	_arc.visible = width > 0.025
	_arc.position = Vector3(-0.05 * flow, 0.05 * (1.0 - height), 0)
	_arc.basis = Basis(Vector3.RIGHT * (gap * 2.0), Vector3(flow, height, 0), Vector3.BACK * maxf(0.01, width))


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var up := ease01(recall_t / 0.83)
	var lift := ease01((1.5 - recall_left) / 1.5)
	var bow := ease01((recall_t - 0.68) / 0.78) * (1.0 - lift)
	var reply := ease01((recall_t - 1.54) / 0.75) * (1.0 - lift)
	var pour := ease01((recall_t - 2.17) / maxf(1.0, recall_t + recall_left - 4.0))
	var empty := ease01((2.53 - recall_left) / 0.94)
	var wave := sin(PI * (4.0 * pour - 1.5 * pour * pour))
	var tilt := 0.43 * wave * (1.0 - empty)
	hips.position.y += w * (0.81 * lift + 0.028 * sin(recall_t * 3.4))
	torso.rotation = torso.rotation.lerp(Vector3(0.23 * bow - 0.12 * lift, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.72 * bow - 0.82 * lift, 0, 0.1 * bow), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.26 + 0.3 * reply, 0, 0.58 + 1.14 * lift), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.48, 0, -0.6 - 1.22 * lift), w)
	_hold_twin(Vector3(0.86 * reply - 0.94 * lift, -0.31 * reply, 0), w)
	_eyes.scale.y = lerpf(_eyes.scale.y, 1.0 - 0.94 * ease01(bow * 3.0), w)
	_twin_eyes.scale.y = lerpf(_twin_eyes.scale.y, 1.0 - 0.94 * ease01(reply * 3.0), w)
	_sash.rotation.x += w * (0.26 * bow + 0.6 * lift)
	# Keep the scales suspended in place as the figure rises between them.
	var frame := hips.transform * torso.transform
	var level := Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, 1.33 + 0.52 * up, -0.13))
	_orbs.transform = _orbs.transform.interpolate_with(frame.affine_inverse() * level, w)
	var gap := lerpf(_orb_l.position.x, 0.99, w * up)
	_orb_l.position.x = gap
	_orb_r.position.x = -gap
	# The light is built into each bowl. Turn the bronze undersides to the camera.
	_orb_l.rotation = _orb_l.rotation.lerp(Vector3(2.47 * empty, 0, -tilt + 0.63 * maxf(wave, 0.0)), w)
	_orb_r.rotation = _orb_r.rotation.lerp(Vector3(2.47 * empty, 0, -tilt + 0.63 * minf(wave, 0.0)), w)
	_bridge(gap, lerpf(1.05, 1.23 - 1.17 * empty, w), 0.46 * wave * w, 1.0 - empty * w)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var slip := ease01(d / 0.32)
	var bend := ease01((d - 0.21) / 0.26)
	var nod := sin(PI * ease01((d - 0.48) / 0.17))
	var fall := ease01((d - 0.64) / 0.27)
	var spill := ease01((d - 0.12) / 0.59)
	hips.position = Vector3(0, hip_height - 0.27 * bend - 0.48 * fall, -0.16 * fall)
	hips.rotation = Vector3(1.29 * fall, 0, 0)
	leg_l.rotation = Vector3(0.78 * bend - 0.67 * fall, -0.22 * bend, 0.07 * bend)
	leg_r.rotation = Vector3(0.78 * bend - 0.67 * fall, 0.22 * bend, -0.07 * bend)
	torso.rotation = Vector3(0.62 * bend - 0.59 * fall, 0, 0)
	head.rotation = Vector3(0.29 * bend, 0, 0)
	arm_l.rotation = Vector3(-1.3 - 0.49 * bend, -0.15 * bend, 0.51 - 0.16 * bend)
	var frame := hips.transform * torso.transform
	reach_for(arm_l, frame.affine_inverse() * Vector3(0.53, 0.17, 0.98), fall)
	arm_r.rotation = Vector3(-0.31 - 0.87 * fall, 0, -0.51 * bend)
	# The stick and glove share a pivot. Let the arm follow the second face down.
	_hold_twin(Vector3(0.82 * bend + 0.54 * nod + 0.69 * fall, -0.77 * bend + 0.4 * fall, 0.13 * bend), 1.0)
	var palm := (frame * arm_l.transform * hand_l.transform).basis.orthonormalized()
	var face_up := Basis(Vector3.UP, -0.8) * Basis(Vector3.RIGHT, 1.53) * Basis(Vector3.UP, PI)
	_twin.quaternion = _twin.quaternion.normalized().slerp((palm.transposed() * face_up).get_rotation_quaternion(), fall)
	_twin_eyes.scale.y = 1.0 - 0.94 * fall
	_eyes.scale.y = 1.0 - 0.94 * slip
	_laurel.rotation.z = -0.17 * slip
	var skull := frame * head.transform
	var loose := skull * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02))
	var hop := sin(PI * ease01((d - 0.32) / 0.12))
	loose.origin = loose.origin.lerp(Vector3(-0.33, 0.105 + 0.08 * hop, 0.87), slip * slip)
	loose.origin.z += 0.36 * sin(PI * slip)
	loose.basis = loose.basis.orthonormalized().slerp(Basis(Vector3.UP, 0.48) * Basis(Vector3.RIGHT, -1.55), slip)
	_mask.transform = skull.affine_inverse() * loose
	_orbs.transform = frame.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 1.32 - 1.12 * spill, 0))
	_orb_l.position = Vector3(0.71 + 0.28 * spill, 0, 0)
	_orb_r.position = -_orb_l.position
	_orb_l.rotation.z = -1.81 * spill
	_orb_r.rotation.z = 1.81 * spill
	_bridge(_orb_l.position.x, 1.0 - 0.93 * slip, 0, 1.0 - slip)
	_apron_f.rotation = Vector3(-0.10 * fall, 0, 0)
	_apron_b.rotation = Vector3.ZERO
	_sash.rotation = Vector3(-0.25 * fall, 0, -0.54 * spill)
	_wrap.rotation = Vector3.ZERO
	_handset.rotation = Vector3.ZERO
	_dish.rotation = Vector3.ZERO


func on_revive() -> void:
	super()
	_arc.visible = true
