extends ChampionModel
## Monolith, Tank: the tallest silhouette, a heavy stone-pale slab on stubby
## legs with a glowing bone-white core window in the chest, no head, only a
## sensor ridge along the top edge, and chunks of debris orbiting slowly. It
## leans in to slam on an attack; on a cast the core flares and the debris
## swings out wide.

var _slab: Node3D
var _legs: Array[Node3D] = []
var _debris: Array[Node3D] = []
var _core_mat: StandardMaterial3D
## Loose pieces of the sculpted mesh, all on the slab: the broken top corner
## that floats over his left side, the ring round the core, the torn station
## cables on his back and Bloom's vine under the right end of the crown.
var _corner: Node3D
var _gimbal: Node3D
var _cables: Node3D
var _vine: Node3D
var _orbit := 0.0


func _build() -> void:
	acts_entrance = true
	# Grav Well, Mass Shell, Gravity Hook and Singularity each have their own
	# pose in _pose(); the death topples the slab flat.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "topple"
	hip_height = 0.45
	stride = 0.42
	step_scale = 1.7
	for s in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.3 * s, 0.45, 0))
		part(box(0.28, 0.45, 0.32), mat_hull, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.36, 0.1, 0.46), mat_trim, Vector3(0, -0.4, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		_legs.append(leg)
	_slab = pivot(Vector3(0, 0.45, 0))
	# Motion: barely breathes, a slab that settles on its stubby legs; now and
	# then it dips low, core flaring, as if gathering mass. It leans its whole
	# weight into a slam and every spell rocks it back on its heels.
	motion_body = _slab
	motion_style({
		"breath_rate": 1.1, "breath": 0.6, "sway_rate": 0.55, "sway": 0.5,
		"fidget": "dip", "fidget_every": 11.0, "fidget_len": 2.8, "bounce": 0.4,
		"hip_roll": 0.3, "swagger": 0.9, "tilt": 0.2, "atk_lean": 0.8, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})
	part(box(1.0, 2.0, 0.55), mat_hull, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3.ONE, _slab)
	part(box(1.02, 0.06, 0.57), mat_team, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _slab)
	# Core window in the chest.
	_core_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.6), 2.5)
	part(box(0.36, 0.5, 0.04), mat_trim, Vector3(0, 1.15, 0.28), Vector3.ZERO, Vector3.ONE, _slab)
	part(box(0.26, 0.4, 0.04), _core_mat, Vector3(0, 1.15, 0.29), Vector3.ZERO, Vector3.ONE, _slab)
	# Sensor ridge along the top edge.
	part(box(0.8, 0.06, 0.08), mat_tint, Vector3(0, 1.97, 0.24), Vector3.ZERO, Vector3.ONE, _slab)
	part(box(0.9, 0.12, 0.3), mat_trim, Vector3(0, 2.02, 0), Vector3.ZERO, Vector3.ONE, _slab)
	# Seams.
	for y in [0.6, 1.6]:
		part(box(1.01, 0.02, 0.56), mat_trim, Vector3(0, y, 0), Vector3.ZERO, Vector3.ONE, _slab)
	# Orbiting debris.
	for i in 4:
		var d := pivot(Vector3(0, 0.9 + i * 0.3, 0))
		var sz := 0.12 + (i % 2) * 0.06
		part(box(sz, sz * 0.8, sz * 1.2), mat_hull, Vector3(0.9 + (i % 2) * 0.15, 0, 0), Vector3(20 * i, 30 * i, 10), Vector3.ONE, d)
		_debris.append(d)
	_corner = pivot(Vector3(0.45, 1.86, 0.02), _slab)
	_gimbal = pivot(Vector3(0, 1.15, 0.2), _slab)
	_cables = pivot(Vector3(0, 1.0, -0.33), _slab)
	_vine = pivot(Vector3(-0.47, 1.66, 0.2), _slab)


## Set the feet like outriggers and arrest the falling rubble in two columns.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var lock := smoothstep(0.15, 0.45, t)
	var settle := smoothstep(0.38, 0.63, t)
	var pulse := lock - settle
	_slab.position.y += (-0.08 + 0.11 * lock + 0.06 * pulse) * w
	_slab.rotation += Vector3(0.21 - 0.3 * lock, 0.38 * lock, 0.14 * lock + 0.09 * pulse) * w
	for i in _legs.size():
		var side := 2.0 * i - 1.0
		_legs[i].position.x = side * (0.3 + 0.11 * w)
		_legs[i].position.z += side * 0.14 * w
	# City That Walks mounts its chimney on a floor instead of the slab.
	if _corner.get_parent() == _slab:
		_corner.position += Vector3(0.31, 0.23, 0.0) * settle * w
		_corner.rotation.z += 0.49 * settle * w
	_gimbal.rotation.z += (1.57 * lock + 0.31 * pulse) * w
	_cables.rotation.x += 0.49 * pulse * w
	_vine.rotation.z -= 0.31 * pulse * w
	for i in _debris.size():
		var rock := _debris[i]
		var side := 1.0 if i % 2 == 0 else -1.0
		var rise := smoothstep(0.16 + i * 0.04, 0.47 + i * 0.04, t)
		var speed := 0.5 if side > 0.0 else -0.4
		var start := (time - t) * speed + i * 1.6
		var turn := angle_difference(start, 0.0 if side > 0.0 else PI) - t * speed
		# Skins may already have moved the orbit center to park a prop.
		# Bring that offset home as the fragment takes its assigned bearing.
		rock.position.x *= 1.0 - rise * w
		rock.position.z *= 1.0 - rise * w
		rock.rotation.y = lerp_angle(rock.rotation.y, start + t * speed, rise * w)
		rock.rotation.y += turn * rise * w
		var level := 0.74 + 0.64 * (i - i % 2) + 0.045 * sin(5.0 * t + i)
		rock.position.y = lerpf(rock.position.y, lerpf(0.48, level, rise), w)


func _pose(_delta: float) -> void:
	var leg_a := leg_pose(0.0)
	var leg_b := leg_pose(PI)
	_slab.position.y = gait_hip() + sin(time * 1.4) * 0.008 * idle_weight()
	_slab.rotation.z = cos(gait_phase) * 0.05 * minf(stride_scale, 1.0)
	_legs[0].position.y = gait_hip() + leg_a.y * 0.08
	_legs[1].position.y = gait_hip() + leg_b.y * 0.08
	_slab.rotation.x = move_blend * 0.05 + windup_blend * -0.06 + attack_kick * 0.14
	_legs[0].rotation.x = leg_a.x
	_legs[1].rotation.x = leg_b.x
	# Cover the rest of the long step without speeding up the cadence.
	_legs[0].position.z = -sin(leg_a.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_legs[1].position.z = -sin(leg_b.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_core_mat.emission_energy_multiplier = 2.2 + windup_blend * 1.5 + cast_pulse * 5.0
	# The core flares as it dips to gather mass (its idle flourish).
	_core_mat.emission_energy_multiplier += 1.8 * flourish()
	_orbit = time * 0.5
	if time > 0.0:
		var hit := ease01(attack_kick * 1.45)
		var load_up := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var follow := sin(attack_kick * PI)
		_slab.rotation.x += -0.16 * load_up + 0.26 * hit - 0.11 * follow
		_slab.rotation.y = 0.21 * load_up - 0.24 * hit + 0.14 * flourish()
		_slab.rotation.z += 0.055 * cos(gait_phase) * stride_scale
		_slab.position.y += 0.055 * load_up - 0.07 * hit
		_slab.position.z = 0.13 * hit - 0.06 * load_up
		_suspension()

	# Each spell has its own pose over the cast pulse (t runs 0 to 1 across
	# about 0.45 s); `reach` is how far out the debris orbits (1 = resting).
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var reach := 1.0 + 0.28 * windup_blend - 0.2 * attack_kick
	var lift := 0.24 * windup_blend - 0.28 * attack_kick
	var twist := 0.0
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Grav Well: the slab rocks back, then stamps down; the debris
			# drops and is dragged in tight as the well lands.
			var rise := ease01(t / 0.085)
			var stamp := ease01((t - 0.085) / 0.115)
			var rebound := sin(PI * clampf((t - 0.2) / 0.48, 0.0, 1.0))
			_slab.rotation.x += (-0.18 * rise + 0.47 * stamp - 0.18 * rebound) * env
			_slab.position.y += (0.09 * rise - 0.17 * stamp) * env
			reach = 1.0 + (0.38 * rise - 0.68 * stamp + 0.15 * rebound) * env
			lift = (0.22 * rise - 0.82 * stamp + 0.21 * rebound) * env
		"W":
			# Turn into a braced shell, gathering the loose chunks at the flanks.
			var lock := ease01(t / 0.18) * env
			reach = 1.0 - 0.29 * lock
			_slab.position.y -= 0.06 * lock
			_slab.rotation.y += 0.64 * lock
			_slab.rotation.z -= 0.14 * lock
			twist = -0.85 * lock
		"E":
			# Gravity Hook: the debris flings out to the hook's reach, then
			# yanks back in as the slab lurches backward, hauling on it.
			var out := ease01(t * 5.0)
			var back := ease01((t - 0.22) / 0.32)
			reach = 1.0 + (0.83 * out - 1.1 * back) * env
			_slab.rotation.x += lerpf(0.28 * out, -0.32, back) * env
			_slab.rotation.z += (0.19 * out - 0.34 * back) * env
			lift = (0.14 * out - 0.34 * back) * env
		"R":
			# Singularity: the slab tilts its core skyward and the debris
			# climbs above it in a tightening spiral while the well charges.
			var surge := ease01(t / 0.18) * env
			var gather := ease01((t - 0.18) / 0.48)
			_slab.rotation.x -= (0.39 - 0.17 * gather) * surge
			_slab.rotation.z += 0.19 * sin(TAU * t) * surge
			reach = 1.0 + (0.58 - 0.94 * gather) * surge
			lift = (0.72 + 0.42 * gather) * surge
			twist = TAU * ease01(t / 0.92)
	for i in _debris.size():
		var d := _debris[i]
		d.rotation.y = _orbit * (1.0 if i % 2 == 0 else -0.8) + i * 1.6 + twist * (1.0 if i % 2 == 0 else -1.0)
		# Geometry is already offset along local +X. Shift the orbit center
		# along that radius, preserving the dimensions of each rigid fragment.
		if time > 0.0:
			var radius := 0.9 + (i % 2) * 0.15
			d.position = d.basis.x * (radius * (reach - 1.0))
			if key == "E":
				d.position.z += 0.74 * ease01(t / 0.18) * (1.0 - ease01((t - 0.22) / 0.3))
		else:
			d.scale = Vector3.ONE
		d.position.y = 0.9 + i * 0.3 + lift * (0.6 + i * 0.25)


## The broken crown floats independently. The cable bundle and vine hang
## at different lengths and swing past the slab after each impact.
func _suspension() -> void:
	var walk := minf(stride_scale, 1.0)
	var wave := sin(TAU * (1.0 - attack_kick)) * attack_kick
	var t := cast_t()
	var pulse := ease01(t / 0.18) * cast_env() if cast_pulse > 0.0 else 0.0
	var sway := sin(TAU * t) * pulse + wave
	var drift := 0.045 * sin(time * 1.9) + 0.14 * flourish()
	var loosen := drift + 0.13 * windup_blend + 0.12 * sway
	_corner.position = Vector3(0.45 + 0.46 * loosen, 1.86 + loosen, 0.02 - 0.09 * sway)
	_corner.rotation = Vector3(-0.17 * sway, 0.55 * loosen, 0.8 * loosen)
	_gimbal.rotation.z = 0.24 * sin(time * 1.4) + 0.76 * flourish() + 0.8 * wave + 1.84 * pulse
	_cables.rotation = Vector3(0.28 * sin(gait_phase - 0.65) * walk - 0.44 * sway, 0, -0.18 * sway)
	_vine.rotation = Vector3(0.39 * sin(gait_phase - 1.2) * walk - 0.65 * sway, 0,
			0.12 * sin(time * 1.9) + 0.3 * sway + 0.23 * cos(gait_phase) * walk)


## As the field fails, let each rock drop independently in the floor frame.
func _death_extra(d: float) -> void:
	var rest := ease01(d / 0.68)
	var impact := sin(PI * clampf((d - 0.68) / 0.22, 0.0, 1.0))
	_slab.rotation = Vector3.ZERO
	_slab.position = Vector3(0, hip_height, 0)
	_corner.position = Vector3(0.45 + 0.15 * rest, 1.86 + 0.2 * impact, 0.02)
	_corner.rotation = Vector3(0, 0.35 * rest, 0.25 * rest)
	_gimbal.rotation.z = 1.4 * rest
	_cables.rotation.x = -1.2 * rest + 0.24 * impact
	_cables.rotation.z = 0
	_vine.rotation = Vector3(-1.32 * rest - 0.2 * impact, 0, 0.34 * rest)
	for i in _debris.size():
		var rock := _debris[i]
		var fall := clampf((d - 0.06 * i) / 0.47, 0.0, 1.0)
		var bounce := sin(PI * clampf((d - 0.47 - 0.06 * i) / 0.18, 0.0, 1.0))
		var radius := 0.9 + (i % 2) * 0.15
		var angle := (time - d * DEATH_TIME) * (0.5 if i % 2 == 0 else -0.4) + i * 1.6
		var start := Vector3(cos(angle) * radius, 0.9 + i * 0.3, -sin(angle) * radius)
		# Fixed landing sites stay still even when death_t caps and time keeps ticking.
		var side := 1.0 if i % 2 == 0 else -1.0
		var floor_point := Vector3(side * (0.86 + i * 0.12), 0.12, -0.62 + i * 0.48)
		var target := start.lerp(floor_point, fall * fall) + Vector3.UP * (bounce * 0.14 - position.y)
		rock.rotation.y = lerp_angle(angle, i * 1.6 + 0.75, fall)
		rock.position = basis.inverse() * target - rock.basis.x * radius
