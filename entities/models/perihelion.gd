extends ChampionModel
## Perihelion, Fighter: closest to the sun. Scorched heat-shield shoulders, heavy
## gauntlets that glow white-hot and a broken flare halo behind the head that brightens in a fight.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _hot: StandardMaterial3D
var _halo: Node3D


func _build() -> void:
	humanoid({"hip": 0.96, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.54, "torso_h": 0.56, "torso_d": 0.32, "head_r": 0.15, "arm_w": 0.14})
	_hot = DarkRelay.glow_mat(tint, 2.0)
	part(box(0.24, 0.05, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	_halo = pivot(Vector3(0, 0.05, -0.16), head)
	for i in 9:
		var a := -PI * 0.75 + i * PI * 1.5 / 8.0
		part(prism(0.07, 0.16 + (i % 2) * 0.12, 0.02), _hot, Vector3(sin(a) * 0.3, cos(a) * 0.3, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _halo)
	for s in [-1.0, 1.0]:
		part(sphere(0.22, 10), mat_trim, Vector3(0.36 * s, 0.7, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
		part(torus(0.17, 0.22, 12), mat_team, Vector3(0.36 * s, 0.66, 0), Vector3.ZERO, Vector3(1, 0.5, 1), torso)
	for h in [hand_l, hand_r]:
		part(box(0.22, 0.26, 0.22), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.24, 0.08, 0.24), _hot, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, h)
	part(box(0.3, 0.3, 0.02), _hot, Vector3(0, 0.46, 0.165), Vector3(0, 0, 45), Vector3(0.6, 0.6, 1), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_hot.emission_energy_multiplier = 2.0 + windup_blend * 3.0 + cast_pulse * 4.0 + sin(time * 5.0) * 0.3
	_halo.scale = Vector3.ONE * (1.0 + cast_pulse * 0.4)
	arm_r.rotation.x -= windup_blend * 1.4 + attack_kick * 0.6
	arm_l.rotation.x -= attack_kick * 0.8 + cast_pulse * 0.8
