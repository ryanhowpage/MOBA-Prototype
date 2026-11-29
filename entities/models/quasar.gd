extends ChampionModel
## Quasar, Mage: a galaxy core with arms. A robed figure with a bright chest core,
## a narrow jet lance rising above and below, and a flat halo disk behind the shoulders.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _core: MeshInstance3D
var _halo: Node3D
var _jets: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.42, "torso_h": 0.56, "torso_d": 0.26, "head_r": 0.14, "arm_w": 0.1})
	part(cyl(0.2, 0.34, 0.6, 12), mat_trim, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	_core = part(sphere(0.12, 14), DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.55), 4.5), Vector3(0, 0.48, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	part(torus(0.13, 0.17, 16), mat_team, Vector3(0, 0.48, 0.14), Vector3(90, 0, 0), Vector3.ONE, torso)
	_halo = pivot(Vector3(0, 0.62, -0.2), torso)
	part(torus(0.4, 0.5, 30), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.2, 1), _halo)
	part(torus(0.56, 0.6, 30), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.2, 1), _halo)
	_jets = pivot(Vector3(0, 0.62, -0.2), torso)
	var jm := glass_mat(tint.lerp(Color.WHITE, 0.4), 0.7, 3.0)
	part(cyl(0.0, 0.05, 0.9, 6), jm, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _jets)
	part(cyl(0.05, 0.0, 0.5, 6), jm, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, _jets)
	for h in [hand_l, hand_r]:
		part(sphere(0.06, 8), mat_core, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_halo.rotation.z = time * 0.8
	_jets.scale = Vector3(1.0 + cast_pulse, 1.0 + windup_blend * 0.3 + cast_pulse * 0.6 + sin(time * 9.0) * 0.04, 1.0 + cast_pulse)
	_core.scale = Vector3.ONE * (1.0 + windup_blend * 0.5 + cast_pulse * 0.8)
	arm_l.rotation = Vector3(-0.9 - windup_blend * 0.5, 0, 0.35 - windup_blend * 0.5)
	arm_r.rotation = Vector3(-0.9 - windup_blend * 0.5, 0, -0.35 + windup_blend * 0.5)
