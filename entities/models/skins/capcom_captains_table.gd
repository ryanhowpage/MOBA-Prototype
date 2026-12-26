extends "res://entities/models/capcom.gd"
## Captain's Table, a skin for Capcom: a dress coat, the ship's wheel on the
## back and a parrot where the supply drone was, with the crate in its claws.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The captain's cap, at its band.
var _wheel: Node3D  ## The ship's wheel, at its hub. rotation.z turns it.
## The coat below the belt: left and right front panels and the back, hung at the
## waist. rotation.x swings one forward or back. The lower half of each also
## follows the legs a little.
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D
var _parrot: Node3D  ## The whole parrot, at its belly, in place of the drone. It faces +Z.
var _parrot_head: Node3D  ## At the neck.
## The wings, at the shoulders, half spread. rotation.z flaps one (left:
## positive lifts it, right: negative).
var _wing_l: Node3D
var _wing_r: Node3D
var _tail: Node3D  ## The long tail feathers. rotation.x lifts and drops them.
var _chest: Node3D  ## The crate in its claws, at the handle: it can swing or be let go.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0), head)
	_wheel = pivot(Vector3(0, 0.74, -0.36), torso)
	_coat_l = pivot(Vector3(0.15, 0.16, 0.10), hips)
	_coat_r = pivot(Vector3(-0.15, 0.16, 0.10), hips)
	_coat_b = pivot(Vector3(0, 0.16, -0.14), hips)
	_parrot = pivot(Vector3(0, 0.06, 0), _crate_spin)
	_parrot_head = pivot(Vector3(0, 0.17, 0.05), _parrot)
	_wing_l = pivot(Vector3(0.10, 0.09, 0.0), _parrot)
	_wing_r = pivot(Vector3(-0.10, 0.09, 0.0), _parrot)
	_tail = pivot(Vector3(0, -0.10, -0.10), _parrot)
	_chest = pivot(Vector3(0, -0.17, 0.02), _parrot)
	acts_recall = true
	death_style = "power_down"
	foot_lift = 0.085
	motion_style({
		"breath_rate": 1.7, "breath": 0.75, "sway_rate": 1.4, "sway": 0.5,
		"fidget": "nod", "fidget_every": 6.8, "fidget_len": 2.65,
		"bounce": 0.09, "hip_roll": 0.18, "swagger": 0.84, "nod": 0.15,
		"atk_lean": 0.25, "atk_recoil": 0.2, "atk_follow": 3.4, "atk_twist": 0.0,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.35,
	})


func _wings(angle: float) -> void:
	_wing_l.rotation.z = angle
	_wing_r.rotation.z = -angle


func _pose(delta: float) -> void:
	if time > 0.0:
		arm_l.scale = Vector3.ONE
		arm_r.scale = Vector3.ONE
		_tablet.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.06))
	super(delta)
	if time <= 0.0:
		return
	var run := move_blend
	var pace := sin(gait_phase - 0.45) * run
	var roll := sin(time * 1.42)
	var calm := ease01(time / 0.32) * (1.0 - cast_env()) * (1.0 - ease01(maxf(attack_kick, windup_blend) / 0.38))
	var rest := calm * (1.0 - run)
	var read := ease01(flourish() * 1.2)
	var nosy := read * ease01((flourish_t() - 0.12) / 0.28)
	# Wide stance on a rolling deck. The captain reads first, then his mate.
	hips.position.x += 0.058 * roll * rest
	hips.position.y -= 0.018 * rest
	leg_l.rotation.z += 0.21 * rest
	leg_r.rotation.z -= 0.21 * rest
	torso.rotation = torso.rotation.lerp(Vector3(-0.045 + 0.13 * run + 0.16 * read, -0.19 + 0.21 * read - 0.13 * pace, 0.065 * roll * (1.0 - run)), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.1 + 0.51 * read, 0.29 + 0.16 * roll - 0.25 * read, -0.06 * roll), calm)
	_arm(arm_r, Vector3(0.55 - 0.71 * run + 0.71 * pace, -0.62 * (1.0 - run), -0.08 * run), calm)
	_arm(arm_l, Vector3(-0.24 - 1.12 * read - 0.13 * pace, -0.34 * read, 0.22 - 0.21 * read), calm)
	_tablet.rotation = Vector3(0.99 * read, 0, 1.42 * (1.0 - read)) * calm
	_hat.rotation.x = 0.045 * pace + 0.07 * read
	var gust := 0.38 * cast_env() + 0.25 * attack_kick
	_coat_l.rotation = Vector3(minf(leg_l.rotation.x, 0.0) * 0.6, 0, 0.08 + 0.08 * run)
	_coat_r.rotation = Vector3(minf(leg_r.rotation.x, 0.0) * 0.6, 0, -0.08 - 0.08 * run)
	_coat_b.rotation = Vector3(0.09 + 0.38 * run + 0.09 * pace + gust, 0, 0.14 * pace)
	_wheel.rotation.z = 0.12 * roll + 0.38 * pace + PI * ease01(cast_t()) * cast_env()
	var shift := sin(time * 3.4)
	_crate.position = _crate.position.lerp(Vector3(-0.65 + 0.3 * nosy + 0.05 * shift, 1.74 + 0.05 * absf(shift) - 0.14 * nosy, -0.07 + 0.57 * nosy - 0.24 * run), calm)
	_crate_spin.rotation.y = 0.25 + 0.51 * nosy + (TAU * 2.0 * ease01(cast_t()) if cast_pulse > 0.0 and cast_key == "R" else 0.0)
	_parrot.rotation = Vector3(0.37 * nosy + 0.19 * run, 0, 0.13 * shift)
	_parrot_head.rotation = Vector3(0.43 * nosy, 0.45 * roll + 0.4 * nosy, -0.21 * shift)
	_wings(-0.22 + (0.18 + 0.49 * run + gust) * sin(time * 11.0))
	_tail.rotation.x = 0.23 * sin(time * 4.0 - 0.8) + 0.26 * run
	_chest.rotation = Vector3(-0.32 * nosy + 0.18 * pace, 0, -0.14 * shift)


# Work in the shoulder's frame. The glove follows its spoke as the deck banks.
func _reach(arm: Node3D, target: Vector3, weight: float) -> void:
	var offset := (hips.transform * torso.transform).affine_inverse() * target - arm.position
	var aim := Quaternion(Vector3.DOWN, offset.normalized())
	arm.quaternion = arm.quaternion.normalized().slerp(aim, weight)
	arm.scale.y = lerpf(arm.scale.y, offset.length() / 0.6, weight)


func _salute(w: float) -> void:
	_reach(arm_r, hips.transform * torso.transform * head.transform * Vector3(-0.17, 0.095, 0.13), w)


func _recall_pose(w: float) -> void:
	var helm: Node3D = props["helm"]
	var wheel: Node3D = props["helm/wheel"]
	var deck: Node3D = props["deck"]
	helm.visible = w > 0.0 and recall_t > 0.84
	deck.visible = w > 0.0
	if w <= 0.0:
		helm.transform = Transform3D.IDENTITY
		deck.transform = Transform3D.IDENTITY
		wheel.rotation.z = 0.0
		return
	var rise := ease01((recall_t - 0.84) / 0.85)
	var grip := ease01((recall_t - 1.52) / 0.54)
	var port := ease01((recall_t - 2.12) / 0.74)
	var starboard := ease01((recall_t - 2.98) / 0.65)
	var steer := -0.57 * port + 1.52 * starboard + 0.17 * sin(recall_t * 3.3) * starboard
	var leave := ease01((1.5 - recall_left) / 1.5)
	var bank := 0.16 * steer * w
	deck.scale = Vector3.ONE * maxf(0.001, w * ease01(recall_t / 0.59))
	deck.position = Vector3(0.22, 0.82, -0.42) * leave * w
	deck.position.y += 1.11 * absf(sin(bank))
	deck.rotation = Vector3(0.1 * leave * w, 0, bank)
	var floor_at := deck.position + deck.quaternion * Vector3(0, 0.1 * deck.scale.y, 0)
	helm.position = floor_at + deck.quaternion * Vector3(0, -1.98 * (1.0 - rise * w), -0.2)
	helm.rotation = deck.rotation
	helm.scale = Vector3.ONE * 1.35
	wheel.rotation.z = steer * w
	hips.position = hips.position.lerp(floor_at + deck.quaternion * Vector3(0, hip_height, 0), w)
	hips.rotation = hips.rotation.lerp(deck.rotation, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.05 + 0.24 * grip, 0.48 * (1.0 - grip), 0.13 * steer), w)
	head.rotation = head.rotation.lerp(Vector3(-0.13 + 0.17 * grip, -0.47 * steer, -bank), w)
	_arm(arm_l, Vector3(-0.12, 0, 0.18), w)
	_salute(w)
	_tablet.scale = Vector3.ONE * (1.0 - 0.999 * ease01((recall_t - 1.1) / 0.49) * w)
	if grip > 0.0:
		var rim := helm.transform * wheel.transform
		_reach(arm_l, rim * Vector3(0.28, 0, 0), grip * w)
		_reach(arm_r, rim * Vector3(-0.28, 0, 0), grip * w)
	_crate.position = _crate.position.lerp(floor_at + Vector3(-0.88, 1.98 + 0.09 * sin(recall_t * 4.0), -0.24), w)
	_parrot.rotation.z = lerpf(_parrot.rotation.z, -0.48 * steer, w)


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var attention := ease01(d / 0.16)
	var list := ease01((d - 0.16) / 0.49)
	var fall := ease01((d - 0.36) / 0.42)
	var hop := ease01((d - 0.24) / 0.24)
	var land := ease01((d - 0.57) / 0.36)
	var settle := sin(PI * ease01((d - 0.93) / 0.07))
	hips.rotation = Vector3(-PI * 0.5 * fall, 0, -0.49 * list * (1.0 - fall))
	# Follow the arc of the heels until the wheel takes the captain's weight.
	hips.position = Vector3(0.18 * list, hip_height * hips.basis.y.y + 0.28 * fall, 0.08 * fall)
	torso.rotation = Vector3(0, 0.4 * (attention - fall), 0)
	head.rotation = Vector3(0.07 * fall, -0.17 * fall, 0)
	leg_l.rotation = Vector3(0.18 * fall, 0, 0)
	leg_r.rotation = leg_l.rotation
	_arm(arm_l, Vector3(-0.06, 0, 0.13), 1.0)
	_arm(arm_r, Vector3(0.11, 0, -0.1), 1.0)
	_salute(attention)
	_tablet.rotation = Vector3(0, 0, 1.42)
	_hat.rotation = Vector3.ZERO
	_wheel.rotation.z = 0.89 * list
	_coat_l.rotation = Vector3.ZERO
	_coat_r.rotation = Vector3.ZERO
	_coat_b.rotation = Vector3.ZERO
	# The bird stays airborne through the fall, then perches on the captain.
	_crate.position = Vector3(-0.65 - 0.19 * attention + 1.02 * land, 1.74 + 0.49 * hop - 1.47 * land - 0.07 * settle, -0.07 + 0.22 * hop - 0.62 * land)
	_crate_spin.rotation = Vector3.ZERO
	_parrot.rotation = Vector3(0.24 * settle, 0.54 * hop - 0.82 * land, -0.32 * sin(PI * land))
	_parrot_head.rotation = Vector3(0.39 * land, 0.45 * settle, 0.18 * land)
	_wings(-0.23 + 0.96 * sin(36.0 * d) * hop * (1.0 - land))
	_tail.rotation.x = 0.4 * (hop - land)
	_chest.rotation = Vector3(-0.4 * sin(PI * land), 0, 0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
