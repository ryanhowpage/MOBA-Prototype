extends "res://entities/models/comet.gd"
## Wish (Flagship), a skin for Comet: a folded paper star, then half a silver
## horse on a long tail, then a white horse of starlight. He flies as Comet does,
## his feet never touch the floor. For the animators, all inside _spin and there
## in every form:
##   _neck               the neck; in form 1 the star's top point. rotation.x bows it
##   _skull              the head, on _neck (forms 2 and 3): rotation.x nods
##   _mane[0..2]         three bunches of the mane, on _neck, from the ears down
##                       (forms 2 and 3): rotation.x lifts, rotation.y swings
##   _legs[i], _shins[i] front left, front right, hind left, hind right: rotation.x
##                       swings them. Form 1: the star's four lower points sit on
##                       _legs. Form 2: front legs only, the hind ones are empty
##   _tail, _tail_bits   the paper chain (1) or the long tail (2 and 3)
##   _tow                the wish on its tag (form 1)
##   hand_l, hand_r      two small stars (1 and 2) or galaxies (3) that circle him

const HIPS: Array[Vector3] = [Vector3(0.1, -0.1, 0.19), Vector3(-0.1, -0.1, 0.19), Vector3(0.11, -0.05, -0.21), Vector3(-0.11, -0.05, -0.21)]
const KNEES: Array[Vector3] = [Vector3(0, -0.22, 0), Vector3(0, -0.22, 0), Vector3(0, -0.21, 0.04), Vector3(0, -0.21, 0.04)]
const MANES: Array[Vector3] = [Vector3(0, 0.3, 0.08), Vector3(0, 0.19, -0.02), Vector3(0, 0.08, -0.09)]

var _neck: Node3D
var _skull: Node3D
var _mane: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []


func _build() -> void:
	super()
	_neck = pivot(Vector3(0, 0.08, 0.2), _spin)
	_skull = pivot(Vector3(0, 0.29, 0.14), _neck)
	for at in MANES:
		_mane.append(pivot(at, _neck))
	for i in 4:
		var leg := pivot(HIPS[i], _spin)
		_legs.append(leg)
		_shins.append(pivot(KNEES[i], leg))
	acts_recall = true
	stride = 0.68
	step_scale = 1.35
	motion_style({
		"breath_rate": 1.8, "breath": 0.6, "sway_rate": 0.7, "sway": 0.4,
		"fidget": "pulse", "fidget_every": 6.5, "fidget_len": 2.0,
		"hip_roll": 0.1, "crouch": 0.3, "tilt": 0.3,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 4.8,
		"cast_snap": 2.0, "cast_accent": "lean", "cast_amp": 1.6,
	})


func _pose(delta: float) -> void:
	super(delta)
	_coma.visible = false
	if time <= 0.0:
		return
	var calm := idle_weight()
	var run := move_blend
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var f := flourish_t()
	var paw := flourish() * (1.0 - ease01((f - 0.67) / 0.08))
	var tap := TAU * 3.0 * clampf(f / 0.72, 0.0, 1.0)
	var shake := flourish() * ease01((f - 0.63) / 0.12) * sin(37.0 * f)
	var paper := form == 1
	var toss := sin(3.4 * time) * calm if form == 2 else 0.0
	for i in 4:
		var ripple := sin(time * 7.1 - 1.45 * i)
		_legs[i].rotation = Vector3(0.31 * ripple if paper else 0.0, 0, 0)
		_shins[i].rotation.x = 0.09
		if i == 0:
			var high := 1.36 * calm if form == 3 else 0.0
			_legs[i].rotation.z = 0.16 * high * (1.0 - paw)
			_legs[i].rotation.x -= lerpf(high, 0.74 - 0.71 * cos(tap), paw) * (0.28 if paper else 1.0)
			_shins[i].rotation.x += lerpf(1.58 * high, 1.09 - 0.98 * cos(tap - 0.95), paw)
		_legs[i].rotation.x -= (0.11 if paper else 0.46) * cast * (1.0 if i < 2 else -0.6)
	_trot(gait_phase, run * free)
	_neck.rotation = Vector3(0.25 * windup_blend - 0.3 * attack_kick - 0.2 * cast, 0.39 * shake, 0)
	_neck.rotation.x += (0.24 * sin(time * 6.7) if paper else 0.31 * toss + 0.16 * paw)
	_neck.rotation.x -= 0.27 * calm if form == 3 else 0.0
	_skull.rotation = Vector3(-0.51 * _neck.rotation.x + 0.19 * calm, 0.15 * shake, 0)
	for i in 3:
		_mane[i].rotation = Vector3(0.31 * run + 0.23 * cast + 0.24 * sin(3.4 * time - 0.67 * i) * absf(toss),
				0.49 * shake + 0.23 * sin(3.7 * time - 0.76 * i) * (run + absf(toss)), 0)
	if dying:
		return
	var still := calm * free if form == 3 else 0.0
	_spin.rotation *= 1.0 - still
	_core.rotation *= 1.0 - still
	_core.position.y = lerpf(_core.position.y, HOVER, still)
	_core.position.y += 0.09 * cos(2.0 * gait_phase) * run * free + 0.048 * cos(tap) * paw
	_core.rotation.z += 0.19 * sin(3.2 * time) * calm * free if paper else 0.0
	_tail.rotation.x += 0.08 * run * free
	for i in _tail_bits.size():
		_tail_bits[i].rotation.x += 0.13 * sin(4.4 * time - 0.61 * i) * run * free


# Diagonal pairs touch the bottom of the floating stride together.
func _trot(phase: float, weight: float) -> void:
	for i in 4:
		var a := phase + (PI if i == 1 or i == 2 else 0.0)
		var front := i < 2
		var up := maxf(0.0, sin(a))
		var swing := 0.72 * cos(a) - (0.86 if front else 0.4) * up
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, swing * (0.31 if form == 1 else 1.0), weight)
		_shins[i].rotation.x = lerpf(_shins[i].rotation.x, 0.08 + (1.57 if front else 0.67) * up, weight)


func _recall_pose(w: float) -> void:
	var star: Node3D = props["star"]
	star.visible = false
	star.scale = Vector3.ONE
	_core.scale = Vector3.ONE
	_core.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var bow := ease01(t / 0.16) * (1.0 - ease01((t - 0.29) / 0.15))
	var lap := clampf((t - 0.39) / 0.61, 0.0, 1.0)
	var angle := TAU * lap * lap * (2.5 - 1.5 * lap)
	var trot := ease01(lap / 0.14) * (1.0 - ease01((lap - 0.9) / 0.1))
	var rear := ease01((1.5 - recall_left) / 0.65)
	var leap := ease01((0.86 - recall_left) / 0.86)
	var arch := rear - 0.57 * leap
	var reach := 0.29 if form == 1 else 1.0
	var y := HOVER - 0.26 * bow + 0.076 * cos(angle * 10.0) * trot + 0.14 * rear + 1.04 * leap
	_core.position = _core.position.lerp(Vector3(0.26 * (1.0 - cos(angle)), y, 0.26 * sin(angle)), w)
	_core.rotation = Vector3(lerpf(_core.rotation.x, 0.32 * bow - 1.07 * arch, w),
			lerp_angle(_core.rotation.y, angle, w), lerpf(_core.rotation.z, -0.27 * trot, w))
	_spin.rotation *= 1.0 - w
	_neck.rotation = _neck.rotation.lerp(Vector3((0.69 * bow - 0.18 * trot + 0.24 * arch) * reach, 0.28 * trot, 0), w)
	_skull.rotation.x = lerpf(_skull.rotation.x, 0.22 * bow + 0.24 * arch, w)
	for i in 4:
		_legs[i].rotation.z *= 1.0 - w
		var foot := (-1.44 if i == 0 else 0.42) * bow
		foot += (-0.49 * rear if i < 2 else 0.95 * rear)
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, foot * reach, w)
		_shins[i].rotation.x = lerpf(_shins[i].rotation.x, 0.98 * (bow if i == 1 else 0.0) + (1.4 if i < 2 else 0.08) * arch, w)
	_trot(5.0 * angle, trot * w)
	for i in 3:
		_mane[i].rotation.x += (0.58 * trot + 0.32 * rear) * w
		_mane[i].rotation.y += (0.45 + 0.22 * sin(angle * 5.0 - i)) * trot * w
	_tail.rotation = _tail.rotation.lerp(Vector3(0.16 - 0.31 * bow + 0.72 * arch, -0.5 * trot, 0), w)
	for i in _tail_bits.size():
		_tail_bits[i].rotation.y += (0.22 + 0.09 * sin(5.0 * angle - i * 0.7)) * trot * w


func _death_extra(d: float) -> void:
	# The star falls in model space, independent of the shrinking horse.
	position.y = 0.0
	rotation.x = 0.0
	scale = Vector3.ONE
	var nod := ease01(d / 0.24)
	var fold := ease01((d - 0.16) / 0.4)
	_core.position = _core.position.lerp(Vector3(0, 0.79, 0), nod)
	_core.rotation = Vector3(0.21 * nod, 0, -0.24 * fold)
	_spin.rotation *= 1.0 - nod
	_neck.rotation.x = lerpf(_neck.rotation.x, 1.41, nod)
	_skull.rotation.x = 0.68 * nod
	for i in 4:
		var tuck := ease01((d - 0.1 - i * 0.054) / 0.19)
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, -1.49 if i < 2 else 1.38, tuck)
		_shins[i].rotation.x = lerpf(_shins[i].rotation.x, 2.39 if i < 2 else -2.24, tuck)
	for shard in _shards:
		shard.position *= 1.0 - 0.88 * fold
	_tail.rotation.y = 1.35 * fold
	for seg in _tail_bits:
		seg.rotation.y = 0.48 * fold
	_core.scale = Vector3.ONE * (1.0 - 0.989 * fold)
	_core.visible = fold < 0.99
	if fx != null:
		fx.visible = _core.visible
	var star: Node3D = props["star"]
	var fall := clampf((d - 0.394) / 0.586, 0.0, 1.0)
	var air := sin(PI * fall)
	star.visible = fall > 0.0
	star.scale = Vector3.ONE * maxf(0.01, 1.84 * ease01(fall / 0.17))
	star.position = Vector3(0.22 * sin(fall * TAU) * air, 0.81 - 0.77 * ease01(fall), 0.08 * air)
	star.rotation = Vector3(1.5 * PI * ease01(fall / 0.85), 0.47 * air, 0.52 * sin(9.0 * fall) * air)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
