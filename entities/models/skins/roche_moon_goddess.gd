extends "res://entities/models/roche.gd"
## Moon Goddess, a skin for Roche: a tall crescent crown on the moon-plated
## helmet, a pleated gown, long silk, and two small moons that circle on their
## own above the ring of moon rock (_ring). The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## The crescent and the pearl over it. Turns about Z.
var _moons: Node3D  ## What the two moons circle on. Turns about Y.
var _moon_a: Node3D  ## The bigger moon with its ring of light, a child of _moons.
var _moon_b: Node3D  ## The smaller one, across from it.
var _gown: Node3D  ## The skirt of the gown, belt to floor. Swings about X and Z.
var _silk: Array[Node3D] = []  ## Long silk, first joint: left arm, right arm, the veil down the back. Swings about X and Z.
var _silk_end: Array[Node3D] = []  ## The lower half of each, a child of its first joint.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.1, -0.13), head)
	_moons = pivot(Vector3(0, 1.42, 0))
	_moon_a = pivot(Vector3(0.74, 0.16, 0), _moons)
	_moon_b = pivot(Vector3(-0.7, -0.14, 0), _moons)
	_gown = pivot(Vector3(0, 0.14, 0), hips)
	for at: Vector3 in [Vector3(0.22, 0.6, -0.1), Vector3(-0.22, 0.6, -0.1)]:
		_silk.append(pivot(at, torso))
	_silk.append(pivot(Vector3(0, 0.02, -0.19), head))
	for i in 3:
		_silk_end.append(pivot(Vector3(0, -0.52 if i < 2 else -0.6, -0.1), _silk[i]))
	acts_recall = true
	motion_style({
		"breath_rate": 1.3, "breath": 0.45, "sway_rate": 0.6, "sway": 0.4,
		"fidget": "sway", "fidget_every": 8.5, "fidget_len": 2.4,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0, "tilt": 0.0, "crouch": 0.0,
		"atk_lean": 0.3, "atk_twist": 0.25, "atk_follow": 3.6,
		"cast_snap": 2.2, "cast_accent": "sway", "cast_amp": 1.4,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_restore_roche()
	var spell := cast_env()
	var free := (1.0 - spell) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var glide := move_blend * free
	var tide := sin(time * 1.45)
	var offer := smoothstep(0.12, 0.84, flourish()) if not dying else 0.0
	hips.position.y = lerpf(hips.position.y, hip_height + 0.15 + 0.063 * tide, free)
	hips.rotation.y *= 1.0 - glide
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.18 + 0.12 * tide, 0, 0.04), glide)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.27 - 0.12 * tide, 0, -0.04), glide)
	leg_l.position.y *= 1.0 - glide
	leg_r.position.y *= 1.0 - glide
	torso.rotation = torso.rotation.lerp(Vector3(0.09 * glide, 0.16 * offer, -0.055 * tide), free)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.59 - 1.1 * offer + 0.87 * glide, 0, 1.05 - 0.46 * offer + 0.16 * tide), free)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.48 + 0.91 * glide, 0, -1.08 - 0.18 * tide), free)
	head.rotation = head.rotation.lerp(Vector3(-0.13 + 0.25 * offer, 0.82 * offer, -0.12 * offer), free)
	_crown.rotation.z = 0.09 * sin(time * 1.45 - 0.7)
	_gown.rotation = Vector3(0.23 * glide, 0, 0.065 * sin(time * 1.45 - 0.86))
	for i in 3:
		var wave := time * 1.53 - i * 0.86
		var side := 1.0 if i == 0 else (-1.0 if i == 1 else 0.0)
		_silk[i].rotation = Vector3(0.32 + 0.81 * glide + 0.21 * sin(wave) + 0.22 * spell, 0, side * (0.51 + 0.23 * cos(wave)))
		_silk_end[i].rotation = Vector3(0.37 * sin(wave - 1.24) + 0.26 * glide, 0, side * 0.28 * sin(wave - 0.9))
	# Phase the orbit so the large moon is already approaching the open hand.
	var orbit := (time - 5.45) * TAU / 8.5 - 0.62
	if cast_pulse > 0.0:
		orbit += TAU * ease01(cast_t())
	_moons.position = Vector3(0, 1.48 + 0.05 * tide, -0.44 * glide)
	_moons.rotation = Vector3.ZERO
	_moon_a.position = Vector3(0.78 * cos(orbit), 0.15 * sin(orbit * 2.0), -0.72 * sin(orbit))
	_moon_b.position = Vector3(-0.73 * cos(orbit), -0.14 - 0.16 * sin(orbit * 2.0), 0.67 * sin(orbit))
	_moon_a.rotation = Vector3(0, time * 0.4, 0)
	_moon_b.rotation = Vector3(0, -time * 0.6, 0)
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.position
	_moon_a.position = _moon_a.position.lerp(palm + Vector3.UP * 0.13 - _moons.position, offer)


func _restore_roche() -> void:
	hips.scale = Vector3.ONE
	hips.visible = true
	_ring.visible = true
	_moon_a.scale = Vector3.ONE
	_moon_b.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if props.has("crescent"):
		props["crescent"].visible = false


# Painted surfaces are per-model copies. Keep emissive team markings and
# the keel lit, and always work from the original paint on this instance.
func _shade(amount: float) -> void:
	if sculpted == null or (amount <= 0.0001 and not _moons.has_meta(&"shaded")):
		return
	if not _moons.has_meta(&"eclipse_paint"):
		if amount <= 0.0:
			return
		var paint := {}
		var mesh := sculpted.body
		for i in mesh.get_surface_override_material_count():
			var mat := mesh.get_surface_override_material(i) as StandardMaterial3D
			if mat != null and mat.vertex_color_use_as_albedo and not mat.emission_enabled:
				paint[mat] = mat.albedo_color
		_moons.set_meta(&"eclipse_paint", paint)
	if amount > 0.0001:
		_moons.set_meta(&"shaded", true)
	else:
		_moons.remove_meta(&"shaded")
		amount = 0.0
	var colors: Dictionary = _moons.get_meta(&"eclipse_paint")
	for mat: StandardMaterial3D in colors:
		var color: Color = colors[mat]
		mat.albedo_color = color.lerp(Color(0.035, 0.045, 0.14, color.a), 0.91 * amount)


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("crescent"):
		_shade(0.0)
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var a := smoothstep(0.0, 0.36, p)
	var b := smoothstep(0.22, 0.58, p)
	var shade := pow(sin(PI * a), 6.0) + pow(sin(PI * b), 6.0)
	var fold := 0.48 * smoothstep(0.06, 0.21, p) + 0.52 * smoothstep(0.29, 0.46, p)
	var launch := smoothstep(0.46, 0.73, p)
	var recline := smoothstep(0.6, 1.0, p)
	var rise := 1.0 - smoothstep(0.0, 1.5, recall_left)
	var roll := 0.115 * sin(recall_t * 3.0) * recline
	_shade(shade * w)
	_approach(_moon_a, a, 1.0, 1.64, w)
	_approach(_moon_b, b, -1.0, 1.48, w)
	_moons.position.y += (rise * 0.85 - 0.19 * recline) * w
	var boat: Node3D = props["crescent"]
	boat.visible = launch > 0.0
	boat.scale = Vector3.ONE * maxf(0.001, launch * w * 1.14)
	boat.position = Vector3(0, 0.11 * launch + 0.88 * rise, 0)
	boat.rotation.z = roll
	var seat := boat.position + boat.basis * Vector3(0, 0.52, 0)
	hips.position = hips.position.lerp(seat, recline * w)
	hips.scale = Vector3.ONE * (1.0 - 0.18 * recline * w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0, 1.02 * recline + roll), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.29 * fold - 0.32 * recline, 0, -0.21 * recline), w)
	head.rotation = head.rotation.lerp(Vector3(0.47 * fold - 0.61 * recline, 0, 0.08 * recline), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.31, -0.63, -0.36), fold * w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.15, 0.67, 0.31), fold * w)
	leg_l.rotation.z += 0.93 * recline * w
	leg_r.rotation.z += 0.89 * recline * w
	_gown.rotation = _gown.rotation.lerp(Vector3(0, 0, 0.92), recline * w)
	_ring.scale *= 1.0 - 0.96 * launch * w
	_ring.position = _ring.position.lerp(hips.position, launch * w)
	for i in 3:
		_silk[i].rotation = _silk[i].rotation.lerp(Vector3(0.29, 0, -0.32), recline * w)
		_silk_end[i].rotation.z -= 0.36 * recline * w


func _approach(moon: Node3D, t: float, side: float, height: float, w: float) -> void:
	var across := sin(PI * t)
	var target := Vector3(side * 0.83 * cos(PI * t), height + 0.09 * sin(TAU * t), 0.58 * across)
	moon.position = moon.position.lerp(target - _moons.position, w * smoothstep(0.0, 0.22, t))
	moon.scale = Vector3.ONE * (1.0 + 1.14 * across * w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var turn := smoothstep(0.0, 0.76, d)
	var wane := smoothstep(0.11, 0.79, d)
	var gone := smoothstep(0.75, 0.9, d)
	hips.position = Vector3(0, 1.02 + 0.21 * turn, 0)
	hips.rotation = Vector3(0, 1.39 * turn, 0)
	hips.scale = Vector3(1.0 - 0.945 * wane, 1.0, 1.0 - 0.955 * wane) * (1.0 - 0.99 * gone)
	torso.rotation = Vector3(0.32 * wane, 0, 0)
	head.rotation = Vector3(0.44 * wane, 0, 0)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	arm_l.rotation = Vector3(-0.5 + 0.55 * wane, 0, 1.04 - 1.17 * wane)
	arm_r.rotation = Vector3(-0.5 + 0.55 * wane, 0, -1.04 + 1.17 * wane)
	_gown.rotation = Vector3(-0.34 * wane, 0, 0)
	for i in 3:
		_silk[i].rotation *= 1.0 - wane
		_silk_end[i].rotation *= 1.0 - wane
	_ring.scale *= 1.0 - 0.99 * turn
	_ring.position = hips.position
	hips.visible = gone < 1.0
	_ring.visible = hips.visible
	if not hips.visible:
		hips.scale = Vector3.ONE * 0.01
		hips.position = Vector3(0, -0.6, 0)
		_ring.position = hips.position
	if fx != null:
		fx.visible = hips.visible
	_roll_moon(_moon_a, d, 1.0, 0.105)
	_roll_moon(_moon_b, d - 0.08, -1.0, 0.078)


func _roll_moon(moon: Node3D, d: float, side: float, radius: float) -> void:
	var drop := clampf(d / 0.51, 0.0, 1.0)
	var bounce := sin(PI * clampf((d - 0.51) / 0.16, 0.0, 1.0))
	var roll := 1.0 - pow(1.0 - clampf((d - 0.51) / 0.4, 0.0, 1.0), 2.0)
	var end := Vector3(side * (0.36 + 0.59 * roll), radius + 0.12 * bounce, -0.22 * side + 0.18 * roll)
	moon.position = moon.position.lerp(end - _moons.position, drop * drop)
	moon.rotation = moon.rotation.lerp(Vector3(0, 0, -side * roll * 0.59 / radius), drop)


func on_revive() -> void:
	super()
	_restore_roche()
	_shade(0.0)
