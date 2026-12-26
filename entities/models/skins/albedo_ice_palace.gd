extends "res://entities/models/albedo.gd"
## Ice Palace, a skin for Albedo. The four palace towers are his reflector
## panels, so everything the default does with them works here too. Pivots of
## its own, for the animators:
##   _rose  the rose window behind his helm; it can turn like a wheel
##          (rotation.z) and lean with a hit. Its center is the pivot.
##   _snow_l, _snow_r  the snow on each shoulder; it can slide off or drop
## His own that matter here: _panel_nodes[0..3] (the towers, his right to his
## left, pivot at the foot), _sail (the frosted cloth behind), _shield.

var _rose: Node3D
var _snow_l: Node3D
var _snow_r: Node3D


func _build() -> void:
	super()
	_rose = pivot(Vector3(0, 1.42, -0.215), torso)
	_snow_l = pivot(Vector3(0.05, 0.16, 0), arm_l)
	_snow_r = pivot(Vector3(-0.05, 0.16, 0), arm_r)
	acts_recall = true
	foot_lift = 0.043
	stride = 0.49
	step_scale = 1.0
	lean = 0.035
	motion_style({
		"breath_rate": 1.22, "breath": 0.56, "sway_rate": 0.65, "sway": 0.28,
		"fidget": "chest", "fidget_every": 9.0, "fidget_len": 2.4,
		"bounce": 0.12, "hip_roll": 0.18, "swagger": 0.33, "nod": -0.2,
		"atk_lean": 0.7, "atk_twist": 0.3, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "brace", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_snow_l.transform = Transform3D(Basis.IDENTITY, Vector3(0.05, 0.16, 0))
		_snow_r.transform = Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.16, 0))
	super(delta)
	if time <= 0.0:
		return
	if dying:
		_rose.rotation = Vector3.ZERO
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := (1.0 - spell) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var walk := move_blend
	var look := flourish()
	var glint := look * sin(PI * (flourish_t() - 0.18))
	var breath := sin(time * 1.22)
	# Carry the shield across the chest. The eyes follow the returning light.
	torso.rotation.y -= 0.19 * free + 0.22 * look
	head.rotation.y += 0.22 * free + 0.67 * glint
	head.rotation.x += 0.36 * glint - 0.055 * free
	_arm(arm_l, Vector3(-1.15 - 0.34 * look + 0.04 * gait_wave(-0.45),
			-0.28 + 0.72 * look, -0.12), free)
	_arm(arm_r, Vector3(0.14 + 0.23 * gait_wave(-0.4), -0.16, -0.21 - 0.12 * look), free)
	_shield.rotation = _shield.rotation.lerp(Vector3(1.08 - 0.14 * glint, 0.27 + 0.58 * glint, 0.1), free)
	_seat_shield()
	_sail.rotation.x += 0.36 * walk * free
	_sail.rotation.y += 0.12 * gait_wave(-1.1) * free
	for i in 4:
		var p := _panel_nodes[i]
		var side := float(i) - 1.5
		var lag := gait_wave(-0.55 - absf(side) * 0.34)
		p.position.x += side * (0.035 * breath - 0.08 * walk) * free
		p.position.z -= (0.18 + 0.13 * absf(side)) * walk * free
		p.rotation.x -= (0.48 * walk + 0.12 * lag) * free
		p.rotation.z += side * (0.12 - 0.056 * breath - 0.14 * walk) * free
	var spin := time * 0.12 + 0.32 * glint
	if cast_pulse > 0.0 and cast_key == "R":
		spin += TAU * ease01(cast_t())
	_rose.rotation = Vector3(-0.15 * attack_kick + 0.08 * gait_wave(-0.6), 0, fposmod(spin, TAU))


func _recall_pose(w: float) -> void:
	var globe: Node3D = props.get("globe")
	if globe == null:
		return
	var seal := ease01((1.8 - recall_left) / 0.52)
	globe.visible = w * seal > 0.001
	if w <= 0.0:
		globe.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var set_down := ease01((t - 0.16) / 0.49)
	var bow := sin(PI * ease01(t / 1.12))
	var rise := ease01((1.38 - recall_left) / 1.38)
	var turn := wrapf(TAU * rise, -PI, PI) * w
	var lift := 0.78 * rise * w
	var size := 1.0 - 0.32 * seal * w
	hips.scale = Vector3.ONE * size
	hips.position.y = lerpf(hips.position.y, hip_height, w) * size + lift + 0.16 * seal * w
	hips.rotation.y = lerpf(hips.rotation.y, 0.0, w) + turn
	torso.rotation = torso.rotation.lerp(Vector3(0.32 * bow, -0.22, -0.18 * bow), w)
	head.rotation = head.rotation.lerp(Vector3(0.21 * bow - 0.26 * set_down, 0.22, 0), w)
	_arm(arm_l, Vector3(-1.45 + 0.78 * set_down, -0.13, -0.06), w)
	_arm(arm_r, Vector3(-0.15, 0, -0.16 - 0.64 * sin(PI * ease01(t / 3.1))), w)
	_rose.rotation.z += w * (t * 0.58 + 0.8 * set_down)
	# Leave the point planted while the king straightens above the rim.
	var chest := torso.transform
	var hand := chest * arm_l.transform
	var guard := Transform3D(Basis(Vector3.UP, -0.18), Vector3(0.28, 0.71 - hip_height, 0.59))
	_shield.transform = _shield.transform.interpolate_with(hand.affine_inverse() * guard, w * set_down)
	# The rear lancets rise first. Their tips incline toward the centre.
	var phase := clampf((t - 0.52) / maxf(t + recall_left - 2.0, 0.1), 0.0, 1.0)
	var rack := chest * _panels.transform
	for i in 4:
		var p := _panel_nodes[i]
		var order := absi(2 * i - 3) - 1 + i % 2
		var fold := ease01((phase - order * 0.18) / 0.43)
		var side := signf(i - 1.5)
		var angle := side * (2.69 if order < 2 else 1.04)
		var radial := Basis(Vector3.UP, angle)
		var high := sin(PI * fold)
		var foot := radial * Vector3(0, 0.88 + 0.06 * sin(t * 2.1 + i), 0.98)
		var arch := radial * Basis(Vector3.RIGHT, -0.39 - 0.62 * seal) * Basis(Vector3.BACK, deg_to_rad((i - 1.5) * 9.0))
		var dest := rack.affine_inverse() * Transform3D(arch, foot)
		p.transform = p.transform.interpolate_with(dest, w * fold)
		p.position += Vector3(side * 0.29, 0.48, 0) * high * w
	if globe.visible:
		globe.position.y = lift
		globe.rotation.y = turn
		globe.scale = Vector3.ONE * (w * seal)
		# The prop's fourteen flake pivots follow the glass and plinth.
		for i in 14:
			var flake := globe.get_node_or_null("flake%d" % i) as Node3D
			if flake == null:
				continue
			var a := i * 2.24 + 0.35 * t
			var h := 1.87 - fposmod(0.64 * t + i * 0.73, 1.58)
			var radius := sqrt(1.05 - (h - 1.0) * (h - 1.0))
			flake.position = Vector3(cos(a) * radius, h, sin(a) * radius)
			flake.rotation = Vector3(t + i, a, t * 1.8)


func _death_extra(d: float) -> void:
	# A sharp fault travels from the rose down through the shoulders.
	var shock := sin(PI * ease01(d / 0.13))
	var fall := ease01((d - 0.14) / 0.36)
	hips.position.y = lerpf(hip_height, 0.51, fall)
	torso.rotation.z += 0.19 * shock
	head.rotation.x += 0.57 * ease01(d / 0.18) * (1.0 - fall)
	_rose.rotation.z = -0.48 * ease01(d / 0.1) - 0.38 * fall
	_rose.rotation.x = -0.64 * fall
	var chest := transform * hips.transform * torso.transform
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var snow := _snow_l if i == 0 else _snow_r
		var arm := arm_l if i == 0 else arm_r
		var drop := ease01((d - 0.13 - i * 0.06) / 0.25)
		var place := Vector3(side * 0.91, 0.09, 0.25)
		var target := Transform3D(Basis(Vector3.UP, side), place)
		snow.transform = snow.transform.interpolate_with((chest * arm.transform).affine_inverse() * target, drop)
	var rack := chest * _panels.transform
	for i in 4:
		var p := _panel_nodes[i]
		var side := i - 1.5
		var drop := ease01((d - 0.23 - i * 0.064) / 0.29)
		var flat := Basis(Vector3.UP, -side * 0.64) * Basis(Vector3.RIGHT, -PI / 2)
		var plate := Transform3D(flat, Vector3(side * 0.33, 0.095, -0.08))
		p.transform = p.transform.interpolate_with(rack.affine_inverse() * plate, drop)
	# Balance on the point, hesitate, then tip out and land face up.
	var grip := chest * arm_l.transform
	var release := ease01((d - 0.06) / 0.29)
	var tip := ease01((d - 0.69) / 0.26)
	var pitch := -PI * 0.5 * tip + 0.055 * sin(PI * ease01((d - 0.45) / 0.24))
	var face := Basis(Vector3.UP, -0.46) * Basis(Vector3.RIGHT, pitch)
	var point := Vector3(0.74, 0.025 + 0.12 * tip, 1.06)
	var shield := Transform3D(face, point + face.y * 0.7)
	_shield.transform = _shield.transform.interpolate_with(grip.affine_inverse() * shield, release)
	_sail.rotation.x = lerpf(_sail.rotation.x, 0.69, fall)
	_tab_l.rotation.x = lerpf(_tab_l.rotation.x, 0.22, fall)
	_tab_r.rotation.x = lerpf(_tab_r.rotation.x, 0.16, fall)
