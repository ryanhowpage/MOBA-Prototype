extends "res://entities/models/kite.gd"
## Dragon Kite, a skin for Kite: pivots and moves of its own. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins). She wears the
## dragon's paper head; its body is a chain of eight discs that leaves her
## shoulders and rides the wind over her right side. Her drones are lanterns.

const JOINTS := 8
const STEP := 0.165  ## From one disc to the next, along the chain's own +Y.
## How the chain bends at rest, degrees, from her back to the tail.
const ARC := [Vector3(-44, 0, 2), Vector3(-8, 0, 12), Vector3(8, 0, 24), Vector3(14, 0, 30),
		Vector3(10, 0, 30), Vector3(4, 0, 22), Vector3(-4, 0, 4), Vector3(-8, 0, -22)]

var _dragon: Node3D  ## The whole paper head, over her sealed helmet. It can lift off.
var _jaw: Node3D  ## Its lower jaw: rotation.x > 0 opens it.
var _whisker_l: Node3D  ## Long gold whiskers beside the nose.
var _whisker_r: Node3D
var _body: Array[Node3D] = []  ## Eight joints, each a child of the one before.
var _tail: Node3D  ## Three silk streamers at the end of the chain.
var _fin_l: Node3D  ## The silk fans at her back: rotation.z folds them up or down.
var _fin_r: Node3D
var _sash: Node3D  ## The loose ends of her sash at the right hip.


func _build() -> void:
	super()
	_dragon = pivot(Vector3.ZERO, head)
	_jaw = pivot(Vector3(0, -0.115, 0.02), _dragon)
	_whisker_l = pivot(Vector3(0.105, -0.005, 0.27), _dragon)
	_whisker_r = pivot(Vector3(-0.105, -0.005, 0.27), _dragon)
	var at := torso
	for i in JOINTS:
		var j := pivot(Vector3(-0.02, 0.53, -0.2) if i == 0 else Vector3(0, STEP, 0), at)
		j.rotation_degrees = ARC[i]
		_body.append(j)
		at = j
	_tail = pivot(Vector3(0, 0.1, 0), at)
	_fin_l = pivot(Vector3(0.09, 0.5, -0.17), torso)
	_fin_r = pivot(Vector3(-0.09, 0.5, -0.17), torso)
	_sash = pivot(Vector3(-0.16, 0.2, 0.06), torso)
	# The tassels hang under the lanterns instead of trailing behind a drone.
	for r in _ribbons:
		r.position = Vector3(0, -0.17, 0)
	acts_recall = true
	foot_lift = 0.14


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_dragon.transform = Transform3D.IDENTITY
	_body[0].position = Vector3(-0.02, 0.53, -0.2)
	var run := minf(stride_scale, 1.0)
	var kick := ease01(attack_kick)
	var free := (1.0 - windup_blend) * (1.0 - kick) * (1.0 - cast_env())
	var still := idle_weight() * free
	var steer := sin(time * 4.25)
	var hop := absf(steer)
	var show := flourish()
	var ft := flourish_t()
	var snap := smoothstep(0.15, 0.45, ft) - smoothstep(0.48, 0.55, ft)
	hips.position.x += 0.105 * steer * still
	hips.position.y += 0.075 * hop * hop * still + 0.083 * pow(absf(step), 4.0) * free
	leg_l.rotation.x += 0.48 * maxf(0.0, -steer) * still
	leg_r.rotation.x += 0.48 * maxf(0.0, steer) * still
	torso.rotation.z -= 0.16 * steer * still
	torso.rotation.x -= 0.17 * run * free
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.62 + 0.38 * steer, -0.21, 0.41), still)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.68 + 0.52 * steer, 0.32, -0.43), still)
	arm_l.rotation.x -= 0.32 * run * free
	head.rotation.y = lerp_angle(head.rotation.y, 0.15 * steer, still)
	_dragon.position = Vector3(0, 0.16 * show, 0.33 * show)
	_dragon.rotation = Vector3(0.32 * show + 0.16 * snap, -0.48 * show, 0.12 * steer * still)
	_jaw.rotation.x = 0.06 + 0.82 * snap * show + 0.35 * maxf(kick, sin(PI * cast_t()) if cast_pulse > 0.0 else 0.0)
	for i in JOINTS:
		var wave := sin(time * 3.4 - i * 0.79)
		var amount := 0.095 + 0.015 * i
		var folded := Vector3(deg_to_rad(ARC[i].x) + amount * wave,
				0.08 * sin(time * 2.1 - i * 0.6), deg_to_rad(ARC[i].z) + amount * sin(time * 2.65 - i * 0.72) - 0.03 * kick)
		var stream := Vector3((-1.38 if i == 0 else -0.045) + 0.27 * wave, 0.12 * sin(time * 4.1 - i * 0.8), 0.09)
		_body[i].basis = Basis.from_euler(folded.lerp(stream, run * free))
	_tail.rotation = Vector3(0.36 * sin(time * 3.4 - 6.2), 0, 0.39 * sin(time * 2.65 - 6.0))
	var flap := 0.15 * sin(time * 4.25) + 0.16 * run * gait_wave(-0.4) + 0.3 * kick
	_fin_l.rotation = Vector3(0, 0.25 * run, flap)
	_fin_r.rotation = Vector3(0, -0.25 * run, -flap)
	_whisker_l.rotation = Vector3(0.16 * sin(time * 4.2), 0.3 * run, 0.16 * snap * show)
	_whisker_r.rotation = Vector3(0.16 * sin(time * 4.2 + 0.7), -0.3 * run, -0.16 * snap * show)
	_sash.rotation = Vector3(0.48 * run + 0.1 * gait_wave(-0.9) * run, 0, -0.16 * steer)
	for i in _ribbons.size():
		_drones[i].position.y += 0.16 * sin(time * 4.25 - i * 2.1) * still
		_ribbons[i].rotation = Vector3(0.22 * sin(time * 3.0 - i * 2.1), 0, 0.3 * run + 0.15 * sin(time * 2.2 + i))


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0:
		return
	# Two circuits before the first attempt. The catch stays tied to the
	# clock even when the shorter recall speeds up the circuits.
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 2.85), 0.0, 1.0)
	var launch := smoothstep(0.0, 0.17, p)
	var miss := sin(PI * smoothstep(1.97, 2.83, recall_left))
	var grab := 1.0 - smoothstep(1.3, 1.88, recall_left)
	var lift := 1.0 - smoothstep(0.05, 1.3, recall_left)
	var stride_t := sin(recall_t * 12.0)
	var jog := (1.0 - miss) * (1.0 - grab)
	var jump := 0.28 * miss + 0.32 * grab + 0.51 * lift
	var reach := maxf(miss, grab)
	hips.position = hips.position.lerp(Vector3(0.06 * stride_t * jog, hip_height + jump + 0.066 * absf(stride_t) * jog, 0), w)
	hips.rotation *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.15 * jog - 0.18 * miss, 0.24 * stride_t * jog, -0.08 * stride_t * jog), w)
	head.rotation = head.rotation.lerp(Vector3(-0.6 + 0.15 * stride_t * jog, -0.52 * cos(TAU * 2.0 * p), 0), w)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		var pay := Vector3(-1.84 + 0.74 * stride_t * side, 0, side * 0.43)
		arm.rotation = arm.rotation.lerp(pay.lerp(Vector3(-2.62, 0, -0.34 * side), reach), w)
		leg.rotation = leg.rotation.lerp(Vector3(side * stride_t * (0.58 * jog + 0.68 * grab) + 0.52 * reach, 0, side * 0.19 * reach), w)
		leg.position.y += 0.14 * maxf(0.0, side * cos(recall_t * 12.0)) * jog * w
	var yaw := TAU * 2.0 * smoothstep(0.07, 1.0, p)
	var radius := 0.43 + 0.44 * p
	var nose := Vector3(-radius * cos(yaw), 1.94 + 0.48 * p + 0.11 * sin(2.0 * yaw), radius * sin(yaw))
	nose += Vector3(-0.12, 0.46, 0.22) * miss
	var chest := hips.transform * torso.transform
	var grip := chest * ((arm_l.transform * hand_l.position + arm_r.transform * hand_r.position) * 0.5)
	_fly(nose, yaw, p, grip, grab, 0.0, w * launch)
	_jaw.rotation.x += (0.31 + 0.24 * sin(recall_t * 8.0)) * w
	for lantern in _drones:
		lantern.position.y += jump * w


# Place each rigid disc in the same frame as the head, then convert the
# headings to parent space. Only the first disc translates. The other seven
# keep their original spacing as the curve tightens.
func _fly(nose: Vector3, yaw: float, p: float, anchor: Vector3, caught: float, fall: float, w: float) -> void:
	var chest := hips.transform * torso.transform
	var face := chest * head.transform
	var root := Basis(Vector3.UP, yaw)
	var offset := root * Vector3(0, -0.025, -0.19)
	var previous := chest.basis.orthonormalized()
	var first := offset
	var phase := time * 4.0
	for i in JOINTS:
		var u := float(i) / JOINTS
		var bend := yaw - (0.37 - 0.14 * p) * (i + 0.5)
		var pitch := -0.16 + 0.32 * sin(phase - i * 0.84) - 0.18 * caught * u
		bend = lerpf(bend, -0.42 + 0.88 * sin(i * 1.16), fall)
		pitch = lerpf(pitch, 0.49 * cos(i * 0.84) + 0.13, fall) - 0.94 * sin(PI * fall)
		var frame := Basis(Vector3.UP, bend) * Basis(Vector3.RIGHT, -PI * 0.5 + pitch)
		var joint := _body[i]
		var local := previous.transposed() * frame
		joint.basis = local if w >= 1.0 else joint.basis.slerp(local.orthonormalized(), w)
		previous = frame
		offset += frame.y * (STEP if i < JOINTS - 1 else 0.1)
	nose = nose.lerp(anchor - offset, caught)
	var orient := root * Basis(Vector3.RIGHT, 0.14 * sin(phase) * (1.0 - fall) + 0.18 * fall)
	_dragon.transform = _dragon.transform.interpolate_with(face.affine_inverse() * Transform3D(orient, nose), w)
	_body[0].position = _body[0].position.lerp(chest.affine_inverse() * (nose + first), w)
	_tail.rotation = _tail.rotation.lerp(Vector3(-0.55 * caught - 0.97 * fall, 0, 0.26 * sin(phase) * (1.0 - fall) + 0.68 * caught), w)


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	super(d)
	var loose := smoothstep(0.0, 0.17, d)
	var back := smoothstep(0.15, 0.52, d)
	var reach := loose * (1.0 - back)
	var drift := smoothstep(0.21, 0.96, d)
	var land := smoothstep(0.56, 0.96, d)
	hips.position = Vector3(0, 0.82 - 0.64 * back, 0.14 * back)
	hips.rotation = Vector3(-1.55 * back, 0, 0)
	torso.rotation = Vector3(-0.25 * reach, 0, 0)
	head.rotation = Vector3(-0.56 * reach, 0, 0)
	arm_l.rotation = Vector3(-2.55 + 2.38 * back, 0, 0.18 + 0.64 * back)
	arm_r.rotation = Vector3(-2.47 * reach - 0.25 * back, 0, -0.23 - 0.76 * back)
	leg_l.rotation = Vector3(0.18 * reach, 0, 0.13 * back)
	leg_r.rotation = Vector3(-0.35 * reach, 0, -0.18 * back)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	_sash.rotation = Vector3(0, 0, -0.3 * back)
	_fin_l.rotation = Vector3(0, 0, 0.74 * back)
	_fin_r.rotation = Vector3(0, 0, -0.74 * back)
	_whisker_l.rotation = Vector3(-0.26 * land, 0.2, 0)
	_whisker_r.rotation = Vector3(-0.26 * land, -0.2, 0)
	_jaw.rotation.x = 0.57 * loose * (1.0 - land)
	var nose := Vector3(-0.48 * sin(PI * drift), 2.13 - 1.91 * drift, 0.2 + 0.6 * drift)
	_fly(nose, 0.0, 0.5, Vector3.ZERO, 0.0, drift, loose)
