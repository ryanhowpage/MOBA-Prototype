extends "res://entities/models/mirage.gd"
## Desert Fox, a skin for Mirage: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ear_l: Node3D  ## The fox mask's tall ears, at their roots.
var _ear_r: Node3D
var _tail: Node3D  ## The big tail, at the small of the back.
var _tail_mid: Node3D  ## Its bend.
var _tail_tip: Node3D  ## The bend back up.
var _tail_end: Node3D  ## The cream end.
var _skirt_top: Node3D  ## The skirt's three layers, on the robe's own pivot (_robe): rust, cream, turquoise.
var _skirt_mid: Node3D
var _skirt_low: Node3D
var _head_veil: Node3D  ## The short veil under the ears, down the back of the head.
var _veil: Node3D  ## The long turquoise veil down the back.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.095, 0.245, -0.02), head)
	_ear_r = pivot(Vector3(-0.095, 0.245, -0.02), head)
	_tail = pivot(Vector3(-0.02, 0.02, -0.17), hips)
	_tail_mid = pivot(Vector3(-0.24, -0.27, -0.3), _tail)
	_tail_tip = pivot(Vector3(-0.27, 0.16, -0.04), _tail_mid)
	_tail_end = pivot(Vector3(-0.1, 0.24, 0), _tail_tip)
	_skirt_top = pivot(Vector3(0, 0.1, 0), _robe)
	_skirt_mid = pivot(Vector3(0, -0.12, 0), _robe)
	_skirt_low = pivot(Vector3(0, -0.32, 0), _robe)
	_head_veil = pivot(Vector3(0, 0.12, -0.12), head)
	_veil = pivot(Vector3(0, 0.7, -0.15), torso)
	acts_recall = true
	stride = 0.47
	foot_lift = 0.115
	lean = 0.085
	motion_style({
		"breath_rate": 2.1, "breath": 0.86, "sway_rate": 1.25, "sway": 0.85,
		"fidget": "tilt", "fidget_every": 7.5, "fidget_len": 2.4,
		"bounce": 0.64, "hip_roll": 1.1, "swagger": 1.0, "nod": -0.2,
		"atk_lean": 0.25, "atk_twist": -0.3, "atk_recoil": 0.1, "atk_follow": 3.2,
		"cast_snap": 2.2, "cast_accent": "lean", "cast_amp": 1.1,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		for g in _decoys:
			g.visible = true
			g.rotation = Vector3.ZERO
	super(delta)
	if time <= 0.0:
		return
	var live := 0.0 if dying else 1.0
	var walk := move_blend * live
	var quiet := idle_weight() * (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env()) * live
	var u := flourish_t()
	var fl := flourish() * live
	# The left image does the sideways dip first. She notices, then follows.
	var tease := sin(PI * ease01((u - 0.01) / 0.49)) * fl
	var answer := sin(PI * ease01((u - 0.28) / 0.63)) * fl
	_decoys[0].rotation.z = 0.36 * tease
	_decoys[0].position.y += 0.15 * tease
	_decoy_mats[0].albedo_color.a += 0.4 * tease
	hips.position.x += 0.085 * quiet - 0.14 * answer
	leg_l.rotation.z -= 0.085 * quiet - 0.14 * answer
	leg_r.rotation.z -= 0.085 * quiet - 0.14 * answer
	torso.rotation.z += 0.1 * quiet + 0.33 * answer
	torso.rotation.y += 0.23 * quiet - 0.5 * answer
	head.rotation.y += 0.83 * tease - 0.24 * quiet
	head.rotation.z += 0.19 * answer - 0.08 * quiet
	arm_r.rotation.z -= 0.37 * quiet + 0.72 * answer
	arm_l.rotation.z += 0.28 * answer
	arm_l.rotation.x -= 0.21 * walk * (1.0 - cast_env()) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var twitch := pow(maxf(0.0, sin(time * 3.1)), 8.0) * live
	var listen := pow(maxf(0.0, sin(time * 2.7 - 1.1)), 6.0) * live
	var flick := (cast_env() + attack_kick) * live
	_ear_l.rotation = Vector3(-0.22 * walk - 0.38 * flick, 0.54 * twitch, -0.48 * twitch - 0.39 * tease)
	_ear_r.rotation = Vector3(-0.29 * walk - 0.3 * flick, -0.61 * listen, 0.48 * listen + 0.48 * answer)
	var wave := gait_wave(-0.64) * live
	var late := gait_wave(-1.3) * live
	var drift := sin(2.1 * time) * live
	# Bring the brush down around the boots, then unfurl it along the tracks.
	_tail.rotation = Vector3(-0.23 * quiet, 0.83 * quiet + 0.12 * drift - 0.69 * walk + 0.58 * wave - 0.4 * flick, 0.06 * quiet)
	_tail_mid.rotation = Vector3(0, 0.28 * quiet + 0.39 * late, 1.16 * quiet + 0.42 * walk)
	_tail_tip.rotation = Vector3(0.18 * drift, 0.61 * quiet + 0.24 * late, 0.65 * quiet + 0.25 * wave)
	_tail_end.rotation = Vector3(0.33 * drift, 0.4 * late, -0.28 * answer)
	_veil.rotation = Vector3(0.23 + 0.49 * walk + 0.37 * flick, 0.3 * late, 0.17 * drift + 0.24 * wave)
	_head_veil.rotation = Vector3(0.16 + 0.45 * walk + 0.26 * flick, 0.26 * wave, 0.13 * drift)
	_skirt_top.rotation = Vector3(0.08 * walk, 0.16 * wave, 0.14 * answer)
	_skirt_mid.rotation = Vector3(0.14 * walk, 0.23 * late, -0.09 * wave)
	_skirt_low.rotation = Vector3(0.18 * walk, 0.31 * late, -0.14 * late)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var veil: Node3D = props["veil"]
	veil.visible = false
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		veil.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var phase := clampf((t - 0.65) / maxf(0.1, t + recall_left - 1.85), 0.0, 1.0)
	var bow := sin(PI * ease01(t / 1.17))
	var first := ease01(phase / 0.29)
	var second := ease01((phase - 0.54) / 0.34)
	var last := ease01((1.2 - recall_left) / 0.87)
	var dip := sin(PI * ease01((phase - 0.18) / 0.33))
	var swap := ease01((phase - 0.25) / 0.19)
	var vanish := ease01((0.91 - recall_left) / 0.82) * w
	var sweep := first - second + last
	var gust := sin(PI * first) + sin(PI * second) + sin(PI * last)
	var crouch := 0.52 * bow + 0.95 * dip + 0.26 * gust
	var offset := -0.34 * ease01(t / 0.7) + 0.69 * swap - 0.35 * last
	hips.position.x = lerpf(hips.position.x, offset, w)
	hips.position.y = lerpf(hips.position.y, cos(crouch) + 0.08 * sin(crouch) + 0.13 * sin(PI * ease01((phase - 0.4) / 0.16)), w)
	hips.position.y -= 2.38 * vanish
	hips.rotation.y = lerpf(hips.rotation.y, -0.47 + 1.03 * sweep, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-crouch, 0, 0.16 * bow), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(crouch, 0, -0.16 * bow), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.69 * bow + 0.54 * dip, 0.46 - sweep, 0.19 * sin(t * 3.2)), w)
	head.rotation = head.rotation.lerp(Vector3(0.38 * bow - 0.35 * dip, 0.49 - sweep, -0.26 * gust), w)
	_arm(arm_l, Vector3(-0.58, 0, 0.86 + 0.56 * gust), w)
	_arm(arm_r, Vector3(-0.24, 0, -0.91 - 0.66 * gust), w)
	_tail.rotation = _tail.rotation.lerp(Vector3(0.15 + 0.17 * gust, 0.55 + 3.39 * sweep, -0.24), w)
	_tail_mid.rotation = _tail_mid.rotation.lerp(Vector3(0, 0.34 * gust, 0.24 * gust), w)
	_tail_tip.rotation = _tail_tip.rotation.lerp(Vector3(0.27 * gust, -0.26, -0.29 * gust), w)
	_veil.rotation.z += w * 0.55 * (sweep - 0.5)
	_ear_l.rotation.z -= 0.45 * dip * w
	_ear_r.rotation.z += 0.54 * dip * w
	for i in 2:
		var g := _decoys[i]
		var close := ease01(t / 1.1) * w
		g.position = g.position.lerp(Vector3(offset, 0, -0.1), close)
		_decoy_mats[i].albedo_color.a *= 1.0 - close
		g.visible = close < 0.99
	var cloud := (sin(PI * first) + sin(PI * second) + ease01((1.2 - recall_left) / 0.44) * (1.0 - ease01((0.65 - recall_left) / 0.51))) * w
	veil.visible = cloud > 0.001
	veil.scale = Vector3(0.7 + 0.46 * cloud, maxf(0.001, 1.62 * cloud), 0.88)
	veil.rotation.y = (0.5 - sweep) * 1.13
	hips.visible = vanish < 0.97
	if fx != null:
		fx.visible = vanish < 0.24


func _death_extra(d: float) -> void:
	var spin := ease01(d / 0.59)
	var curl := ease01((d - 0.39) / 0.32)
	var tuck := ease01((d - 0.53) / 0.22)
	var bury := ease01((d - 0.72) / 0.25)
	var sand: Node3D = props["sand"]
	sand.visible = bury > 0.001
	sand.scale = Vector3.ONE * maxf(0.001, 1.18 * bury)
	hips.rotation = Vector3(0, 2.0 * TAU * spin, -0.96 * curl)
	hips.position = Vector3(-0.29 * curl, 1.0 - 0.75 * curl - 0.43 * bury, -0.08 * curl)
	hips.scale = Vector3.ONE * (1.0 - 0.34 * curl - 0.47 * bury)
	leg_l.rotation = Vector3(-1.32 * curl, 0, 0.12 * curl)
	leg_r.rotation = Vector3(-1.48 * curl, 0, -0.12 * curl)
	torso.rotation = Vector3(1.17 * curl, -0.55 * curl, 0.18 * sin(PI * spin))
	head.rotation = Vector3(0.67 * curl, -0.64 * curl, 0.12 * curl)
	_arm(arm_l, Vector3(-0.94, 0, 1.19 - 1.34 * curl), ease01(d / 0.18))
	_arm(arm_r, Vector3(-0.88, 0, -1.14 + 1.31 * curl), ease01(d / 0.18))
	# Lay the brush along the curled cheek. Aim each segment in hip space
	# so a turn of the root does not double the bend of the next joint.
	var sweep := sin(PI * spin)
	var root := Basis.from_euler(Vector3(0.47 * sweep, -0.8 * sweep, 0))
	var first := Basis(Quaternion(_tail_mid.position.normalized(), Vector3(-0.37, 0.09, 0.29).normalized()))
	var middle := Basis(Quaternion(_tail_tip.position.normalized(), Vector3(-0.12, 0.15, 0.26).normalized()))
	var end := Basis(Quaternion(_tail_end.position.normalized(), Vector3(0.12, 0.035, 0.22).normalized()))
	_tail.basis = root.slerp(first, tuck)
	_tail_mid.basis = Basis.IDENTITY.slerp(first.transposed() * middle, tuck)
	_tail_tip.basis = Basis.IDENTITY.slerp(middle.transposed() * end, tuck)
	_ear_l.rotation.z = -0.71 * curl
	_ear_r.rotation.z = 0.67 * curl
	_veil.rotation.x = 0.97 * sin(PI * spin) + 0.04 * curl
	for i in 2:
		var g := _decoys[i]
		var fade := ease01(d / 0.41)
		g.position = Vector3((1.0 if i == 0 else -1.0) * (1.06 - fade), 0, -0.2).rotated(Vector3.UP, spin * TAU * 2.0)
		g.rotation = Vector3(0, spin * TAU * 2.0, 0)
		g.scale = Vector3.ONE * 0.85
		g.visible = fade < 1.0
		_decoy_mats[i].albedo_color.a = 0.21 * (1.0 - fade)
	hips.visible = bury < 0.89
	if fx != null:
		fx.visible = d < 0.38


func on_revive() -> void:
	super()
	var sand: Node3D = props["sand"]
	sand.visible = false
	sand.scale = Vector3.ONE
	_recall_pose(0.0)
