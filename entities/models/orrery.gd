extends ChampionModel
## Orrery, Enchanter: a clockwork model of the home system. A brass-jointed
## figure in dark periwinkle plating with a gear halo turning behind her head,
## a glowing sun in her chest and three small planets on thin brass arms that
## orbit her at different speeds. Each spell has its own pose: a bow and a
## two-handed lift that sets a planet on an ally's orbit (Q), both arms
## pointing forward as the planets line up (W), a winding twist of the body
## that spins them up (E), and arms flung wide as the full system unfolds (R).

var _gear: Node3D
var _planets: Array[Node3D] = []
var _arms: Array[MeshInstance3D] = []
var _sun_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _phase := [0.0, 2.1, 4.2]
## Pivots of the sculpted mesh: the winding key in her back (turns round its
## own Z axis), the hoop skirt and the school bell on her belt (both swing).
var _key: Node3D
var _hoops: Node3D
var _bell: Node3D


func _build() -> void:
	# Each ability has its own pose in _pose() (by cast_key), and the death
	# its own fall (ChampionModel death styles) with a flourish below.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	var plate := DarkRelay.hull_mat(Color(0.22, 0.24, 0.38))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 0.97, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.52, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.09})
	# Motion: clockwork poise, a quick shallow tick of a breath and a stately
	# rolling step; now and then she cocks her head, gear halo tipping, to check
	# her own alignment. Every spell winds her up through the hips.
	motion_style({
		"breath_rate": 2.8, "breath": 0.6, "sway_rate": 1.4, "sway": 0.5,
		"fidget": "tilt", "fidget_every": 7.5, "fidget_len": 1.5,
		"bounce": 0.1, "hip_roll": 0.5, "swagger": 0.6, "nod": 0.4, "tilt": 0.3,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 4.5,
		"cast_snap": 2.3, "cast_accent": "twist", "cast_amp": 1.3,
	})
	stride = 0.46
	arm_swing = 0.28
	var brass := DarkRelay.hull_mat(Color(0.62, 0.48, 0.22))
	brass.metallic = 0.8
	brass.roughness = 0.3
	# Face dial and the gear halo.
	part(cyl(0.05, 0.05, 0.04, 8), mat_core, Vector3(0, 0.02, 0.14), Vector3(90, 0, 0), Vector3.ONE, head)
	part(box(0.006, 0.05, 0.01), brass, Vector3(0, 0.035, 0.165), Vector3.ZERO, Vector3.ONE, head)
	_gear = pivot(Vector3(0, 0.06, -0.17), head)
	part(torus(0.2, 0.26, 16), brass, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.4, 1), _gear)
	for i in 10:
		var a := TAU * i / 10.0
		part(box(0.06, 0.07, 0.03), brass, Vector3(sin(a) * 0.28, cos(a) * 0.28, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _gear)
	# Brass ball joints at hips and shoulders.
	for j in [leg_l, leg_r, arm_l, arm_r]:
		part(sphere(0.07, 8), brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, j)
	for leg in [leg_l, leg_r]:
		part(torus(0.06, 0.09, 10), brass, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 0.5, 1), leg)
	# The chest sun in a brass ring.
	part(cyl(0.11, 0.11, 0.05, 14), brass, Vector3(0, 0.48, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	_sun_mat = DarkRelay.glow_mat(Color(1.0, 0.82, 0.45), 2.5)
	part(sphere(0.07, 10), _sun_mat, Vector3(0, 0.48, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.41, 0.04, 0.26), mat_team, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.04, 0.2, 0.02), DarkRelay.glow_mat(tint, 1.3), Vector3(0, 0.28, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	_hand_mat = DarkRelay.glow_mat(tint.lightened(0.2), 1.0)
	part(sphere(0.065, 8), _hand_mat, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(sphere(0.06, 8), brass, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Three planets on brass arms at different heights.
	var cols := [tint.lightened(0.15), Color(1.0, 0.7, 0.45), tint.lerp(Color(0.78, 0.6, 1.0), 0.6)]
	for i in 3:
		var o := pivot(Vector3(0, 1.15 + i * 0.22, 0))
		var r := 0.6 + i * 0.17
		_arms.append(part(box(0.012, 0.012, r), brass, Vector3(0, 0, r * 0.5), Vector3.ZERO, Vector3.ONE, o))
		part(sphere(0.1 - i * 0.015, 10), DarkRelay.glow_mat(cols[i], 1.8), Vector3(0, 0, r), Vector3.ZERO, Vector3.ONE, o)
		if i == 1:
			part(torus(0.12, 0.15, 14), brass, Vector3(0, 0, r), Vector3(20, 0, 0), Vector3(1, 0.3, 1), o)
		_planets.append(o)
	# Last, so the nodes above keep their numbers.
	_key = pivot(Vector3(0, 0.40, -0.17), torso)
	_hoops = pivot(Vector3(0, 0.02, 0), hips)
	_bell = pivot(Vector3(0.155, -0.03, 0.135), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.6, 0, 0.35)
	arm_r.rotation.x -= windup_blend * 1.1 + attack_kick * 0.3
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 3.5 + attack_kick * 4.5
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var speed := 1.0
	var align := 0.0
	var sun := 2.5
	var reach := 0.0
	_gear.rotation.x = 0.0
	if cast > 0.0:
		match cast_key:
			"Q":
				# Set Orbit: a bow with both hands cupped low, then a lift up
				# and over to the side that sets a planet on its new orbit.
				var lift := ease01(t / 0.18)
				torso.rotation.x += (0.4 - 0.6 * lift) * env
				torso.rotation.z += 0.28 * lift * env
				head.rotation.x -= 0.35 * lift * env
				_arm(arm_l, Vector3(lerpf(-0.35, -2.4, lift), 0.0, 0.15 + 0.35 * lift), env)
				_arm(arm_r, Vector3(lerpf(-0.5, -2.1, lift), 0.0, -0.15), env)
				_gear.rotation.x = -0.5 * lift * env
				reach = 0.6 * lift * env
			"W":
				# Align: both arms pointing ahead, the planets lining up behind them.
				arm_l.rotation = Vector3(-1.5 * env, 0, -0.1)
				arm_r.rotation = Vector3(-1.5 * env, 0, 0.1)
				align = env
				sun += 2.0 * env
			"E":
				# Spin: a winding twist of the body, planets racing.
				torso.rotation.y = sin(t * TAU) * 0.6 * env
				arm_l.rotation = Vector3(-0.5, 0, 1.0 * env)
				arm_r.rotation = Vector3(-0.5, 0, -1.0 * env)
				speed = 6.0
			"R":
				# Grand Orrery: arms flung wide, the system unfolding.
				var open := ease01(t * 2.0)
				arm_l.rotation = Vector3(-0.3, 0, 1.6 * open * env)
				arm_r.rotation = Vector3(-0.3, 0, -1.6 * open * env)
				hips.position.y += 0.05 * env
				speed = 3.0
				sun += 5.0 * env
	# Idle flourish (tilt): the gear halo tips with her head and the planets
	# lift on their arms.
	var fw := flourish()
	_gear.rotation.x += 0.35 * fw
	_gear.rotation.z = time * 0.7 * speed
	for i in _planets.size():
		_phase[i] += delta * (1.3 - i * 0.35) * speed
		var free_a: float = _phase[i]
		# Align: every planet swings to point the way she faces (+Z).
		_planets[i].rotation.y = lerp_angle(free_a, 0.0, align)
		var stretch := 1.0 + 0.4 * (cast_pulse if cast_key == "R" else 0.0)
		if i == 0:
			stretch += reach
		_planets[i].scale = Vector3(1, 1, stretch)
		_planets[i].position.y = 1.15 + i * 0.22 + 0.06 * (i + 1) * fw
	_sun_mat.emission_energy_multiplier = sun + sin(time * 1.5) * 0.4
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## Death: the clockwork winds down, its planets sagging to a stop.
func _death_extra(d: float) -> void:
	for i in _planets.size():
		_planets[i].position.y = lerpf(1.15 + i * 0.22, 0.25 + i * 0.08, ease01(d))
