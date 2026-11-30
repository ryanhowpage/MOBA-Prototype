extends ChampionModel
## Redshift, Assassin: a Drifter courier who once outran light. Lean and
## light on her feet, in a close-fitting dark suit striped in her red-shifted
## pink, a swept visor, small shoulder fins like a racing hull and a long
## scarf that streams behind her. A glowing blade of light runs along her
## right forearm. Two faint red afterimages of her trail behind, further back
## the faster she moves. Each spell has its own move: a thrust as she slips
## through (Q), a gathering crouch as Blur kicks in (W), a vanish as she
## swaps with her image (E) and a pointed aim as she marks Light Delay's
## target (R). She falls forward, still running, when she dies.

var _scarf: Node3D
var _scarf_links: Array = []
var _ghosts: Array[Node3D] = []
var _ghost_mats: Array = []
var _blade_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _stripe_mat: StandardMaterial3D


func _build() -> void:
	ability_anims = {"Q": "thrust:r", "W": "power", "E": "vanish", "R": "aim:r"}
	death_style = "forward"
	var suit := DarkRelay.hull_mat(Color(0.08, 0.05, 0.07))
	suit.roughness = 0.4
	suit.metallic = 0.35
	DarkRelay.add_rim(suit, team_color, 0.035, 2.0)
	mat_hull = suit
	humanoid({"hip": 1.0, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.34, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.6})
	lean = 0.34
	stride = 0.8
	step_rate = 14.0
	arm_swing = 0.55
	_stripe_mat = DarkRelay.glow_mat(tint, 1.6)
	# Suit stripes down the torso and legs.
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.46, 0.02), _stripe_mat, Vector3(0.1 * s, 0.28, 0.115), Vector3(0, 0, 6 * s), Vector3.ONE, torso)
	part(box(0.35, 0.04, 0.23), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.025, 0.7, 0.02), _stripe_mat, Vector3(0.065, -0.45, 0.0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.12, 0.06, 0.24), mat_trim, Vector3(0, -0.95, 0.05), Vector3(-8, 0, 0), Vector3.ONE, leg)
	# Shoulder fins like a racing hull.
	for s in [-1.0, 1.0]:
		part(prism(0.05, 0.22, 0.16), suit, Vector3(0.2 * s, 0.6, -0.04), Vector3(-30, 0, -60 * s), Vector3.ONE, torso)
	# Swept helmet and visor.
	head = pivot(Vector3(0, 0.76, 0.02), torso)
	part(sphere(0.15, 12), suit, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.0, 1.15), head)
	part(prism(0.06, 0.2, 0.1), suit, Vector3(0, 0.08, -0.14), Vector3(-70, 0, 0), Vector3.ONE, head)
	_visor_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.35), 2.6)
	part(box(0.24, 0.035, 0.06), _visor_mat, Vector3(0, 0.02, 0.13), Vector3(0, 0, 0), Vector3.ONE, head)
	# The scarf: a collar and five links that stream behind.
	_scarf = pivot(Vector3(0, 0.7, -0.1), torso)
	part(cyl(0.13, 0.15, 0.08, 10), mat_tint, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, _scarf)
	var parent: Node3D = _scarf
	for i in 5:
		var link := pivot(Vector3(0.0, 0.0, -0.08 if i == 0 else -0.17), parent)
		part(box(0.12 - i * 0.015, 0.02, 0.18), mat_tint, Vector3(0.0, 0.0, -0.09), Vector3.ZERO, Vector3.ONE, link)
		_scarf_links.append(link)
		parent = link
	# The blade of light along the right forearm.
	_blade_mat = DarkRelay.glow_mat(tint, 2.2)
	part(prism(0.04, 0.5, 0.02), _blade_mat, Vector3(0, -0.05, 0.24), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Two fading afterimages that trail behind.
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(Color(1.0, 0.2 + i * 0.1, 0.3), 0.2 - i * 0.08, 1.0)
		_ghost_mats.append(m)
		part(box(0.32, 0.5, 0.2), m, Vector3(0, 1.4, 0), Vector3(18, 0, 0), Vector3.ONE, g)
		part(sphere(0.14, 8), m, Vector3(0, 1.82, 0.12), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.28, 0.9, 0.16), m, Vector3(0, 0.5, 0), Vector3(-6, 0, 0), Vector3.ONE, g)
		_ghosts.append(g)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var env := cast_env()
	# Basic attack: a fast forearm jab with the light blade.
	arm_r.rotation.x -= windup_blend * 1.5 + attack_kick * 0.7
	var blade := 2.2 + windup_blend * 2.5 + attack_kick * 3.0
	var trail := 0.12 + move_blend * 0.55
	var visor := 2.6
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				# Slip: her images stretch out behind the dash.
				trail += 0.9 * env
				blade += 4.0 * env
			"W":
				# Blur: the stripes flare and the images pull in tight.
				trail = lerpf(trail, 0.25, env)
				_stripe_mat.emission_energy_multiplier = 1.6 + 4.0 * env
			"E":
				# Recall Image: she flickers almost out as the images flash.
				visor = lerpf(visor, 0.5, env)
				trail += 0.4 * env
			"R":
				# Light Delay: the visor locks on bright.
				visor += 5.0 * env
				blade += 2.0 * env
	if cast_key != "W" or cast_pulse <= 0.0:
		_stripe_mat.emission_energy_multiplier = 1.6 + move_blend * 0.8
	for i in _ghosts.size():
		var d := trail * (i + 1)
		_ghosts[i].position = Vector3(0, 0, -d)
		_ghosts[i].visible = d > 0.2
	# The scarf hangs down her back at rest and streams out behind as she runs
	# (a negative tilt droops the links, which reach back along -Z).
	_scarf.rotation.x = -0.9 + move_blend * 0.75 + sin(time * 5.0) * 0.05
	for i in _scarf_links.size():
		_scarf_links[i].rotation.x = -0.12 * (1.0 - move_blend) + sin(time * 7.0 + i * 0.8) * (0.04 + move_blend * 0.1)
	_blade_mat.emission_energy_multiplier = blade
	_visor_mat.emission_energy_multiplier = visor
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## Her afterimages catch up and fade into her as she falls.
func _death_extra(d: float) -> void:
	for i in _ghosts.size():
		_ghosts[i].position = Vector3(0, 0, -0.3 * (i + 1) * (1.0 - ease01(d)))
		_ghosts[i].visible = d < 0.8
