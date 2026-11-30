extends ChampionModel
## Sable, Assassin: Halcyon's night watch. A near-black hooded figure in a
## ragged half-cloak flecked with faint star specks, a single thin blue eye
## line under the hood, and a long crescent blade in the right hand whose
## edge is the only bright thing on her. A short throwing knife rides in the
## left hand and three small crescent charms hang from the belt, one for each
## mark she can stack. The blade edge brightens while an attack winds up.
## Each spell has its own move: a wide cut (Q), a left-handed knife throw
## (W), a step into the dark (E) and a whirl of the blade as every mark
## detonates (R), with the cloak flaring on her ultimate. She sinks to one
## knee when she falls.

var _blade: Node3D
var _cloak: Node3D
var _cloak_strips: Array = []
var _knife: Node3D
var _edge: StandardMaterial3D
var _eye: StandardMaterial3D
var _charm_mat: StandardMaterial3D
var _specks: Array = []


func _build() -> void:
	ability_anims = {"Q": "sweep:r", "W": "throw:l", "E": "vanish", "R": "spin:r"}
	death_style = "kneel"
	death_side = 1.0
	var black := DarkRelay.hull_mat(Color(0.02, 0.025, 0.05))
	black.roughness = 0.55
	DarkRelay.add_rim(black, team_color, 0.03, 1.6)
	mat_hull = black
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.09, "arm_len": 0.6})
	lean = 0.3
	stride = 0.7
	arm_swing = 0.35
	var cloth := DarkRelay.hull_mat(Color(0.03, 0.035, 0.08))
	cloth.roughness = 0.9
	# Hood and the single eye line.
	part(cyl(0.05, 0.24, 0.36, 10), black, Vector3(0, 0.08, -0.05), Vector3(-14, 0, 0), Vector3.ONE, head)
	part(box(0.26, 0.05, 0.12), black, Vector3(0, 0.12, 0.1), Vector3(-20, 0, 0), Vector3.ONE, head)
	_eye = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.25), 3.0)
	part(box(0.2, 0.015, 0.04), _eye, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# Wrapped torso, a team-lit sash and pauldrons like folded wings.
	part(box(0.37, 0.03, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3(0, 0, -18), Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(prism(0.16, 0.12, 0.2), black, Vector3(0.21 * s, 0.6, 0), Vector3(0, 0, -70 * s), Vector3.ONE, torso)
	part(box(0.34, 0.06, 0.24), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Three crescent charms on the belt.
	_charm_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 3:
		part(torus(0.025, 0.04, 10), _charm_mat, Vector3(-0.1 + i * 0.1, -0.06, 0.13), Vector3(90, 0, 0), Vector3(1, 1, 0.5), torso)
	# Ragged half-cloak, longer on the left, with faint star specks.
	_cloak = pivot(Vector3(0.06, 0.68, -0.13), torso)
	for i in 5:
		var strip := part(prism(0.14, 0.86 - i * 0.12, 0.02), cloth, Vector3(-0.2 + i * 0.1, -0.42 + i * 0.06, -0.02 * i), Vector3(0, 0, 180 + (i - 2.0) * 5), Vector3.ONE, _cloak)
		_cloak_strips.append(strip)
		var speck := part(sphere(0.012, 4), DarkRelay.glow_mat(Color(0.75, 0.82, 1.0), 2.0), Vector3(0, 0.1 - 0.1 * float(i % 3), -0.015), Vector3.ZERO, Vector3.ONE, strip)
		_specks.append(speck)
	for leg in [leg_l, leg_r]:
		part(box(0.14, 0.3, 0.16), cloth, Vector3(0, -0.26, 0.01), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.12, 0.08, 0.22), mat_trim, Vector3(0, -0.9, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# The crescent blade: a dark arc with a bright edge.
	_blade = pivot(Vector3(0, -0.04, 0.04), hand_r)
	_edge = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.3), 2.4)
	part(cyl(0.02, 0.02, 0.26, 6), mat_trim, Vector3(0, 0, 0.04), Vector3(90, 0, 0), Vector3.ONE, _blade)
	for i in 7:
		var a := i * 0.24
		var p := Vector3(0, 0.55 * (1.0 - cos(a)), 0.16 + 0.55 * sin(a))
		part(box(0.03, 0.1 - i * 0.008, 0.16), black, p, Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)
		part(box(0.012, 0.02, 0.16), _edge, p + Vector3(0, -0.05 * cos(a), 0.05 * sin(a)), Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)
	# The throwing knife in the left hand.
	_knife = pivot(Vector3(0, -0.06, 0.02), hand_l)
	part(prism(0.04, 0.22, 0.015), _edge, Vector3(0, -0.1, 0), Vector3(180, 0, 0), Vector3.ONE, _knife)
	part(box(0.03, 0.06, 0.03), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, _knife)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var env := cast_env()
	var t := cast_t()
	# The cloak trails with speed and breathes at rest.
	_cloak.rotation.x = -0.1 - move_blend * 0.55 + sin(time * 3.0) * 0.05
	for i in _cloak_strips.size():
		_cloak_strips[i].rotation.x = sin(time * 4.0 + i * 0.9) * 0.06 * (0.4 + move_blend)
	# Basic attack: the blade arm draws back, then the edge flashes on release.
	arm_r.rotation = Vector3(-0.4 - windup_blend * 1.6 + attack_kick * 1.0, 0, -0.2 - windup_blend * 0.3)
	var edge := 2.4 + windup_blend * 3.0 + attack_kick * 3.0
	var eye := 3.0
	_knife.visible = true
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				edge += 5.0 * env
			"W":
				# The knife leaves her hand halfway through the throw.
				_knife.visible = t < 0.45
				edge += 2.0 * env
			"E":
				# Step: she dims to almost nothing as she slips through the dark.
				eye += 4.0 * env
				edge = lerpf(edge, 0.4, env)
			"R":
				# Dead of Night: the cloak flares out and every edge blazes.
				_cloak.rotation.x = lerpf(_cloak.rotation.x, -1.3, env)
				edge += 7.0 * env
				eye += 5.0 * env
	_edge.emission_energy_multiplier = edge
	_eye.emission_energy_multiplier = eye
	_charm_mat.emission_energy_multiplier = 1.4 + sin(time * 2.2) * 0.4 + (3.0 * env if cast_key == "R" else 0.0)
	for i in _specks.size():
		_specks[i].visible = fmod(time * 0.7 + i * 0.37, 1.0) < 0.75
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## The blade slips from her hand as she kneels.
func _death_extra(d: float) -> void:
	_blade.rotation.x = lerpf(0.0, 1.2, ease01(d))
