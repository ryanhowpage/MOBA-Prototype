extends ChampionModel
## Meridian, Warden: Halcyon's chief cartographer. A tall surveyor in pale
## plating with a globe-grid ring turning around the waist, a map case on the
## back and a measuring staff banded like a survey pole, a lantern beacon at
## its head. A visor slit with a compass needle on the brow. Each spell has its
## own pose: the staff dragged along the ground to draw the route (Q), the
## staff planted and the free hand raised to sight the waypoint (W), the staff
## swung down across the body like a gate (E) and the staff held high over the
## head with the lamp blazing as the meridian is drawn (R). The lamp brightens
## while an attack winds up.

var _grid: Node3D
var _staff: Node3D
var _lamp: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _needle: Node3D


func _build() -> void:
	# Body moves per ability (ChampionModel ability_anims) and the fall on death;
	# _pose() adds this Voyager's own prop and glow work on top.
	ability_anims = {"Q": "sweep:r", "W": "plant:r", "E": "slam:r", "R": "raise"}
	death_style = "back"
	var plate := DarkRelay.hull_mat(Color(0.78, 0.82, 0.92))
	plate.roughness = 0.4
	plate.emission_enabled = true
	plate.emission = Color(0.7, 0.78, 1.0)
	plate.emission_energy_multiplier = 0.12
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 1.02, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.29, "head_r": 0.15, "arm_w": 0.12, "arm_len": 0.66})
	stride = 0.45
	arm_swing = 0.3
	# Visor and the compass needle on the brow.
	part(box(0.22, 0.05, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.15, 0.17, 14), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, head)
	_needle = pivot(Vector3(0, 0.17, 0.05), head)
	part(prism(0.04, 0.14, 0.02), DarkRelay.glow_mat(Color(1.0, 0.45, 0.4), 2.5), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _needle)
	part(prism(0.04, 0.14, 0.02), mat_tint, Vector3(0, -0.05, 0), Vector3(0, 0, 180), Vector3.ONE, _needle)
	# Team sash and a map case slung on the back.
	part(box(0.49, 0.04, 0.3), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.07, 0.07, 0.55, 10), mat_trim, Vector3(0.05, 0.5, -0.2), Vector3(0, 0, 70), Vector3.ONE, torso)
	part(cyl(0.075, 0.075, 0.04, 10), mat_tint, Vector3(0.3, 0.6, -0.2), Vector3(0, 0, 70), Vector3.ONE, torso)
	part(box(0.3, 0.5, 0.02), mat_trim, Vector3(0, -0.12, -0.16), Vector3(8, 0, 0), Vector3.ONE, torso)
	# Shoulder plates etched with grid lines.
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.06, 0.26), mat_hull, Vector3(0.3 * s, 0.74, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.16, 0.012, 0.02), mat_tint, Vector3(0.3 * s, 0.775, 0.06), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.16, 0.012, 0.02), mat_tint, Vector3(0.3 * s, 0.775, -0.06), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
	# The globe-grid ring around the waist.
	_grid = pivot(Vector3(0, 0.2, 0), torso)
	part(torus(0.5, 0.52, 28), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _grid)
	part(torus(0.5, 0.52, 28), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _grid)
	part(torus(0.5, 0.52, 28), mat_trim, Vector3.ZERO, Vector3(90, 90, 0), Vector3.ONE, _grid)
	# The survey staff with its bands and lantern.
	_staff = pivot(Vector3(0, -0.04, 0), hand_r)
	part(cyl(0.025, 0.025, 1.9, 6), mat_trim, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, _staff)
	for i in 6:
		part(cyl(0.03, 0.03, 0.1, 6), mat_tint if i % 2 == 0 else mat_team, Vector3(0, -0.4 + i * 0.3, 0), Vector3.ZERO, Vector3.ONE, _staff)
	_lamp_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.4), 3.5)
	_lamp = part(sphere(0.09, 10), _lamp_mat, Vector3(0, 1.34, 0), Vector3.ZERO, Vector3.ONE, _staff)
	part(torus(0.1, 0.12, 12), mat_trim, Vector3(0, 1.34, 0), Vector3(90, 0, 0), Vector3.ONE, _staff)
	part(cyl(0.0, 0.04, 0.12, 6), mat_trim, Vector3(0, -0.7, 0), Vector3(180, 0, 0), Vector3.ONE, _staff)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var grid_speed := 0.5
	var glow := 3.5
	arm_r.rotation = Vector3(-0.35 - windup_blend * 0.9 - attack_kick * 0.4, 0, -0.12)
	_staff.rotation = Vector3(-arm_r.rotation.x, 0, 0)
	glow += windup_blend * 3.0 + attack_kick * 4.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	if cast > 0.0:
		match cast_key:
			"Q":
				# Draw Route: the staff tip dragged along the ground ahead.
				var drag := ease01(t * 2.5)
				arm_r.rotation = Vector3(-0.9 * env, 0, -0.2)
				_staff.rotation = Vector3(1.6 * env - drag * 0.6 * env, 0, 0)
				torso.rotation.x += 0.2 * env
				grid_speed = 2.0
			"W":
				# Waypoint: the staff planted, the free hand raised to sight it.
				arm_r.rotation = Vector3(-0.2, 0, -0.25 * env)
				_staff.rotation = Vector3(0.2, 0, 0.2 * env)
				arm_l.rotation = Vector3(-2.0 * env, 0, 0.3 * env)
				head.rotation.x = -0.2 * env
				grid_speed = 1.2
			"E":
				# Fence: the staff swung down across the body like a gate bar.
				var swing := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.3 * env, 0, -0.6 * env + swing * 0.9 * env)
				_staff.rotation = Vector3(0, 0, -1.5 * env)
				arm_l.rotation = Vector3(-1.1 * env, 0, 0.4 * env)
			"R":
				# Prime Meridian: the staff raised high, the lamp blazing.
				var lift := ease01(t * 2.0)
				arm_r.rotation = Vector3(-2.9 * lift * env, 0, -0.15)
				_staff.rotation = Vector3(0.2 * env, 0, 0)
				arm_l.rotation = Vector3(-0.4, 0, 0.9 * env)
				hips.position.y += 0.05 * env
				grid_speed = 5.0
				glow += 6.0 * env
	_grid.rotation.y = time * grid_speed
	_grid.scale = Vector3.ONE * (1.0 + cast * 0.4)
	_lamp_mat.emission_energy_multiplier = glow
	_lamp.scale = Vector3.ONE * (1.0 + sin(time * 3.0) * 0.08 + cast * 0.8)
	# The compass needle hunts gently, swinging hard when stunned.
	_needle.rotation.z = sin(time * 0.9) * 0.3 + (sin(time * 12.0) * 0.8 if stunned else 0.0)
