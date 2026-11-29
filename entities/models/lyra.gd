extends ChampionModel
## Lyra, Enchanter: a signal singer of the Halcyon. A slender figure carrying a
## lyre-shaped antenna with glowing strings, and carrier-wave rings that widen from it on a cast.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _lyre: Node3D
var _strings: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []


func _build() -> void:
	humanoid({"hip": 1.0, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.23, "head_r": 0.15, "arm_w": 0.09})
	part(cyl(0.18, 0.3, 0.5, 12), mat_trim, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.15, 0.18, 14), mat_tint, Vector3(0, 0.1, -0.02), Vector3(-20, 0, 0), Vector3(1, 0.6, 1), head)
	part(box(0.39, 0.04, 0.24), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_lyre = pivot(Vector3(0, 0.0, 0.1), hand_l)
	_lyre.rotation.x = PI * 0.5
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.5, 0.03), mat_tint, Vector3(0.14 * s, 0.26, 0), Vector3(0, 0, -14 * s), Vector3.ONE, _lyre)
		part(sphere(0.04, 6), mat_team, Vector3(0.2 * s, 0.52, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	part(box(0.2, 0.06, 0.06), mat_tint, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	part(box(0.36, 0.025, 0.03), mat_tint, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	for i in 4:
		_strings.append(part(box(0.008, 0.42, 0.008), mat_core, Vector3(-0.075 + i * 0.05, 0.25, 0), Vector3.ZERO, Vector3.ONE, _lyre))
	for i in 3:
		_waves.append(part(torus(0.2 + i * 0.16, 0.215 + i * 0.16, 24), glass_mat(tint, 0.6 - i * 0.15, 1.6), Vector3(0, 0.28, 0), Vector3(90, 0, 0), Vector3.ONE, _lyre))


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.3, 0, 0.35)
	arm_r.rotation = Vector3(-1.1 - sin(time * 6.0) * 0.1 * (windup_blend + cast_pulse), 0, -0.5)
	for i in _strings.size():
		_strings[i].position.z = sin(time * 40.0 + i * 1.7) * 0.008 * (0.2 + windup_blend + cast_pulse)
	for i in _waves.size():
		var p := fmod(time * 0.6 + i / 3.0, 1.0)
		var s := 0.6 + p * 0.9 + cast_pulse * 0.8
		_waves[i].scale = Vector3(s, s, s)
		_waves[i].visible = cast_pulse > 0.03 or windup_blend > 0.1
