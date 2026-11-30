extends ChampionModel
## Photon, Marksman: a lighthouse gunner. Slim white armor with gold seams, a
## lens-shaped visor, a short lantern-cape, a long light rifle with a glass
## barrel and a lamp on its muzzle, and two hand mirrors that orbit her
## shoulders. The muzzle lamp brightens through a wind-up and flares on the
## shot. Each spell has its own pose over the cast pulse:
##   Q Place Mirror: flings one orbiting mirror forward off her open hand.
##   W Focus: shoulders the rifle, both mirrors snap behind her and spin fast.
##   E Lightstep: crouches into a spark of light and springs up.
##   R Laser: plants her feet, braces the rifle level, and the barrel charges
##            from gold to white.

var _rifle: Node3D
var _barrel_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _mirrors: Array[Node3D] = []
var _mirror_mat: StandardMaterial3D
var _cape: Node3D
var _visor_mat: StandardMaterial3D
var _spin := 0.0


func _build() -> void:
	ability_anims = {"Q": "plant:r", "W": "power", "E": "vanish", "R": "aim"}
	death_style = "side"
	humanoid({"hip": 1.0, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.26,
		"head_r": 0.0, "arm_w": 0.1, "arm_len": 0.64})
	stride = 0.55
	var white := DarkRelay.hull_mat(Color(0.86, 0.86, 0.8))
	DarkRelay.add_rim(white, team_color, 0.04, 2.0)
	var gold := DarkRelay.glow_mat(tint.lerp(Color(1.0, 0.8, 0.3), 0.4), 1.4)
	# Chest plate with a gold seam down the middle and across the waist.
	part(box(0.4, 0.42, 0.29), white, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.03, 0.4, 0.02), gold, Vector3(0, 0.5, 0.15), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.42, 0.04, 0.3), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder lamps.
	for s in [-1.0, 1.0]:
		part(sphere(0.09, 10), white, Vector3(0.24 * s, 0.72, 0), Vector3.ZERO, Vector3(1, 0.8, 1), torso)
		part(sphere(0.035, 8), gold, Vector3(0.28 * s, 0.76, 0.05), Vector3.ZERO, Vector3.ONE, torso)
	# Helmet: a rounded shell with a lens visor and a little lighthouse fin.
	part(sphere(0.16, 14), white, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.05), head)
	_visor_mat = glass_mat(Color(1.0, 0.86, 0.35), 0.8, 2.2)
	part(cyl(0.11, 0.11, 0.05, 12), _visor_mat, Vector3(0, 0.0, 0.13), Vector3(90, 0, 0), Vector3(1, 1, 0.6), head)
	part(box(0.03, 0.12, 0.14), gold, Vector3(0, 0.16, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# A short cape that sways behind her.
	_cape = pivot(Vector3(0, 0.74, -0.15), torso)
	part(box(0.34, 0.5, 0.02), mat_trim, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _cape)
	part(box(0.34, 0.03, 0.025), gold, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _cape)
	# The rifle: dark stock, glass barrel, lamp at the muzzle.
	_rifle = pivot(Vector3(0, -0.1, 0.05), hand_r)
	_rifle.rotation.x = PI * 0.5
	part(box(0.07, 0.1, 0.5), mat_trim, Vector3(0, 0, 0.12), Vector3.ZERO, Vector3.ONE, _rifle)
	part(box(0.05, 0.14, 0.06), white, Vector3(0, -0.07, -0.08), Vector3.ZERO, Vector3.ONE, _rifle)
	_barrel_mat = glass_mat(tint, 0.7, 1.6)
	part(cyl(0.035, 0.035, 0.5, 8), _barrel_mat, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(torus(0.03, 0.055, 12), gold, Vector3(0, 0.02, 0.4), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	_lamp_mat = DarkRelay.glow_mat(Color(1.0, 0.95, 0.7), 2.5)
	part(sphere(0.05, 10), _lamp_mat, Vector3(0, 0.02, 0.87), Vector3.ZERO, Vector3.ONE, _rifle)
	# Two hand mirrors orbiting her shoulders, hexagon panes in gold frames.
	_mirror_mat = glass_mat(Color(1.0, 0.97, 0.75), 0.55, 1.3)
	_mirror_mat.metallic = 1.0
	_mirror_mat.roughness = 0.05
	for i in 2:
		var m := pivot(Vector3.ZERO, torso)
		part(cyl(0.13, 0.13, 0.015, 6), _mirror_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, m)
		part(torus(0.13, 0.155, 6), gold, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, m)
		_mirrors.append(m)


func _pose(delta: float) -> void:
	pose_humanoid()
	_spin += delta * (1.4 + cast_pulse * 6.0)
	# Rifle held at the ready across the body; aims as it winds up.
	arm_r.rotation = Vector3(-1.15 - windup_blend * 0.3 + attack_kick * 0.35, 0, 0.05)
	arm_l.rotation = Vector3(-1.05 - windup_blend * 0.25, 0, 0.45)
	_rifle.rotation.x = PI * 0.5 + attack_kick * 0.25
	var glow := 2.5 + windup_blend * 2.0 + attack_kick * 6.0
	_lamp_mat.emission_energy_multiplier = glow
	_barrel_mat.emission_energy_multiplier = 1.6 + windup_blend * 1.5 + attack_kick * 3.0
	_cape.rotation.x = 0.15 + move_blend * 0.35 + sin(time * 2.0) * 0.04
	var mirror_r := 0.55
	var mirror_y := 0.95 + sin(time * 2.0) * 0.04
	var spin_mult := 1.0
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	var fling := -1.0
	match key:
		"Q":
			# Place Mirror: the left hand opens forward and one mirror flies off it.
			arm_l.rotation = Vector3(lerpf(-1.05, -1.6, env), 0, lerpf(0.45, 0.1, env))
			fling = ease01(t * 2.2)
		"W":
			# Focus: rifle to the shoulder, mirrors snap behind and whirl.
			arm_r.rotation.x -= 0.25 * env
			arm_l.rotation = Vector3(-1.45 * env - 1.05 * (1.0 - env), 0, 0.2)
			torso.rotation.x -= 0.08 * env
			mirror_r = lerpf(0.55, 0.38, env)
			spin_mult = 4.0
			_visor_mat.emission_energy_multiplier = 2.2 + 3.0 * env
		"E":
			# Lightstep: drops into a crouch, then springs up out of the flash.
			var crouch := sin(clampf(t * 1.6, 0.0, 1.0) * PI)
			hips.position.y -= 0.22 * crouch
			torso.rotation.x += 0.35 * crouch
			arm_l.rotation = Vector3(0.4 * crouch - 0.6, 0, 0.9 * crouch)
			mirror_y += 0.5 * (1.0 - crouch) * env
		"R":
			# Laser: feet wide, rifle level and steady, barrel charging white.
			hips.position.y -= 0.08 * env
			leg_l.rotation.z = 0.12 * env
			leg_r.rotation.z = -0.12 * env
			torso.rotation = Vector3(-0.05 * env, 0.0, 0.0)
			arm_r.rotation = Vector3(-1.57, 0, 0.0)
			arm_l.rotation = Vector3(-1.5, 0, 0.55)
			_rifle.rotation.x = PI * 0.5
			var charge := ease01(t * 1.25)
			_barrel_mat.emission_energy_multiplier = 1.6 + 6.0 * charge * env
			_lamp_mat.emission_energy_multiplier = 2.5 + 10.0 * charge * env
	if key != "R":
		leg_l.rotation.z = 0.0
		leg_r.rotation.z = 0.0
	for i in _mirrors.size():
		var m := _mirrors[i]
		var ang := _spin * spin_mult + i * PI
		if key == "W":
			ang = PI + (i - 0.5) * 1.2 + sin(_spin * 4.0) * 0.2
		m.position = Vector3(sin(ang) * mirror_r, mirror_y + sin(time * 2.6 + i) * 0.03, cos(ang) * mirror_r * 0.6 - 0.05)
		m.rotation.y = ang + _spin * 2.0 * spin_mult
		m.scale = Vector3.ONE
		if i == 0 and fling >= 0.0:
			# Flung forward and fading as it goes, then back in orbit.
			m.position = m.position.lerp(Vector3(0, 0.9, 1.6), sin(fling * PI))
			m.scale = Vector3.ONE * (1.0 + 0.6 * sin(fling * PI))
	_mirror_mat.emission_energy_multiplier = 1.3 + cast_pulse * 2.0
