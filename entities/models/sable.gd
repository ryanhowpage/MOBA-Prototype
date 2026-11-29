extends ChampionModel
## Sable, Assassin: the dark side of the Halcyon. A near-black hooded figure with one
## thin blue eye line, a long crescent blade and a ragged half-cloak. The blade edge is the only bright thing.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _blade: Node3D
var _cloak: Node3D
var _edge: StandardMaterial3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.23, "head_r": 0.14, "arm_w": 0.09})
	lean = 0.32
	stride = 0.72
	var black := DarkRelay.hull_mat(Color(0.02, 0.025, 0.05))
	DarkRelay.add_rim(black, team_color, 0.03, 1.6)
	part(cyl(0.04, 0.24, 0.36, 10), black, Vector3(0, 0.08, -0.05), Vector3(-14, 0, 0), Vector3.ONE, head)
	part(box(0.2, 0.02, 0.05), mat_core, Vector3(0, 0.01, 0.12), Vector3.ZERO, Vector3.ONE, head)
	_cloak = pivot(Vector3(0.1, 0.68, -0.14), torso)
	for i in 4:
		part(prism(0.16, 0.8 - i * 0.12, 0.02), black, Vector3(-0.18 + i * 0.13, -0.4 + i * 0.06, -0.02 * i), Vector3(0, 0, 180 + (i - 1.5) * 6), Vector3.ONE, _cloak)
	part(box(0.39, 0.03, 0.24), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_blade = pivot(Vector3(0, -0.04, 0.04), hand_r)
	_edge = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.3), 2.4)
	part(cyl(0.02, 0.02, 0.26, 6), mat_trim, Vector3(0, 0, 0.04), Vector3(90, 0, 0), Vector3.ONE, _blade)
	for i in 7:
		var a := i * 0.24
		var p := Vector3(0, 0.55 * (1.0 - cos(a)), 0.16 + 0.55 * sin(a))
		part(box(0.03, 0.1 - i * 0.008, 0.16), black, p, Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)
		part(box(0.012, 0.02, 0.16), _edge, p + Vector3(0, -0.05 * cos(a), 0.05 * sin(a)), Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_cloak.rotation.x = -0.1 - move_blend * 0.5 + sin(time * 3.0) * 0.05
	arm_r.rotation = Vector3(-0.4 - windup_blend * 1.6 + attack_kick * 1.0, 0, -0.2)
	_edge.emission_energy_multiplier = 2.4 + windup_blend * 3.0 + cast_pulse * 4.0
