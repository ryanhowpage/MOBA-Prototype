extends "res://entities/models/redshift.gd"
## Neon Ronin, a skin for Redshift: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/redshift_neon_ronin.py).

var _hat: Node3D  ## The straw hat, at the crown of the helmet. At death it falls off.
## The plated shoulder guards, at the shoulders and moving with the arms.
## rotation.z lifts one off the arm (left: positive, right: negative).
var _sode_l: Node3D
var _sode_r: Node3D
## The empty sheath at her left hip, its mouth toward the front.
var _sheath: Node3D
var _cords: Node3D  ## The tassels that hang from the hat, at its crown.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, -0.01), head)
	_cords = pivot(Vector3(0, 0.13, -0.01), head)
	_sode_l = pivot(Vector3(0.05, 0.07, 0), arm_l)
	_sode_r = pivot(Vector3(-0.05, 0.07, 0), arm_r)
	_sheath = pivot(Vector3(0.18, 0.12, 0.02), hips)
	acts_recall = true
	stride = 0.78
	lean = 0.42
	foot_lift = 0.12
	motion_style({
		"breath_rate": 1.48, "breath": 0.48, "sway_rate": 0.74, "sway": 0.24,
		"fidget": "tilt", "fidget_every": 7.8, "fidget_len": 1.0,
		"bounce": 0.09, "hip_roll": 0.17, "swagger": 0.36, "nod": -0.42, "crouch": 0.52,
		"atk_lean": 0.33, "atk_twist": 0.0, "atk_follow": 4.6,
		"cast_snap": 3.8, "cast_accent": "lean", "cast_amp": 0.4,
	})


func _pose(delta: float) -> void:
	super(delta)
	# Keep the sculpt's original rest transforms, including the guards.
	if time <= 0.0:
		_sode_l.rotation.z = 0.06
		_sode_r.rotation.z = -0.06
		return
	hips.scale = Vector3.ONE
	for ghost in _ghosts:
		ghost.scale = Vector3.ONE
	hand_r.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0))
	arm_r.position = Vector3(-0.215, 0.59, 0)
	_scarf.position = Vector3(0, 0.7, -0.1)
	_scarf.scale = Vector3.ONE
	_scarf.rotation.z = 0.0
	var run := move_blend
	var wave := gait_wave(-0.68)
	var action := maxf(cast_env(), maxf(windup_blend, attack_kick))
	var quiet := 1.0 - smoothstep(0.0, 0.54, action)
	var f := flourish()
	var u := flourish_t()
	var crack := (smoothstep(0.09, 0.37, u) - smoothstep(0.64, 0.73, u)) * f
	var snap := sin(PI * smoothstep(0.69, 0.92, u)) * f
	_hat.position = Vector3(0, 0.13, -0.01)
	_hat.rotation = Vector3(0.17 - 0.31 * run - 0.09 * crack, 0, -0.09 + 0.035 * wave)
	_cords.transform = _hat.transform
	_cords.rotation += Vector3(0.36 * run + 0.11 * wave, 0, 0.12 * sin(time * 2.4))
	_sode_l.rotation.z = 0.06 + 0.14 * action + 0.12 * run + 0.08 * wave
	_sode_r.rotation.z = -0.06 - 0.14 * action - 0.11 * run + 0.07 * wave
	_sheath.rotation = Vector3(0.15 + 0.35 * run + 0.06 * wave - 0.09 * snap, -0.27, 0)
	if quiet > 0.0:
		var stand := 1.0 - run
		torso.rotation = torso.rotation.lerp(Vector3(0.07 + 0.4 * run, 0.92 - 0.43 * run + 0.07 * wave, -0.05 * stand), quiet)
		head.rotation.y = lerpf(head.rotation.y, -0.81 + 0.39 * run, quiet)
		head.rotation.x += quiet * (0.045 + 0.17 * crack - 0.35 * run)
		leg_l.rotation.x += 0.23 * stand * quiet
		leg_r.rotation.x -= 0.23 * stand * quiet
		hips.position.y -= 0.026 * quiet
		_arm(arm_l, Vector3(-0.19 + 0.83 * run + 0.22 * wave, 0, 0.21), quiet)
		_grip(_in_case(0.095 * crack), quiet)
		_blade_mat.emission_energy_multiplier += 6.0 * crack
	_scarf.rotation.x = lerpf(_scarf.rotation.x, -0.36 - 0.09 * run + 0.07 * sin(time * 3.1), quiet)
	_scarf.rotation.y += quiet * (-0.46 + 0.25 * run + 0.15 * sin(time * 2.2))
	for i in _scarf_links.size():
		var link: Node3D = _scarf_links[i]
		link.rotation.x += quiet * (0.11 + 0.12 * sin(5.0 * time - 0.91 * i))
		link.rotation.y += quiet * 0.14 * sin(3.7 * time - 0.76 * i)


# Blade axis is hand +Z. The throat and the tangent at it come from
# the scabbard mesh, in hip space. Keep the guard at the exposed end.
func _in_case(open: float) -> Transform3D:
	var mouth := _sheath.transform * Vector3(0.04, 0, 0.13)
	var axis := _sheath.basis * Vector3(-0.105, -0.527, -0.843).normalized()
	var edge := Basis.looking_at(-axis, Vector3.UP)
	var grip := mouth - axis * (0.84 * open + 0.015)
	var sword := edge * Basis.from_scale(Vector3(1, 1, maxf(0.012, open)))
	return Transform3D(sword, grip - sword * Vector3(0, -0.05, 0.055))


func _grip(sword: Transform3D, w: float) -> void:
	var target := torso.transform.affine_inverse() * sword
	var reach := target.origin - arm_r.position
	arm_r.position += reach.normalized() * clampf(reach.length() - 0.6, -0.09, 0.11) * w
	reach_for(arm_r, target.origin, w)
	hand_r.transform = hand_r.transform.interpolate_with(arm_r.transform.affine_inverse() * target, w)


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var draw := smoothstep(0.12, 0.55, t)
	var clear := smoothstep(0.49, 0.92, t)
	var turn := smoothstep(1.23, 2.21, t)
	var align := smoothstep(2.15, 2.81, t)
	var span := maxf(0.25, t + left - 3.31)
	var slide := smoothstep(0.0, 1.0, (left - 0.5) / span)
	var latch := smoothstep(0.5, 0.59, left)
	var open := draw * (0.92 * slide + 0.08 * latch)
	var show := clear * (1.0 - align)
	var click := 1.0 - latch
	var flash := 1.0 if left <= 0.5 else 0.0
	var gone := smoothstep(0.44, 0.21, left)
	var lift := smoothstep(0.5, 0.0, left)
	_sheath.rotation = _sheath.rotation.lerp(Vector3(0.15 + 0.14 * open, -0.27 - 0.94 * open, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.07 + 0.12 * align, 0.92 - 1.36 * open - 0.16 * show, 0.08 * show), w)
	head.rotation = head.rotation.lerp(Vector3(0.13 - 0.4 * show, -0.77 + 0.61 * open, -0.12 * turn), w)
	_hat.rotation.x -= 0.31 * show * w
	_cords.rotation.x -= 0.31 * show * w
	reach_for(arm_l, torso.transform.affine_inverse() * (_sheath.transform * Vector3(0.04, 0, 0.05)), w)
	var edge := Basis.from_euler(Vector3(-0.31 - 0.52 * turn, 1.04 - 0.39 * turn, PI * turn))
	var raised := Transform3D(edge, Vector3(-0.57, 0.55 + 0.12 * turn, 0.43))
	_grip(_in_case(open).interpolate_with(raised, show), w)
	var glint := pow(maxf(0.0, sin(9.0 * t)), 4.0) * show
	_blade_mat.emission_energy_multiplier += w * (2.7 * open + 5.0 * glint + 32.0 * flash)
	_stripe_mat.emission_energy_multiplier += w * (glint + 4.0 * click)
	for ghost in _ghosts:
		ghost.visible = false
	if flash <= 0.0:
		return
	# At exactly half a second the edge is shut. Stretch its neon into
	# a vertical streak and keep the loose scarf behind for one more beat.
	# The two existing rose afterimages make a luminous core and halo
	# around the edge, even when the camera sees the blade end-on.
	for i in _ghosts.size():
		var ghost := _ghosts[i]
		ghost.visible = gone < 1.0
		ghost.position = Vector3(0, 2.4 * gone, 0)
		var width := (0.12 + 0.14 * i) * w
		ghost.scale = Vector3(width, 1.29 * w, width) * (1.0 - 0.99 * gone)
	var chest := hips.transform * torso.transform
	var blade := chest * arm_r.transform * hand_r.transform
	var silk := chest * _scarf.transform
	hips.scale = Vector3.ONE * (1.0 - 0.998 * flash * w)
	hips.position.y += 1.05 * lift * w
	chest = hips.transform * torso.transform
	var streak := Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 1.2) * Basis.from_scale(Vector3(0.36, 0.32, 2.87) * (1.0 - 0.998 * gone))
	var line := Transform3D(streak, Vector3(0, 0.09 + 2.3 * gone, 0))
	hand_r.transform = (chest * arm_r.transform).affine_inverse() * blade.interpolate_with(line, flash * w)
	var fade := smoothstep(0.22, 0.035, left)
	var last := Transform3D(Basis(Vector3.RIGHT, -1.55).scaled(Vector3.ONE * (1.0 - 0.998 * fade)), Vector3(0, 1.55 + lift, 0))
	_scarf.transform = chest.affine_inverse() * silk.interpolate_with(last, flash * w)


func _death_extra(d: float) -> void:
	var cut := smoothstep(0.015, 0.18, d)
	var stand := smoothstep(0.18, 0.34, d)
	var knee := smoothstep(0.39, 0.59, d)
	var fall := smoothstep(0.57, 0.82, d)
	var impact := sin(PI * smoothstep(0.81, 0.9, d))
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(0, 0.974 - 0.45 * knee - 0.35 * fall + 0.04 * impact, -0.21 * fall)
	hips.rotation = Vector3(1.51 * fall, 0, 0)
	leg_l.rotation = Vector3(0.23 - 0.23 * stand - 1.04 * (knee - fall), 0, 0.12 * fall)
	leg_r.rotation = Vector3(-0.23 + 0.23 * stand - 0.9 * (knee - fall), 0, -0.14 * fall)
	torso.rotation = Vector3(0.07 + 0.29 * cut - 0.36 * stand + 0.27 * (knee - fall),
			0.92 - 1.76 * cut + 0.84 * stand, -0.09 * (cut - stand))
	head.rotation = Vector3(0.04 + 0.24 * knee - 0.33 * fall, -0.81 + 1.21 * cut - 0.4 * stand + 0.83 * fall, 0)
	arm_l.rotation = Vector3(-0.19 + 0.65 * cut - 0.46 * stand, 0, 0.21 + 0.54 * fall)
	arm_r.rotation = Vector3(-0.12, 0, -0.26 - 0.76 * fall)
	var slash := Basis.from_euler(Vector3(-0.18 + 0.28 * cut, 1.24 - 2.62 * cut, 0))
	var sweep := Transform3D(slash, Vector3(0.12 - 0.78 * cut, 0.24 + 0.3 * sin(PI * cut), 0.29 + 0.25 * sin(PI * cut)))
	var blade := _in_case(0.0).interpolate_with(sweep, smoothstep(0.0, 0.07, d))
	var rest := Transform3D(Basis(Vector3.UP, -1.21), Vector3(-0.46, 0.08, 0.46))
	_grip(blade.interpolate_with(hips.transform.affine_inverse() * rest, smoothstep(0.34, 0.69, d)), 1.0)
	# The hat tips off on the knees, rolls along its rim, then rocks
	# on the ground. Use the same frame for the hanging cords.
	var slip := smoothstep(0.47, 0.74, d)
	var roll := smoothstep(0.61, 0.89, d)
	var rock := sin(4.0 * PI * smoothstep(0.81, 1.0, d)) * (1.0 - smoothstep(0.81, 1.0, d))
	var crown := hips.transform * torso.transform * head.transform
	var loose := Transform3D(Basis.from_euler(Vector3(0.16 * rock, 4.2 * roll, -1.42 * (1.0 - roll) + 0.31 * rock)),
			Vector3(0.6 + 0.41 * roll, 0.38 - 0.27 * roll + 0.065 * absf(rock), 0.23 + 0.19 * roll))
	_hat.transform = Transform3D(Basis(Vector3.RIGHT, 0.17 + 0.39 * knee), Vector3(0, 0.13, -0.01)).interpolate_with(crown.affine_inverse() * loose, slip)
	_cords.transform = _hat.transform
	_cords.rotation.x -= 0.84 * roll
	_scarf.rotation = Vector3(-0.34 - 1.03 * fall, -0.46 + 0.91 * cut, 0)
	for i in _scarf_links.size():
		var trail := smoothstep(0.55 + 0.039 * i, 0.79 + 0.039 * i, d)
		_scarf_links[i].rotation = Vector3(-0.09 * trail, 0.16 * sin(PI * trail), 0)
	_sheath.rotation = Vector3(0.15 - 0.47 * fall, -0.27, 0)
	_case.rotation = Vector3(0.16 * fall, 0, 0)
	_tags.rotation = Vector3(0.13 * fall, 0, -0.28 * fall)
	for ghost in _ghosts:
		ghost.visible = false
	var light := 1.0 - smoothstep(0.56, 0.68, d)
	light += 1.5 * sin(PI * smoothstep(0.69, 0.76, d)) + sin(PI * smoothstep(0.81, 0.88, d))
	_fade_glow(maxf(0.0, light))
	_blade_mat.emission_energy_multiplier = maxf(0.0, light) * (2.2 + 4.0 * (cut - stand))


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
