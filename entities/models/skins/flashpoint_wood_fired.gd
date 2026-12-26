extends "res://entities/models/flashpoint.gd"
## Wood-Fired, a skin for Flashpoint: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The heat halo is a pizza here (its topping faces +Y), so it only shows
## while a spell spins it.

var _hat: Node3D  ## The tall white hat.
var _peel: Node3D  ## The wooden peel and its pizza, at the middle of the right fist.
var _apron: Node3D  ## The checkered apron.
## The iron oven door, hinged on its right edge and shut at rest (rotation.y
## opens it, down to about -2). It only shows when a move needs it.
var _door: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.2, 0), head)
	_peel = pivot(Vector3(0, -0.06, 0), hand_r)
	_apron = pivot(Vector3(0, 0.05, 0.36), hips)
	_door = pivot(Vector3(-0.215, 0.45, 0.395), torso)
	acts_recall = true
	death_style = "topple"
	stride = 0.41
	foot_lift = 0.15
	step_scale = 0.92


func _pose(delta: float) -> void:
	super(delta)
	if time > 0.0:
		_baker()
	_halo.visible = false
	_door.visible = false
	if cast_pulse <= 0.0:
		return
	var t := cast_t()
	match cast_key:
		"W":
			# The pizza leaves with the shove.
			_halo.visible = t < 0.25
		"E":
			_halo.visible = true
			_halo.scale *= 0.72
		"R":
			# Tossed flat over the hat, wider with every turn.
			var up := ease01(t / 0.2) * cast_env()
			_halo.visible = true
			_halo.scale *= 0.8
			_halo.position = Vector3(0, 0.98 * up, 0.0)
			_halo.rotation = Vector3(0.12 * sin(time * 9.0), _halo_spin * 2.0, 0.12 * cos(time * 9.0))


# The mesh angles the handle in the palm. Aim the shaft in model space
# while keeping the grip at the centre of the moving fist.
func _palm() -> Transform3D:
	return hips.transform * torso.transform * arm_r.transform * hand_r.transform


func _shaft() -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(36.0)) * Basis(Vector3.UP, deg_to_rad(27.0))


func _baker() -> void:
	hips.scale = Vector3.ONE
	_hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))
	_peel.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0))
	_apron.rotation = Vector3.ZERO
	if dying:
		return
	var pace := minf(stride_scale, 1.0)
	var rest := idle_weight()
	var casting := ease01(cast_t() / 0.19) * cast_env()
	var relaxed := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - casting)
	var breath := sin(time * 2.6)
	var roll := cos(gait_phase)
	var flap := sin(2.0 * gait_phase - 0.9)
	var kiss := flourish()
	var flick := ease01((flourish_t() - 0.45) / 0.16)
	# Chin up, belly forward. Bring the glove to the moustache, then
	# snap it out to the side and watch the fingertips go.
	torso.rotation.z += relaxed * (rest * (0.18 + 0.035 * breath) + pace * 0.14 * roll)
	torso.rotation.x += relaxed * (-0.135 * rest + 0.09 * pace)
	head.rotation += Vector3(-0.12, 0.24, -0.11) * rest * relaxed
	head.rotation += Vector3(0.42 - 0.66 * flick, 0.55 * flick, 0.22) * kiss
	_arm(arm_l, Vector3(-0.28 + 0.68 * step, 0.1, 0.46 + 0.17 * pace), relaxed)
	_arm(arm_l, Vector3(-1.77 - 0.33 * flick, -0.82 + 1.75 * flick, -0.15 + 0.6 * flick), kiss)
	_arm(arm_r, Vector3(-0.64 - 0.71 * pace, -0.36, -0.37 - 0.08 * roll * pace), relaxed)
	var palm := _palm()
	var height := (palm * _peel.position).y
	var prop := Basis(Vector3.RIGHT, PI * 0.5) * _shaft()
	var carry := Basis.from_euler(Vector3(-2.68 + 0.085 * flap, 0.28, -0.14)) * _shaft()
	_peel.basis = Basis.IDENTITY.slerp(palm.basis.orthonormalized().inverse() * prop.slerp(carry, pace), relaxed)
	_peel.scale = Vector3.ONE * lerpf(1.0, height / 0.99, rest * relaxed)
	_apron.rotation = Vector3((-0.19 + 0.17 * flap) * pace - 0.14 * attack_kick, 0, 0.14 * pace * roll)
	_hat.rotation = Vector3(0.09 * sin(time * 2.6 - 0.9) * rest + 0.16 * flap * pace + 0.29 * attack_kick - 0.21 * casting, 0, -0.22 * cos(gait_phase - 0.8) * pace - 0.23 * kiss)


# Move the chimney light to the oven while the baker is tucked inside.
var _cap_paint: Material


func _inside(oven: Node3D, shut: bool) -> void:
	hips.visible = not shut
	if fx != null:
		fx.visible = not shut
	if shut == (_cap_paint != null):
		return
	for i in oven.get_child_count():
		var cap := oven.get_child(i) as MeshInstance3D
		if cap != null and cap.position.y > 1.6:
			if shut:
				_cap_paint = cap.material_override
				cap.material_override = mat_team
			else:
				cap.material_override = _cap_paint
				_cap_paint = null
			break


func _recall_pose(w: float) -> void:
	if props.is_empty():
		return
	var oven: Node3D = props["oven"]
	var lid: Node3D = props["oven/door"]
	oven.visible = w > 0.0
	if w <= 0.0:
		_inside(oven, false)
		oven.transform = Transform3D.IDENTITY
		lid.rotation.y = 0.0
		return
	var rise := ease01(recall_t / 0.68)
	var open := ease01((recall_t - 0.37) / 0.51)
	var lay := ease01((3.95 - recall_left) / 0.83)
	var slide := ease01((3.03 - recall_left) / 1.13)
	var pull := ease01((2.64 - recall_left) / 0.58)
	var slam := ease01((2.08 - recall_left) / 0.51)
	var impact := maxf(1.57 - recall_left, 0.0)
	var ring := sin(38.0 * impact) * (1.0 - ease01(impact / 0.5))
	var lift := ease01((1.45 - recall_left) / 1.45)
	var size := w * (0.12 + 0.88 * rise + 0.07 * sin(PI * rise))
	oven.scale = Vector3.ONE * maxf(0.001, size)
	oven.position = Vector3(0.06 * ring, 0.88 * lift - 0.25 * (1.0 - rise), -0.37 + 1.1 * ease01((2.03 - recall_left) / 1.24)) * w
	oven.rotation.z = 0.09 * ring * w
	lid.rotation.y = ((-1.85 + 0.46 * pull) * open * (1.0 - slam) - 0.14 * absf(ring)) * w
	_inside(oven, w > 0.92 and slide > 0.96)

	# Two brisk dust-offs, then a showman's bow as the board comes round.
	var dust := ease01((recall_t - 0.6) / 0.4) * (1.0 - ease01((recall_t - 1.94) / 0.48))
	var clap: float = dust * pow(absf(sin((recall_t - 0.88) * 5.0)), 4.0)
	var nod := sin(recall_t * 4.5)
	var board := ease01((recall_t - 0.12) / 0.68)
	var tuck := ease01((4.4 - recall_left) / 0.55)
	var hop := sin(PI * lay)
	hips.position = hips.position.lerp(Vector3(0, lerpf(hip_height, 0.64, lay) + 0.36 * hop, 0.37 + 0.17 * lay - slide * 1.39), w)
	hips.rotation.x = -PI * 0.5 * lay * w
	hips.scale = Vector3.ONE * (1.0 - w * (0.44 * lay + 0.26 * slide))
	torso.rotation = torso.rotation.lerp(Vector3((0.12 + 0.18 * clap + 0.32 * tuck) * (1.0 - lay), 0.18 * nod * (1.0 - lay), 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.12 * nod + 0.25 * clap + 0.35 * lay, -0.41 * (1.0 - lay), 0), w)
	_hat.rotation.z = lerpf(_hat.rotation.z, 0.17 * sin(recall_t * 4.5 - 0.8) - 0.45 * hop, w)
	var spread := 0.64 - 0.64 * dust - 0.63 * clap + 0.09 * nod
	var reach := -0.53 - 0.94 * dust - 0.83 * tuck
	_arm(arm_l, Vector3(reach, spread, 0.24).lerp(Vector3(-0.28, 0, 0.13), lay), w)
	_arm(arm_r, Vector3(reach, -spread, -0.24).lerp(Vector3(-0.28, 0, -0.13), lay), w)
	# Hook the door with the right glove and give it a tug on the way in.
	var hook := ease01((2.93 - recall_left) / 0.31) * (1.0 - pull)
	_arm(arm_r, Vector3(-0.32, 0, -1.47), hook * w)
	# Lay the peel flat, blade under his back and handle pointing out.
	var grip := Vector3(-0.65 * (1.0 - tuck), 0.12 + 0.26 * tuck, 0.62 + 0.4 * tuck - 1.64 * slide)
	var target := Transform3D(Basis(Vector3.UP, PI) * _shaft(), grip)
	_peel.transform = _peel.transform.interpolate_with(_palm().affine_inverse() * target, board * w)


func _death_extra(d: float) -> void:
	var puff := sin(PI * ease01(d / 0.26))
	var stiff := ease01(d / 0.15)
	var fall := ease01((d - 0.34) / 0.37)
	var bounce := sin(PI * ease01((d - 0.71) / 0.13))
	hips.position = Vector3(0, hip_height, 0)
	rotation.x = -1.52 * fall + 0.09 * bounce
	position.y = 0.33 * fall + 0.065 * bounce
	torso.scale = Vector3.ONE * (1.0 + 0.21 * puff)
	torso.rotation = Vector3(-0.16 * puff, 0, 0)
	head.rotation.x = -0.39 * puff
	_arm(arm_l, Vector3(-0.22, 0, 0.47 + puff), stiff)
	_arm(arm_r, Vector3(-0.22, 0, -0.47 - puff), stiff)
	_peel.rotation.x = -0.85 * stiff
	# At impact the toque keeps going, tumbles back onto the belly and bobs once.
	var fly := ease01((d - 0.63) / 0.31)
	var tap := sin(PI * ease01((d - 0.94) / 0.06))
	var carrier := Transform3D(basis, Vector3(0, position.y, 0)) * hips.transform * torso.transform * head.transform
	var hat := carrier * _hat.transform
	hat = hat.interpolate_with(Transform3D(Basis(Vector3.FORWARD, 0.31), Vector3(0.06, 0.74, -1.0)), fly)
	hat.origin.y += 0.96 * sin(PI * fly) + 0.07 * tap
	_hat.transform = carrier.affine_inverse() * hat


func on_revive() -> void:
	super()
	_recall_pose(0.0)
