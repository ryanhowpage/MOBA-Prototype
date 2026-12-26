extends "res://entities/models/corvid.gd"
## Raven Court, a skin for Corvid: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## Her wing cloak hangs on the default _wing_l and _wing_r, so it follows the
## default wings: rotation.z lifts a wing (left: positive).

var _crown: Node3D  ## The silver crown. Rolls away when she dies.
## The mantle's outer feathers, on the shoulders and behind. rotation.z lifts
## the left (positive) and right (negative), rotation.x the back (positive).
var _mantle_l: Node3D
var _mantle_r: Node3D
var _mantle_b: Node3D
var _train: Node3D  ## The long tail feathers behind her belt.
var _cage: Node3D  ## The birdcage lantern, hung from the ring in her left fist.
var _cage_door: Node3D  ## Its little door. rotation.y opens it (negative: outward).
var _spirit: Node3D  ## The raven of light on the swing inside.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.17, -0.015), head)
	_mantle_l = pivot(Vector3(0.1, 0.7, 0), torso)
	_mantle_r = pivot(Vector3(-0.1, 0.7, 0), torso)
	_mantle_b = pivot(Vector3(0, 0.7, -0.1), torso)
	_train = pivot(Vector3(0, 0.03, -0.15), hips)
	_cage = pivot(Vector3.ZERO, hand_l)
	_cage_door = pivot(Vector3(0.05, -0.27, 0.078), _cage)
	_spirit = pivot(Vector3(0, -0.27, 0), _cage)
	acts_recall = true
	death_style = "topple"
	stride = 0.48
	foot_lift = 0.105
	motion_style({
		"breath_rate": 2.0, "breath": 0.0, "sway_rate": 1.8, "sway": 0.0,
		"fidget": "tilt", "fidget_every": 7.7, "fidget_len": 1.2, "bounce": 0.24,
		"hip_roll": 0.25, "swagger": 1.2, "nod": -0.16, "crouch": 0.23,
		"atk_lean": 0.8, "atk_twist": 0.9, "atk_follow": 6.5, "cast_snap": 3.8,
		"cast_accent": "recoil", "cast_amp": 0.9,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		arm_l.scale = Vector3.ONE
		arm_r.scale = Vector3.ONE
		_crown.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.17, -0.015))
		_cage.transform = Transform3D.IDENTITY
		_cage_door.rotation.y = 0.0
		_spirit.scale = Vector3.ONE
		_plumes(1.0)
	super(delta)
	if time <= 0.0:
		return
	var live := 0.0 if dying else 1.0
	var free := (1.0 - cast_env()) * (1.0 - windup_blend) * (1.0 - attack_kick) * live
	var still := idle_weight() * free
	var walk := move_blend * free
	var tick := fposmod(time, 3.8)
	var glance := 0.56 * ease01((tick - 0.55) / 0.1) - 1.14 * ease01((tick - 1.64) / 0.13) + 0.58 * ease01((tick - 2.83) / 0.09)
	var touch := ease01(flourish() / 0.83) * live
	var flick := sin(PI * ease01((flourish_t() - 0.23) / 0.64)) * touch
	head.rotation.y = lerpf(head.rotation.y, glance * (1.0 - touch), still)
	head.rotation.x += 0.1 * absf(glance) * still - 0.32 * flick + 0.16 * touch
	head.rotation.z += 0.18 * glance * still
	_arm(arm_r, Vector3(-2.6, 0.21, 0.13), touch)
	_arm(arm_l, Vector3(-0.63 + 0.16 * gait_wave(-0.5), 0.22, 0.31), free)
	_crown.rotation.x = -0.36 * flick
	_crown.position.y += 0.032 * flick
	var late := gait_wave(-0.9) * live
	var hop := pow(maxf(0.0, sin(gait_phase - 0.66)), 8.0) * walk
	hips.position.y += 0.041 * hop
	_wing_l.rotation.z -= 0.29 * walk
	_wing_r.rotation.z += 0.29 * walk
	var rustle := 0.095 * sin(time * 2.3) * still + 0.29 * touch + 0.22 * hop + 0.26 * (attack_kick + cast_env()) * live
	_mantle_l.rotation.z = 0.1 + rustle + 0.11 * late
	_mantle_r.rotation.z = -0.1 - rustle + 0.11 * late
	_mantle_b.rotation.x = 0.13 + 0.29 * walk + rustle
	_train.rotation = Vector3(0.12 + 0.54 * walk + 0.1 * late, 0.26 * late, 0.12 * step)
	_hang_cage(0.1 * sin(time * 1.9) * still + 0.29 * late, 0.08 * sin(time * 1.3) * still)
	_spirit.position.y = -0.27 + 0.012 * sin(time * 2.6) * live
	_spirit.rotation.y = 0.56 * sin(time * 1.6) * live


func _plumes(size: float) -> void:
	_mantle_l.scale = Vector3.ONE * size
	_mantle_r.scale = Vector3.ONE * size
	_mantle_b.scale = Vector3.ONE * size
	_wing_l.scale = Vector3.ONE * size
	_wing_r.scale = Vector3.ONE * size
	_train.scale = Vector3.ONE * size


func _wrist_frame() -> Transform3D:
	if sculpted != null:
		return sculpted.drawn(hand_l)
	return hips.transform * torso.transform * arm_l.transform * hand_l.transform


func _hang_cage(pitch: float, sway: float) -> void:
	_cage.basis = _wrist_frame().basis.orthonormalized().inverse() * Basis.from_euler(Vector3(pitch, 0, sway))


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var flock: Node3D = props["ravens"]
	flock.visible = w > 0.0 and recall_t > 0.91
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var lift := ease01(t / 0.64)
	var key := sin(PI * ease01((t - 0.28) / 1.19))
	var unlock := ease01((t - 0.72) / 0.31)
	var phase := clampf((t - 0.91) / maxf(0.1, t + recall_left - 1.91), 0.0, 1.0)
	var arms := ease01((phase - 0.31) / 0.24)
	var cloak := ease01((phase - 0.51) / 0.24)
	var body := ease01((phase - 0.69) / 0.31)
	var rise := ease01(1.0 - recall_left)
	var spread := sin(PI * phase)
	torso.rotation = torso.rotation.lerp(Vector3(0.11 * key, -0.26 * lift, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.32 * key - 0.34 * spread, 0.58 * lift, 0), w)
	_arm(arm_l, Vector3(-0.63 - 1.49 * lift, -0.24 + 0.76 * spread, 0.23), w)
	_arm(arm_r, Vector3(-0.34 - 1.22 * key, 0.68 * key, -0.34 - 0.71 * spread), w)
	_cage_door.rotation.y = -1.98 * unlock * w
	_spirit.scale = Vector3.ONE * (1.0 - 0.999 * w * ease01((t - 0.88) / 0.28))
	_wing_l.rotation.z += 0.84 * spread * w
	_wing_r.rotation.z -= 0.84 * spread * w
	# Capture the release point before the arm disappears. The cage and
	# crown keep their own size as the surrounding bones contract.
	var wrist := _wrist_frame()
	var cage := wrist * _cage.transform
	cage.basis = cage.basis.orthonormalized().slerp(Basis(Vector3.UP, -0.4 * key), w)
	var angle := TAU * rise
	var orbit := Vector3(0.39 * cos(angle), 1.36 + rise * 1.05 + 0.07 * sin(t * 3.1), 0.31 * sin(-angle))
	cage.origin = cage.origin.lerp(orbit, w * arms)
	var crown := hips.transform * torso.transform * head.transform * _crown.transform
	crown.origin = crown.origin.lerp(Vector3(-0.23 * cos(angle), 1.86 + 1.05 * rise, 0.23 * sin(angle)), body * w)
	crown.basis = crown.basis.orthonormalized().slerp(Basis(Vector3.UP, angle), body * w)
	arm_l.scale = Vector3.ONE * (minf(1.0, (1.0 - 0.98 * arms * w) / (1.0 - 0.989 * body * w)))
	arm_r.scale = Vector3.ONE * (1.0 - 0.98 * ease01((phase - 0.23) / 0.21) * w)
	_plumes(1.0 - 0.99 * cloak * w)
	hips.scale = Vector3.ONE * (1.0 - 0.989 * body * w)
	_cage.transform = _wrist_frame().affine_inverse() * cage
	_crown.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * crown
	if fx != null:
		fx.visible = body * w < 0.41
	if flock.visible:
		var mouth := cage * Vector3(0, -0.26, 0.12)
		_fly_ring(props["ravens/ring_a"], 0, 0.55, 0.98, mouth, phase, rise, w)
		_fly_ring(props["ravens/ring_b"], 1, 1.25, 0.82, mouth, phase, rise, w)
		_fly_ring(props["ravens/ring_c"], 2, 1.95, 0.6, mouth, phase, rise, w)


func _fly_ring(ring: Node3D, row: int, height: float, radius: float, mouth: Vector3, phase: float, rise: float, w: float) -> void:
	var t := recall_t
	ring.rotation.y = t * (1.75 + row * 0.44) + 2.15 * rise
	ring.position.y = height + 0.9 * rise
	var start := ring.transform.affine_inverse() * mouth
	var count := ring.get_child_count()
	for i in count:
		var bird := ring.get_child(i) as Node3D
		var leave := ease01((phase - 0.26 * row - 0.044 * i) / 0.19)
		bird.visible = leave > 0.001
		var a := TAU * i / count
		var beat := sin(6.0 * t + i * 2.4 + row)
		var far := radius * (1.0 - 0.39 * rise)
		var dest := Vector3(sin(a) * far, 0.13 * sin(i * 2.4 + height) + 0.085 * beat, cos(a) * far)
		bird.position = start.lerp(dest, leave) + Vector3.UP * 0.16 * sin(PI * leave)
		bird.rotation = Vector3(-0.14 + 0.16 * beat, a + PI / 2, -0.32 + 0.19 * beat)
		bird.scale = Vector3.ONE * maxf(0.001, (1.0 - row * 0.14) * leave * w)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var throw := ease01(d / 0.21)
	var burst := ease01((d - 0.18) / 0.26)
	hips.position = Vector3(0, hip_height + 0.17 * throw, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.22 * throw, 0, 0)
	head.rotation = Vector3(-0.21 * throw, 0, 0)
	_arm(arm_l, Vector3(-0.24, 0, 1.67), throw)
	_arm(arm_r, Vector3(-0.24, 0, -1.67), throw)
	_wing_l.rotation = Vector3(0, 0, 1.34 * throw)
	_wing_r.rotation = Vector3(0, 0, -1.34 * throw)
	_tail.rotation = Vector3.ZERO
	_scout.rotation = Vector3.ZERO
	var crown := hips.transform * torso.transform * head.transform * _crown.transform
	var fall := clampf((d - 0.19) / 0.42, 0.0, 1.0)
	var roll := ease01((d - 0.61) / 0.34)
	var a := TAU * roll
	var land := ease01((d - 0.84) / 0.13)
	crown.origin.y = lerpf(crown.origin.y, 0.15, fall * fall) + 0.09 * sin(PI * fall) - 0.12 * land
	crown.origin.x += 0.28 * sin(a)
	crown.origin.z += 0.53 * fall + 0.23 * (cos(a) - 1.0)
	crown.basis = Basis(Vector3.UP, a) * Basis(Vector3.BACK, 1.45 * ease01(fall) * (1.0 - land)) * Basis(Vector3.UP, 2.0 * a)
	hips.scale = Vector3.ONE * (1.0 - 0.989 * burst)
	_crown.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * crown
	if fx != null:
		fx.visible = burst < 0.4
	var feathers: Node3D = props["feathers"]
	feathers.visible = d > 0.14
	for i in feathers.get_child_count():
		var f := feathers.get_child(i) as Node3D
		var drop := ease01((d - 0.14 - 0.008 * (i % 9)) / (0.52 + 0.02 * (i % 11)))
		var spin := i * 2.39996 + 1.43 * (1.0 - drop)
		var far := (0.5 + 0.41 * SkinProps._dice(i)) * ease01(drop * 1.72)
		f.position = Vector3(sin(spin) * far, 0.014 + 0.002 * (i % 6) + (1.24 + 0.38 * sin(i)) * (1.0 - drop), cos(spin) * far)
		f.rotation = Vector3(1.2 * sin(i + drop * 11.0) * (1.0 - drop), spin, 2.7 * (1.0 - drop))
		f.scale = Vector3.ONE * maxf(0.001, ease01(drop * 6.0))


func on_revive() -> void:
	super()
	props["feathers"].visible = false
	_recall_pose(0.0)
