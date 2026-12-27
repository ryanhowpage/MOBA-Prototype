extends "res://entities/models/lodestar.gd"
## Aurora, a skin for Lodestar: a sealed white helm with her star (_star)
## turning behind it like a halo, a night-sky cloak with a fur collar, and four
## curtains of northern light behind her shoulders. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins).

## Where each curtain starts (torso space, left ones) and which way it points.
const VEILS := [[Vector3(0.13, 0.7, -0.27), 0.3, 0.16], [Vector3(0.1, 0.5, -0.3), 0.5, -0.12]]

var _cloak: Node3D  ## The fur-lined cloak on her back. Swings about X.
var _veil: Array[Node3D] = []  ## The curtains, first joint: left high, left low, right high, right low. Fold back about Y.
var _veil_end: Array[Node3D] = []  ## Their outer halves, each a child of its first joint. Fold about Y.
var _apron: Node3D  ## The star-sewn cloth in front. Hangs from the belt, swings about X.


func _build() -> void:
	super()
	_cloak = pivot(Vector3(0, 0.76, -0.17), torso)
	for s in [1.0, -1.0]:
		for v: Array in VEILS:
			var at: Vector3 = v[0]
			var root := pivot(Vector3(at.x * s, at.y, at.z), torso)
			_veil.append(root)
			_veil_end.append(pivot(Vector3(0.36 * s, 0, 0), root))
	_apron = pivot(Vector3(0, 0.1, 0.135), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 1.32, "breath": 1.15, "sway_rate": 0.68, "sway": 0.55,
		"fidget": "chest", "fidget_every": 9.0, "fidget_len": 3.2,
		"hip_roll": 0.48, "swagger": 0.71, "nod": -0.32, "bounce": 0.22,
		"atk_lean": 0.1, "atk_twist": 0.3, "atk_recoil": 0.3, "atk_follow": 3.8,
		"cast_snap": 1.6, "cast_accent": "rise", "cast_amp": 1.3,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_star.rotation = Vector3(0, 0, _star.rotation.z)
	var busy := maxf(cast_env(), ease01(2.4 * maxf(attack_kick, windup_blend)))
	var calm := 1.0 - busy
	var high := sin(time * 1.12)
	var lag := gait_wave(-0.83)
	var u := flourish_t()
	var draw := (ease01((u - 0.04) / 0.35) - ease01((u - 0.61) / 0.34)) * idle_weight() * calm
	var release := sin(PI * ease01((u - 0.61) / 0.39)) * idle_weight() * calm
	var pulse := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()
	_arm(arm_l, Vector3(-0.26 - 0.26 * lag - 0.68 * draw, -0.08 * draw,
			0.29 + 0.07 * high + 0.98 * draw + 0.21 * release), calm)
	_arm(arm_r, Vector3(-0.15 + 0.32 * lag, 0, -0.4 + 0.11 * high - 0.18 * draw), calm)
	torso.rotation.y += 0.24 * draw
	torso.rotation.z -= 0.08 * draw
	head.rotation.y += 0.68 * draw
	head.rotation.x += 0.19 * draw - 0.1 * release - 0.07 * calm
	_cloak.rotation = Vector3(0.06 + 0.28 * move_blend + 0.046 * high + 0.17 * pulse, 0.12 * lag, 0.08 * lag)
	_apron.rotation = Vector3(-0.11 * absf(lag) - 0.045 * high, 0, 0.09 * lag)
	for i in 4:
		var s := 1.0 if i < 2 else -1.0
		var row: Array = VEILS[i % 2]
		var at: Vector3 = row[0]
		var phase := time * 1.21 - 0.84 * (i % 2) + 1.13 * s
		var fold := sin(phase)
		var train := 0.52 * move_blend + 0.12 * lag * s
		var back: float = row[1] - 0.17 + 0.33 * fold + train - 0.37 * pulse
		var pitch: float = row[2] + 0.23 * cos(phase) - 0.27 * move_blend + 0.24 * pulse
		var reach := draw if i == 0 else 0.0
		_veil[i].position = Vector3(at.x * s, at.y, at.z)
		_veil[i].rotation = Vector3(-0.14 * fold, lerpf(back, -0.49, reach) * s,
				(lerpf(pitch, -0.04, reach) + 0.38 * release) * s)
		_veil[i].scale = Vector3(1.06 + 0.22 * move_blend, 1.08 + 0.12 * fold, 1.0)
		_veil_end[i].rotation = Vector3(0, lerpf(0.51 * sin(phase - 1.02) + 0.18 * move_blend, -0.58, reach) * s,
				lerpf(0.28 * cos(phase - 1.2), -0.32, reach) * s)
		_veil_end[i].scale = Vector3.ONE


# Once the light is wrapped, keep its full height while the figure inside
# contracts. Work in model space so the open star can float free of the helm.
func _float_star(goal: Vector3, tilt: float, roll: float, size: float, w: float) -> void:
	var frame := hips.transform * torso.transform * head.transform
	var target := Transform3D(Basis.from_euler(Vector3(tilt, 0, roll)).scaled(Vector3.ONE * size), goal)
	_star.transform = (frame * _star.transform).interpolate_with(target, w)
	_star.transform = frame.affine_inverse() * _star.transform


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var greet := ease01(t / 0.83)
	var phase := clampf((t - 0.64) / maxf(0.1, t + recall_left - 2.24), 0.0, 1.0)
	var roll := ease01((1.6 - recall_left) / 1.6)
	var close := ease01((phase - 0.54) / 0.46)
	var arms := greet * (1.0 - close)
	var turn := TAU * (ease01(phase) + roll)
	var drift := Vector3(-0.34, 0.74, -0.17) * roll
	hips.rotation *= 1.0 - w
	hips.position = hips.position.lerp(Vector3(0, 1, 0) + drift, w)
	hips.scale = Vector3.ONE * (1.0 - 0.994 * close * w)
	torso.rotation *= 1.0 - w
	head.rotation = head.rotation.lerp(Vector3(-0.33 * greet, 0, 0), w)
	_arm(arm_l, Vector3(-0.36, 0, 0.14 + 1.59 * arms), w)
	_arm(arm_r, Vector3(-0.36, 0, -0.14 - 1.59 * arms), w)
	_cloak.rotation.x += 0.19 * arms * w
	if fx != null:
		fx.visible = close * w < 0.43
	for i in 4:
		var s := 1.0 if i < 2 else -1.0
		var tier := float(i % 2)
		var follow := ease01((phase - 0.12 * tier - 0.05 * (1.0 - s)) / 0.72)
		var pool := 0.5 + 0.5 * sin(2.6 * t - i)
		var veil := _veil[i]
		var radius := 0.42 - 0.18 * close + 0.028 * pool
		var at := Vector3(0.02 * s, 0.06 - 0.74 * tier + 0.08 * pool, -radius)
		var swivel := turn + 0.42 * tier * follow
		veil.position = veil.position.lerp(at.rotated(Vector3.UP, swivel), follow * w) / hips.scale.x
		var angle := lerpf(0.03, -0.76, follow) * s + swivel
		var curl := (0.34 * greet - 0.41 * follow + 0.19 * pool) * s
		veil.rotation = Vector3(0, lerp_angle(veil.rotation.y, angle, w), lerpf(veil.rotation.z, curl, w))
		veil.scale = veil.scale.lerp(Vector3(1.22 - 0.28 * close, 1.19 + (0.82 + 0.36 * tier) * follow, 1.0), w) / hips.scale.x
		_veil_end[i].rotation = _veil_end[i].rotation.lerp(Vector3(0, (-0.21 - 1.38 * follow) * s, -curl), w)
	_float_star(Vector3(0, 2.01 + 0.35 * greet + 0.025 * close, 0.06) + drift,
			-0.78 * greet, 0.6 * time + TAU * roll, 1.0 - 0.24 * close, w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var kneel := ease01((d - 0.07) / 0.39)
	var bow := ease01((d - 0.23) / 0.32)
	var fade := ease01((d - 0.5) / 0.23)
	var blink := sin(PI * ease01((d - 0.745) / 0.18))
	var out := ease01((d - 0.89) / 0.1)
	hips.position = Vector3(0, (1.0 - 0.54 * kneel) * (1.0 - fade), 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.994 * fade)
	leg_l.rotation = Vector3(1.09 * kneel, 0, 0.09 * kneel)
	leg_r.rotation = Vector3(1.09 * kneel, 0, -0.09 * kneel)
	torso.rotation = Vector3(0.46 * bow, 0, 0)
	head.rotation = Vector3(0.43 * bow, 0, 0)
	arm_l.rotation = Vector3(-0.41, 0, 0.29 - 0.14 * kneel)
	arm_r.rotation = Vector3(-0.35, 0, -0.32 + 0.17 * kneel)
	_cloak.rotation = Vector3(0.52 * kneel, 0, 0)
	_apron.rotation = Vector3(-0.48 * kneel, 0, 0)
	_plumb.rotation = Vector3.ZERO
	for i in 4:
		var delay := 0.054 * (i % 2)
		var edge := ease01((d - delay) / 0.22)
		var root := ease01((d - delay - 0.14) / 0.27)
		_veil_end[i].scale = Vector3.ONE * (1.0 - 0.995 * edge)
		_veil[i].scale = Vector3.ONE * (1.0 - 0.995 * root)
		_veil[i].rotation *= 1.0 - root
		_veil_end[i].rotation *= 1.0 - edge
	if fx != null:
		fx.visible = fade < 0.62
	_float_star(Vector3(0, 1.98 - 0.33 * kneel - 0.29 * fade, 0.09), -0.84 * kneel,
			_star_at_fall + 0.69 * ease01(d / 0.8), (1.0 - 0.44 * fade + 0.62 * blink) * (1.0 - 0.996 * out), 1.0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
