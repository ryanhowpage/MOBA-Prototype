extends ChampionModel
## Albedo, Tank: a mirror knight. Polished white plates that bounce light, a tall
## mirror shield on the left arm and four small reflector panels that float behind the shoulders.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _mirror: StandardMaterial3D
var _shield: Node3D
var _panels: Node3D


func _build() -> void:
	humanoid({"hip": 0.94, "hip_w": 0.17, "leg_w": 0.2, "torso_w": 0.62, "torso_h": 0.6, "torso_d": 0.38, "head_r": 0.15, "arm_w": 0.16})
	stride = 0.45
	var plate := DarkRelay.hull_mat(Color(0.86, 0.9, 0.95))
	plate.metallic = 0.9
	plate.roughness = 0.15
	DarkRelay.add_rim(plate, team_color, 0.04, 2.2)
	part(box(0.64, 0.4, 0.4), plate, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(prism(0.3, 0.22, 0.42), plate, Vector3(0, 0.5, 0.02), Vector3(0, 0, 180), Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.26, 0.14, 0.34), plate, Vector3(0.4 * s, 0.74, 0), Vector3(0, 0, -12 * s), Vector3.ONE, torso)
	part(box(0.06, 0.2, 0.05), mat_core, Vector3(0, 0.0, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.04, 0.14), Vector3.ZERO, Vector3.ONE, head)
	_mirror = glass_mat(Color(0.85, 0.96, 1.0), 0.8, 1.0)
	_shield = pivot(Vector3(0.1, -0.35, 0.16), arm_l)
	part(box(0.6, 1.0, 0.05), plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.5, 0.88, 0.02), _mirror, Vector3(0, 0, 0.03), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.62, 0.04, 0.06), mat_team, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _shield)
	_panels = pivot(Vector3(0, 0.95, -0.35), torso)
	for i in 4:
		var sx := -0.54 + i * 0.36
		part(box(0.24, 0.34, 0.02), _mirror, Vector3(sx, 0.08 - absf(i - 1.5) * 0.12, 0), Vector3(0, (i - 1.5) * -16, 0), Vector3.ONE, _panels)
	part(box(0.2, 0.22, 0.2), plate, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand_r)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.9 - cast_pulse * 0.5, 0, -0.1)
	_shield.rotation = Vector3(0.9, 0, 0)
	_mirror.emission_energy_multiplier = 1.0 + cast_pulse * 4.0 + sin(time * 2.0) * 0.2
	_panels.position.y = 0.95 + sin(time * 1.7) * 0.04
	_panels.scale = Vector3.ONE * (1.0 + cast_pulse * 0.3)
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
