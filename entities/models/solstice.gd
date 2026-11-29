extends ChampionModel
## Solstice, Mage: day on one side, night on the other. The right half is warm and
## carries a small sun; the left half is dark and carries a crescent moon. They trade heights as she casts.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _sun: Node3D
var _moon: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.54, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1})
	var day := DarkRelay.glow_mat(Color(1.0, 0.82, 0.4), 1.4)
	var night := DarkRelay.hull_mat(Color(0.05, 0.07, 0.16))
	DarkRelay.add_rim(night, team_color, 0.04, 2.2)
	part(box(0.2, 0.56, 0.26), day, Vector3(-0.105, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.56, 0.26), night, Vector3(0.105, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.2, 0.34, 0.55, 12), mat_trim, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.1, 0.04, 0.05), DarkRelay.glow_mat(Color(1.0, 0.85, 0.5), 3.0), Vector3(-0.06, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.1, 0.04, 0.05), mat_core, Vector3(0.06, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	_sun = pivot(Vector3(-0.62, 1.5, 0.1))
	part(sphere(0.14, 12), DarkRelay.glow_mat(Color(1.0, 0.8, 0.35), 4.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _sun)
	for i in 8:
		var a := TAU * i / 8.0
		part(prism(0.05, 0.12, 0.02), day, Vector3(sin(a) * 0.23, cos(a) * 0.23, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _sun)
	_moon = pivot(Vector3(0.62, 1.5, 0.1))
	part(sphere(0.15, 12), mat_core, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.4), _moon)
	part(sphere(0.14, 12), night, Vector3(0.07, 0.03, 0.03), Vector3.ZERO, Vector3(1, 1, 0.5), _moon)
	part(torus(0.2, 0.215, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _moon)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var swing := sin(time * 0.8) * 0.5 + (cast_pulse if cast_kind != "w" else -cast_pulse)
	_sun.position.y = 1.5 + swing * 0.3
	_moon.position.y = 1.5 - swing * 0.3
	_sun.rotation.z = time * 0.6
	arm_r.rotation = Vector3(-0.9 - windup_blend * 0.6, 0, -0.4)
	arm_l.rotation = Vector3(-0.9 - cast_pulse * 0.6, 0, 0.4)
