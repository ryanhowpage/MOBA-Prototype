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
var _orbit := 0.0


func _build() -> void:
	hip_height = 0.45
	stride = 0.42
	step_scale = 1.7
	for s in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.3 * s, 0.45, 0))
		part(box(0.28, 0.45, 0.32), mat_hull, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.36, 0.1, 0.46), mat_trim, Vector3(0, -0.4, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		_legs.append(leg)
	_slab = pivot(Vector3(0, 0.45, 0))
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


func _pose(delta: float) -> void:
	var leg_a := leg_pose(0.0)
	var leg_b := leg_pose(PI)
	_slab.position.y = gait_hip() + sin(time * 1.4) * 0.008 * (1.0 - minf(stride_scale, 1.0))
	_slab.rotation.z = cos(gait_phase) * 0.05 * minf(stride_scale, 1.0)
	_legs[0].position.y = 0.45 + leg_a.y * 0.08
	_legs[1].position.y = 0.45 + leg_b.y * 0.08
	_slab.rotation.x = move_blend * 0.05 + windup_blend * -0.06 + attack_kick * 0.14
	_legs[0].rotation.x = leg_a.x
	_legs[1].rotation.x = leg_b.x
	_core_mat.emission_energy_multiplier = 2.2 + windup_blend * 1.5 + cast_pulse * 5.0
	_orbit += delta * (0.5 + cast_pulse * 3.0)
	for i in _debris.size():
		var d := _debris[i]
		d.rotation.y = _orbit * (1.0 if i % 2 == 0 else -0.8) + i * 1.6
		var r := 1.0 + cast_pulse * 0.7
		d.scale = Vector3(r, 1, r)
