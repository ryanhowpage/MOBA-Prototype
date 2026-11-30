extends ChampionModel
## Spall, Marksman: a lanky ore miner in a striped hazard suit and a round
## helmet with a violet-fogged visor, holding a mining rifle longer than he is
## tall with a nebula crystal round glowing at the muzzle. Violet dust puffs
## from his suit joints; the rifle kicks back on each shot.

var _gun: Node3D
var _crystal_mat: StandardMaterial3D
var _dust: Array[MeshInstance3D] = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "aim:r", "W": "leap", "E": "power", "R": "slam"}
	death_style = "back"
	humanoid({"hip": 1.02, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.24, "head_r": 0.17, "arm_w": 0.09, "arm_len": 0.62})
	stride = 0.6
	# Helmet visor fogged violet.
	part(sphere(0.12, 10), glass_mat(DarkRelay.NEBULA, 0.75, 1.3), Vector3(0, 0, 0.09), Vector3.ZERO, Vector3(1.1, 0.8, 0.6), head)
	# Hazard chevrons across the chest.
	for i in 3:
		part(box(0.08, 0.025, 0.02), mat_tint, Vector3(-0.1 + i * 0.1, 0.62, 0.13), Vector3(0, 0, 40), Vector3.ONE, torso)
	part(box(0.4, 0.04, 0.26), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The long rifle, held at the shoulder.
	_gun = pivot(Vector3(-0.12, 0.55, 0.18), torso)
	part(box(0.09, 0.1, 1.9), mat_hull, Vector3(0, 0, 0.6), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.14, 0.16, 0.38), mat_trim, Vector3(0, -0.04, -0.2), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.025, 0.025, 1.6), mat_team, Vector3(0.05, 0.03, 0.6), Vector3.ZERO, Vector3.ONE, _gun)
	_crystal_mat = glass_mat(DarkRelay.NEBULA.lightened(0.3), 0.9, 2.0)
	part(prism(0.1, 0.16, 0.1), _crystal_mat, Vector3(0, 0, 1.6), Vector3(90, 0, 0), Vector3.ONE, _gun)
	# Dust at the joints.
	var dust_mat := glass_mat(DarkRelay.NEBULA.lightened(0.2), 0.5, 1.0)
	for i in 5:
		_dust.append(part(sphere(0.035, 6), dust_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-1.35, 0, -0.25)
	arm_l.rotation = Vector3(-1.45, 0, 0.55)
	_gun.position.z = 0.18 - attack_kick * 0.12
	_gun.rotation.x = -attack_kick * 0.15 - cast_pulse * 0.1
	_crystal_mat.emission_energy_multiplier = 2.0 + windup_blend * 2.0 + attack_kick * 3.0
	for i in _dust.size():
		var t := fmod(time * 0.8 + i * 0.21, 1.0)
		var base := Vector3([-0.12, 0.12, -0.2, 0.2, 0.0][i], [1.0, 1.0, 1.45, 1.45, 0.55][i], -0.05)
		_dust[i].position = base + Vector3(0, t * 0.4, -t * 0.2)
		_dust[i].scale = Vector3.ONE * (1.0 - t) * 1.4
