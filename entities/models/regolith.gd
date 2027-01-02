extends ChampionModel
## Regolith, Engage: the widest silhouette in the game, a boxy salvaged mining
## mech with a small lit cab, a clamp arm on its left and a spiral drill on its
## right, on heavy stub legs. It rocks side to side as it walks, spins the
## drill up during a wind-up and rams it forward on release. Each ability has
## its own pose, and the charges and the slam send out a shockwave ring.

var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _drill_arm: Node3D
var _drill: Node3D
var _clamp_arm: Node3D
var _jaw_a: Node3D
var _jaw_b: Node3D
# Loose pieces of the sculpted mesh, for the animators.
var _ore: Node3D
var _cap_l: Node3D
var _cap_r: Node3D
var _beacon: Node3D
var _lantern: Node3D
var _chain: Node3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


func _build() -> void:
	acts_entrance = true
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
	# Motion: a slow engine breath and a wide side-to-side rock as it walks;
	# now and then the hull wobbles while the drill revs up. Rams lean in
	# and follow through; every spell braces it low and wide.
	motion_body = _body
	motion_style({
		"breath_rate": 1.3, "breath": 0.8, "sway_rate": 0.9, "sway": 1.6,
		"fidget": "wobble", "fidget_every": 8.0, "fidget_len": 2.0, "bounce": 0.35,
		"hip_roll": 0.9, "swagger": 0.5, "tilt": 0.6, "atk_lean": 0.6, "atk_twist": 0.3,
		"atk_follow": 3.0, "cast_snap": 2.0, "cast_accent": "brace", "cast_amp": 1.4,
	})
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

	# Shockwave ring for Seismic Charge and the ways out of the ground.
	_ring_mat = DarkRelay.glow_mat(tint, 2.5)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring = part(torus(0.9, 1.0, 32), _ring_mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.05, 1))
	_ring.visible = false

	# Pivots of the sculpted mesh's loose pieces, after every older node: the
	# ore in the bin, the rain caps on the exhausts (hinged at their back
	# edge), the turning beacon, the lantern on its hook and the tow chain.
	_ore = pivot(Vector3(0, 0.86, -0.25), _body)
	_cap_l = pivot(Vector3(0.47, 1.3, -0.36), _body)
	_cap_r = pivot(Vector3(-0.47, 1.3, -0.36), _body)
	_beacon = pivot(Vector3(-0.1, 1.3, 0.04), _body)
	_lantern = pivot(Vector3(0.42, 0.64, 0.53), _body)
	_chain = pivot(Vector3(0, 0.03, 0.52), _body)


func _pose(_delta: float) -> void:
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	var idle := sin(time * 1.6) * idle_weight()
	# Heavy stomp: the body drops onto each planted foot and rolls toward it.
	var roll := cos(gait_phase)
	_body.position.y = 0.62 + roll * roll * 0.05 * stride_scale + idle * 0.01
	_body.rotation.z = -roll * 0.06 * minf(stride_scale, 1.0)
	_leg_l.position.y = gait_hip() + l.y * 0.14
	_leg_r.position.y = gait_hip() + r.y * 0.14
	_leg_l.rotation.x = l.x
	_leg_r.rotation.x = r.x

	if time > 0.0:
		# Long treads roll through the step. Translate the stub along the
		# chassis rail by the remaining stride that ankle rotation cannot cover.
		_leg_l.position.z = -sin(l.x) * hip_height * (step_scale - 1.0)
		_leg_r.position.z = -sin(r.x) * hip_height * (step_scale - 1.0)
		var pace := minf(stride_scale, 1.0)
		var transfer := cos(gait_phase - 0.27) * pace
		var landing := sin(gait_phase - 0.21)
		var stamp := landing * landing * pace
		_body.position.x = 0.072 * transfer
		_body.position.y -= 0.054 * stamp
		_body.rotation.z -= 0.055 * transfer
		_fittings(pace, stamp, transfer)

	# Drill idles slowly, screams during the wind-up.
	var hit := ease01(attack_kick / 0.82)
	var wind := windup_blend * (1.0 - ease01(attack_kick / 0.4))
	var coast := sin(PI * ease01((1.0 - attack_kick) / 0.51))
	_drill.rotation.z = 3.0 * time + 1.5 * flourish() + TAU * (wind - 2.0 * attack_kick)
	_drill_arm.position.z = 0.05 + -0.14 * wind + 0.42 * hit - 0.085 * coast
	_drill_arm.rotation.y = 0.32 * hit - 0.13 * wind
	# Clamp opens while winding up and snaps shut on release.
	var open := wind * 0.41 - hit * 0.15
	_jaw_a.rotation.y = open
	_jaw_b.rotation.y = -open

	# Cast: the shockwave ring for coming out of the ground (Burrow, Core
	# Drill) and for Seismic Charge; Ore Wall has none.
	_ring.visible = cast_pulse > 0.0 and cast_key != "E"
	if _ring.visible:
		var grow := 1.0 - cast_pulse
		var s := 0.6 + grow * (3.4 if cast_key == "R" else 2.4)
		_ring.scale = Vector3(s, 0.05, s)
		_ring_mat.albedo_color.a = cast_pulse
		_ring_mat.emission_energy_multiplier = 3.0 * cast_pulse

	# Joints only the ability poses move start from rest each frame.
	_body.rotation.x = 0.0
	_body.rotation.y = 0.0
	_body.position.z = 0.0
	_drill_arm.rotation.x = 0.0
	_drill_arm.position.y = 0.5
	_clamp_arm.rotation = Vector3.ZERO
	_clamp_arm.position = Vector3(0.72, 0.5, 0.05)
	_leg_l.rotation.z = 0.0
	_leg_r.rotation.z = 0.0
	if time > 0.0:
		_body.rotation.x += 0.12 * hit - 0.11 * wind
		_body.rotation.y += 0.16 * hit - 0.17 * wind
		_body.position.z += 0.14 * hit - 0.08 * wind
		_body.position.y -= 0.049 * coast
		_clamp_arm.rotation.y += 0.35 * hit
		_clamp_arm.position.z -= 0.17 * hit
		_drill_arm.rotation.x += 0.08 * coast - 0.16 * wind
		_chain.rotation.x -= 0.4 * coast
		_lantern.rotation.x += 0.25 * hit
		_ore.position.y += 0.041 * coast
	if time > 0.0 and not dying and cast_pulse > 0.0:
		_cast_pose(cast_t() * cast_len)


# Ore pickups can replace act during recovery. Remember the cue only
# for the pulse it belongs to, using its start time instead of a timer.
var _cue_start := -INF
var _cue := ""


func _cast_pose(seconds: float) -> void:
	if absf(act_t - seconds) < 0.10 and (act == "surface" or act == "breakout" or act == "blast"):
		_cue_start = time - seconds
		_cue = act
	if absf(time - seconds - _cue_start) < 0.001:
		if cast_key == "R" and (_cue == "surface" or _cue == "breakout"):
			_emerge(seconds, _cue == "breakout")
			return
		if cast_key == "W" and _cue == "blast":
			_stomp(seconds)
			return
	match cast_key:
		"Q":
			# Fold cab-first over the treads, with the bit leading the cut.
			var plunge := ease01(seconds / 0.10) * (1.0 - ease01((seconds - 0.22) / 0.14))
			_body.rotation.x += 1.02 * plunge
			_body.position.z += 0.27 * plunge
			_body.position.y -= 0.07 * plunge
			_drill_arm.position.z += 0.24 * plunge
			_drill_arm.rotation.y += 0.29 * plunge
			_clamp_arm.rotation.x -= 0.62 * plunge
			_clamp_arm.position.z -= 0.18 * plunge
			_chain.rotation.x -= 0.72 * plunge
			_drill.rotation.z += TAU * 2.0 * ease01(seconds / 0.30)
		"W":
			# Set the charge under the clamp, then release the jaws.
			var bow := ease01(seconds / 0.10) * (1.0 - ease01((seconds - 0.15) / 0.16))
			var press := ease01((seconds - 0.025) / 0.10) * (1.0 - ease01((seconds - 0.17) / 0.13))
			_body.rotation.x += 0.56 * bow
			_body.rotation.z -= 0.21 * bow
			_body.position.y -= 0.075 * bow
			_clamp_arm.rotation.x += 0.87 * press
			_clamp_arm.position.y -= 0.12 * press
			_drill_arm.rotation.x -= 0.78 * bow
			var release := 0.35 * sin(PI * ease01((seconds - 0.12) / 0.19))
			_jaw_a.rotation.y += release
			_jaw_b.rotation.y -= release
			_lantern.rotation.x -= 0.44 * press
		"E":
			# Scoop low, then lever the wall up with both arms.
			var scoop := sin(PI * ease01(seconds / 0.13))
			var haul := ease01((seconds - 0.055) / 0.125) * (1.0 - ease01((seconds - 0.21) / 0.19))
			_body.position.y += 0.065 * (haul - scoop)
			_body.rotation.x += 0.23 * scoop - 0.21 * haul
			_drill_arm.rotation.x += 0.38 * scoop - 1.13 * haul
			_clamp_arm.rotation.x += 0.44 * scoop - 1.22 * haul
			_drill_arm.rotation.y += 0.28 * haul
			_clamp_arm.rotation.y -= 0.28 * haul
			_chain.rotation.x += 0.48 * haul
			_ore.position.y += 0.09 * sin(PI * ease01((seconds - 0.16) / 0.21))
		"R":
			# Spin the turret down around the bit. The kit hides the rig in transit.
			var bore := ease01(seconds / 0.11) * (1.0 - ease01((seconds - 0.25) / 0.15))
			_body.rotation.y += TAU * ease01(seconds / 0.40)
			_body.rotation.x += 0.44 * bore
			_body.position.y -= 0.08 * bore
			_drill_arm.rotation.x += 1.02 * bore
			_drill_arm.rotation.y += 0.32 * bore
			_clamp_arm.rotation.y += 0.73 * bore
			_clamp_arm.rotation.x -= 0.52 * bore
			_drill.rotation.z += TAU * 4.0 * ease01(seconds / 0.40)
			_lantern.rotation.z -= 0.53 * bore


func _emerge(seconds: float, deep: bool) -> void:
	var t := seconds / (0.50 if deep else 0.40)
	var rise := sin(PI * clampf(t / 0.66, 0.0, 1.0))
	var lift := (0.46 if deep else 0.24) * rise
	var throw_up := ease01(t / 0.25) * (1.0 - ease01((t - 0.38) / 0.55))
	var land := sin(PI * ease01((t - 0.66) / 0.34))
	_body.position.y += lift - 0.075 * land
	_leg_l.position.y += lift
	_leg_r.position.y += lift
	_body.rotation.x += 0.24 * land - 0.27 * rise
	_drill_arm.rotation.x -= 1.05 * throw_up
	_clamp_arm.rotation.x -= 1.26 * throw_up
	_clamp_arm.rotation.y += 0.51 * throw_up
	_drill_arm.rotation.y -= 0.42 * throw_up
	if deep:
		_body.rotation.y -= TAU * ease01(t / 0.69)
		_drill.rotation.z += TAU * 3.0 * ease01(t)
	_ore.position.y += 0.11 * land
	_lantern.rotation.z += 0.63 * rise
	_chain.rotation.x -= 0.58 * land


func _stomp(seconds: float) -> void:
	var load_up := ease01(seconds / 0.105) * (1.0 - ease01((seconds - 0.11) / 0.075))
	var slam := sin(PI * ease01((seconds - 0.15) / 0.15))
	var shake := sin(PI * ease01((seconds - 0.20) / 0.20))
	_body.position.x -= 0.16 * load_up
	_body.rotation.z += 0.20 * load_up - 0.15 * slam
	_leg_l.position.y += 0.34 * load_up
	_leg_l.position.z += 0.17 * load_up
	_leg_l.rotation.x -= 0.24 * load_up
	_body.position.y -= 0.08 * slam
	_clamp_arm.rotation.x -= 0.81 * load_up
	_drill_arm.rotation.x += 0.40 * slam
	_chain.rotation.x -= 0.61 * shake
	_ore.position.y += 0.12 * shake


func _fittings(pace: float, stamp: float, transfer: float) -> void:
	var exhaust := 0.5 + 0.5 * sin(13.0 * time)
	var rattle := sin(gait_phase * 2.0 - 1.24) * pace
	var jolt := pow(absf(sin(gait_phase - 0.69)), 10.0) * pace
	_ore.position.y = 0.86 + 0.043 * jolt
	_ore.rotation.z = 0.045 * transfer
	_cap_l.rotation.x = 0.23 - 0.46 * exhaust - 0.27 * stamp
	_cap_r.rotation.x = -0.23 + 0.46 * exhaust - 0.27 * stamp
	_beacon.rotation.y = 3.6 * time
	_lantern.rotation = Vector3(0.21 * rattle, 0.0, -0.32 * transfer)
	_chain.rotation.x = 0.23 * rattle + 0.035 * sin(2.6 * time)


## Death: the drill winds down and droops, the clamp arm sags and its jaws
## fall open.
func _death_extra(d: float) -> void:
	var sag := ease01(d / 0.6)
	_drill_arm.rotation.x = lerpf(_drill_arm.rotation.x, 0.4, sag)
	_clamp_arm.rotation.x = lerpf(_clamp_arm.rotation.x, 0.35, sag)
	_clamp_arm.rotation.z = -0.25 * sag
	_jaw_a.rotation.y = 0.6 * sag
	_jaw_b.rotation.y = -0.6 * sag
	# Integrate a linear rundown analytically, then lock both shafts.
	var start := time - d * DEATH_TIME
	var u := minf(d, 0.62)
	var run := start + DEATH_TIME * u * (1.0 - u / 1.24)
	var stop := ease01((d - 0.62) / 0.34)
	_drill.rotation.z = lerp_angle(3.0 * run, 0.0, stop)
	_beacon.rotation.y = lerp_angle(3.6 * run, 0.0, stop)
	_cap_l.rotation.x = lerpf(_cap_l.rotation.x, deg_to_rad(34.0), sag)
	_cap_r.rotation.x = lerpf(_cap_r.rotation.x, deg_to_rad(34.0), sag)
	_ore.position.y = 0.86 + 0.05 * sin(PI * sag)
	_lantern.rotation = Vector3(-0.4 * sag, 0.0, 0.38 * sin(TAU * sag))
	_chain.rotation.x = -0.35 * sag
	_body.position.y = lerpf(_body.position.y, 0.62, sag)
	if skin_id == "regolith_bone_digger":
		return
	# The heels catch. Roll the chassis and both legs back over that edge.
	var fall := ease01((d - 0.16) / 0.51)
	var hit := sin(PI * ease01((d - 0.67) / 0.16))
	var angle := PI * 0.5 * fall - 0.09 * hit
	scale = Vector3.ONE
	var turn := deg_to_rad(50.0) * ease01((d - 0.09) / 0.55)
	rotation = Vector3(-angle, turn, 0)
	# The heavy tools fold toward the treads as the chassis hits its back.
	var fold := ease01((d - 0.43) / 0.36)
	_drill_arm.rotation.x += 0.81 * fold
	_clamp_arm.rotation.x += 0.72 * fold
	var depth := 0.81 if skin_id == "regolith_dump_truck" else 0.58
	position.y = maxf(0.28 * sin(angle), depth * sin(angle) - 0.63 * cos(angle)) + 0.055 * hit
	_body.position.x *= 1.0 - sag
	_body.rotation *= 1.0 - sag
	_ore.rotation.z *= 1.0 - sag
	_fade_glow(1.0 - sag)


## Spread the tracks, crank the auger upright and click the empty pincer.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	var crank := ease01((t - 0.14) / 0.39)
	var snap := ease01((t - 0.42) / 0.1)
	var rumble := sin(16.0 * t)
	var spread := 0.62 * w
	_leg_l.rotation.z += spread
	_leg_r.rotation.z -= spread
	var drop := 0.625 * (1.0 - cos(spread)) - 0.23 * sin(spread)
	_leg_l.position.y -= drop
	_leg_r.position.y -= drop
	_body.position.y -= drop + (0.13 - 0.09 * crank) * w
	_body.rotation += Vector3(0.16 - 0.22 * crank, -0.24 * crank, -0.12 * crank) * w
	_drill_arm.rotation.x -= (1.13 + 0.024 * rumble) * crank * w
	_drill_arm.rotation.y -= 0.54 * w
	# Two full turns, finished before the blend out so the bit never reverses.
	_drill.rotation.z += TAU * 2.0 * fposmod(ease01((t - 0.2) / 0.48), 1.0) * w
	_clamp_arm.rotation += Vector3(0.37 * crank, 0.72, -0.34 * snap) * w
	_jaw_a.rotation.y += (0.59 - 0.69 * snap) * w
	_jaw_b.rotation.y -= (0.59 - 0.69 * snap) * w
	_chain.rotation.x += 0.53 * sin(PI * snap) * w
