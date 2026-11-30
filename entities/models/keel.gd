extends ChampionModel
## Keel, Warden: a calm captain in a peaked cap and long coat with a teal
## stripe, carrying a grav anchor nearly Keel's height over the right
## shoulder, teal ring at the top and wide curved flukes at the bottom. The
## anchor swings forward on an attack and slams down on a cast.

var _anchor: Node3D
var _ring_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "pull:r", "W": "bless:l", "E": "slam", "R": "guard"}
	death_style = "back"
	humanoid({"hip": 0.95, "hip_w": 0.14, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.3, "head_r": 0.15, "arm_len": 0.6})
	arm_swing = 0.2
	stride = 0.45
	# Long coat with a teal stripe.
	part(cyl(0.25, 0.36, 0.75, 8), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.05, 1.3, 0.02), mat_tint, Vector3(0.08, 0.1, 0.25), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.49, 0.04, 0.31), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Peaked cap.
	part(cyl(0.17, 0.15, 0.1, 12), mat_trim, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.02, 0.14), mat_trim, Vector3(0, 0.09, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.16, 0.025, 0.04), mat_core, Vector3(0, -0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# The anchor, carried over the right shoulder.
	_anchor = pivot(Vector3(-0.32, 0.72, 0), torso)
	part(cyl(0.05, 0.05, 1.6, 8), mat_hull, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	_ring_mat = DarkRelay.glow_mat(tint, 1.6)
	part(torus(0.1, 0.15, 14), _ring_mat, Vector3(0, 0.75, 0), Vector3(90, 0, 0), Vector3(1, 1, 1), _anchor)
	part(box(0.5, 0.06, 0.06), mat_trim, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	# Curved flukes: two angled arms ending in points.
	for s in [-1.0, 1.0]:
		part(box(0.42, 0.08, 0.08), mat_hull, Vector3(0.17 * s, -0.86, 0), Vector3(0, 0, 32 * s), Vector3.ONE, _anchor)
		part(prism(0.14, 0.16, 0.08), mat_tint, Vector3(0.36 * s, -0.68, 0), Vector3(0, 0, -20 * s), Vector3.ONE, _anchor)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-0.3, 0, -0.5)
	# Resting: angled back over the shoulder, flukes behind and down.
	var swing := attack_kick * 1.4 + windup_blend * -0.3
	var slam := ease01(cast_pulse * 2.0 - 0.5)
	_anchor.rotation = Vector3(-0.5 + swing + slam * 2.1, 0, -0.25)
	_ring_mat.emission_energy_multiplier = 1.4 + cast_pulse * 4.0
