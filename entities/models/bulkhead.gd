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
var _slats: Node3D
var _sensor: Node3D
## Swing pivots for the sculpted mesh: the rubber door-seal strips hanging
## between the legs, front and back, and the inspection tags on the right side.
var _strips_f: Node3D
var _strips_b: Node3D
var _tags: Node3D


func _build() -> void:
	acts_entrance = true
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
	motion_body = _frame
	# Motion: a blast door on legs: slow, deep engine breaths, a rolling
	# waddle from side to side and a heavy shove into every swing; at rest it
	# rocks on its feet while the sensor bar sweeps. Casts squash it down onto
	# its legs. (Bounce kept low and no crouch: its soles stay planted.)
	motion_style({
		"breath_rate": 1.2, "breath": 1.6, "sway_rate": 0.5, "sway": 0.6,
		"fidget": "rock", "fidget_every": 11.0, "fidget_len": 2.8,
		"bounce": 0.4, "hip_roll": 0.1, "swagger": 0.4, "nod": 0.3, "tilt": 0.6,
		"atk_lean": 0.8, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "brace", "cast_amp": 1.4,
	})
	part(box(0.9, 1.5, 0.4), mat_hull, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, _frame)
	part(box(0.94, 0.06, 0.42), mat_team, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, _frame)
	# Door slats, on their own panel so a cast can push or swing them.
	_slat_mat = DarkRelay.glow_mat(tint, 1.0)
	_slats = pivot(Vector3(0, 0.28, 0.205), _frame)
	for i in 4:
		part(box(0.78, 0.07, 0.03), _slat_mat, Vector3(0, i * 0.17, 0), Vector3.ZERO, Vector3.ONE, _slats)
	# Cockpit window with the pilot's silhouette.
	part(box(0.5, 0.32, 0.03), mat_core, Vector3(0, 1.17, 0.2), Vector3.ZERO, Vector3.ONE, _frame)
	part(sphere(0.08, 8), mat_trim, Vector3(0, 1.2, 0.22), Vector3.ZERO, Vector3(1, 1, 0.3), _frame)
	part(box(0.18, 0.1, 0.02), mat_trim, Vector3(0, 1.07, 0.22), Vector3.ZERO, Vector3.ONE, _frame)
	# Sensor bar on top, on a mast that can pop up.
	_sensor = pivot(Vector3(0, 1.5, 0.1), _frame)
	part(box(0.6, 0.06, 0.08), mat_tint, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _sensor)
	part(box(0.08, 0.1, 0.08), mat_trim, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, _sensor)
	# The mast's stem, hidden inside the frame until the bar pops up.
	part(box(0.05, 0.55, 0.05), mat_trim, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, _sensor)
	# Short piston arms.
	for s in [-1.0, 1.0]:
		var arm := pivot(Vector3(0.52 * s, 0.85, 0.05), _frame)
		part(box(0.14, 0.14, 0.3), mat_trim, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, arm)
		part(cyl(0.04, 0.04, 0.3, 6), mat_tint, Vector3(0, 0, 0.32), Vector3(90, 0, 0), Vector3.ONE, arm)
		part(box(0.2, 0.18, 0.1), mat_hull, Vector3(0, 0, 0.5), Vector3.ZERO, Vector3.ONE, arm)
		_arms.append(arm)
	_strips_f = pivot(Vector3(0, -0.02, 0.17), _frame)
	_strips_b = pivot(Vector3(0, -0.02, -0.17), _frame)
	_tags = pivot(Vector3(-0.47, 0.62, -0.12), _frame)


func _pose(_delta: float) -> void:
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	_frame.position.y = gait_hip() + sin(time * 1.8) * 0.008 * idle_weight()
	_frame.rotation.z = -cos(gait_phase) * 0.04 * minf(stride_scale, 1.0)
	_legs[0].position.y = gait_hip() + r.y * 0.08
	_legs[1].position.y = gait_hip() + l.y * 0.08
	_frame.rotation.x = move_blend * 0.06 + cast_pulse * 0.08 * ease01(cast_t() / 0.12)
	_legs[0].rotation.x = r.x
	_legs[1].rotation.x = l.x
	_arms[0].position.z = 0.05
	_arms[1].position.z = 0.05
	# The short legs travel the extra part of the step under the frame.
	_legs[0].position.z = -sin(r.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_legs[1].position.z = -sin(l.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_slat_mat.emission_energy_multiplier = 0.9 + cast_pulse * 4.0 + windup_blend

	# Joints only the ability poses move start from rest each frame.
	_frame.rotation.y = 0.0
	_frame.position.z = 0.0
	for i in _arms.size():
		_arms[i].rotation = Vector3.ZERO
		_arms[i].position.x = 0.52 * (-1.0 if i == 0 else 1.0)
	_legs[0].rotation.z = 0.0
	_legs[1].rotation.z = 0.0
	_slats.position = Vector3(0, 0.28, 0.205)
	_slats.rotation = Vector3.ZERO
	_slats.scale = Vector3.ONE
	_sensor.position = Vector3(0, 1.5, 0.1)
	_sensor.rotation = Vector3.ZERO
	# Rocking at rest: the sensor bar sweeps the field side to side.
	_sensor.rotation.y = 0.6 * sin(TAU * (motion.fidget_t(time) if motion else 0.0)) * _flourish()
	if time > 0.0:
		# Repeated Euler edits on a long hold must not accumulate scale drift.
		_frame.scale = Vector3.ONE
		# Plant the lead boot during the draw. Rock the other leg about
		# its toe so the hip can follow without skidding the sole.
		var punch := 1.0 - cast_env()
		var planted := 1.0 - move_blend
		var hit := ease01(attack_kick / 0.94) * punch
		var load_arm := punch * ease01(windup_blend) * (1.0 - ease01(attack_kick * 2.0))
		var plant := punch * planted * maxf(ease01(windup_blend), ease01(attack_kick / 0.63))
		var recoil := punch * sin(TAU * attack_kick) * attack_kick
		_legs[0].position.z += 0.4 * plant
		_legs[0].position.y += 0.105 * sin(PI * plant)
		var heel := 0.32 * hit * planted
		_legs[1].rotation.x += heel
		_legs[1].position.z += 0.5 * sin(heel) + 0.308 * (1.0 - cos(heel))
		_legs[1].position.y += 0.308 * sin(heel) - 0.5 * (1.0 - cos(heel))
		# Keep the drum inside its slide rail. Throw the striking shoulder
		# around the other one and square the clamp as the door tips in.
		_frame.rotation.y += 0.66 * hit - 0.24 * load_arm
		_frame.rotation.x += 0.72 * hit - 0.16 * load_arm
		_frame.position.z += (0.4 * hit + 0.13 * load_arm) * planted
		_arms[0].position.z += 0.09 * hit - 0.095 * load_arm
		_arms[0].rotation = Vector3(-0.61 * hit + 0.42 * load_arm,
				-0.87 * hit - 0.54 * load_arm, -0.55 * load_arm + 0.18 * hit)
		_arms[1].rotation.y += 0.44 * hit
		_sensor.rotation.z += 0.15 * recoil
		var run := minf(stride_scale, 1.0)
		var rock := sin(time * 1.6) * idle_weight()
		var step_lag := sin(gait_phase - 0.8) * run
		_frame.position.x = 0.048 * cos(gait_phase) * run
		_frame.rotation.y += 0.09 * gait_wave() + 0.065 * rock
		_frame.rotation.z -= 0.036 * cos(gait_phase) * run
		_sensor.rotation.y += 0.17 * sin(time * 1.3) * idle_weight() - 0.09 * step_lag
		_arms[0].rotation.x += 0.16 * step_lag
		_arms[1].rotation.x -= 0.16 * step_lag
		_strips_f.rotation = Vector3(0.26 * step_lag - 0.14 * run - 0.2 * hit, 0, -0.06 * rock)
		_strips_b.rotation = Vector3(0.25 * run + 0.21 * gait_wave(-1.35) + 0.15 * hit, 0, 0.05 * rock)
		_tags.rotation = Vector3(0.52 * recoil + 0.33 * step_lag, 0, 0.11 * rock - 0.13 * run)
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env() * ease01(t / 0.09)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Blast Door: braces a leg back and the whole door slams forward,
			# both pistons punching level and the slat panel bursting out.
			var slam := ease01((t - 0.06) / 0.12) * (1.0 - 0.24 * ease01((t - 0.2) / 0.32))
			_strips_f.rotation.x -= 0.63 * sin(PI * t) * env
			_tags.rotation.x += 0.54 * sin(TAU * t) * env
			_frame.rotation.x += lerpf(-0.15, 0.42, slam) * env
			_frame.position.z += 0.12 * slam * env
			_legs[0].rotation.x += 0.5 * env
			_legs[1].rotation.x -= 0.3 * env
			_legs[0].position.y += 0.09 * env
			_legs[1].position.y += 0.04 * env
			for a in _arms:
				a.rotation.x -= 0.25 * env
				a.position.z += 0.45 * slam * env
			_slats.position.z += 0.18 * slam * env
			_slats.scale = Vector3(1.0 + 0.15 * slam * env, 1.0, 1.0)
		"W":
			# Seal Off: turns side-on to the ally, swings the slat panel off
			# its face like a door opening toward them and reaches the left
			# piston out to hold it, the right one tucked in.
			var swing := ease01(t / 0.16)
			_frame.rotation.y += 0.85 * swing * env
			# Keep the outer edge on the hinge as the panel swings clear.
			var angle := (1.5 + 0.13 * sin(TAU * t)) * swing * env
			_slats.rotation.y = angle
			_slats.position.x += 0.39 * (1.0 - cos(angle))
			_slats.position.z += 0.39 * sin(angle)
			_tags.rotation.z -= 0.62 * sin(PI * t) * env
			_arms[1].rotation.y += 0.9 * swing * env
			_arms[1].position.z += 0.25 * env
			_arms[0].rotation.x += 0.7 * env
			_legs[1].rotation.z += 0.3 * env
			_legs[1].position.y += 0.03 * env
		"E":
			# Pressure Leak: squats with feet splayed, pistons driven down at
			# the floor, the slat panel blown open at the bottom and the
			# sensor mast popping up to vent.
			var vent := ease01(t / 0.14)
			_frame.position.y -= 0.075 * vent * env
			_frame.rotation.x -= 0.12 * vent * env
			_legs[0].rotation.z -= 0.45 * vent * env
			_legs[1].rotation.z += 0.45 * vent * env
			_legs[0].position.y += 0.035 * vent * env
			_legs[1].position.y += 0.035 * vent * env
			for a in _arms:
				a.rotation.x += 0.9 * vent * env
			_arms[0].rotation.y -= 0.45 * vent * env
			_arms[1].rotation.y += 0.45 * vent * env
			var tip := (0.84 + 0.12 * sin(TAU * t)) * vent * env
			_slats.rotation.x -= tip
			_slats.position.z += 0.51 * sin(tip)
			_slats.position.y += 0.51 * (1.0 - cos(tip))
			_strips_f.rotation.x -= 0.81 * vent * env
			_strips_b.rotation.x += 0.75 * vent * env
			_sensor.position.y += 0.25 * vent * env
			_sensor.rotation.z += sin(t * 40.0) * 0.12 * env
	if time > 0.0 and not dying:
		var brace := hold_w if hold == "door" else 0.0
		# Cast-only previews and the first few frames before the hold arrives.
		if cast_key == "R" and cast_pulse > 0.0:
			brace = maxf(brace, env * ease01(t / 0.16))
		var opening := act == "open" and act_t < 0.4
		if brace > 0.0 or opening:
			_door_pose(brace, act_t if opening else -1.0)


func _door_pose(brace: float, opening: float) -> void:
	# Both shoes ride the rail as one sled, even when the walk cycle is active.
	var swing := ease01(opening / 0.14) * (1.0 - ease01((opening - 0.19) / 0.21))
	var lock := brace if opening < 0.0 else 1.0 - ease01((opening - 0.19) / 0.21)
	var pressure := sin(hold_t * 4.0) if hold == "door" else 0.0
	var shock := sin(PI * ease01(opening / 0.22))
	_frame.position = _frame.position.lerp(Vector3(0, 0.44 + 0.008 * pressure, 0.07), lock)
	_frame.rotation = _frame.rotation.lerp(Vector3(0.09 + 0.04 * move_blend, 0, 0), lock)
	_frame.rotation.x -= 0.32 * shock
	_frame.rotation.y -= 0.38 * swing
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_legs[i].position = _legs[i].position.lerp(Vector3(side * 0.28, 0.5, 0.0), lock)
		_legs[i].rotation = _legs[i].rotation.lerp(Vector3.ZERO, lock)
		_arms[i].position = _arms[i].position.lerp(Vector3(side * 0.58, 0.85, 0.05), lock)
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(0.14, side * 1.35, 0), lock)
		_arms[i].rotation.x -= (1.17 + side * 0.22) * swing
	# The right edge stays on its hinge as the shutter whips out.
	var angle := 1.65 * swing + 0.18 * shock
	_slats.scale = _slats.scale.lerp(Vector3(1.32, 1.14, 1), lock)
	_slats.rotation.y = lerpf(_slats.rotation.y, angle, lock)
	var hinge := 0.39 * _slats.scale.x
	_slats.position = _slats.position.lerp(Vector3(hinge * (1.0 - cos(angle)), 0.19,
			0.3 + hinge * sin(angle)), lock)
	_sensor.position.y += 0.23 * lock + 0.16 * shock
	_sensor.rotation.y = lerpf(_sensor.rotation.y, 0.13 * pressure, lock)
	_strips_f.rotation.x -= 0.54 * shock + 0.18 * lock
	_strips_b.rotation.x += 0.5 * swing + 0.24 * move_blend * lock
	_tags.rotation.z -= 0.6 * sin(TAU * ease01(opening / 0.4))


## Death: the slat panel shears off and drops, the sensor mast snaps and
## the pistons swing up and limp as the door topples.
func _death_extra(d: float) -> void:
	var snap := ease01((d - 0.15) / 0.35)
	var drop := ease01((d - 0.2) / 0.5)
	var rattle := sin(4.0 * PI * drop) * (1.0 - drop)
	_frame.position.y = lerpf(_frame.position.y, 0.5, drop)
	_frame.rotation.y *= 1.0 - drop
	_strips_f.rotation = _strips_f.rotation.lerp(Vector3(-0.78, 0, 0.12), drop)
	_strips_b.rotation = _strips_b.rotation.lerp(Vector3(0.83, 0, -0.09), drop)
	_tags.rotation = Vector3(-1.12 * drop, 0, 0.6 * rattle)
	_sensor.rotation.y *= 1.0 - drop
	# The sheared slat panel slips down and hangs crooked against the hull
	# instead of swinging out ahead, so the forward topple doesn't bury it.
	_slats.position = Vector3(0.06 * snap, 0.28 - 0.08 * snap, 0.205)
	_slats.rotation.z = 0.35 * snap
	_sensor.rotation.z = 1.1 * snap
	_sensor.position.x = 0.25 * snap
	for i in _arms.size():
		_arms[i].rotation.x = -0.9 * ease01(d / 0.5)
		_arms[i].rotation.y = (-0.5 if i == 0 else 0.5) * ease01(d / 0.5)
	_slat_mat.emission_energy_multiplier = 0.9 * (1.0 - snap) + 2.0 * snap * absf(sin(d * 30.0))


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm


## Jack the two outriggers out in sequence and sweep the pad with the sensor.
func _entrance_pose(w: float) -> void:
	var sink := 1.0 - ease01((entrance_t - 0.14) / 0.26)
	var left := ease01((entrance_t - 0.13) / 0.24)
	var right := ease01((entrance_t - 0.28) / 0.24)
	var lock := sin(PI * ease01((entrance_t - 0.42) / 0.22))
	var scan := ease01((entrance_t - 0.42) / 0.68)
	_frame.position.y -= (0.09 * sink + 0.035 * lock) * w
	_frame.rotation.x += (0.24 * sink - 0.06 * right) * w
	_frame.rotation.z += 0.13 * (left - right) * w
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var extend := left if i == 0 else right
		_legs[i].position.x = side * (0.28 + 0.15 * w)
		_arms[i].rotation.y += side * 1.07 * extend * w
		_arms[i].rotation.x += (-0.75 * extend + 0.18 * lock) * w
	_slats.position.z += 0.11 * right * w
	_slats.position.y -= 0.09 * right * w
	# On Dragon Gate the sensor is a roof ornament with no telescoping stem.
	_sensor.rotation.y += (0.92 * left - 1.56 * scan) * w
