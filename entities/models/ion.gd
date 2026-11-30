extends ChampionModel
## Ion, Mage: a deep-hooded figure with only two lime eye points showing, a
## dish antenna aimed forward on the right shoulder, a ragged cape, and a
## live lime arc jumping between the hands. The arc flashes on an attack and
## crackles hard, with the dish lighting up, on a cast.

var _arc: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _dish_mat: StandardMaterial3D
var _cape: Array[Node3D] = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "throw:r", "W": "plant:l", "E": "sweep:r", "R": "thrust"}
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.26, "head_r": 0.0, "arm_len": 0.58})
	arm_swing = 0.2
	# Deep hood with two eye points.
	part(cyl(0.05, 0.21, 0.42, 8), mat_hull, Vector3(0, 0.04, -0.02), Vector3(-12, 0, 0), Vector3.ONE, head)
	part(sphere(0.14, 8), mat_trim, Vector3(0, -0.04, 0.02), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(sphere(0.025, 6), mat_core, Vector3(0.05 * s, -0.03, 0.15), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.41, 0.04, 0.27), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Dish antenna on the right shoulder.
	_dish_mat = DarkRelay.glow_mat(tint, 0.9)
	part(cyl(0.025, 0.025, 0.22, 6), mat_trim, Vector3(-0.22, 0.82, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.2, 0.04, 0.06, 12), mat_hull, Vector3(-0.22, 0.96, 0.04), Vector3(70, 0, 0), Vector3.ONE, torso)
	part(sphere(0.035, 6), _dish_mat, Vector3(-0.22, 0.98, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	# Ragged cape strips.
	for i in 5:
		var p := pivot(Vector3(-0.16 + i * 0.08, 0.68, -0.15), torso)
		part(box(0.08, 0.95 - (i % 2) * 0.18, 0.02), mat_hull, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, p)
		part(box(0.02, 0.04, 0.025), mat_tint, Vector3(0, -0.9 + (i % 2) * 0.18, 0), Vector3.ZERO, Vector3.ONE, p)
		_cape.append(p)
	_arc_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.3), 3.0)
	_arc = part(box(1.0, 0.025, 0.025), _arc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.9 - attack_kick * 0.4, 0.35, 0.1)
	arm_r.rotation = Vector3(-0.9 - attack_kick * 0.4, -0.35, -0.1)
	for i in _cape.size():
		_cape[i].rotation.x = 0.12 + move_blend * 0.5 + sin(time * 6.0 + i) * (0.05 + move_blend * 0.08)
	_arc_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + attack_kick * 3.0 + cast_pulse * 4.0 + absf(sin(time * 31.0)) * 1.5
	_dish_mat.emission_energy_multiplier = 0.9 + cast_pulse * 5.0
	if not is_inside_tree():
		return
	var a := hand_l.global_position
	var b := hand_r.global_position
	var mid := (a + b) * 0.5 + Vector3(0, 0.05 * sin(time * 40.0), 0)
	var span := (b - a).length()
	if span > 0.01:
		_arc.look_at_from_position(mid, b, Vector3.UP)
		_arc.rotate_object_local(Vector3.UP, PI * 0.5)
	_arc.scale = Vector3(span, 1.0 + absf(sin(time * 47.0)) * 1.5, 1.0)
