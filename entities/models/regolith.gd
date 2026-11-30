extends ChampionModel
## Regolith, Engage: the widest silhouette in the game, a boxy salvaged mining
## mech with a small lit cab, a clamp arm on its left and a spiral drill on its
## right, on heavy stub legs. It rocks side to side as it walks, spins the
## drill up during a wind-up and rams it forward on release, and slams down
## with a shockwave ring on a cast.

var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _drill_arm: Node3D
var _drill: Node3D
var _clamp_arm: Node3D
var _jaw_a: Node3D
var _jaw_b: Node3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = 0.62
	stride = 0.45
	step_scale = 1.6
	for side in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.36 * side, 0.62, 0))
		part(box(0.3, 0.5, 0.34), mat_hull, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.46, 0.13, 0.58), mat_trim, Vector3(0, -0.56, 0.04), Vector3.ZERO, Vector3.ONE, leg)
		if side > 0.0:
			_leg_l = leg
		else:
			_leg_r = leg

	_body = pivot(Vector3(0, 0.62, 0))
	part(box(1.25, 0.72, 0.92), mat_hull, Vector3(0, 0.4, 0), Vector3.ZERO, Vector3.ONE, _body)
	part(box(1.05, 0.14, 0.8), mat_trim, Vector3(0, 0.82, -0.03), Vector3.ZERO, Vector3.ONE, _body)
	# Team stripes down both flanks, so the wide body reads at a glance.
	for side in [-1.0, 1.0]:
		part(box(0.03, 0.08, 0.8), mat_team, Vector3(0.63 * side, 0.55, 0), Vector3.ZERO, Vector3.ONE, _body)
	part(box(1.0, 0.05, 0.03), mat_team, Vector3(0, 0.16, 0.465), Vector3.ZERO, Vector3.ONE, _body)
	# Chest core light.
	part(sphere(0.11, 10), mat_core, Vector3(0, 0.42, 0.46), Vector3.ZERO, Vector3.ONE, _body)
	# Small cab high on the hull with a lit window.
	part(box(0.44, 0.34, 0.4), mat_hull, Vector3(0, 1.05, 0.14), Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.32, 0.1, 0.03), mat_tint, Vector3(0, 1.1, 0.345), Vector3.ZERO, Vector3.ONE, _body)
	# Exhaust stacks at the back.
	for side in [-1.0, 1.0]:
		part(cyl(0.06, 0.07, 0.42, 6), mat_trim, Vector3(0.3 * side, 1.05, -0.36), Vector3.ZERO, Vector3.ONE, _body)

	# Clamp arm on Regolith's left (+X when facing +Z).
	_clamp_arm = pivot(Vector3(0.72, 0.5, 0.05), _body)
	part(box(0.28, 0.3, 0.62), mat_hull, Vector3(0.05, -0.05, 0.18), Vector3.ZERO, Vector3.ONE, _clamp_arm)
	_jaw_a = pivot(Vector3(0.12, -0.05, 0.48), _clamp_arm)
	_jaw_b = pivot(Vector3(-0.02, -0.05, 0.48), _clamp_arm)
	part(box(0.07, 0.22, 0.34), mat_trim, Vector3(0, 0, 0.15), Vector3.ZERO, Vector3.ONE, _jaw_a)
	part(box(0.07, 0.22, 0.34), mat_trim, Vector3(0, 0, 0.15), Vector3.ZERO, Vector3.ONE, _jaw_b)

	# Drill arm on Regolith's right (-X).
	_drill_arm = pivot(Vector3(-0.74, 0.5, 0.05), _body)
	part(box(0.3, 0.32, 0.5), mat_hull, Vector3(0, -0.04, 0.1), Vector3.ZERO, Vector3.ONE, _drill_arm)
	_drill = pivot(Vector3(0, -0.04, 0.35), _drill_arm)
	part(cyl(0.0, 0.2, 0.7, 10), mat_trim, Vector3(0, 0, 0.35), Vector3(90, 0, 0), Vector3.ONE, _drill)
	# Spiral flutes as tilted glowing rings.
	for i in 3:
		var r := 0.17 - i * 0.05
		part(torus(r - 0.02, r, 12), mat_tint, Vector3(0, 0, 0.1 + i * 0.18), Vector3(90 + 14, 0, 0), Vector3.ONE, _drill)

	# Shockwave ring for Seismic Charge and Ram Boost landings.
	_ring_mat = DarkRelay.glow_mat(tint, 2.5)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring = part(torus(0.9, 1.0, 32), _ring_mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.05, 1))
	_ring.visible = false


func _pose(delta: float) -> void:
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	var idle := sin(time * 1.6) * (1.0 - minf(stride_scale, 1.0))
	# Heavy stomp: the body drops onto each planted foot and rolls toward it.
	_body.position.y = 0.62 + absf(cos(gait_phase)) * 0.05 * stride_scale + idle * 0.01
	_body.rotation.z = -cos(gait_phase) * 0.06 * minf(stride_scale, 1.0)
	_leg_l.position.y = 0.62 + l.y * 0.14
	_leg_r.position.y = 0.62 + r.y * 0.14
	_leg_l.rotation.x = l.x
	_leg_r.rotation.x = r.x

	# Drill idles slowly, screams during the wind-up.
	_drill.rotation.z += delta * (3.0 + windup_blend * 30.0 + attack_kick * 20.0)
	_drill_arm.position.z = 0.05 + windup_blend * -0.1 + attack_kick * 0.45
	_drill_arm.rotation.y = attack_kick * 0.25
	# Clamp opens while winding up and snaps shut on release.
	var open := windup_blend * 0.45
	_jaw_a.rotation.y = open
	_jaw_b.rotation.y = -open

	# Cast: a heavy slam and an expanding ring.
	var slam := ease01(cast_pulse * 2.0 - 1.0)
	_body.position.y -= slam * 0.18
	_ring.visible = cast_pulse > 0.0
	if _ring.visible:
		var grow := 1.0 - cast_pulse
		var s := 0.6 + grow * 2.4
		_ring.scale = Vector3(s, 0.05, s)
		_ring_mat.albedo_color.a = cast_pulse
		_ring_mat.emission_energy_multiplier = 3.0 * cast_pulse

	# Joints only the ability poses move start from rest each frame.
	_body.rotation.x = 0.0
	_body.rotation.y = 0.0
	_drill_arm.rotation.x = 0.0
	_clamp_arm.rotation.y = 0.0
	# Each ability has its own pose over the cast pulse, on top of the slam.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ram Boost: head down, drill thrust forward, charging.
			_body.rotation.x += 0.45 * env
			_drill_arm.position.z += 0.5 * env
		"W":
			# Seismic Charge: the drill arm hoisted high, then plunged down.
			var down := ease01((t - 0.3) / 0.12)
			_drill_arm.rotation.x += lerpf(-1.3, 0.6, down) * env
			_body.rotation.x += 0.2 * down * env
		"E":
			# Ore Plating: the clamp swings across the chest, body hunched.
			_clamp_arm.rotation.y -= 0.9 * env
			_body.rotation.x += 0.15 * env
			_body.position.y -= 0.08 * env
		"R":
			# Core Drill: the whole rig spins once round the screaming drill.
			_body.rotation.y += TAU * ease01(t * 1.4) * env
			_drill.rotation.z += delta * 40.0 * env
