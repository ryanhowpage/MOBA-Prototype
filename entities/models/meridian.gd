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
	acts_entrance = true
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
		"cast_snap": 1.9, "cast_accent": "lean", "cast_amp": 0.0,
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
	var glow := 3.5
	arm_r.rotation = Vector3(-0.35 - windup_blend * 0.9 - attack_kick * 0.4, 0, -0.12)
	_staff.rotation = Vector3(-arm_r.rotation.x, 0, 0)
	glow += windup_blend * 3.0 + attack_kick * 4.0
	if time > 0.0:
		_survey()
	var grid_tilt := 0.0
	var grid_pos := GRID_REST
	var grid_scale := 1.0
	var turn := time * 0.5
	var t := cast_t()
	var w := ease01(t / 0.17) * cast_env()
	if cast_pulse > 0.0:
		var push := sin(PI * clampf((t - 0.12) / 0.39, 0.0, 1.0))
		var trail := sin(PI * clampf((t - 0.15) / 0.71, 0.0, 1.0))
		_flag.rotation.y += 0.86 * trail * w
		_mantle.rotation.x += 0.29 * trail * w
		_sextant.rotation.z += 0.28 * trail * w
		grid_scale += 0.22 * w
		match cast_key:
			"Q":
				# Draw Route: the low lantern sweeps across the map.
				var drag := ease01((t - 0.07) / 0.46)
				var arc := lerpf(0.74, -0.39, drag)
				_arm(arm_r, Vector3(-0.85, 0.36 * arc, 0.0), w)
				_arm(arm_l, Vector3(0.42, 0.0, 0.71), w)
				hips.position.y -= 0.052 * w * (1.0 - move_blend)
				torso.rotation.x += 0.35 * w
				torso.rotation.y += 0.42 * arc * w
				head.rotation.x += 0.19 * w
				leg_r.rotation.x -= 0.29 * w
				leg_l.rotation.x += 0.24 * w
				_aim_pole(Basis(Vector3.UP, arc) * Basis(Vector3.RIGHT, 2.03), w)
				turn += 0.84 * drag * w
				glow += 2.0 * w
			"W":
				# Waypoint: plant at the side and scan along the visor.
				_arm(arm_r, Vector3(-0.19, 0.0, -0.47), w)
				_arm(arm_l, Vector3(-2.19, -0.36, -0.26), w)
				head.rotation.x -= 0.16 * w
				head.rotation.y += (-0.4 + 0.63 * t) * w
				torso.rotation.z += 0.09 * w
				_aim_pole(Basis(Vector3.FORWARD, 0.09), w)
				turn += 0.32 * push * w
				glow += (2.0 + 1.4 * sin(TAU * t)) * w
			"E":
				# Fence: orient the bar along the two grips in torso space.
				var reach := -1.35 - 0.28 * push
				_arm(arm_r, Vector3(reach, 0.0, -0.09), w)
				_arm(arm_l, Vector3(reach, 0.0, 0.07), w)
				var grip := arm_r.transform * (hand_r.transform * _staff.position)
				var palm := arm_l.transform * hand_l.position
				_aim_pole(Basis(Quaternion(Vector3.UP, (palm - grip).normalized())), w)
				torso.rotation.x += (0.13 + 0.16 * push) * w
				hips.position.y -= 0.043 * w * (1.0 - move_blend)
				leg_l.rotation.z = 0.21 * w
				leg_r.rotation.z = -0.21 * w
				leg_l.rotation.x -= 0.24 * w
				grid_tilt = 0.41 * w
			"R":
				# Prime Meridian: brace the staff, then lift the globe past it.
				var rise := ease01((t - 0.07) / 0.41)
				hips.position.y -= 0.07 * w * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.46, w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.48, w)
				_arm(arm_r, Vector3(-0.49, 0.0, 0.44), w)
				_arm(arm_l, Vector3(-0.68, 0.0, -0.45), w)
				torso.rotation.x += (0.35 - 0.16 * rise) * w
				head.rotation.x -= (0.22 + 0.21 * rise) * w
				_aim_pole(Basis(Vector3.RIGHT, -torso.rotation.x), w)
				grid_pos = GRID_REST.lerp(Vector3(0.0, 0.71 + 0.31 * rise, 0.0), w)
				grid_tilt = PI * 0.5 * w
				grid_scale += (0.48 + 0.64 * rise) * w
				turn += TAU * ease01(t)
				glow += 6.0 * w
	_grid.position = grid_pos
	_grid.rotation = Vector3(grid_tilt, turn, 0.0)
	_grid.scale = Vector3.ONE * grid_scale
	_lamp_mat.emission_energy_multiplier = glow
	_lamp.scale = Vector3.ONE * (1.0 + sin(time * 3.0) * 0.08 + w * 0.8)
	# The compass needle hunts gently, swinging hard when stunned.
	_needle.rotation.z = sin(time * 0.9) * 0.3 + (sin(time * 12.0) * 0.8 if stunned else 0.0)
	# Idle flourish (scan): the compass needle swings to follow her gaze and
	# the lamp brightens as she surveys.
	var fw := flourish()
	if fw > 0.0:
		_needle.rotation.z += 0.9 * cos(PI * flourish_t()) * fw
		_lamp_mat.emission_energy_multiplier = glow + 2.5 * fw


## Orient in torso space so the wrist can turn independently of the elbow.
func _aim_pole(target: Basis, weight: float) -> void:
	var wrist := arm_r.basis * hand_r.basis
	_turn_staff(wrist.inverse() * target, weight)


## The pole is rigid. Rebuild its unit basis so repeated wrist transforms
## cannot carry tiny scale errors through the next rotation assignment.
func _turn_staff(target: Basis, weight: float) -> void:
	var start := _staff.basis.get_rotation_quaternion()
	var finish := target.get_rotation_quaternion()
	_staff.basis = Basis(start.slerp(finish, weight).normalized())


func _survey() -> void:
	var scan := flourish() * cos(PI * flourish_t())
	var run := minf(stride_scale, 1.0)
	var lag := sin(gait_phase - 0.8) * run
	var breath := sin(time * 1.8) * idle_weight()
	var hit := ease01(attack_kick / 0.83)
	var draw := ease01(windup_blend) * (1.0 - hit)
	var follow := sin(PI * attack_kick) * hit
	# Stay above the elbow bend limit (-0.45) so the lamp turns smoothly with the wrist.
	arm_r.rotation = Vector3(-0.35 + (0.07 + 0.145 * step) * run - 0.08 * breath, 0.0, -0.19 - 0.19 * scan)
	torso.rotation.y += -0.36 * draw + 0.32 * hit
	torso.rotation.x += -0.14 * draw + 0.19 * hit
	_arm(arm_r, Vector3(-1.03, -0.36, -0.45), draw)
	_arm(arm_r, Vector3(-1.28 + 0.26 * follow, 0.05, -0.12), hit)
	_arm(arm_l, Vector3(-0.96, 0.0, -0.31), draw)
	_arm(arm_l, Vector3(0.49, 0.0, 0.56), hit)
	var pitch := 0.09 * breath - 0.24 * lag - 0.85 * draw + 1.28 * hit + 0.3 * follow
	_aim_pole(Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, 0.1 + 0.24 * scan + 0.46 * draw), 1.0)
	_mantle.rotation = Vector3(0.08 + 0.33 * run + 0.11 * lag + 0.3 * follow, 0.14 * lag, 0.06 * breath)
	_sextant.rotation = Vector3(-0.29 * lag - 0.35 * follow, 0.0, 0.1 * breath + 0.2 * lag)
	_flag.rotation = Vector3(0.15 * breath, 0.18 * sin(time * 3.1) + 0.48 * run - 0.54 * follow, 0.17 * lag)


## Keep the pole out beside the falling shoulder. Its angle is measured
## against the floor so the back fall cannot carry the lantern underground.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.14) / 0.56)
	var land := sin(PI * clampf((d - 0.7) / 0.16, 0.0, 1.0))
	# Ease the inherited breath and sway out before fixing the pole to the floor.
	hips.position.y = lerpf(hips.position.y, hip_height - 0.25, drop)
	torso.rotation.z *= 1.0 - drop
	_arm(arm_r, Vector3(0.0, 0.0, -1.2), drop)
	var shoulder := basis.orthonormalized() * hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var pole := Basis(Vector3.UP, 0.42 * drop) * Basis(Vector3.RIGHT, -PI * 0.5 * drop + 0.1 * land)
	_turn_staff(shoulder.inverse() * pole, ease01(d / 0.27))
	_grid.position = GRID_REST.lerp(Vector3(0.0, -0.26, 0.05), drop)
	var start := (time - d * DEATH_TIME) * 0.5
	var turn := lerp_angle(start, 0.0, drop) if drop < 1.0 else 0.0
	_grid.rotation = Vector3(0.35 * drop, turn, 0.2 * drop)
	_needle.rotation.z = d * 25.0 * (1.0 - d * 0.5)
	_flag.rotation = _flag.rotation.lerp(Vector3(0.0, 0.0, -0.67 + 0.16 * land), drop)
	_mantle.rotation = _mantle.rotation.lerp(Vector3(-0.32, 0.0, 0.0), drop)
	_sextant.rotation = _sextant.rotation.lerp(Vector3(0.8 + 0.15 * land, 0.0, 0.0), drop)
	_lamp.scale = _lamp.scale.lerp(Vector3.ONE, drop)


## Sweep the lantern across the horizon and mark the route with the free hand.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var sweep := ease01((t - 0.12) / 0.33)
	var mark := ease01((t - 0.29) / 0.29)
	var trail := sin(PI * ease01((t - 0.37) / 0.34))
	leg_l.rotation.x -= 0.36 * w
	leg_r.rotation.x += 0.46 * w
	leg_l.rotation.z += 0.25 * w
	leg_r.rotation.z -= 0.22 * w
	hips.position.y -= 0.041 * w
	hips.position.x += 0.09 * mark * w
	torso.rotation += Vector3(0.21 - 0.19 * mark, -0.42 + 0.93 * sweep, -0.09 * mark) * w
	head.rotation.y += (-0.18 + 0.47 * mark) * w
	_arm(arm_r, Vector3(-1.22 + 0.84 * sweep, 0.0, -0.41 - 0.35 * sweep), w)
	_arm(arm_l, Vector3(-1.26 + 0.54 * mark, 0.0, -0.34 + 1.94 * mark), w)
	var upright := (hips.basis * torso.basis).inverse() * Basis(Vector3.BACK, 0.91 - 0.68 * sweep)
	_aim_pole(upright, w)
	_grid.rotation.z += (0.51 * sweep - 0.19 * mark) * w
	_needle.rotation.z += (1.17 * sweep - 0.48 * mark) * w
	_flag.rotation.y += 0.84 * trail * w
