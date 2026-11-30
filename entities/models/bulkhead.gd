extends ChampionModel
## Bulkhead, Warden: a walking construction frame shaped like a blast door,
## tall and rectangular on short legs, with steel-blue slats across the lower
## body, a lit cockpit window near the top with the pilot's silhouette, short
## piston arms and a sensor bar on top. The slats flash and the frame shoves
## forward on a cast.

var _frame: Node3D
var _slat_mat: StandardMaterial3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []


func _build() -> void:
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "topple"
	hip_height = 0.5
	stride = 0.45
	step_scale = 1.5
	for s in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.28 * s, 0.5, 0))
		part(box(0.2, 0.5, 0.26), mat_hull, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.28, 0.08, 0.44), mat_trim, Vector3(0, -0.46, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		_legs.append(leg)
	_frame = pivot(Vector3(0, 0.5, 0))
	part(box(0.9, 1.5, 0.4), mat_hull, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, _frame)
	part(box(0.94, 0.06, 0.42), mat_team, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, _frame)
	# Door slats.
	_slat_mat = DarkRelay.glow_mat(tint, 1.0)
	for i in 4:
		part(box(0.78, 0.07, 0.03), _slat_mat, Vector3(0, 0.28 + i * 0.17, 0.205), Vector3.ZERO, Vector3.ONE, _frame)
	# Cockpit window with the pilot's silhouette.
	part(box(0.5, 0.32, 0.03), mat_core, Vector3(0, 1.17, 0.2), Vector3.ZERO, Vector3.ONE, _frame)
	part(sphere(0.08, 8), mat_trim, Vector3(0, 1.2, 0.22), Vector3.ZERO, Vector3(1, 1, 0.3), _frame)
	part(box(0.18, 0.1, 0.02), mat_trim, Vector3(0, 1.07, 0.22), Vector3.ZERO, Vector3.ONE, _frame)
	# Sensor bar on top.
	part(box(0.6, 0.06, 0.08), mat_tint, Vector3(0, 1.55, 0.1), Vector3.ZERO, Vector3.ONE, _frame)
	part(box(0.08, 0.1, 0.08), mat_trim, Vector3(0, 1.5, 0.1), Vector3.ZERO, Vector3.ONE, _frame)
	# Short piston arms.
	for s in [-1.0, 1.0]:
		var arm := pivot(Vector3(0.52 * s, 0.85, 0.05), _frame)
		part(box(0.14, 0.14, 0.3), mat_trim, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, arm)
		part(cyl(0.04, 0.04, 0.3, 6), mat_tint, Vector3(0, 0, 0.32), Vector3(90, 0, 0), Vector3.ONE, arm)
		part(box(0.2, 0.18, 0.1), mat_hull, Vector3(0, 0, 0.5), Vector3.ZERO, Vector3.ONE, arm)
		_arms.append(arm)


func _pose(_delta: float) -> void:
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	_frame.position.y = gait_hip() + sin(time * 1.8) * 0.008 * (1.0 - minf(stride_scale, 1.0))
	_frame.rotation.z = -cos(gait_phase) * 0.04 * minf(stride_scale, 1.0)
	_legs[0].position.y = 0.5 + r.y * 0.08
	_legs[1].position.y = 0.5 + l.y * 0.08
	_frame.rotation.x = move_blend * 0.06 + cast_pulse * 0.08
	_legs[0].rotation.x = r.x
	_legs[1].rotation.x = l.x
	_arms[0].position.z = 0.05 + attack_kick * 0.25
	_arms[1].position.z = 0.05 - windup_blend * 0.1 + attack_kick * 0.1
	_slat_mat.emission_energy_multiplier = 0.9 + cast_pulse * 4.0 + windup_blend

	# Joints only the ability poses move start from rest each frame.
	_frame.rotation.y = 0.0
	_arms[0].rotation.x = 0.0
	_arms[1].rotation.x = 0.0
	_legs[0].rotation.z = 0.0
	_legs[1].rotation.z = 0.0
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Blast Door: the whole frame slams forward, both pistons punching.
			var slam := ease01((t - 0.15) / 0.15)
			_frame.rotation.x += lerpf(-0.12, 0.35, slam) * env
			_arms[0].position.z += 0.4 * slam * env
			_arms[1].position.z += 0.4 * slam * env
		"W":
			# Seal Off: turns to the ally and reaches one piston out to them.
			_frame.rotation.y += 0.35 * env
			_arms[1].position.z += 0.5 * env
			_arms[1].rotation.x -= 0.4 * env
		"E":
			# Lockdown: hops and stamps the frame down onto the floor.
			var hop := sin(PI * clampf(t / 0.35, 0.0, 1.0))
			var land := ease01((t - 0.35) / 0.1)
			_frame.position.y += (0.2 * hop - 0.15 * land) * env
			_legs[0].rotation.z -= 0.25 * land * env
			_legs[1].rotation.z += 0.25 * land * env
		"R":
			# Emergency Seal: rises tall, pistons thrown up, slats blazing.
			_frame.position.y += 0.15 * env
			_frame.rotation.x -= 0.12 * env
			_arms[0].rotation.x -= 1.2 * env
			_arms[1].rotation.x -= 1.2 * env
