extends "res://entities/models/albedo.gd"
## Mirror Queen, a skin for Albedo: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## four hanging mirrors are Albedo's own _panel_nodes, the big one is his
## _shield and the train swings on his _sail.

var _gown_l: Node3D  ## Left half of the skirt below the waist, all forms. Hangs on the thigh, so it walks by itself.
var _gown_r: Node3D  ## The right half.
var _thorns: Node3D  ## Forms 2 and 3: the briars on the big mirror, from its foot. Turns about Z.
var _veil: Node3D  ## Form 1: the linen veil at the back of the helm. Swings about X.
var _collar: Node3D  ## Form 3: the fan of mirror shards standing behind the head.
var _court_l: Node3D  ## Form 3: the two small mirrors that float beside the left hip. They may circle him.
var _court_r: Node3D  ## Form 3: the two beside the right hip.
var _hand_mirror: Node3D  ## The small silver hand mirror hanging from the belt, on the right (forms 1 and 2).


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_thorns = pivot(Vector3(0, -0.5, 0.03), _shield)
	_veil = pivot(Vector3(0, 0.2, -0.1), head)
	_collar = pivot(Vector3(0, 0.7, -0.2), torso)
	_court_l = pivot(Vector3(0.62, 0.12, -0.2), torso)
	_court_r = pivot(Vector3(-0.62, 0.12, -0.2), torso)
	_hand_mirror = pivot(Vector3(-0.3, 0.02, 0.12), hips)
	acts_recall = true
	step_scale = 1.21
	foot_lift = 0.067


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_glass()
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(maxf(attack_kick, windup_blend), spell))
	var calm := 0.15 if form == 2 else (0.52 if form == 3 else 1.0)
	var drift := calm * sin(time * 1.28)
	var late := gait_wave(-1.37)
	var ft := motion.fidget_t(time)
	var brush := minf(1.0, 2.65 * flourish())
	var comb := smoothstep(0.23, 0.68, ft)
	var crack := sin(PI * smoothstep(0.64, 0.91, fposmod(time, 5.3))) if form == 2 else 0.0
	var poise := Vector3(-0.1 + 0.12 * run, 0.14 + 0.05 * drift, 0.044 * late)
	torso.rotation = torso.rotation.lerp(poise, free)
	head.rotation = head.rotation.lerp(Vector3(-0.23 + 0.18 * brush, 0.75 + 0.13 * drift - 0.48 * crack, -0.1 - 0.16 * brush + 0.19 * crack), free)
	_arm(arm_l, Vector3(-1.47 + 0.53 * run + 0.07 * drift, 0.47 + 0.12 * run, 0.18), free)
	_arm(arm_r, Vector3(-0.25 - 0.17 * late, 0, -0.36 - 0.16 * drift), free)
	var lock := Vector3(0.32 - 0.18 * comb, 0.44, 0.37 - 0.31 * comb)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, lock.normalized()), brush).normalized()
	var glass := Basis(Vector3.UP, 0.88 + 0.12 * drift) * Basis(Vector3.RIGHT, -0.08 - 0.13 * run)
	_shield.quaternion = _shield.quaternion.slerp((arm_l.basis.inverse() * glass).get_rotation_quaternion(), free)
	_seat_shield()
	_veil.rotation = Vector3(0.34 * run + 0.06 * drift, 0, 0.09 * late)
	_hand_mirror.rotation = Vector3(0.31 * late, 0, 0.09 * sin(time * 1.1))
	_collar.rotation = Vector3(-0.09 * run, 0.12 * drift, 0.06 * late)
	_thorns.rotation.z = -0.17 * crack + 0.085 * spell
	_sail.rotation.x += 0.18 * run
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var court := _court_l if i == 0 else _court_r
		var gown := _gown_l if i == 0 else _gown_r
		var leg := leg_l if i == 0 else leg_r
		var breathe := sin(time * 1.09 + 1.8 * i)
		gown.rotation = Vector3(-0.56 * leg.rotation.x + 0.11 * side * late, 0, 0.036 * late)
		court.position = Vector3(side * (0.69 + 0.06 * breathe), 0.18 + 0.073 * breathe, -0.18 - 0.27 * run + 0.09 * side * late)
		court.rotation = Vector3(-0.09, -side * (0.78 + 0.56 * sin(time * 0.78 + i)), side * 0.09 * late)
	for i in _panel_nodes.size():
		var panel := _panel_nodes[i]
		panel.rotation.y += free * (0.2 * gait_wave(-1.17 - i * 0.15) - (i - 1.5) * 0.22 * calm)
		panel.position.z -= 0.13 * run * free


func _clear_glass() -> void:
	hips.scale = Vector3.ONE
	hips.visible = true
	if fx != null:
		fx.visible = true
	for part_node in [_shield, _gown_l, _gown_r, _panels, _court_l, _court_r, arm_l, arm_r]:
		part_node.scale = Vector3.ONE
	arm_l.position = Vector3(0.39, 0.69, 0)
	arm_r.position = Vector3(-0.39, 0.69, 0)
	_gown_l.position = Vector3.ZERO
	_gown_r.position = Vector3.ZERO
	for key in ["mirror", "panes"]:
		var root: Node3D = props[key]
		root.visible = false
		root.transform = Transform3D.IDENTITY
	props["mirror/leaf_l"].rotation = Vector3.ZERO
	props["mirror/leaf_r"].rotation = Vector3.ZERO


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var reveal := smoothstep(0.03, 0.96, t)
	var face := smoothstep(0.32, 1.21, t)
	var bow := smoothstep(1.23, 1.88, t) * (1.0 - smoothstep(2.08, 2.61, t))
	var pivot_back := smoothstep(2.52, 3.16, t)
	var step_in := smoothstep(3.1, t + left - 1.53, t)
	var thin := smoothstep(0.21, 0.98, step_in)
	var close := smoothstep(1.5, 0.68, left)
	var leave := smoothstep(0.71, 0.0, left)
	var fade := smoothstep(0.79, 0.98, close)
	var angle := PI * (face - pivot_back)
	var stride_in := sin(TAU * step_in) * (1.0 - thin)
	var frame: Node3D = props["mirror"]
	frame.visible = reveal * w > 0.001
	frame.scale = Vector3(1, maxf(0.001, reveal), 1) * maxf(0.001, w * (1.0 - smoothstep(0.28, 0.015, left)))
	frame.position = Vector3(0, 1.13 * leave, -0.32)
	props["mirror/leaf_l"].rotation.y = -PI * close * w
	props["mirror/leaf_r"].rotation.y = PI * smoothstep(1.41, 0.61, left) * w
	var toward := Vector3(0, hip_height - 0.085 * bow + 0.016 * sin(3.0 * t), lerpf(0.36 * face, -0.645, step_in))
	hips.position = hips.position.lerp(toward, w)
	hips.rotation = hips.rotation.lerp(Vector3(0, angle, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.07 + 1.06 * bow, 0.07 * sin(t * 2.0), 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.17 + 0.51 * bow, 0.18 * sin(2.2 * t), -0.1), w)
	_arm(arm_l, Vector3(-0.31 - 0.18 * bow, 0.21, 0.34 - 0.22 * thin), w)
	_arm(arm_r, Vector3(-0.24 - 0.81 * bow, 0.73 * bow, -0.39 + 0.22 * thin), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.41 * stride_in, 0, 0.08), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.41 * stride_in, 0, -0.08), w)
	leg_l.position.y = lerpf(leg_l.position.y, maxf(0.0, stride_in) * 0.07, w)
	leg_r.position.y = lerpf(leg_r.position.y, maxf(0.0, -stride_in) * 0.07, w)
	_shield.rotation = _shield.rotation.lerp(Vector3(0.24, 0.92, 0.1), w)
	_seat_shield()
	var gather := w * smoothstep(0.0, 0.81, step_in)
	for satellite in [_court_l, _court_r, _panels, _shield]:
		satellite.scale = Vector3.ONE * (1.0 - 0.999 * gather)
	var flat := Vector3(1 - 0.27 * thin, 1 - 0.205 * thin, 1 - 0.982 * thin)
	hips.scale = Vector3.ONE.lerp(flat * (1.0 - 0.999 * fade), w)
	hips.visible = fade * w < 0.996
	if fx != null:
		fx.visible = thin * w < 0.66


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	var split := smoothstep(0.22, 0.62, d)
	var sink := smoothstep(0.32, 0.78, d)
	var slip := smoothstep(0.19, 0.57, d)
	hips.position = Vector3(0, lerpf(hip_height, 0.057, sink), 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.09 + 0.62 * sink, 0.14 * (1.0 - sink), 0)
	head.rotation = Vector3(-0.23 + 0.81 * sink, 0.49 * (1.0 - sink), -0.1)
	hips.scale = Vector3(1 - 0.55 * sink, 1 - 0.93 * sink, 1 - 0.53 * sink)
	var frame := hips.transform * torso.transform
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		var gown := _gown_l if i == 0 else _gown_r
		var court := _court_l if i == 0 else _court_r
		arm.rotation = Vector3(-1.47, 0.47, 0.18) if i == 0 else Vector3(-0.25, 0, -0.36)
		arm.position = arm.position.lerp(frame.affine_inverse() * Vector3(side * 0.37, 0.11, -0.28), split)
		arm.rotation.z = lerpf(arm.rotation.z, side * 1.36, split)
		arm.scale = Vector3.ONE.lerp(Vector3(0.72, 1.47, 0.52), split)
		leg.rotation = Vector3(0, 0, 0.15 * side)
		leg.position.y = 0
		gown.position = (hips.transform * leg.transform).affine_inverse() * Vector3(side * 0.28, 0.07, -0.22) * sink
		gown.rotation = Vector3(1.41 * sink, 0.29 * side * sink, 0)
		court.position = Vector3(0.68 * side, 0.12, -0.2).lerp(frame.affine_inverse() * Vector3(0.81 * side, 0.085, -0.58), split)
		court.rotation = Vector3(-1.52 * split, 0, 0)
	var held := frame * arm_l.transform
	var flat := Transform3D(Basis(Vector3.UP, 0.49) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.82, 0.078, 0.13))
	var glass := Transform3D(Basis(Vector3.UP, 0.98), Vector3(0.72, 1.59, 0.39))
	_shield.transform = held.affine_inverse() * glass.interpolate_with(flat, slip)
	_veil.rotation = Vector3(0.44 * sink, 0, 0)
	_thorns.rotation = Vector3.ZERO
	_collar.rotation = Vector3.ZERO
	_sail.rotation = Vector3(0.54 * sink, 0, 0)
	_hand_mirror.rotation = Vector3.ZERO
	for i in _panel_nodes.size():
		var p := _panel_nodes[i]
		p.position = Vector3((i - 1.5) * 0.36, 0.04 - absf(i - 1.5) * 0.12, 0)
		p.rotation = Vector3(-1.43 * split, 0, 0)
	var panes: Node3D = props["panes"]
	panes.visible = d > 0.21
	for i in 3:
		var shard: Node3D = props[["panes/a", "panes/b", "panes/c"][i]]
		var land := 0.59 + 0.17 * i
		var fall := clampf((d - land + 0.36) / 0.36, 0.0, 1.0)
		var hop := sin(PI * smoothstep(land, land + 0.07, d))
		var rest: Vector3 = [Vector3(0.47, 0.03, 0.64), Vector3(-0.76, 0.03, 0.33), Vector3(-0.14, 0.03, 0.88)][i]
		shard.position = Vector3(0.18 * (i - 1), 1.61 - 0.19 * i, 0.2).lerp(rest, fall * fall) + Vector3.UP * 0.056 * hop
		shard.rotation = Vector3((1.0 - fall) * 1.54 + 0.14 * hop, i * 1.7 + 1.16 * fall, 0.29 * sin(PI * fall))
		shard.scale = Vector3.ONE * maxf(0.001, smoothstep(land - 0.38, land - 0.25, d))
	if fx != null:
		fx.visible = sink < 0.86


func on_revive() -> void:
	super()
	_clear_glass()
