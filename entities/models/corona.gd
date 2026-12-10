extends ChampionModel
## Corona, Mage: a figure in a long coat that flares wide at the hem, holding
## a framed lantern at arm's length with a tiny white-gold sun inside and
## solar arcs licking around it. The lantern thrusts out and flares on an
## attack and is raised high, its sun swelling, on a cast.

var _coat: MeshInstance3D
var _robe: Node3D
var _lantern: Node3D
var _sun: MeshInstance3D
var _sun_mat: StandardMaterial3D
var _arcs: Node3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "plant:r", "W": "throw:l", "E": "guard", "R": "raise"}
	death_style = "crumple"
	humanoid({"hip": 0.95, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.26, "head_r": 0.15, "arm_len": 0.6})
	arm_swing = 0.25
	# Long flared coat, gold lining at the hem.
	# (On a hip pivot, so the coat follows the legs and keeps them inside.)
	_robe = pivot(Vector3.ZERO, hips)
	robe = _robe
	_coat = part(cyl(0.22, 0.48, 0.95, 10), mat_hull, Vector3(0, -0.32, -0.02), Vector3.ZERO, Vector3.ONE, _robe)
	part(torus(0.43, 0.48, 20), mat_tint, Vector3(0, -0.79, -0.02), Vector3.ZERO, Vector3(1, 0.4, 1), _robe)
	part(cyl(0.1, 0.24, 0.16, 10), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.42, 0.04, 0.27), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Hood shadow and narrow gold visor.
	part(cyl(0.06, 0.19, 0.3, 8), mat_hull, Vector3(0, 0.06, -0.03), Vector3(-8, 0, 0), Vector3.ONE, head)
	part(box(0.18, 0.03, 0.05), mat_core, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# The lantern in the right hand.
	_lantern = pivot(Vector3(0, -0.12, 0), hand_r)
	part(box(0.26, 0.04, 0.26), mat_trim, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	part(box(0.26, 0.04, 0.26), mat_trim, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	for x in [-0.11, 0.11]:
		for z in [-0.11, 0.11]:
			part(box(0.03, 0.3, 0.03), mat_trim, Vector3(x, 0, z), Vector3.ZERO, Vector3.ONE, _lantern)
	_sun_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.55), 3.0)
	_sun = part(sphere(0.08, 10), _sun_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _lantern)
	_arcs = pivot(Vector3.ZERO, _lantern)
	for i in 2:
		part(torus(0.17, 0.19, 16), mat_tint, Vector3.ZERO, Vector3(60 * i + 30, 40 * i, 0), Vector3(1, 0.5, 1), _arcs)


func _pose(delta: float) -> void:
	pose_humanoid()
	# Lantern held out at arm's length; raised high on a cast.
	var lift := ease01(cast_pulse * 1.6)
	arm_r.rotation = Vector3(-1.35 - lift * 0.9 - attack_kick * 0.2, -0.25, -0.1)
	_lantern.rotation.x = 1.35 + lift * 0.9 + attack_kick * 0.2
	_coat.scale = Vector3(1.0 + move_blend * 0.05, 1.0, 1.0 + move_blend * 0.12)
	_robe.rotation = Vector3(-move_blend * 0.12, 0, 0)
	var flare := 1.0 + windup_blend * 0.4 + attack_kick * 0.6 + cast_pulse * 1.2
	_sun.scale = Vector3.ONE * flare
	_sun_mat.emission_energy_multiplier = 2.5 + windup_blend * 2.0 + attack_kick * 3.0 + cast_pulse * 4.0
	_arcs.rotation.y += delta * (1.5 + cast_pulse * 6.0)
