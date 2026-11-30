extends ChampionModel
## Rivet, Fighter: a broad, top-heavy dockworker with forearms bigger than the
## head, a battered hard hat with one lamp, a work apron past the knees, and a
## rivet driver slung over the right shoulder with a rust-orange piston light.
## The driver swings down over the shoulder on an attack and slams on a cast.

var _driver: Node3D
var _piston_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "slam", "W": "lunge:l", "E": "power", "R": "leap"}
	death_style = "forward"
	humanoid({"hip": 0.85, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.62, "torso_h": 0.58, "torso_d": 0.36, "head_r": 0.14, "arm_w": 0.16, "arm_len": 0.56})
	stride = 0.45
	head.position += Vector3(0, -0.03, 0.04)
	# Big forearms.
	for hand in [hand_l, hand_r]:
		part(box(0.24, 0.32, 0.24), mat_hull, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.18, 0.14, 0.18), mat_trim, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, hand)
	# Hard hat with a lamp.
	part(sphere(0.17, 10), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 0.6, 1.05), head)
	part(cyl(0.2, 0.2, 0.025, 12), mat_trim, Vector3(0, 0.04, 0.02), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.04, 0.04, 0.04, 8), mat_core, Vector3(0, 0.1, 0.16), Vector3(90, 0, 0), Vector3.ONE, head)
	# Work apron.
	part(box(0.46, 0.8, 0.03), mat_trim, Vector3(0, 0.0, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.63, 0.05, 0.37), mat_team, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The rivet driver.
	_driver = pivot(Vector3(0, -0.08, 0), hand_r)
	part(cyl(0.04, 0.04, 0.9, 8), mat_trim, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, _driver)
	part(box(0.3, 0.26, 0.3), mat_hull, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _driver)
	_piston_mat = DarkRelay.glow_mat(tint, 1.4)
	part(cyl(0.06, 0.06, 0.32, 8), _piston_mat, Vector3(0, -0.5, 0), Vector3(90, 0, 0), Vector3(1, 1.2, 1), _driver)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Driver head rests behind the right shoulder.
	var strike := attack_kick * 2.4 - windup_blend * 0.4
	var slam := ease01(cast_pulse * 2.0 - 0.5) * 2.4
	arm_r.rotation = Vector3(-2.3 + strike + slam, 0, -0.25)
	_driver.rotation.x = -1.48
	torso.rotation.x += attack_kick * 0.12 + slam * 0.05
	_piston_mat.emission_energy_multiplier = 1.2 + windup_blend * 2.5 + cast_pulse * 4.0
