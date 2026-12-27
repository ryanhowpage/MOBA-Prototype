extends "res://entities/models/roche.gd"
## Tides Of Time, a skin for Roche: a moon on a string, water that lifts and
## circles them, then a gown made of ocean under a broken moon ring. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _moon: Node3D  ## Form 1 and 2: the string and the stone moon that floats on it. Stands upright on the left wrist; rotate to sway it.
var _tide_a: Node3D  ## Form 2 and 3: a long curl of water that circles the waist. Turns about Y.
var _tide_b: Node3D  ## Form 2 and 3: another, chest high, the other way round.
var _gown: Node3D  ## Every form: the skirt, belt to floor. Swings about X and Z.
var _train: Node3D  ## Form 3: the back of it, hanging from the shoulders. Swings about X and Z.
var _train_end: Node3D  ## Its lower half, a child of _train.
var _halo: Node3D  ## Form 3: the broken moon ring behind the head. Turns about Z.
var _halo_bits: Array[Node3D] = []  ## Form 3: five loose stones in the gap of that ring.
var _crest_l: Node3D  ## Form 3: the wave that breaks over each shoulder.
var _crest_r: Node3D


func _build() -> void:
	super()
	_moon = pivot(Vector3(0, 0.05, 0), hand_l)
	_tide_a = pivot(Vector3(0, 1.0, 0))
	_tide_b = pivot(Vector3(0, 1.3, 0))
	_gown = pivot(Vector3(0, 0.14, 0), hips)
	_train = pivot(Vector3(0, 0.6, -0.15), torso)
	_train_end = pivot(Vector3(0, -0.56, -0.1), _train)
	_halo = pivot(Vector3(0, 0.08, -0.2), head)
	for i in 5:
		var a := deg_to_rad(28.0 + 15.0 * i)
		_halo_bits.append(pivot(Vector3(sin(a) * 0.37, cos(a) * 0.37, 0), _halo))
	_crest_l = pivot(Vector3(0.17, 0.62, -0.03), torso)
	_crest_r = pivot(Vector3(-0.17, 0.62, -0.03), torso)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	var turn := TAU * ease01(cast_t()) * float(cast_pulse > 0.0)
	var lag := sin(gait_phase - 0.7) * move_blend
	# The string always pulls straight up, whatever the arm does.
	var up := Basis.IDENTITY
	var n: Node3D = hand_l
	while n != self and n != null:
		up = n.basis.orthonormalized() * up
		n = n.get_parent_node_3d()
	_moon.basis = up.inverse() * Basis.from_euler(Vector3(-0.2 * move_blend + 0.06 * sin(time * 0.9) - 0.15 * spell, 0, 0.05 * sin(time * 0.7) + 0.08 * lag) * live + Vector3(1.5, 0, 0) * (1.0 - live))
	_tide_a.rotation = Vector3(0.10 * sin(time * 0.8), time * 0.9 + turn, 0.12)
	_tide_b.rotation = Vector3(0.10, -time * 0.7 - turn, 0.1 * sin(time * 0.6) - 0.12)
	_tide_a.position.y = 1.0 + 0.05 * sin(time * 1.4) + 0.12 * spell - 0.8 * (1.0 - live)
	_tide_b.position.y = 1.3 + 0.05 * sin(time * 1.4 + 2.0) + 0.12 * spell - 1.1 * (1.0 - live)
	_gown.rotation = Vector3(0.05 * move_blend, 0, 0.04 * lag + 0.02 * sin(time * 0.9))
	_train.rotation = Vector3(0.06 + 0.35 * move_blend + 0.05 * sin(time * 1.1) + 0.15 * spell, 0, 0.05 * lag)
	_train_end.rotation = Vector3(0.10 * sin(time * 1.1 - 0.9) + 0.22 * move_blend, 0, 0.05 * sin(time * 0.8))
	_halo.rotation.z = 0.10 * sin(time * 0.5) + turn
	for i in 5:
		_halo_bits[i].rotation = Vector3(time * (0.5 + 0.1 * i), time * 0.4 + i, 0)
	_crest_l.rotation = Vector3(0, 0, 0.05 * sin(time * 1.3) + 0.2 * spell)
	_crest_r.rotation = Vector3(0, 0, -0.05 * sin(time * 1.3 + 0.8) - 0.2 * spell)
	hips.visible = true
	hips.scale = Vector3.ONE
	_ring.visible = true
	_tide_a.visible = true
	_tide_b.visible = true
	_tide_a.scale = Vector3.ONE
	_tide_b.scale = Vector3.ONE
	_tide_a.position.z = 0.0
	_tide_b.position.z = 0.0
	if fx != null:
		fx.visible = true
	var gather := flourish() if not dying else 0.0
	if dying:
		_stones_in_hand(0.0)
		return
	var free := 1.0 - ease01(4.0 * maxf(cast_pulse, maxf(windup_blend, attack_kick)))
	var surge := fmod(time, 1.64)
	var glide := ease01(surge / 0.58) - ease01((surge - 0.93) / 0.71)
	var swell := sin(time * 2.06)
	var sail := move_blend * glide
	var sea := sin(time * TAU / 12.0)
	hips.position = hips.position.lerp(Vector3(0, 1.03 + 0.095 * swell + 0.13 * sail, 0.29 * sail - 0.12 * move_blend), free)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, free)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.11 + 0.32 * sail, 0, 0.04), free)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.28 + 0.24 * sail, 0, -0.05), free)
	leg_l.position.y *= 1.0 - free
	leg_r.position.y *= 1.0 - free
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * sail, 0.11 * swell, 0.07 * sin(time * 1.29)), free)
	_arm(arm_l, Vector3(-0.52, 0, 0.67 - 0.12 * swell), free)
	_arm(arm_r, Vector3(-0.29, 0, -0.51 - 0.16 * swell), free)
	_arm(arm_l, Vector3(-1.26, -0.23, -0.12), gather)
	_arm(arm_r, Vector3(-1.26, 0.23, 0.12), gather)
	head.rotation.x += 0.39 * gather
	var roll := sin(time * 3.83 - 0.95) * move_blend
	_gown.rotation.x += (0.26 * sail + 0.08 * roll) * free
	_gown.rotation.z += 0.095 * sin(time * 2.06 - 0.82) * free
	_gown.scale = Vector3.ONE * (1.0 + 0.12 * sea * free if form == 3 else 1.0)
	_train_end.rotation.x += 0.18 * roll * free
	_tide_a.position.z = -0.27 * sail
	_tide_b.position.z = -0.16 * sail
	_tide_a.position.y += free * (0.09 * swell + 0.11 * sea)
	_tide_b.position.y -= free * 0.1 * sea
	_stones_in_hand(gather)
	_float_moon(Vector3(-0.3 * sail, 0, lerpf(-0.47 * sin(2.18 * time), -1.02, gather)), free)


func _float_moon(angles: Vector3, w: float) -> void:
	var wrist := hips.basis * torso.basis * arm_l.basis * hand_l.basis
	var target := wrist.orthonormalized().inverse() * Basis.from_euler(angles)
	_moon.basis = _moon.basis.orthonormalized().slerp(target.orthonormalized(), w).orthonormalized()


func _stones_in_hand(w: float) -> void:
	var stones: Node3D = props["stones"]
	stones.visible = w > 0.0
	stones.scale = Vector3.ONE
	var meet := ease01((flourish_t() - 0.12) / 0.31) - ease01((flourish_t() - 0.57) / 0.28)
	for i in stones.get_child_count():
		var stone := stones.get_child(i) as Node3D
		if not stone.has_meta(&"shore"):
			stone.set_meta(&"shore", stone.transform)
		stone.transform = stone.get_meta(&"shore")
		stone.visible = w <= 0.0 or i < 2
		if i < 2 and w > 0.0:
			var side := 1.0 if i == 0 else -1.0
			var palm := arm_l.transform * hand_l.position if i == 0 else arm_r.transform * hand_r.position
			palm.x = lerpf(palm.x, 0.108 * side, meet)
			stone.position = hips.transform * torso.transform * (palm + Vector3(0, 0.1, 0.12))
			stone.rotation.z += side * (1.0 - meet)
			stone.scale = Vector3.ONE * maxf(0.01, 1.22 * w)


func _recall_pose(w: float) -> void:
	var tide: Node3D = props["tide"]
	var low: Node3D = props["tide/low"]
	var high: Node3D = props["tide/high"]
	tide.visible = w > 0.0
	tide.scale = Vector3.ONE
	tide.position = Vector3.ZERO
	low.scale = Vector3.ONE
	high.scale = Vector3.ONE
	high.visible = true
	low.rotation.y = 0.0
	high.rotation.y = 0.0
	if w <= 0.0:
		return
	var lift := ease01(recall_t / 0.94)
	var t := recall_t / maxf(0.1, recall_left + recall_t - 1.5)
	var flood := ease01((t - 0.09) / 0.42)
	var back := ease01((t - 0.4) / 0.36)
	var sail := ease01((1.5 - recall_left) / 1.5)
	var trail := ease01((1.45 - recall_left) / 0.86)
	var height := 0.87 * sail
	var swell := sin(time * 3.12) * 0.05
	var radius := maxf(0.01, ease01(recall_t / 1.42) * w)
	tide.scale = Vector3(radius, 1, radius)
	tide.position.y = height * w
	high.scale.y = maxf(0.01, (1.5 + swell - 0.43 * back) * flood * w)
	high.rotation.y = -0.46 - 0.69 * recall_t
	low.rotation.y = 0.37 * recall_t
	hips.position = hips.position.lerp(Vector3(0, 1.03 - 0.39 * back + height + swell, 0), w)
	hips.rotation.x = -1.41 * back * w
	hips.rotation.y = lerp_angle(hips.rotation.y, -0.28 * lift + 1.65 * back + 0.37 * sail, w)
	torso.rotation = torso.rotation.lerp(Vector3(0, 0, 0.09 * back), w)
	head.rotation = head.rotation.lerp(Vector3(-0.35 * lift + 0.56 * back, 0.4 * lift, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.05, 0, 0.08), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.07, 0, -0.08), w)
	_arm(arm_l, Vector3(-1.68 * lift + 1.49 * back, 0, 0.49 + 0.77 * back), w)
	_arm(arm_r, Vector3(-0.4 * lift + 0.56 * back + 0.54 * trail, 0, -0.6 - 0.78 * back + 0.89 * trail), w)
	_gown.rotation = _gown.rotation.lerp(Vector3(0, 0, 0.09 * swell), w)
	_train.rotation.x = lerpf(_train.rotation.x, -0.09, w)
	_halo.rotation.z += 1.07 * lift * w
	_tide_a.position.y = lerpf(_tide_a.position.y, 0.58 + height, back * w)
	_tide_b.position.y = lerpf(_tide_b.position.y, 0.71 + height, back * w)
	_float_moon(Vector3(-0.5 * back, 0, -0.48 * lift), w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	var drop := ease01(d / 0.34)
	var wash := ease01((d - 0.18) / 0.56)
	var settle := ease01((d - 0.4) / 0.4)
	hips.position = Vector3(0, 1.0 - 0.96 * drop, 0)
	hips.scale = Vector3(1.0 + 0.29 * drop, 1.0 - 0.97 * drop, 1.0 + 0.29 * drop)
	hips.visible = drop < 0.995
	_ring.visible = false
	if fx != null:
		fx.visible = hips.visible
	_gown.scale = Vector3.ONE * (1.0 + 1.16 * drop)
	_tide_a.visible = wash < 0.86
	_tide_b.visible = wash < 0.75
	_tide_a.position.y = 1.0 - 0.96 * drop
	_tide_b.position.y = 1.3 - 1.25 * drop
	_tide_a.scale = Vector3(1.0 + 0.45 * wash, 1.0 - 0.97 * drop, 1.0 + 0.45 * wash)
	_tide_b.scale = _tide_a.scale
	var tide: Node3D = props["tide"]
	var high: Node3D = props["tide/high"]
	var stones: Node3D = props["stones"]
	tide.visible = wash > 0.0 and wash < 1.0
	high.visible = false
	tide.scale = Vector3.ONE * (0.24 + 0.98 * wash)
	tide.position.y = -0.06 * ease01((wash - 0.77) / 0.23)
	stones.visible = d > 0.22
	stones.scale = Vector3.ONE * maxf(0.01, ease01((d - 0.22) / 0.24) + 0.13 * sin(PI * settle))
	var rock := stones.get_child(0) as Node3D
	rock.rotation.z += sin(39.0 * d) * (1.0 - ease01((d - 0.58) / 0.4)) * 0.91


func on_revive() -> void:
	super()
	_recall_pose(0.0)
