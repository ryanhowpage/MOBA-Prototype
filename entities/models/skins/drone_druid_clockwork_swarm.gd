extends "res://entities/models/drone_druid.gd"
## Clockwork Swarm, a skin for the Drone Druid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _key: Node3D  ## The winding key on his back. Turns on rotation.z.
var _perch: Node3D  ## The big beetle asleep on his hood, legs and all.
var _perch_key: Node3D  ## Its key. Turns on rotation.y.
var _gear_big: Node3D  ## The great wheel at the head of the staff, its hub in the brood's color. Turns on rotation.z.
var _gear_small: Node3D  ## The wheel it drives, 18 teeth to 11. Turns the other way.
var _mantle: Node3D  ## The brass wheel round his shoulders. Turns on rotation.y.


func _build() -> void:
	super()
	_key = pivot(Vector3(0, 0.34, -0.34), torso)
	_perch = pivot(Vector3(0, 0.31, -0.03), head)
	_perch_key = pivot(Vector3(0, 0.085, -0.03), _perch)
	_gear_big = pivot(Vector3(0.05, 1.28, 0), _staff)
	_gear_small = pivot(Vector3(-0.21, 1.115, 0), _staff)
	_mantle = pivot(Vector3(0, 0.7, -0.01), torso)
	acts_recall = true
	step_scale = 1.08
	foot_lift = 0.04


# Short impulses with a dwell between teeth, derived from elapsed time.
func _ticks(t: float) -> float:
	return floorf(t) + ease01(fposmod(t, 1.0) / 0.38)


func _works(angle: float) -> void:
	_gear_big.rotation.z = angle
	_gear_small.rotation.z = -angle * 18.0 / 11.0


func _grip() -> Transform3D:
	return hips.transform * torso.transform * arm_r.transform * hand_r.transform


# The shaft extends 0.6 m below its pivot. Slide the grip along the pole
# so its ferrule touches the ground, even as the sleeve swings forward.
func _plant_staff(w: float, lift: float, release: float) -> void:
	if w <= 0.0:
		return
	var grip := _grip()
	var at := grip * Vector3(0, -0.02, 0.04)
	at.y = 0.605 + lift
	at = at.lerp(Vector3(-0.29, 0.605, 0.31), release)
	var upright := Transform3D(Basis.IDENTITY, at)
	_staff.transform = grip.affine_inverse() * (grip * _staff.transform).interpolate_with(upright, w)


func _pose(delta: float) -> void:
	if time > 0.0:
		# Restore the parents before the inherited pose reads any of them.
		hips.scale = Vector3.ONE
		head.scale = Vector3.ONE
		head.position.y = 0.72
		_mantle.scale = Vector3.ONE
		_mantle.position.y = 0.7
		arm_l.scale = Vector3.ONE
		arm_r.scale = Vector3.ONE
		_staff.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.04))
		_perch.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.31, -0.03))
		_drone_ring.scale = Vector3.ONE
	super(delta)
	if time <= 0.0 or dying:
		return
	var action := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var free_w := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.24))
	var run := minf(stride_scale, 1.0)
	var ft := flourish_t()
	var tend := ease01(flourish() * 1.65)
	var land := ease01((ft - 0.06) / 0.25) * (1.0 - ease01((ft - 0.72) / 0.26)) * tend
	var wind := ease01((ft - 0.32) / 0.14) + ease01((ft - 0.51) / 0.14)
	var reach := ease01((ft - 0.2) / 0.14) * (1.0 - ease01((ft - 0.65) / 0.14)) * tend
	var tap := pow(maxf(0.0, gait_wave(-0.32)), 3.0)
	var tick := sin(time * 3.3) * (1.0 - run) + 0.66 * gait_wave(-0.75)
	if sculpted != null:
		sculpted.stiff[arm_r] = free_w
		sculpted.stiff[arm_l] = free_w * tend
	torso.rotation = torso.rotation.lerp(Vector3(0.32 - 0.16 * run - 0.17 * tend + 0.055 * tap,
			-0.18 + 0.19 * tend + 0.08 * tick, 0.08 - 0.07 * run), free_w)
	head.rotation = head.rotation.lerp(Vector3(0.17 + 0.21 * land - 0.16 * run, -0.21 + 0.47 * tend, 0.06 * tick), free_w)
	_arm(arm_r, Vector3(-0.58 + 0.16 * step - 1.12 * reach, 0.49 * reach, -0.27 + 0.29 * reach), free_w)
	_arm(arm_l, Vector3(-0.44 - 0.81 * tend - 0.12 * step, -0.21 * tend, 0.31 - 0.4 * tend), free_w)
	_plant_staff(free_w, 0.145 * tap, reach)
	_key.rotation.z = 0.51 * _ticks(time * 1.6)
	_works(-0.35 * _ticks(time * 2.1 + 0.47) + 0.89 * action)
	_mantle.rotation.y = 0.18 * _ticks(time * 1.05 + 0.66)
	_perch_key.rotation.y = TAU * wind
	# Hop off the hood, settle on the open palm and climb back in an arc.
	var hood := hips.transform * torso.transform * head.transform
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var flight := sin(PI * land)
	var perch_at := (hood * _perch.position).lerp(palm.origin + Vector3(0, 0.105, 0), land)
	perch_at += Vector3(0.34 * flight, 0.31 * flight, 0.18 * flight)
	_perch.position = hood.affine_inverse() * perch_at
	_perch.rotation = Vector3(-0.44 * land + 0.14 * flight, -0.95 * land, 0.12 * tick)
	for i in _drones.size():
		var rest := ease01((sin(time * 1.56 + i * 1.7) - 0.42) / 0.56) * free_w * (1.0 - run)
		var spot := Vector3(0.38 if i % 2 else -0.38, 1.61, 0.1 if i < 2 else -0.18)
		_drones[i].position = _drones[i].position.lerp(_drone_ring.transform.affine_inverse() * spot, rest)


func _recall_pose(w: float) -> void:
	var swarm: Node3D = props["beetles"]
	var low: Node3D = props["beetles/ring_a"]
	var high: Node3D = props["beetles/ring_b"]
	swarm.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		swarm.transform = Transform3D.IDENTITY
		low.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0))
		high.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.85, 0))
		return
	var t := recall_t
	var open := ease01(t / 0.91)
	var u := clampf((t - 0.95) / maxf(0.1, t + recall_left - 2.15), 0.0, 1.0)
	var hood := ease01((u - 0.08) / 0.29)
	var collar := ease01((u - 0.32) / 0.29)
	var sleeves := ease01((u - 0.45) / 0.29)
	var robe_up := ease01((u - 0.62) / 0.38)
	var lift := ease01((1.2 - recall_left) / 1.2)
	var grip := _grip() * _staff.transform
	hips.position = hips.position.lerp(Vector3(-0.29 * robe_up, hip_height + 0.62 * robe_up + lift, 0.31 * robe_up), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.15 - 0.23 * open, 0, 0), w)
	_arm(arm_l, Vector3(-0.56, 0, 0.24 + 1.03 * open), w)
	_arm(arm_r, Vector3(-0.55, 0, -0.18 - 1.08 * open), w)
	head.rotation = head.rotation.lerp(Vector3(-0.52 * open, 0.17 * sin(t * 2.2), 0), w)
	head.position.y += 0.58 * hood * w
	head.scale = Vector3.ONE * (1.0 - 0.985 * hood * w)
	_mantle.position.y += 0.77 * collar * w
	_mantle.scale = Vector3.ONE * (1.0 - 0.985 * collar * w)
	_mantle.rotation.y += 5.0 * collar * w
	arm_l.scale = Vector3.ONE * (1.0 - 0.96 * sleeves * w)
	arm_r.scale = arm_l.scale
	hips.scale = Vector3.ONE * (1.0 - 0.989 * robe_up * w)
	# Keep the staff independent of the disappearing hand and robe.
	var pole := Transform3D(Basis.IDENTITY, Vector3(-0.29 + 0.29 * lift, 0.605 + 0.94 * lift, 0.31))
	_staff.transform = _grip().affine_inverse() * grip.interpolate_with(pole, w)
	_works(-0.35 * _ticks(time * 2.1 + 0.47) - w * t * 2.1)
	var arrive := ease01((t - 0.18) / 0.95)
	swarm.scale = Vector3.ONE * maxf(0.001, arrive * w)
	swarm.position = Vector3(-0.26 * robe_up * (1.0 - lift), 0.94 * lift, 0.28 * robe_up) * w
	low.rotation = Vector3(0.16 * sin(2.2 * t), -2.8 * t, 0.17 * cos(2.2 * t)) * w
	high.rotation = Vector3(0.21 * sin(1.8 * t), 3.6 * t, -0.18 * cos(1.8 * t)) * w
	low.position.y = 1.15 + w * (0.41 * sin(PI * collar) - 0.36 * sin(TAU * robe_up))
	high.position.y = 1.85 + w * (0.53 * sin(PI * hood) - 0.35 * sin(PI * collar))
	_drone_ring.position = _drone_ring.position.lerp(Vector3(0, 1.25 + 0.49 * sin(t * 2.6) + lift, 0.27), w)
	_drone_ring.scale = Vector3.ONE * (1.0 - 0.32 * open * w)
	if fx != null:
		fx.visible = robe_up * w < 0.78


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var stop := ease01(d / 0.48)
	var bend := (ease01((d - 0.23) / 0.12) + ease01((d - 0.46) / 0.15) + ease01((d - 0.72) / 0.21)) / 3.0
	var teeth := _ticks(6.0 * (1.0 - pow(1.0 - d, 3.0)))
	# The first missed tick unlocks the knees. The last weight goes onto
	# the shaft after the robe has already pooled on the ground.
	var knees := ease01((d - 0.30) / 0.35)
	var slump := ease01((d - 0.57) / 0.31)
	var drop := 0.81 * knees + 0.19 * slump
	var hem := 1.0 - 0.61 * drop
	hips.position = Vector3(0, hip_height * hem + 0.018, -0.12 * drop)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3(1, hem, 1)
	leg_l.scale = Vector3.ONE * (1.0 - 0.17 * drop)
	leg_r.scale = leg_l.scale
	leg_l.rotation = Vector3(-0.4 - 0.15 * drop, 0, 0.14 * knees)
	leg_r.rotation = Vector3(0.4 + 0.15 * drop, 0, -0.14 * knees)
	# Cancel the skirt compression above the belt.
	torso.basis = Basis.from_euler(Vector3(0.21 + 0.38 * bend + 0.44 * slump, -0.29 * bend, 0.05 * bend)).scaled(Vector3(1, 1.0 / hem, 1))
	head.rotation = Vector3(0.11 + 0.26 * bend, 0.41 * (1.0 - bend), 0)
	arm_l.rotation = Vector3(-0.52 - 1.22 * stop + 0.58 * slump, 0.13, 0.42)
	arm_r.rotation = Vector3(-0.49 - 0.43 * bend, 0.15 * bend, -0.15 * (1.0 - bend))
	if sculpted != null:
		sculpted.stiff[arm_l] = 1.0
		sculpted.stiff[arm_r] = 1.0
	var chest := hips.transform * torso.transform
	var brow := chest * head.transform * Vector3(0, 0.1, 0.2)
	var axis := Vector3(0.79 * drop, 1.0 - 0.49 * drop, 0.16 * drop).normalized()
	var tip := _grip() * Vector3(0, -0.02, 0.04)
	tip.y = 0.035
	var foot := tip.lerp(brow - axis * ((brow.y - tip.y) / axis.y), drop)
	# Keep the ferrule down and slide the palm along the same straight line.
	var shoulder := chest * arm_r.position
	var along := (shoulder - foot).dot(axis)
	var across := (shoulder - foot).cross(axis).length_squared()
	var hold := foot + axis * maxf(0.12, along - sqrt(maxf(0.0, 0.62 * 0.62 - across)))
	var span := chest.affine_inverse() * hold - arm_r.position
	arm_r.basis = Basis(Quaternion(Vector3.DOWN, span.normalized())).scaled(Vector3.ONE * span.length() / hand_r.position.length())
	_staff.transform = _grip().affine_inverse() * Transform3D(Basis(Quaternion(Vector3.UP, axis)), foot + 0.6 * axis)
	_key.rotation.z = teeth * 0.64
	_works(-0.32 * teeth)
	_mantle.rotation.y = 0.19 * teeth
	_perch_key.rotation.y = teeth * 0.48
	_lantern.rotation = Vector3.ZERO
	_robe.rotation = Vector3.ZERO
	_hood_tail.rotation = Vector3(-0.24 * bend, 0, 0)
	_panel_f.rotation = Vector3(-0.26 * drop, 0, 0)
	_panel_b.rotation = Vector3(0.24 * drop, 0, 0)
	_charms.rotation = Vector3(-0.54 * bend, 0, 0)
	_sleeve_l.rotation = Vector3(0.38 * stop, 0, 0)
	_sleeve_r.rotation = Vector3(0.13, 0, 0)
	_drone_ring.transform = Transform3D.IDENTITY
	var palm := chest * arm_l.transform * hand_l.transform
	for i in _drones.size():
		var a := TAU * i / DRONES + 0.27 * teeth
		var at := Vector3(0.61 * cos(a), 1.65 - 1.49 * bend, 0.61 * sin(a))
		if i == 0:
			at = at.lerp(palm.origin + Vector3(0, 0.13, 0), ease01((d - 0.44) / 0.48))
		_drones[i].position = at
		_drones[i].rotation = Vector3(0, -a, 0)



func on_revive() -> void:
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	torso.basis = Basis.IDENTITY
	super()
	_recall_pose(0.0)
