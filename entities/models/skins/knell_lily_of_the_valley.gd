extends "res://entities/models/knell.gd"
## Lily Of The Valley, a skin for Knell: a flower that walks. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins/knell_lily_of_the_valley.py)
## and rest at zero turn unless the line says otherwise. Her great blossom is
## Knell's own `_bell`, the blossom of light on her shoulder is `_lantern`, and
## the dew drops at her belt are `_cords_l` and `_cords_r`.

var _petals: Array[Node3D] = []  ## The six turned-up tips of her white hood, from the left of her face (0) round the back to the right (5). Each rests with its y turn facing outward: turn x forward (up to 1.6) to fold it out and up, back (to -0.9) to close the flower.
var _blossoms: Array[Node3D] = []  ## Five small white bells on the bent stem, from the top (0) down. Each hangs from its stalk: turn x and z.
var _leaf_l: Node3D  ## The long leaf at her left hip: turn z to lift it out (positive), x to swing.
var _leaf_l_low: Node3D  ## Its lower half.
var _leaf_r: Node3D  ## The long leaf at her right hip: turn z to lift it out (negative), x to swing.
var _leaf_r_low: Node3D  ## Its lower half.
var _leaf_back: Node3D  ## The leaf down her back: turn x to lift it (positive), z to swing.
var _leaf_back_low: Node3D  ## Its lower half.

const PETAL_AT := [58.0, 104.0, 150.0, 210.0, 256.0, 302.0]
## Where the small blossoms hang, in the staff's space.
const STALK_AT := [Vector3(0, 1.395, 0.215), Vector3(0.05, 1.33, 0.02), Vector3(-0.05, 1.19, 0.03), Vector3(0.05, 1.05, 0.03), Vector3(-0.05, 0.90, 0.035)]


func _build() -> void:
	super()
	for i in 6:
		var a := deg_to_rad(PETAL_AT[i])
		var p := pivot(Vector3(sin(a) * 0.205, -0.03, cos(a) * 0.205 - 0.03), head)
		p.rotation.y = a
		_petals.append(p)
	for i in 5:
		_blossoms.append(pivot(STALK_AT[i], _staff))
	_leaf_l = pivot(Vector3(0.17, 0.12, 0), hips)
	_leaf_l_low = pivot(Vector3(0.10, -0.40, 0), _leaf_l)
	_leaf_r = pivot(Vector3(-0.17, 0.12, 0), hips)
	_leaf_r_low = pivot(Vector3(-0.10, -0.40, 0), _leaf_r)
	_leaf_back = pivot(Vector3(0, 0.12, -0.14), hips)
	_leaf_back_low = pivot(Vector3(0, -0.40, -0.10), _leaf_back)
	acts_recall = true
	step_scale = 0.87


const FLOWERS := ["ring/b1", "ring/b2", "ring/b3", "ring/b4", "ring/b5", "ring/b6"]
const PISTIL := Vector3(0, -0.12, 0)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_clapper.position = PISTIL
	_clapper.scale = Vector3.ONE
	if dying:
		return
	var run := minf(stride_scale, 1.0)
	var calm := 0.0 if stunned else 1.0 - maxf(maxf(cast_env(), _ring_w), maxf(ease01(windup_blend), ease01(attack_kick / 0.42)))
	var rest := idle_weight() * calm
	var lag := gait_wave(-0.75)
	var breath := sin(time * 1.7)
	var f := flourish_t()
	var listen := flourish() * smoothstep(0.33, 0.62, f) * calm
	var catch := _note(f, 0.49, 0.12, 0.17) * flourish()
	# Both hands rest on the stem until the left palm opens for the drop.
	torso.rotation.x += (0.26 + 0.04 * breath) * rest + 0.06 * run * calm
	torso.rotation.z += 0.11 * rest + 0.06 * lag * calm
	head.rotation = head.rotation.lerp(Vector3(0.14 - 0.38 * listen, -0.32 + 0.63 * listen, -0.18 - 0.35 * listen), rest)
	_arm(arm_r, Vector3(-0.64 + 0.05 * breath, 0.19, 0.11), rest)
	_arm(arm_l, Vector3(-0.96, -0.64, -0.15), rest)
	_arm(arm_l, Vector3(-1.96 + 0.24 * catch, 0.17, 0.36), listen)
	hand_l.rotation.z += 1.09 * listen
	if calm > 0.0:
		var sway := 0.12 * breath - 0.43 * gait_wave(-1.1) + 0.18 * catch
		var saved := _shaft
		var song := _chime
		var base := _base_y
		_hold(Vector3.ZERO, sway, 0.12 * lag, -0.61 * sway, 0.0, 0.0, 1.0)
		var foot := Vector3(-0.18, 0, 0.54)
		var wrist := _wrist() * GRIP
		var upright := Basis(Quaternion(Vector3.UP, (wrist - foot).normalized())) * Basis(Vector3.UP, CROOK_YAW)
		_shaft = saved.orthonormalized().slerp(_shaft.slerp(upright, idle_weight()), calm)
		_chime = song.lerp(_chime, calm)
		_base_y = lerpf(base, _base_y, calm)
		_set_stem()
		_second_hand(rest * (1.0 - listen))
	var ring := minf(1.0, attack_kick + _ring_w + cast_env())
	for i in 6:
		_petals[i].rotation.x = 0.16 * sin(time * 1.7 - i * 0.49) + 0.53 * listen + 0.23 * ring - 0.1 * run
	for i in 5:
		var wave := sin(time * 2.66 - 0.85 * i)
		_blossoms[i].rotation = Vector3(0.25 * wave + 0.44 * gait_wave(-0.67 * i),
			0, 0.16 * cos(time * 1.7 - i) + 0.53 * ring * sin(time * 11.0 - i * 0.8))
	var wrap := 0.075 * breath - 0.06 * rest
	_leaf_l.rotation = Vector3(0.17 * run + 0.18 * lag, 0, 0.07 + wrap)
	_leaf_r.rotation = Vector3(0.17 * run - 0.18 * lag, 0, -0.07 - wrap)
	_leaf_back.rotation = Vector3(0.07 + 0.32 * run + 0.07 * breath, 0, 0.13 * lag)
	_leaf_l_low.rotation = Vector3(0.16 * gait_wave(-1.4), 0, 0.07 * breath)
	_leaf_r_low.rotation = Vector3(-0.16 * gait_wave(-1.4), 0, -0.07 * breath)
	_leaf_back_low.rotation = Vector3(0.09 * run + 0.07 * breath, 0, 0.16 * lag)
	if f > 0.0 and flourish() > 0.0:
		_dew(f, flourish() * calm)


func _note(t: float, at: float, lead: float, tail: float) -> float:
	return smoothstep(at - lead, at, t) * (1.0 - smoothstep(at, at + tail, t))


func _set_stem() -> void:
	var wrist := _wrist()
	var at := wrist * GRIP
	var slide := STAFF_FOOT - (at.y - _base_y) / maxf(0.15, _shaft.y.y)
	_grip.transform = wrist.affine_inverse() * Transform3D(_shaft, at)
	_staff.transform = wrist.affine_inverse() * Transform3D(_shaft, at + _shaft.y * slide)
	_plumb(_shaft, _chime.x, _chime.y, _chime.z)


# The second grip slides along the stem to meet the bent sleeve's reach.
func _second_hand(w: float) -> void:
	if w <= 0.0 or sculpted == null:
		return
	var chest := hips.transform * torso.transform
	var axis := chest.basis.inverse() * _shaft.y
	var at := chest.affine_inverse() * (_wrist() * GRIP) - arm_l.position
	var nearest := at - axis * at.dot(axis)
	var original := arm_l.basis
	for i in 3:
		var palm := chest.affine_inverse() * (sculpted.drawn(hand_l) * GRIP) - arm_l.position
		var target := nearest - axis * sqrt(maxf(0.0, palm.length_squared() - nearest.length_squared()))
		arm_l.basis = Basis(Quaternion(palm.normalized(), target.normalized())) * arm_l.basis
	arm_l.basis = original.orthonormalized().slerp(arm_l.basis.orthonormalized(), w)


func _dew(f: float, w: float) -> void:
	var bead := smoothstep(0.12, 0.27, f) * (1.0 - smoothstep(0.71, 0.87, f)) * w
	var staff := _wrist() * _staff.transform
	var bell := staff * _bell.transform
	var palm := sculpted.drawn(hand_l) if sculpted != null else hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var drop := staff * Vector3(0.035, lerpf(1.04, 0.31, smoothstep(0.22, 0.48, f)), 0)
	drop = drop.lerp(palm * Vector3(0, -0.09, 0.065), smoothstep(0.39, 0.53, f))
	_clapper.scale.y = 1.0 - 0.84 * bead
	_clapper.position = PISTIL.lerp(bell.affine_inverse() * drop + Vector3.UP * 0.052, bead)
	_ring_mat.emission_energy_multiplier += 4.2 * _note(f, 0.55, 0.07, 0.23) * w


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("ring"):
		return
	var garden: Node3D = props["ring"]
	var t := recall_t
	var finish := 1.0 - smoothstep(0.08, 1.07, recall_left)
	var chorus := _note(recall_left, 1.17, 0.59, 0.32)
	var interval := maxf(0.36, (t + recall_left - 2.25) / 6.0)
	var count := clampf((t - 0.68) / interval, 0.0, 6.0)
	var phase := count - floorf(count)
	var strike := _note(phase, 0.31, 0.3, 0.36)
	var turn := floorf(count) + smoothstep(0.48, 1.0, phase)
	var angle := TAU * turn / 6.0
	garden.visible = w > 0.0 and finish < 0.999
	hips.visible = finish * w < 0.98
	if fx != null:
		fx.visible = hips.visible
	for i in 6:
		var flower: Node3D = props[FLOWERS[i]]
		var grow := smoothstep(0.05 * i, 0.44 + 0.06 * i, t)
		var elapsed := count - i - 0.31
		var answer := sin(9.0 * elapsed) * _note(elapsed, 0.17, 0.22, 0.84)
		var size := w * grow * (1.0 - finish)
		flower.scale = Vector3.ONE * (maxf(0.001, size) if garden.visible else 1.0)
		flower.rotation = Vector3((0.53 * answer + 0.34 * chorus - 0.55 * finish) * w, TAU * i / 6.0,
			(0.09 * sin(t * 3.0 - i) + 0.36 * chorus * sin(12.0 * recall_left)) * w)
	hips.scale = Vector3.ONE
	if w <= 0.0:
		return
	hips.rotation = hips.rotation.lerp(Vector3(0, wrapf(angle, -PI, PI), 0), w)
	hips.position.y -= (0.068 * strike + 0.73 * finish) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.11 + 0.18 * strike + 0.65 * finish, 0.1, 0.05), w)
	head.rotation = head.rotation.lerp(Vector3(0.31 * strike - 0.35 * chorus + 0.54 * finish, -0.14, 0), w)
	_arm(arm_r, Vector3(-0.71 - 0.17 * strike, 0.32, 0.10), w)
	_arm(arm_l, Vector3(-0.85, -0.23, 0.55 + 0.73 * chorus - 0.67 * finish), w)
	var target := Basis(Vector3.UP, angle) * Vector3(0, 0.55 - 0.17 * strike, 0.635)
	var grip := _wrist() * GRIP
	var aim := Basis(Quaternion(Vector3.UP, (grip - target).normalized())) * Basis(Vector3.UP, angle + CROOK_YAW)
	_shaft = _shaft.orthonormalized().slerp(aim, w * (1.0 - finish))
	_base_y = lerpf(_base_y, target.y * (1.0 - finish), w)
	_chime = _chime.lerp(Vector3(0.36 * strike, 0.44 * chorus, -0.55 * strike), w)
	_set_stem()
	for petal in _petals:
		petal.rotation.x = lerpf(petal.rotation.x, 0.38 * chorus - 0.88 * finish, w)
	_ring_mat.emission_energy_multiplier += (3.0 * strike + 5.0 * chorus) * w
	hips.scale = Vector3.ONE * (1.0 - 0.96 * finish * w)


func _death_extra(d: float) -> void:
	rotation.x *= 0.54
	super(d)
	var fold := smoothstep(0.12, 0.78, d)
	var settle := smoothstep(0.34, 0.70, d)
	var chime := _note(d, 0.72, 0.065, 0.19)
	# Lower the great blossom beside her knees. Keep the far end on the ground.
	var root := transform * _wrist()
	var shaft := root * _staff.transform
	var lie := Basis(Vector3.UP, -0.26) * Basis(Vector3.BACK, 1.415)
	var flower := Vector3(-0.88, 0.45 + 0.045 * chime, 0.83)
	var landed := Transform3D(lie, flower - lie * CROOK)
	shaft.basis = shaft.basis.orthonormalized()
	_staff.transform = root.affine_inverse() * shaft.interpolate_with(landed, settle)
	var bend := _bell.basis.orthonormalized()
	_bell.basis = bend.slerp(lie.inverse() * Basis(Vector3.BACK, 0.23 * chime), settle)
	_clapper.rotation.x = lerpf(_clapper.rotation.x, -0.54 * chime, settle)
	_ring_mat.emission_energy_multiplier += 3.9 * chime
	for i in 6:
		_petals[i].rotation.x = -0.83 * smoothstep(0.24 + 0.026 * i, 0.76 + 0.026 * i, d)
	for i in 5:
		_blossoms[i].rotation = Vector3(0.27 * chime, 0, -1.13 * fold + 0.29 * chime)
	_leaf_l.rotation = Vector3(0.36 * fold, 0, 0.38 * fold)
	_leaf_r.rotation = Vector3(0.36 * fold, 0, -0.38 * fold)
	_leaf_back.rotation = Vector3(0.39 * fold, 0, 0)
	_leaf_l_low.rotation = Vector3(0.46 * fold, 0, -0.51 * fold)
	_leaf_r_low.rotation = Vector3(0.46 * fold, 0, 0.51 * fold)
	_leaf_back_low.rotation = Vector3(0.17 * fold, 0, 0)


func on_revive() -> void:
	_blend_start = -1.0
	super()
	_recall_pose(0.0)
