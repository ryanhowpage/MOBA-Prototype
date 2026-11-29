extends ChampionModel
## Zenith, Engage: a Halcyon skydiver. Two swept wings of blue feathers, a
## beaked helm and talon boots. The wings fold while he stands and spread wide on a dive.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _wing_l: Node3D
var _wing_r: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.13, "leg_w": 0.14, "torso_w": 0.46, "torso_h": 0.54, "torso_d": 0.27, "head_r": 0.15, "arm_w": 0.11})
	lean = 0.26
	part(cyl(0.0, 0.1, 0.26, 4), mat_tint, Vector3(0, -0.02, 0.2), Vector3(100, 0, 0), Vector3(1, 1, 0.6), head)
	part(box(0.24, 0.04, 0.05), mat_core, Vector3(0, 0.04, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(prism(0.04, 0.2, 0.3), mat_tint, Vector3(0, 0.18, -0.06), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.47, 0.04, 0.28), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		var w := pivot(Vector3(0.14 * s, 0.62, -0.16), torso)
		part(box(0.5, 0.06, 0.05), mat_hull, Vector3(0.25 * s, 0, 0), Vector3.ZERO, Vector3.ONE, w)
		for i in 6:
			var len := 0.62 - absf(i - 2.0) * 0.07
			part(box(0.085, len, 0.02), mat_tint if i % 2 == 0 else mat_trim, Vector3((0.06 + i * 0.09) * s, -len * 0.5, -0.01 * i), Vector3(0, 0, (4 + i * 5) * s), Vector3.ONE, w)
		if s > 0.0:
			_wing_l = w
		else:
			_wing_r = w
	for leg in [leg_l, leg_r]:
		for i in 3:
			part(prism(0.03, 0.12, 0.03), mat_core, Vector3(-0.05 + i * 0.05, -0.92, 0.2), Vector3(110, 0, 0), Vector3.ONE, leg)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var open := clampf(0.4 + move_blend * 0.5 + cast_pulse * 0.9 + windup_blend * 0.3, 0.0, 1.0)
	var flap := sin(time * 7.0) * 0.12 * move_blend
	_wing_l.rotation = Vector3(0, -0.5 + open * 0.4, -1.15 + open * 1.25 + flap)
	_wing_r.rotation = Vector3(0, 0.5 - open * 0.4, 1.15 - open * 1.25 - flap)
	hips.position.y += cast_pulse * 0.4
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
