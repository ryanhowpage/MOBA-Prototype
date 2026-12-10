extends ChampionModel
## Mirage, Enchanter: a desert relay keeper. A hooded sand-dark robe over
## light legs, a lilac glass veil, a sash that streams behind her, a lantern
## of heat-light in her left hand, and two faint shimmer copies of her that
## drift at her sides. Each spell has its own pose over the cast pulse:
##   Q Heat Haze: lifts the lantern toward the ally and it flares.
##   W Double: both arms sweep out wide and one copy steps away from her.
##   E Fade: she thins out, the copies close in around her, the veil glows.
##   R Oasis: kneels and presses the lantern to the ground; the copies rise
##            and circle her like a heat shimmer.

var _decoys: Array[Node3D] = []
var _decoy_mats: Array[StandardMaterial3D] = []
var _lantern_mat: StandardMaterial3D
var _veil_mat: StandardMaterial3D
var _sash: Node3D
var _robe: Node3D


func _build() -> void:
	ability_anims = {"Q": "bless", "W": "summon", "E": "spin", "R": "raise"}
	death_style = "crumple"
	humanoid({"hip": 1.0, "hip_w": 0.09, "leg_w": 0.1, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1})
	stride = 0.42
	var sand := DarkRelay.hull_mat(Color(0.42, 0.32, 0.26))
	DarkRelay.add_rim(sand, team_color, 0.04, 2.0)
	var gold := DarkRelay.glow_mat(Color(1.0, 0.82, 0.5), 1.2)
	# Robe skirt hanging from the hips (the legs show below it as she walks).
	_robe = pivot(Vector3.ZERO, hips)
	robe = _robe
	part(cyl(0.2, 0.36, 0.62, 12), sand, Vector3(0, -0.28, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(cyl(0.365, 0.365, 0.035, 12), mat_team, Vector3(0, -0.58, 0), Vector3.ZERO, Vector3.ONE, _robe)
	# Over-robe on the chest with a gold clasp.
	part(box(0.4, 0.46, 0.26), sand, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.045, 8), gold, Vector3(0, 0.6, 0.14), Vector3.ZERO, Vector3.ONE, torso)
	# The sash streaming behind.
	_sash = pivot(Vector3(0, 0.3, -0.13), torso)
	part(box(0.1, 0.55, 0.02), mat_tint, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, _sash)
	# Hood and glass veil.
	part(sphere(0.15, 12), sand, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.1), head)
	part(cyl(0.04, 0.2, 0.32, 10), sand, Vector3(0, 0.1, -0.05), Vector3(-14, 0, 0), Vector3.ONE, head)
	_veil_mat = glass_mat(tint, 0.6, 1.6)
	part(box(0.2, 0.18, 0.02), _veil_mat, Vector3(0, -0.02, 0.15), Vector3.ZERO, Vector3.ONE, head)
	# Wide sleeves.
	for arm in [arm_l, arm_r]:
		part(cyl(0.07, 0.14, 0.34, 8), sand, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Lantern of heat-light in the left hand.
	_lantern_mat = DarkRelay.glow_mat(Color(1.0, 0.86, 0.6).lerp(tint, 0.3), 2.4)
	part(cyl(0.02, 0.02, 0.12, 6), gold, Vector3(0, -0.08, 0.04), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.08, 10), _lantern_mat, Vector3(0, -0.2, 0.04), Vector3.ZERO, Vector3.ONE, hand_l)
	part(torus(0.07, 0.095, 10), gold, Vector3(0, -0.2, 0.04), Vector3.ZERO, Vector3.ONE, hand_l)
	# Two shimmer copies of her drifting at her sides.
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(tint, 0.22, 1.0)
		part(cyl(0.18, 0.34, 0.85, 10), m, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.34, 0.46, 0.2), m, Vector3(0, 1.28, 0), Vector3.ZERO, Vector3.ONE, g)
		part(sphere(0.14, 10), m, Vector3(0, 1.66, 0), Vector3.ZERO, Vector3.ONE, g)
		_decoys.append(g)
		_decoy_mats.append(m)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Lantern carried low in front, the right hand open at her side.
	arm_l.rotation = Vector3(-0.9 - windup_blend * 0.4, 0, 0.25)
	arm_r.rotation.x -= windup_blend * 1.0 - attack_kick * 0.4
	_sash.rotation.x = 0.2 + move_blend * 0.6 + sin(time * 2.4) * 0.08
	_robe.rotation.x = -move_blend * 0.08
	var spread := 0.75
	var lift := 0.0
	var ghost_a := 0.22
	var self_fade := 0.0
	var step_out := 0.0
	var circle := false
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Heat Haze: lantern raised toward the ally, flaring.
			arm_l.rotation = Vector3(-1.7 * env - 0.9 * (1.0 - env), 0, 0.15)
			_lantern_mat.emission_energy_multiplier = 2.4 + 5.0 * env
		"W":
			# Double: arms sweep wide and a copy steps out from her.
			arm_l.rotation = Vector3(-0.9, 0, 0.25 + 1.1 * env)
			arm_r.rotation = Vector3(-0.6, 0, -0.25 - 1.1 * env)
			step_out = ease01(t * 2.0)
			ghost_a = 0.22 + 0.25 * env
		"E":
			# Fade: she thins out and the copies close in around her.
			self_fade = env
			spread = lerpf(0.75, 0.25, env)
			ghost_a = 0.35 * env + 0.22 * (1.0 - env)
			_veil_mat.emission_energy_multiplier = 1.6 + 3.0 * env
		"R":
			# Oasis: kneels and sets the lantern down; the copies circle.
			var kneel := sin(clampf(t * 1.4, 0.0, 1.0) * PI * 0.5) * env
			hips.position.y -= 0.35 * kneel
			leg_l.rotation.x = -0.9 * kneel
			leg_r.rotation.x = 0.4 * kneel
			torso.rotation.x += 0.3 * kneel
			arm_l.rotation = Vector3(-0.3 * kneel - 0.9 * (1.0 - kneel), 0, 0.1)
			_lantern_mat.emission_energy_multiplier = 2.4 + 6.0 * env
			lift = 0.4 * env
			circle = true
	if key != "Q" and key != "R":
		_lantern_mat.emission_energy_multiplier = 2.4 + windup_blend * 1.5 + attack_kick * 2.0
	if key != "E":
		_veil_mat.emission_energy_multiplier = 1.6 + cast_pulse
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		var g := _decoys[i]
		if circle:
			var ang := time * 3.0 + i * PI
			g.position = Vector3(sin(ang) * 1.0, lift + sin(time * 4.0 + i) * 0.05, cos(ang) * 1.0)
		else:
			var sp := spread + sin(time * 1.1 + i) * 0.1
			if i == 0:
				sp += step_out * 1.0
			g.position = Vector3(sp * s, sin(time * 1.8 + 1.0 + i) * 0.04 + lift, -0.2)
		g.rotation.y = sin(time * 0.7 + i) * 0.2
		g.scale = Vector3.ONE * (0.85 + sin(time * 7.0 + i * 3.0) * 0.015)
		_decoy_mats[i].albedo_color.a = ghost_a * (0.85 + 0.15 * sin(time * 5.0 + i))
	# Fade: her own body goes see-through for the cast.
	scale = Vector3.ONE * (1.0 - 0.06 * self_fade)
