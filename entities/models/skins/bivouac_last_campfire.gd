extends "res://entities/models/bivouac.gd"
## Last Campfire (Flagship), a skin for Bivouac: a camper alone with a lantern,
## then a storyteller among shadow animals, then the bear itself. For the
## animators, all there in every form:
##   _lantern      the lantern, in every form (it hangs over the left shoulder)
##   _tarp         the bedroll under the pack (form 1)
##   _cloak        the storyteller's cloak (form 2), on the torso: rotation.x lifts it
##   _shades[0..4] hare, stag, bear, wolf and owl (form 2), on the torso, in a half
##                 circle behind; each stands on its own feet: rotation.x bows it,
##                 position lets it wander, scale shrinks it away
##   _bear         the bear's back (form 3), on the torso: rotation.x lifts it, scale swells it
##   _bear_head    its head, a hood on the camper's own head (form 3): rotation.x nods
##   _bear_jaw     its lower jaw under the chin (form 3): rotation.x opens it
##   _paw_l, _paw_r its paws over the shoulders (form 3): rotation.x lifts them off

const SHADES := [114.0, 145.0, 180.0, 215.0, 246.0]
const FEET := [0.3, 0.38, 0.42, 0.38, 0.42]

var _cloak: Node3D
var _shades: Array[Node3D] = []
var _bear: Node3D
var _bear_head: Node3D
var _bear_jaw: Node3D
var _paw_l: Node3D
var _paw_r: Node3D


func _build() -> void:
	super()
	_cloak = pivot(Vector3(0, 0.7, -0.2), torso)
	for i in SHADES.size():
		_shades.append(pivot(_shade_at(i), torso))
	_bear = pivot(Vector3(0, 0.7, -0.24), torso)
	_bear_head = pivot(Vector3(0, -0.1, -0.12), head)
	_bear_jaw = pivot(Vector3(0, -0.2, -0.08), head)
	_paw_l = pivot(Vector3(0.28, 0.66, -0.26), torso)
	_paw_r = pivot(Vector3(-0.28, 0.66, -0.26), torso)
	acts_recall = true
	stride = 0.5
	step_scale = 1.07
	foot_lift = 0.085
	motion_style({
		"breath_rate": 1.42, "breath": 1.45, "sway_rate": 0.9, "sway": 1.15,
		"fidget": "sigh", "fidget_every": 8.5, "fidget_len": 2.4,
		"bounce": 0.63, "hip_roll": 1.2, "swagger": 0.56, "nod": 0.96, "crouch": 0.45, "tilt": 0.72,
		"atk_lean": 0.4, "atk_twist": 0.4, "atk_follow": 3.0,
		"cast_snap": 1.9, "cast_accent": "sway", "cast_amp": 1.1,
	})


static func _shade_at(i: int) -> Vector3:
	var a := deg_to_rad(SHADES[i])
	return Vector3(0.62 * sin(a), FEET[i], 0.52 * cos(a) - 0.12)


func _reach(arm: Node3D, target: Vector3, w: float) -> void:
	var offset := target - arm.position
	arm.quaternion = arm.quaternion.slerp(Quaternion(Vector3.DOWN, offset.normalized()), w)
	arm.scale.y = lerpf(arm.scale.y, clampf(offset.length() / 0.64, 0.57, 1.14), w)


func _warm(w: float, height: float, depth: float) -> void:
	var light := Vector3(0, height, depth)
	_lantern.position = _lantern.position.lerp(_pack.transform.affine_inverse() * light, w)
	_lantern.rotation = _lantern.rotation.lerp(-_pack.rotation, w)
	_reach(arm_l, light + Vector3(0.11, -0.09, 0), w)
	_reach(arm_r, light + Vector3(-0.12, -0.13, 0), w)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.42) if dying else 1.0
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := live * (1.0 - spell) * (1.0 - windup_blend) * (1.0 - attack_kick)
	var walk := move_blend
	var still := idle_weight() * free
	var lag := sin(gait_phase - 1.05) * walk
	var breath := sin(time * 1.37) * live
	var tell := still * maxf(0.0, sin(time * 1.95)) if form == 2 else 0.0
	var trick := flourish() * live
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	_lantern.scale = Vector3.ONE
	_lantern.position = Vector3(0.33, 0.84, 0.03)
	_mallet.rotation = Vector3(_mallet.rotation.x, 0, 0)
	_mallet.scale = Vector3.ONE * (1.0 - 0.999 * still)
	_pack.rotation = Vector3(0.08 * walk * sin(gait_phase * 2.0 - 0.7), 0, -0.16 * lag)
	torso.rotation.x += (0.19 + 0.044 * breath + 0.055 * walk) * free
	torso.rotation.z += 0.11 * cos(gait_phase) * walk * free
	head.rotation.x += 0.26 * still - 0.23 * tell - 0.48 * trick
	head.rotation.y -= 0.65 * tell
	_warm(still, 0.56 + 0.043 * breath, 0.49)
	_reach(arm_r, Vector3(-0.74, 0.85 + 0.16 * breath, 0.43), tell)
	# A long-eared hare made from two gloves, turning to listen.
	var ears := Vector3(0.17 * sin(9.0 * flourish_t()), 0.78 + 0.084 * sin(time * 8.0), 0.51)
	_reach(arm_l, ears + Vector3(0.06, 0.06, 0), trick)
	_reach(arm_r, ears - Vector3(0.055, 0.04, 0), trick)
	_cloak.rotation = Vector3(0.06 + 0.05 * breath + 0.29 * walk + 0.12 * spell, 0, 0.09 * lag)
	for i in _shades.size():
		var beat := time * 1.9 + i * 1.7
		var lean_in := maxf(tell, trick) * (0.87 + 0.13 * sin(beat))
		var at := _shade_at(i)
		at.x *= 1.0 - 0.22 * lean_in
		at.z += 0.11 * lean_in
		at.y += absf(sin(beat * 1.7)) * (0.067 * walk + 0.11 * spell)
		_shades[i].position = at
		_shades[i].scale = Vector3.ONE
		_shades[i].rotation = Vector3(0.12 * walk + 0.41 * lean_in, 0, 0.075 * sin(beat) * live)
	_bear.scale = Vector3.ONE * (1.0 + 0.058 * breath)
	_bear.rotation.x = 0.04 + 0.073 * breath + 0.19 * walk
	_bear_head.rotation = Vector3(0.093 * breath - 0.14 * spell - 0.10 * attack_kick + 0.13 * lag, 0, -0.13 * lag)
	_bear_jaw.rotation.x = _bear_head.rotation.x + 0.067 + 0.061 * breath + 0.29 * spell + 0.12 * attack_kick
	_paw_l.rotation.x = 0.065 * breath - 0.22 * spell + 0.11 * lag
	_paw_r.rotation.x = 0.065 * breath - 0.22 * spell - 0.1 * attack_kick - 0.11 * lag


func _curl(sit: float, side: float, w: float) -> void:
	hips.position = hips.position.lerp(Vector3(0.28 * side, 0.9 - 0.67 * sit + 0.196 * side, -0.23 * sit), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, -0.13 * sit, 1.48 * side), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.45 * sit, 0.57 * sit - 0.47 * side, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.44 * sit, -0.67 * sit + 0.54 * side, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 + 0.42 * side, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.19 + 0.33 * side, 0, 0.13 * side), w)
	for shade in _shades:
		shade.scale = Vector3.ONE * (1.0 - 0.999 * side * w)
	_bear_head.rotation.x += 0.34 * side * w
	_bear_jaw.rotation.x += 0.28 * side * w


func _recall_pose(w: float) -> void:
	var camp: Node3D = props["camp"]
	var embers: Node3D = props["camp/embers"]
	camp.visible = w > 0.0
	if w <= 0.0:
		return
	var t := recall_t
	var sit := ease01(t / 0.7)
	var poke := ease01((t - 0.41) / 0.36) - ease01((t - 1.19) / 0.35)
	var wide := 0.57 * ease01((t - 1.33) / 0.43) + 0.43 * ease01((t - 1.88) / 0.35) - ease01((t - 2.39) / 0.31)
	var hush := ease01((t - 2.39) / 0.34) - ease01((t - 2.97) / 0.32)
	var yawn := sin(PI * ease01((t - 2.99) / 0.79))
	var left := recall_left
	var pour := ease01((2.98 - left) / 0.42) - ease01((2.25 - left) / 0.29)
	var out := ease01((2.45 - left) / 0.31)
	var side := ease01((2.14 - left) / 0.77)
	var lift := ease01((1.5 - left) / 1.5)
	var doze := sin(t * 2.9) * side * 0.022
	_curl(sit, side, w)
	hips.scale = Vector3.ONE * (1.0 - 0.69 * lift * w)
	hips.position += Vector3(-0.15, 0.71, 0.24) * lift * w
	torso.rotation.x += (0.24 * poke - 0.2 * wide - 0.33 * yawn + 0.23 * pour + doze) * w
	head.rotation.x += (0.29 * poke - 0.51 * yawn + 0.26 * pour) * w
	head.rotation.y += (0.49 * sin(t * 3.4) * wide - 0.25 * hush) * w
	_bear_jaw.rotation.x += 0.32 * yawn * w
	for shade in _shades:
		shade.rotation.x += w * (0.42 * hush - 0.19 * wide)
	_warm(w, 0.38, 0.46)
	var set_down := ease01((t - 0.49) / 0.53) * (1.0 - side)
	var body := hips.transform * torso.transform * _pack.transform
	_lantern.position = _lantern.position.lerp(body.affine_inverse() * Vector3(0.24, 0.26, 0.84), set_down * w)
	var fire := Vector3(-0.14, 0, 0.65)
	camp.position = fire
	camp.scale = Vector3.ONE * maxf(0.001, 1.13 * w * (1.0 - ease01((1.85 - left) / 0.56)))
	embers.scale = Vector3.ONE * (1.0 + 0.16 * sin(13.0 * t) + 0.27 * wide) * (1.0 - 0.998 * out)
	_reach(arm_r, Vector3(-0.34, 0.23, 0.42), poke * w)
	var grip := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var aim := grip.affine_inverse() * (fire + Vector3(0.06 * sin(10.0 * t), 0.09 + 0.084 * sin(t * 15.0), 0)) - _mallet.position
	_mallet.quaternion = _mallet.quaternion.slerp(Quaternion(Vector3.BACK, aim.normalized()), poke * w)
	_mallet.scale = _mallet.scale.lerp(Vector3(1, 1, aim.length() / 0.53) * maxf(0.001, poke), w)
	_arm(arm_l, Vector3(-1.46, 0.96 * wide, 0.32 + 0.54 * wide), wide * w)
	_arm(arm_r, Vector3(-1.46, -0.96 * wide, -0.32 - 0.54 * wide), wide * w)
	_reach(arm_r, head.position + Vector3(-0.035, -0.08, 0.23), maxf(hush, yawn) * w)
	_reach(arm_l, Vector3(0.68, 1.14, 0.03), yawn * w)
	_reach(arm_l, Vector3(0.16, 0.69, 0.65), pour * w)
	# One of the three short wood cylinders becomes a camp mug. Two
	# team-lit beads fall from its rim, then disappear with the coals.
	var mug := camp.get_child(12) as Node3D
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.position
	mug.position = camp.transform.affine_inverse() * (palm + Vector3(-0.085, 0.045, 0.13))
	mug.scale = Vector3(3.25, 0.53, 3.25) * maxf(0.001, pour)
	mug.rotation = Vector3.ZERO
	mug.rotation.z = 1.89 * ease01((2.66 - left) / 0.27)
	var source := palm + Vector3(-0.19, 0.02, 0.14)
	var coals := (camp.transform * embers.transform).affine_inverse()
	for i in 2:
		var bead := embers.get_child(i * 2) as Node3D
		var drop := clampf((2.57 - left - i * 0.095) / 0.26, 0.0, 1.0)
		bead.position = coals * source.lerp(fire + Vector3(0, 0.04, 0), drop * drop)
		bead.scale = Vector3(1.2, 1.65, 1.2) * maxf(0.001, sin(PI * drop)) / embers.scale.x


func _death_extra(d: float) -> void:
	var sit := ease01(d / 0.29)
	var bounce := sin(PI * ease01((d - 0.29) / 0.13))
	var side := ease01((d - 0.49) / 0.4)
	var settle := ease01((d - 0.78) / 0.2)
	torso.position.y = 0.0
	_curl(sit, side, 1.0)
	hips.position.y += 0.059 * bounce
	torso.rotation.x += 0.22 * bounce
	_mallet.scale = Vector3.ONE * (1.0 - 0.999 * sit)
	_warm(1.0, 0.59 - 0.035 * sit + 0.035 * side, 0.59)
	_bear_head.rotation.x += 0.24 * settle
	_bear_jaw.rotation.x += 0.19 * settle
	_paw_l.rotation.x -= 0.31 * settle
	_paw_r.rotation.x -= 0.31 * settle
	_lantern.scale = Vector3.ONE * (1.0 - (-0.18 if form == 3 else 0.71) * settle)


func on_revive() -> void:
	super()
	props["camp"].visible = false
	hips.scale = Vector3.ONE
	_lantern.scale = Vector3.ONE
	for shade in _shades:
		shade.scale = Vector3.ONE
