extends "res://entities/models/cinder.gd"
## Torchbearer (Flagship), a skin for Cinder: pivots of its own. The mesh hangs
## on them (tools/voyager_meshes/skins/cinder_torchbearer.py).

## The torch and the fist that holds it, at the right wrist. The torch stands
## along the pivot's +Y (0.36 m to the flame); rotation.x tips it forward. Every
## form: a small one, a wide gold cup, a winged one.
var _torch: Node3D
## The ribbon, three joints, each a child of the last, hanging down -Y from
## between the shoulders at rest. rotation.x (positive) trails it back. Form 1: a
## short plain cloth. Form 2: long and burning. Form 3: two broad bands of light.
var _ribbon: Node3D
var _ribbon2: Node3D
var _ribbon3: Node3D
var _laurel: Node3D  ## Form 1: a tied headband. Forms 2 and 3: the laurel crown.
## The wings on her heels, outer and inner, facing back. rotation.z spreads
## them. Forms 1 and 2: a small feather each. Form 3: full wings.
var _wing_lo: Node3D
var _wing_li: Node3D
var _wing_ro: Node3D
var _wing_ri: Node3D


func _build() -> void:
	super()
	_torch = pivot(Vector3(0, -0.015, 0.005), hand_r)
	_ribbon = pivot(Vector3(0, 0.62, -0.165), torso)
	_ribbon2 = pivot(Vector3(0, -0.34, -0.02), _ribbon)
	_ribbon3 = pivot(Vector3(0, -0.34, -0.02), _ribbon2)
	_laurel = pivot(Vector3(0, 0.055, -0.02), head)
	_wing_lo = pivot(Vector3(0.055, -0.86, -0.05), leg_l)
	_wing_li = pivot(Vector3(-0.055, -0.86, -0.05), leg_l)
	_wing_ro = pivot(Vector3(-0.055, -0.86, -0.05), leg_r)
	_wing_ri = pivot(Vector3(0.055, -0.86, -0.05), leg_r)
	acts_recall = true
	motion_style({
		"breath_rate": 3.4, "breath": 0.54, "sway": 0.24,
		"fidget": "bounce", "fidget_every": 6.3, "fidget_len": 1.0,
		"bounce": 0.24, "hip_roll": 0.26, "swagger": 0.3, "nod": -0.35, "crouch": 0.1,
		"atk_lean": 0.5, "atk_twist": 0.4, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 1.1,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_torch.rotation = Vector3(0.6, 0, 0)
		return
	if props.has("bowl"):
		props["bowl"].visible = false
		props["bowl"].scale = Vector3.ONE
		props["bowl/coals"].scale = Vector3.ONE
	if dying:
		return
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var idle := idle_weight() * free
	var walk := move_blend * free
	var shift := sin(time * 4.72)
	var spring := absf(shift)
	var winged := form == 3
	hips.position.x += 0.087 * shift * idle
	hips.position.y += (0.045 * spring + (0.14 if winged else 0.0)) * idle
	leg_l.rotation.z -= 0.092 * shift * idle
	leg_r.rotation.z -= 0.092 * shift * idle
	leg_l.rotation.x += (0.29 + 0.18 * shift if winged else 0.22 * maxf(0, -shift)) * idle
	leg_r.rotation.x += (0.29 - 0.18 * shift if winged else 0.22 * maxf(0, shift)) * idle
	torso.rotation = torso.rotation.lerp(Vector3(-0.045, 0.16 * shift, -0.049 * shift), idle)
	head.rotation = head.rotation.lerp(Vector3(-0.22, -0.35 + 0.24 * shift, -0.04), idle)
	torso.rotation = torso.rotation.lerp(Vector3(0.12, 0.12 * step, 0.04 * step), walk)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.48, -0.15, -0.38), maxf(idle, walk))
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.43 + 0.22 * shift, 0.1, 0.35), idle)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.5 + 1.03 * step, 0, 0.24), walk)
	for i in 2:
		var leg := leg_l if i == 0 else leg_r
		var paw := leg_pose(0.0 if i == 0 else PI)
		leg.position.y += 0.12 * paw.y * walk
		leg.rotation.x -= 0.32 * paw.y * walk
	var t := flourish_t()
	var swap := smoothstep(0.02, 0.36, flourish())
	var behind := smoothstep(0.0, 0.31, t) - smoothstep(0.34, 0.57, t)
	var front := smoothstep(0.62, 0.79, t) - smoothstep(0.82, 1.0, t)
	var pass_left := smoothstep(0.29, 0.36, t) - smoothstep(0.77, 0.84, t)
	if swap > 0.0:
		# The hands meet behind the back, then again in front for the return.
		for i in 2:
			var arm := arm_l if i == 0 else arm_r
			var s := 1.0 if i == 0 else -1.0
			var high := pass_left if i == 0 else 1.0 - pass_left
			var aim := Vector3(0.46 * s, lerpf(-0.42, 0.58, high), 0.12)
			aim = aim.lerp(Vector3(-0.24 * s, -0.11, -0.54), behind)
			aim = aim.lerp(Vector3(-0.24 * s, -0.12, 0.54), front)
			var target := Basis(Quaternion(Vector3.DOWN, aim.normalized()))
			arm.basis = arm.basis.orthonormalized().slerp(target, swap)
		torso.rotation.y += 0.49 * behind * swap
		head.rotation.y += 0.68 * pass_left * swap
	_steady(pass_left * swap, 0.08, 0.0)
	var lag := gait_wave(-0.75)
	var circle := idle if form == 2 else 0.0
	_ribbon.rotation = Vector3(0.31 + 0.93 * walk + 0.84 * circle, 0.96 * circle * shift, 0.16 * lag)
	_ribbon2.rotation = Vector3(0.15 * lag, 0.68 * circle * cos(4.72 * time), 0.28 * sin(time * 4.72 - 0.83))
	_ribbon3.rotation = Vector3(0.35 * sin(time * 4.72 - 1.55), 0.42 * circle, 0.24 * lag)
	_laurel.rotation.z = 0.07 * shift
	_heels(0.16 + 0.41 * absf(lag) + 0.31 * cast_env() + (0.31 * sin(14.0 * time) if winged else 0.0))


func _heels(beat: float) -> void:
	_wing_lo.rotation.z = -beat
	_wing_ri.rotation.z = -beat
	_wing_li.rotation.z = beat
	_wing_ro.rotation.z = beat


# Keep the handle vertical in champion space despite the moving shoulder.
func _steady(left: float, angle: float, dip: float) -> void:
	# Include the sculpted forearm bend on both sides of the handoff.
	var right := sculpted.drawn(hand_r) if sculpted != null else BlendedBody.model_xform(self, hand_r)
	var other := sculpted.drawn(hand_l) if sculpted != null else BlendedBody.model_xform(self, hand_l)
	var grip := right.origin.lerp(other.origin, left)
	var upright := Basis(Vector3.RIGHT, angle)
	var to_fire := Vector3(-0.04, 0.55, 0.71) - grip
	if dip > 0.0:
		upright = upright.slerp(Basis(Quaternion(Vector3.UP, to_fire.normalized())), dip)
	_torch.transform = right.affine_inverse() * Transform3D(upright, grip)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("bowl"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var run := 1.0 - smoothstep(0.16, 0.33, p)
	var show := smoothstep(0.0, 0.28, p)
	var first := smoothstep(0.21, 0.34, p) - smoothstep(0.4, 0.54, p)
	var second := smoothstep(0.41, 0.56, p) - smoothstep(0.59, 0.71, p)
	var dip := smoothstep(0.65, 0.82, p) - smoothstep(0.89, 1.0, p)
	var fire := smoothstep(0.79, 0.88, p)
	var step_up := 1.0 - smoothstep(0.83, 1.5, recall_left)
	var lift := 1.0 - smoothstep(0.0, 0.87, recall_left)
	var over := sin(PI * step_up)
	var beat := sin(recall_t * 14.1) * run
	var bowl: Node3D = props["bowl"]
	var coals: Node3D = props["bowl/coals"]
	bowl.visible = show > 0.0
	bowl.scale = Vector3.ONE * maxf(0.001, 1.04 * show * w)
	bowl.position.z = 0.71
	coals.scale = Vector3.ONE * maxf(0.001, fire * (1.0 + 0.031 * sin(23.0 * recall_t)))
	var y := hip_height + 0.079 * absf(beat) - 0.12 * dip + 0.56 * step_up + 0.19 * over + 0.67 * lift
	hips.position = hips.position.lerp(Vector3(0, y, 0.71 * step_up), w)
	hips.rotation.y = lerp_angle(hips.rotation.y, 0.77 * (second - first), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.17 * run + 0.63 * dip - 0.14 * lift, 0.26 * (second - first), 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.27 + 0.55 * dip, 0.36 * (second - first), 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.79 * beat - 0.7 * dip - 1.02 * over, 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.79 * beat + 0.69 * dip + 0.54 * over, 0, 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.45 - beat + 0.86 * dip - 2.45 * step_up, 0, 0.39 + 0.46 * (first + second)), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.39 - 0.39 * (first + second) + 1.27 * dip - 0.49 * step_up, 0, -0.38 + 0.64 * dip), w)
	_ribbon.rotation = _ribbon.rotation.lerp(Vector3(0.41 + 0.78 * run - 0.36 * lift, 0.43 * (first - second), 0.16 * beat), w)
	_heels(0.3 + 0.29 * absf(beat) + 0.42 * over)
	_steady(0.0, 0.08, dip * w)


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var trip := sin(PI * smoothstep(0.0, 0.21, d))
	var steps := clampf((d - 0.12) / 0.49, 0.0, 1.0)
	var stride_beat := sin(3.0 * PI * steps)
	var fall := smoothstep(0.55, 0.82, d)
	var recoil := sin(PI * smoothstep(0.82, 0.92, d))
	var high := 0.14 if form == 3 else 0.0
	var height := hip_height + high * (1.0 - smoothstep(0.0, 0.17, d)) + 0.054 * absf(stride_beat) - 0.12 * trip
	hips.position = Vector3(0, lerpf(height, 0.176, fall) + 0.035 * recoil, 0.17 * steps - 0.43 * fall)
	hips.rotation = Vector3(1.56 * fall, 0, 0)
	torso.rotation = Vector3((0.49 * trip + 0.37 * steps) * (1.0 - fall), 0, 0)
	head.rotation = Vector3(0.21 * trip, 0.89 * fall, 0)
	leg_l.rotation = Vector3(0.64 * stride_beat + 0.5 * trip, 0, 0.14 * fall)
	leg_r.rotation = Vector3(-0.64 * stride_beat - 0.52 * trip, 0, -0.11 * fall)
	arm_l.rotation = Vector3(-0.48 - 0.91 * stride_beat - 2.43 * fall, 0, 0.56 * fall)
	arm_r.rotation = Vector3(-2.46 - 0.88 * fall - 0.12 * recoil, 0, -0.29 + 0.24 * fall)
	_ribbon.rotation = Vector3(0.94 - 1.1 * fall, 0.48 * fall, 0.52 * fall)
	_ribbon2.rotation = Vector3(0.28 * stride_beat, 0, 0.17 * fall)
	_ribbon3.rotation = Vector3(-0.43 * fall, 0, -0.22 * fall)
	_laurel.rotation.z = 0.11 * fall
	_heels(0.52 * absf(stride_beat) + 0.16 * fall)
	_steady(0.0, 0.0, 0.0)
