extends ChampionModel
## Umbra, Warden: a tall, broad figure in dark faceted plate with a round
## black visor-disc for a head, a thin gold corona ring burning behind it and
## crescent-moon pauldrons. The corona brightens with his Eclipse shield and
## flares on casts; star specks drift in the visor.

var _corona: MeshInstance3D
var _corona_mat: StandardMaterial3D
var _stars: Array[MeshInstance3D] = []
var _gauntlet_mat: StandardMaterial3D


func _build() -> void:
	ability_anims = {"Q": "sweep:r", "W": "raise", "E": "lunge:l", "R": "slam"}
	death_style = "kneel"
	humanoid({"hip": 0.95, "hip_w": 0.14, "leg_w": 0.16, "torso_w": 0.5, "torso_h": 0.56, "torso_d": 0.3, "head_r": 0.17, "arm_w": 0.12, "arm_len": 0.6})
	# Faceted chest plates.
	for side in [-1.0, 1.0]:
		part(prism(0.24, 0.3, 0.06), mat_hull, Vector3(0.12 * side, 0.32, 0.16), Vector3(0, 0, 180), Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.3), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Head: a black disc visor, edge-on to the sides, with star specks.
	var void_mat := DarkRelay.glow_mat(Color(0.05, 0.04, 0.09), 0.3)
	part(cyl(0.2, 0.2, 0.08, 20), void_mat, Vector3(0, 0.02, 0.02), Vector3(90, 0, 0), Vector3.ONE, head)
	var star_mat := DarkRelay.glow_mat(Color(1.0, 0.95, 0.8), 3.0)
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.4
		_stars.append(part(sphere(0.012, 4), star_mat, Vector3(cos(ang) * 0.1, sin(ang) * 0.1, 0.07), Vector3.ZERO, Vector3.ONE, head))
	# The corona: a thin gold ring standing behind the head.
	_corona_mat = DarkRelay.glow_mat(Color("FFC857"), 2.5)
	_corona = part(torus(0.24, 0.27, 28), _corona_mat, Vector3(0, 0.02, -0.06), Vector3(90, 0, 0), Vector3.ONE, head)
	# Crescent-moon pauldrons.
	for side in [-1.0, 1.0]:
		var p := pivot(Vector3(0.3 * side, 0.52, 0), torso)
		part(torus(0.1, 0.16, 16), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 1, 0.55), p)
		part(box(0.05, 0.05, 0.22), _corona_mat, Vector3(0.05 * side, 0.12, 0), Vector3.ZERO, Vector3.ONE, p)
	# Heavy gauntlets with a gold seam.
	_gauntlet_mat = DarkRelay.glow_mat(Color("E0A030"), 1.6)
	for hand in [hand_l, hand_r]:
		part(box(0.17, 0.17, 0.2), mat_hull, Vector3(0, -0.02, 0.02), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.18, 0.02, 0.05), _gauntlet_mat, Vector3(0, 0.05, 0.1), Vector3.ZERO, Vector3.ONE, hand)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var shield_k := 0.0
	if champ != null and "shield" in champ and champ.max_hp > 0.0:
		shield_k = clampf(champ.shield / (champ.max_hp * 0.25), 0.0, 1.0)
	_corona_mat.emission_energy_multiplier = 1.6 + shield_k * 2.5 + cast_pulse * 3.0
	_corona.scale = Vector3.ONE * (1.0 + cast_pulse * 0.35 + shield_k * 0.1)
	_corona.rotation.z = time * 0.6
	for i in _stars.size():
		_stars[i].visible = fmod(time * 0.9 + i * 0.31, 1.0) < 0.7
	# A slow, heavy stance: arms held a little out, a punch on attacks.
	arm_l.rotation = Vector3(-0.25 - attack_kick * 0.2, 0, 0.25)
	arm_r.rotation = Vector3(-0.3 - windup_blend * 0.9 - attack_kick * 0.9, 0, -0.2)
	torso.rotation.y += attack_kick * 0.25


func _death_extra(d: float) -> void:
	# The corona flickers out as he sinks into shadow.
	_corona.visible = fmod(d * 9.0, 1.0) < maxf(0.0, 1.0 - d * 1.2)
