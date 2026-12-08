extends ChampionModel
## Vela, Marksman: a slim Halcyon gunner with two folding light-sails on a
## back rig (pale-blue foil with sun-gold seams), a long rifle with a
## sail-shaped stock, and a navigator's cap with goggles. The sails angle
## wider the faster she runs, spread fully when Full Sail is ready, and blaze
## gold through Solar Sail. Death: the sails fold and drift down over her.

var _sails: Array[Node3D] = []
var _sail_mats: Array[StandardMaterial3D] = []
var _seam_mat: StandardMaterial3D
var _rifle: Node3D
var _goggle_mat: StandardMaterial3D

const FOIL := Color("A6E4FF")
const GOLD := Color("F2C14E")


func _build() -> void:
	ability_anims = {"Q": "aim:r", "W": "power", "E": "lunge:l", "R": "raise"}
	death_style = "kneel"
	humanoid({"hip": 0.86, "hip_w": 0.11, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.48, "torso_d": 0.2, "head_r": 0.14, "arm_w": 0.085, "arm_len": 0.54})
	# Navigator's cap with a short brim, goggles pushed up on it.
	part(cyl(0.15, 0.15, 0.07, 14), mat_trim, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.22, 0.02, 0.1), mat_trim, Vector3(0, 0.07, 0.13), Vector3(-8, 0, 0), Vector3.ONE, head)
	_goggle_mat = DarkRelay.glow_mat(FOIL, 1.6)
	for side in [-1.0, 1.0]:
		part(cyl(0.035, 0.035, 0.03, 10), _goggle_mat, Vector3(0.05 * side, 0.13, 0.12), Vector3(80, 0, 0), Vector3.ONE, head)
	part(box(0.34, 0.035, 0.21), mat_team, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Back rig: a mast block and two sails hinged at the shoulders.
	part(box(0.16, 0.42, 0.06), mat_hull, Vector3(0, 0.42, -0.14), Vector3.ZERO, Vector3.ONE, torso)
	_seam_mat = DarkRelay.glow_mat(GOLD, 1.8)
	for side in [-1.0, 1.0]:
		var hinge := pivot(Vector3(0.06 * side, 0.6, -0.17), torso)
		var mat := DarkRelay.glow_mat(FOIL, 0.9)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(FOIL, 0.75)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		# The sail: a thin triangle reaching up and out, with a gold leech seam.
		part(prism(0.55, 0.8, 0.012), mat, Vector3(0.24 * side, 0.12, 0), Vector3(0, 0, -28 * side), Vector3.ONE, hinge)
		# A gold rim: the same triangle a little larger, just behind the foil.
		part(prism(0.55, 0.8, 0.006), _seam_mat, Vector3(0.24 * side, 0.12, -0.012), Vector3(0, 0, -28 * side), Vector3(1.07, 1.05, 1), hinge)
		_sails.append(hinge)
		_sail_mats.append(mat)
	# Long rifle with a sail-shaped stock, held in the right hand.
	_rifle = pivot(Vector3(0, -0.04, 0.05), hand_r)
	part(box(0.05, 0.06, 0.62), mat_hull, Vector3(0, 0, 0.22), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.018, 0.018, 0.3, 8), mat_trim, Vector3(0, 0.02, 0.66), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(prism(0.12, 0.16, 0.04), mat_tint, Vector3(0, -0.04, -0.12), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(box(0.055, 0.015, 0.4), _seam_mat, Vector3(0, 0.04, 0.24), Vector3.ZERO, Vector3.ONE, _rifle)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var ready: bool = champ != null and champ.get("vela_sail_ready") == true
	var solar: bool = champ != null and champ.get("vela_solar_stacks") != null and champ.get("timed_stats") is Dictionary \
			and (champ.timed_stats.has("solar_sail") or champ.vela_remote_solar)
	# Sails open with speed; fully spread when Full Sail is ready.
	var spread := clampf(0.25 + move_blend * 0.45 + (0.35 if ready else 0.0) + cast_pulse * 0.3, 0.0, 1.0)
	for i in _sails.size():
		var side := -1.0 if i == 0 else 1.0
		_sails[i].rotation = Vector3(-0.15 - move_blend * 0.25, 0.35 * side * spread, -0.5 * side * spread + sin(time * 2.2 + i) * 0.03)
		var m := _sail_mats[i]
		m.albedo_color = Color(GOLD if solar else FOIL, 0.8)
		m.emission = GOLD if solar else FOIL
		m.emission_energy_multiplier = 0.7 + (1.6 if solar else 0.0) + (0.6 if ready else 0.0) + cast_pulse * 1.5
	_seam_mat.emission_energy_multiplier = 1.4 + (1.2 if ready else 0.0) + (1.5 if solar else 0.0)
	# Rifle shouldered: right arm forward, left arm supporting.
	arm_r.rotation = Vector3(-1.35 - windup_blend * 0.15 + attack_kick * 0.25, 0, -0.05)
	arm_l.rotation = Vector3(-1.2 - windup_blend * 0.1, 0, 0.45)
	# Keep the barrel level and pointing ahead while the arm is raised.
	_rifle.rotation.x = 1.4 + attack_kick * 0.35


func _death_extra(d: float) -> void:
	# The sails fold down over her.
	for i in _sails.size():
		var side := -1.0 if i == 0 else 1.0
		_sails[i].rotation = Vector3(-0.15 + d * 1.6, 0.1 * side, -0.2 * side * (1.0 - d))
