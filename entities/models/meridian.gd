extends ChampionModel
## Meridian, Warden: Halcyon's chief cartographer. A tall surveyor in pale
## plating with a globe-grid ring turning around the waist, a map case on the
## back and a measuring staff banded like a survey pole, a lantern beacon at
## its head. A visor slit with a compass needle on the brow. Each spell has its
## own hand-made pose:
##   Q Draw Route: crouched, the staff tipped forward and down so the lamp
##                 rides along the ground ahead, dragged across from left to
##                 right as the route is drawn.
##   W Waypoint: the staff planted upright at her side, the free hand raised
##               to shade her visor as she sights the point.
##   E Fence: the staff held level across her chest in both hands and shoved
##            out like a gate bar, feet braced wide.
##   R Prime Meridian: drops to one knee behind the staff planted upright in
##                     front of her, both hands on it, the lamp blazing and the
##                     globe-grid rising off her waist and swelling into a
##                     great turning globe.
## The lamp brightens while an attack winds up. Death: the staff topples, the
## globe-grid drops to the floor and the compass needle spins.

var _grid: Node3D
var _staff: Node3D
var _lamp: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _needle: Node3D
# Cloth and tools that hang from the sculpted body, for the animations.
var _mantle: Node3D
var _sextant: Node3D
var _flag: Node3D

const GRID_REST := Vector3(0, 0.2, 0)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var plate := DarkRelay.hull_mat(Color(0.78, 0.82, 0.92))
	plate.roughness = 0.4
	plate.emission_enabled = true
	plate.emission = Color(0.7, 0.78, 1.0)
	plate.emission_energy_multiplier = 0.12
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 1.02, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.29, "head_r": 0.15, "arm_w": 0.12, "arm_len": 0.66})
	# Motion: a surveyor's measured pace, head held level as if sighting a
	# line, slow even breath; now and then she scans the field end to end.
	# Staff blows lean in and follow through long; every spell leans into it.
	motion_style({
		"breath_rate": 1.8, "breath": 1.1, "sway_rate": 0.9, "sway": 0.6,
		"fidget": "scan", "fidget_every": 10.0, "fidget_len": 3.0,
		"bounce": 0.2, "hip_roll": 0.2, "swagger": 0.8, "nod": -0.6,
		"atk_lean": 0.6, "atk_twist": 0.2, "atk_follow": 3.0,
		"cast_snap": 1.9, "cast_accent": "lean", "cast_amp": 1.1,
	})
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
	_grid = pivot(GRID_REST, torso)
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
	# The chart mantle (from the shoulders down the back), the sextant on the
	# left hip and the checkered pennant on the staff. Last, so the numbering
	# of the nodes above stays as it was.
	_mantle = pivot(Vector3(0, 0.7, -0.15), torso)
	_sextant = pivot(Vector3(0.215, 0.09, 0.03), hips)
	_flag = pivot(Vector3(-0.026, 1.1, 0.05), _staff)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var grid_speed := 0.5
	var glow := 3.5
	arm_r.rotation = Vector3(-0.35 - windup_blend * 0.9 - attack_kick * 0.4, 0, -0.12)
	_staff.rotation = Vector3(-arm_r.rotation.x, 0, 0)
	glow += windup_blend * 3.0 + attack_kick * 4.0
	var grid_tilt := 0.0
	var grid_pos := GRID_REST
	var grid_scale := 1.0 + cast_pulse * 0.4
	var cast := cast_pulse
	var t := cast_t()
	var w := cast_env()
	if cast > 0.0:
		# The staff runs along its hand's +Y: its world pitch is arm.x +
		# staff.x (0 = upright, about 2 = lamp forward and down).
		match cast_key:
			"Q":
				# Draw Route: crouched, the staff tipped so the lamp rides the
				# ground ahead, dragged across from left to right.
				var drag := ease01(t / 0.35)
				var dip := ease01(t / 0.08)
				_arm(arm_r, Vector3(-0.9, lerpf(0.55, -0.55, drag), 0.0), dip * w)
				_staff.rotation = Vector3(lerpf(_staff.rotation.x, 2.0, dip * w), 0.0, 0.0)
				_arm(arm_l, Vector3(-0.3, 0.0, 0.5), w)
				hips.position.y -= (0.05 * dip * w) * (1.0 - move_blend)
				torso.rotation.x += 0.3 * dip * w
				head.rotation.x += 0.25 * dip * w
				leg_r.rotation.x -= 0.35 * w
				leg_l.rotation.x += 0.3 * w
				grid_speed = 2.0
				glow += 2.0 * w
			"W":
				# Waypoint: the staff planted upright at her side, the free
				# hand raised to shade her visor as she sights the point.
				var plant := ease01(t / 0.08)
				_arm(arm_r, Vector3(-0.2, 0.0, -0.3), plant * w)
				_staff.rotation = _staff.rotation.lerp(Vector3(0.2, 0.0, 0.3), plant * w)
				_arm(arm_l, Vector3(-2.4, 0.0, -0.65), plant * w)
				head.rotation.x -= 0.18 * plant * w
				head.rotation.y -= 0.25 * plant * w
				torso.rotation.z -= 0.06 * plant * w
				grid_speed = 1.2
				glow += 3.0 * float(fmod(time * 4.0, 1.0) < 0.5) * w
			"E":
				# Fence: the staff held level across her chest in both hands
				# and shoved out like a gate bar, feet braced wide.
				var shove := ease01(t / 0.1)
				_arm(arm_r, Vector3(-1.45, 0.0, 0.3), shove * w)
				_arm(arm_l, Vector3(-1.45, 0.0, -0.3), shove * w)
				_staff.rotation = _staff.rotation.lerp(Vector3(0.0, 0.0, -PI * 0.5), shove * w)
				torso.rotation.x += 0.2 * shove * w
				hips.position.y -= (0.05 * shove * w) * (1.0 - move_blend)
				leg_l.rotation.z = 0.16 * shove * w
				leg_r.rotation.z = -0.16 * shove * w
				leg_l.rotation.x -= 0.2 * shove * w
				grid_speed = 0.0
			"R":
				# Prime Meridian: drops to one knee behind the staff planted
				# upright in front of her, both hands on it; the globe-grid
				# rises off her waist and swells into a great turning globe.
				var kneel := ease01(t / 0.13)
				var rise := ease01(t / 0.5)
				hips.position.y -= (0.05 * kneel * w) * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.95, kneel * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.9, kneel * w)
				_arm(arm_r, Vector3(-0.95, 0.0, 0.18), kneel * w)
				_arm(arm_l, Vector3(-1.05, 0.0, -0.5), kneel * w)
				_staff.rotation = _staff.rotation.lerp(Vector3(0.95, 0.0, -0.18), kneel * w)
				head.rotation.x -= 0.2 * kneel * w
				grid_pos = GRID_REST.lerp(Vector3(0.0, 0.95, 0.0), kneel * w)
				grid_tilt = PI * 0.5 * kneel * w
				grid_scale = 1.0 + (0.7 + 0.6 * rise) * kneel * w
				grid_speed = 5.0
				glow += 6.0 * w
	_grid.position = grid_pos
	_grid.rotation = Vector3(grid_tilt, time * grid_speed, 0.0)
	_grid.scale = Vector3.ONE * grid_scale
	_lamp_mat.emission_energy_multiplier = glow
	_lamp.scale = Vector3.ONE * (1.0 + sin(time * 3.0) * 0.08 + cast * 0.8)
	# The compass needle hunts gently, swinging hard when stunned.
	_needle.rotation.z = sin(time * 0.9) * 0.3 + (sin(time * 12.0) * 0.8 if stunned else 0.0)
	# Idle flourish (scan): the compass needle swings to follow her gaze and
	# the lamp brightens as she surveys.
	var fw := flourish()
	if fw > 0.0:
		_needle.rotation.z += 0.9 * cos(PI * flourish_t()) * fw
		_lamp_mat.emission_energy_multiplier = glow + 2.5 * fw


## The staff topples out of her hand, the globe-grid drops to the floor and
## tips, and the compass needle spins.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.1) / 0.45)
	_staff.rotation = Vector3(_staff.rotation.x - 0.4 * drop, 0.0, 0.6 * drop)
	_grid.position = GRID_REST + Vector3(0.0, -0.9 * drop, 0.0)
	_grid.rotation = Vector3(0.35 * drop, _grid.rotation.y, 0.2 * drop)
	_needle.rotation.z = d * 25.0 * (1.0 - d * 0.5)
