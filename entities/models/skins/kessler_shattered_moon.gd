extends "res://entities/models/kessler.gd"
## Shattered Moon, a skin for Kessler. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/kessler_shattered_moon.py) and rest at zero turn.
## Her seven stones hang on Kessler's own _scraps, the chips between on _ring.

var _halo: Node3D  ## The whole crescent behind her head: turn z to roll it.
var _moon: Array[Node3D] = []  ## Its two halves, each round the place where it cracked.
var _cape: Node3D  ## The night cloak: turn x to blow it back (positive swings it out).


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 0.72, -0.26), torso)
	for i in 2:
		_moon.append(pivot(Vector3(-0.36, -0.26, 0), _halo))
	_cape = pivot(Vector3(0, 0.61, -0.16), torso)
	acts_recall = true
	death_style = "kneel"
	stride = 0.66
	step_scale = 1.28
	foot_lift = 0.14
	motion_style({
		"breath_rate": 1.55, "breath": 0.6, "sway_rate": 0.88, "sway": 0.7,
		"fidget": "tilt", "fidget_every": 7.8, "fidget_len": 1.5, "bounce": 0.1,
		"hip_roll": 0.28, "swagger": 0.68, "nod": 0.1, "crouch": 0.05, "atk_lean": 0.1,
		"atk_twist": 0.4, "atk_recoil": 0.9, "atk_follow": 5.5, "cast_snap": 3.2,
		"cast_accent": "recoil", "cast_amp": 1.0,
	})


func _stone_home(i: int) -> Vector3:
	var a := TAU * i / 7.0
	return Vector3(cos(a) * 0.5, 0.05 * sin(3.0 * a), sin(a) * 0.5)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	for arc in _moon:
		arc.position = Vector3(-0.36, -0.26, 0)
		arc.rotation = Vector3.ZERO
	for i in _scraps.size():
		_scraps[i].position = _stone_home(i)
	if dying:
		return
	var free := 1.0 - maxf(cast_env(), ease01(2.7 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	var run := move_blend * free
	var wave := sin(time * 1.55)
	var trail := gait_wave(-0.66)
	# Unweight the trailing leg, then hang at the top of each bound.
	var hang := 1.0 - pow(absf(sin(gait_phase)), 4.0)
	hips.position.y += (0.15 + 0.055 * wave) * still + 0.24 * hang * run
	hips.position.x += 0.04 * still * sin(time * 0.8)
	leg_l.rotation.x -= (0.59 - 0.08 * wave) * still
	leg_r.rotation.x += 0.15 * still
	torso.rotation.z -= 0.09 * still + 0.12 * trail * free
	head.rotation.x += (0.35 + 0.07 * wave) * still
	_arm(arm_l, Vector3(-0.12 - 0.64 * trail, 0, 0.51 + 0.25 * run), free)
	_arm(arm_r, Vector3(-0.28 + 0.61 * trail, 0, -0.47 - 0.18 * run), free)
	_cape.rotation = Vector3(0.14 + 0.08 * wave + 0.71 * move_blend + 0.22 * sin(PI * attack_kick)
			+ 0.29 * cast_env(), 0.18 * trail, -0.12 * wave)
	_halo.rotation = Vector3(-0.14 * run, 0.18 * trail, 0.15 * wave - 0.23 * trail)
	_ring.position += Vector3(0, 0.14 * still + 0.12 * hang * run, -0.37 * run)
	_ring.rotation.x += 0.28 * run
	_spin = fposmod(_spin - 0.61 * delta, TAU)
	_ring.rotation.y -= 0.61 * delta
	_ring.scale *= 1.0 + 0.24 * still
	# Let each stone trail further than the last without changing the orbit
	# used by her attacks. Work in the glove's space for the catch.
	var local := _ring.basis.inverse()
	for i in _scraps.size():
		_scraps[i].position += local * Vector3(0, 0.09 * sin(time * 2.0 + i) * still,
				-0.06 * i * run)
	var u := flourish_t()
	var hold := ease01(flourish() * 1.9) * free
	var inspect := (ease01((u - 0.18) / 0.24) - ease01((u - 0.61) / 0.2)) * hold
	_arm(arm_r, Vector3(-1.17 - 0.71 * inspect, 0.48 * inspect, -0.53 + 0.47 * inspect), hold)
	head.rotation.y -= 0.51 * hold - 0.41 * inspect
	head.rotation.x -= 0.21 * inspect
	_halo.rotation.z -= 0.31 * inspect
	if hold > 0.0:
		var glove := hips.transform * torso.transform * arm_r.transform * hand_r.transform
		var palm := glove * Vector3(0, -0.14, 0.04)
		_scraps[6].position = _scraps[6].position.lerp(_ring.transform.affine_inverse() * palm, hold)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var shell: Node3D = props["moon"]
	shell.visible = w > 0.0
	hips.visible = true
	_ring.visible = true
	hips.scale = Vector3.ONE
	_halo.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		shell.transform = Transform3D.IDENTITY
		return

	# The back and underside cradle her first. The face closes last.
	const ORDER := [2, 5, 1, 3, 4, 0]
	var progress := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.8), 0.0, 1.0)
	var curl := ease01((progress - 0.12) / 0.65) * w
	var shut := ease01((progress - 0.82) / 0.18)
	var dip := ease01((1.64 - recall_left) / 0.63)
	var rise := ease01((1.05 - recall_left) / 1.05)
	var pulse := sin(PI * ease01((1.8 - recall_left) / 0.83))
	shell.position = Vector3(0, 0.17 - 0.16 * dip + 0.91 * rise, 0) * w
	shell.rotation.y = -0.41 + 0.52 * progress + 1.77 * rise
	shell.scale = Vector3(1.0 - 0.92 * rise, 1.0, 1.0 - 0.92 * rise) * maxf(0.001, w)
	for j in 6:
		var piece := shell.get_child(ORDER[j]) as Node3D
		# The shell mesh is offset by exactly the negative pivot radius.
		var radial := -(piece.get_child(0) as Node3D).position
		var arrive := ease01(progress / 0.14) if j == 0 else ease01((progress - j * 0.15) / 0.25)
		var apart := 1.0 - arrive
		piece.visible = arrive > 0.0
		piece.position = Vector3.UP * 1.05 + radial * (1.0 + 0.24 * apart + 0.039 * pulse)
		piece.position.y += (0.34 + 0.11 * j) * apart
		piece.rotation = Vector3(0.61, -0.83, 0.76 if j % 2 else -0.76) * apart
		piece.scale = Vector3.ONE * maxf(0.001, arrive)
	hips.position = hips.position.lerp(Vector3(0, 1.1, -0.09), curl)
	hips.scale *= 1.0 - 0.37 * curl
	_halo.scale *= 1.0 - 0.81 * curl
	_halo.rotation.x -= 0.9 * curl
	_ring.scale *= 1.0 - 0.94 * curl
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.63, curl)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.47, curl)
	torso.rotation.x = lerpf(torso.rotation.x, 0.74, curl)
	head.rotation.x = lerpf(head.rotation.x, 0.64, curl)
	_arm(arm_l, Vector3(-1.12, -0.54, -0.12), curl)
	_arm(arm_r, Vector3(-1.15, 0.51, 0.12), curl)
	_cape.rotation.x = lerpf(_cape.rotation.x, -0.35, curl)
	hips.visible = shut * w < 0.97
	_ring.visible = hips.visible
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	var split := ease01(d / 0.15)
	var knees := ease01((d - 0.13) / 0.35)
	var fall := ease01((d - 0.42) / 0.36)
	var settle := sin(PI * ease01((d - 0.77) / 0.18))
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.position = Vector3(0, hip_height + 0.12 * (1.0 - split) - 0.65 * knees, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.44 * knees, -0.14 * knees, 0)
	leg_r.rotation = Vector3(1.44 * knees, 0.21 * knees, 0)
	torso.rotation = Vector3(-0.18 * split + 0.5 * knees + 1.21 * fall - 0.1 * settle, 0, 0)
	head.rotation = Vector3(0.32 * knees - 0.28 * fall, 0.48 * fall, 0)
	arm_l.rotation = Vector3(-0.31 - 0.44 * knees + 0.61 * fall, 0, 0.35 + 0.81 * split - 0.19 * knees)
	arm_r.rotation = Vector3(-0.34 - 0.68 * knees + 0.92 * fall, 0, -0.43 - 0.75 * split)
	_cape.rotation = Vector3(0.23 + 0.41 * knees - 0.74 * fall + 0.19 * settle, 0, 0)
	_halo.rotation = Vector3.ZERO
	# Break at the common seam. Once free the halves fall independently
	# of the head, the second landing just after the first.
	var frame := (hips.transform * torso.transform * _halo.transform).affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var land := ease01((d - 0.11 - 0.08 * i) / 0.55)
		var start := Vector3(-0.36, 1.46, -0.26) + Vector3(0.34 * side, -0.16 * side, 0) * split
		var end := Vector3(0.63 * side - 0.24, 0.115, -0.36 * side)
		var arc := start.lerp(end, land)
		arc.y += 0.18 * sin(PI * land)
		var turn := Basis.from_euler(Vector3(PI * 0.5 * land, side * 0.51 * land, side * 0.43 * split))
		_moon[i].transform = frame * Transform3D(turn, arc)

	# Slow the released stones to a stop at different heights.
	var drift := 1.0 - pow(1.0 - d, 2.0)
	_ring.rotation = Vector3(0, _spin + 0.42 * drift, 0)
	_ring.position = Vector3(0, 1.24 - 0.86 * drift, 0)
	for i in _scraps.size():
		var home := _stone_home(i)
		_scraps[i].position = home * (1.0 + 1.25 * drift)
		_scraps[i].position.y += (0.17 * (i % 4) - 0.11) * drift


func on_revive() -> void:
	_spin = 0.0
	super()
	_recall_pose(0.0)
