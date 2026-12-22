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


func _pose(delta: float) -> void:
	var leg_a := leg_pose(0.0)
	var leg_b := leg_pose(PI)
	_slab.position.y = gait_hip() + sin(time * 1.4) * 0.008 * idle_weight()
	_slab.rotation.z = cos(gait_phase) * 0.05 * minf(stride_scale, 1.0)
	_legs[0].position.y = gait_hip() + leg_a.y * 0.08
	_legs[1].position.y = gait_hip() + leg_b.y * 0.08
	_slab.rotation.x = move_blend * 0.05 + windup_blend * -0.06 + attack_kick * 0.14
	_legs[0].rotation.x = leg_a.x
	_legs[1].rotation.x = leg_b.x
	_core_mat.emission_energy_multiplier = 2.2 + windup_blend * 1.5 + cast_pulse * 5.0
	# The core flares as it dips to gather mass (its idle flourish).
	_core_mat.emission_energy_multiplier += 1.8 * flourish()
	_orbit += delta * (0.5 + cast_pulse * 3.0)
	# Each spell has its own pose over the cast pulse (t runs 0 to 1 across
	# about 0.45 s); `reach` is how far out the debris orbits (1 = resting).
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var reach := 1.0 + cast_pulse * 0.7
	var lift := 0.0
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Grav Well: the slab rocks back, then stamps down; the debris
			# drops and is dragged in tight as the well lands.
			var stamp := ease01((t - 0.3) * 5.0)
			_slab.rotation.x += lerpf(-0.12, 0.2, stamp) * env
			_slab.position.y -= 0.1 * stamp * env
			reach = lerpf(1.5, 0.55, stamp)
			lift = -0.35 * stamp * env
		"W":
			# Mass Shell: the debris snaps in close and locks around the slab
			# like armor plates; the slab braces low.
			reach = lerpf(1.0, 0.45, ease01(t * 4.0))
			_slab.position.y -= 0.06 * env
			_slab.rotation.x -= 0.05 * env
		"E":
			# Gravity Hook: the debris flings out to the hook's reach, then
			# yanks back in as the slab lurches backward, hauling on it.
			var out := ease01(t * 5.0)
			var back := ease01((t - 0.25) * 4.0)
			reach = lerpf(lerpf(1.0, 3.2, out), 0.6, back)
			_slab.rotation.x += lerpf(0.15 * out, -0.22, back) * env
		"R":
			# Singularity: the slab tilts its core skyward and the debris
			# climbs above it in a tightening spiral while the well charges.
			_slab.rotation.x -= 0.28 * env
			reach = lerpf(1.6, 0.4, ease01(t * 1.4))
			lift = 1.2 * env
	for i in _debris.size():
		var d := _debris[i]
		d.rotation.y = _orbit * (1.0 if i % 2 == 0 else -0.8) + i * 1.6
		d.scale = Vector3(reach, 1, reach)
		d.position.y = 0.9 + i * 0.3 + lift * (0.6 + i * 0.25)
