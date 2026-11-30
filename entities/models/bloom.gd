extends ChampionModel
## Bloom, Enchanter: a hooded figure in a respirator carrying a glass
## greenhouse dome on its back, plants glowing inside, with spore puffs
## drifting around. The filters and spores flare on a cast.

var _dome: Node3D
var _spores: Array[Node3D] = []
var _filter_mat: StandardMaterial3D
var _plant_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "bless:r", "W": "thrust", "E": "plant:l", "R": "raise"}
	death_style = "kneel"
	humanoid({"hip": 0.85, "torso_w": 0.44, "torso_h": 0.55, "torso_d": 0.3, "head_r": 0.17, "arm_len": 0.58})
	# Long coat skirt to the knees.
	part(cyl(0.24, 0.34, 0.6, 8), mat_hull, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Hood and respirator with two filter lights.
	part(cyl(0.08, 0.21, 0.32, 8), mat_hull, Vector3(0, 0.1, -0.02), Vector3(-10, 0, 0), Vector3.ONE, head)
	part(box(0.16, 0.12, 0.1), mat_trim, Vector3(0, -0.06, 0.15), Vector3.ZERO, Vector3.ONE, head)
	_filter_mat = DarkRelay.glow_mat(tint, 2.2)
	for s in [-1.0, 1.0]:
		part(cyl(0.045, 0.045, 0.05, 8), _filter_mat, Vector3(0.09 * s, -0.08, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	# Seed cartridges on the belt.
	for i in 4:
		part(cyl(0.025, 0.025, 0.1, 6), mat_tint, Vector3(-0.15 + i * 0.1, 0.22, 0.17), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.04, 0.31), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Greenhouse dome on the back.
	_dome = pivot(Vector3(0, 0.62, -0.32), torso)
	part(cyl(0.3, 0.3, 0.08, 12), mat_trim, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _dome)
	part(sphere(0.3, 14), glass_mat(tint, 0.18), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1.15, 1), _dome)
	_plant_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		part(cyl(0.0, 0.06, 0.26 + i * 0.04, 5), _plant_mat, Vector3(cos(a) * 0.12, -0.08, sin(a) * 0.12), Vector3(0, 0, 0), Vector3.ONE, _dome)
	# Drifting spore puffs.
	var spore_mat := glass_mat(tint, 0.7)
	for i in 4:
		var sp := pivot(Vector3.ZERO, self)
		part(sphere(0.06, 8), spore_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, sp)
		_spores.append(sp)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation.x += -windup_blend * 0.8 - attack_kick * 0.6
	_filter_mat.emission_energy_multiplier = 1.8 + windup_blend * 2.0 + cast_pulse * 4.0
	_plant_mat.emission_energy_multiplier = 1.2 + cast_pulse * 3.0
	var spread := 0.75 + cast_pulse * 0.9
	for i in _spores.size():
		var a := time * 0.7 + TAU * i / _spores.size()
		_spores[i].position = Vector3(cos(a) * spread, 1.1 + sin(time * 1.3 + i * 1.7) * 0.35, sin(a) * spread)
		_spores[i].scale = Vector3.ONE * (1.0 + cast_pulse)
