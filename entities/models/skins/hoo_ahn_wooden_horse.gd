extends "res://entities/models/hoo_ahn.gd"
## The Wooden Horse, a Deep Space skin for Hoo-Ahn: a horse of old planks that
## somebody left outside a gate. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _front_l/_front_r  the two halves of its chest: small city gates on hinges
##                      at their outer edges (rotation.y, 0 shut)
##   _side_l/_side_r    a little door in each flank, hinged below (rotation.z)
##   _rear_l/_rear_r    two plank doors round the breech
##   _shells            sealed clay jars in a slot along its spine
## Asleep in Tank form: eyes shut, head low over the short barrel. In Cannon
## form the neck slides back along the spine, the eyes open and the chest does.
## The gates and the flank doors keep to their hinges whatever turns them.

var _neck: Node3D  ## The neck with its rope mane. It slides along the spine in Z.
var _head: Node3D  ## The head on the neck. rotation.x + is nose down.
var _ears: Node3D  ## Both ears. rotation.x + lays them forward.
## Both eyes, amber beads. scale.y 0.02 is shut (the carved line shows), 1 open.
var _eyes: Node3D
var _tail: Node3D  ## The rope tail behind the breech.
## The hatch in its belly, hinged at the back edge: rotation.x 0 shut, 1.6 open.
var _hatch: Node3D
## A rope ladder's length of rope under the hatch: scale.y 0.01 hidden, 1 on the floor
## while it kneels.
var _rope: Node3D

const NECK_AT := Vector3(0, 0.72, 0.40)
const NECK_BACK := Vector3(0, 0.80, -0.47)
const GATE := Vector3(0.50, 0.40, 0.665)
const FLANK := Vector3(0.552, 0.405, 0.0)
## This one's gun stays between its gates: it rises and tilts less.
const LIFT := 0.12
const PITCH := -0.15


func _build() -> void:
	super()
	_neck = pivot(NECK_AT, _hull)
	_head = pivot(Vector3(0, 0.20, 0.13), _neck)
	_ears = pivot(Vector3(0, 0.124, -0.062), _head)
	_eyes = pivot(Vector3(0, 0.043, 0.124), _head)
	_tail = pivot(Vector3(0, 0.72, -0.62), _hull)
	_hatch = pivot(Vector3(0, -0.145, -0.22), _hull)
	_rope = pivot(Vector3(0, -0.13, 0.02), _hull)
	_eyes.scale.y = 0.02
	_rope.scale = Vector3(1, 0.01, 1)
	acts_recall = true
	foot_lift = 0.215
	motion_style({
		"breath": 0.0, "sway": 0.0, "swagger": 0.0,
		"fidget": "tilt", "fidget_every": 8.0, "fidget_len": 2.6,
		"atk_follow": 2.6, "cast_snap": 2.2, "cast_accent": "brace", "cast_amp": 0.18,
	})


var _last_neck: Transform3D
var _last_head: Vector3
var _last_ears: Vector3
var _last_tail: Vector3
var _last_eye: Vector3
var _last_lid: float
## How much of the idle and walking show is on, 0 to 1: it eases out for a cast
## or a stun and back in after, so nothing jumps.
var _show := 1.0


func _pose(delta: float) -> void:
	# The gun's cut list doesn't include the wooden parts. Keep the last
	# live picture through a cut, including a death halfway through a roll.
	if not dying or death_t == 0.0:
		_last_neck = _neck.transform
		_last_head = _head.rotation
		_last_ears = _ears.rotation
		_last_tail = _tail.rotation
		_last_eye = _eyes.position
		_last_lid = _eyes.scale.y
	_body.scale = Vector3.ONE
	super(delta)
	_follow()
	if time <= 0.0 or dying:
		return
	var run := minf(1.0, stride_scale)
	var free := (1.0 - maxf(windup_blend, attack_kick)) * (1.0 - _cut_weight)
	free *= (1.0 - ease01(_brace)) * (1.0 - ease01(_dig))
	_show = move_toward(_show, 0.0 if stunned or cast_pulse > 0.0 else 1.0, delta * 6.0)
	free *= ease01(_show)
	var quiet := idle_weight() * free
	var sleep := quiet * (1.0 - _open)
	var awake := quiet * _open
	var t := fposmod(time, 8.0)
	var breath := (_stage(t, 0.52, 1.65) - _stage(t, 1.78, 2.94)) * sleep
	var flick := (_stage(t, 2.36, 2.57) - 1.34 * _stage(t, 2.57, 2.86) + 0.34 * _stage(t, 2.86, 3.23)) * sleep
	var peek := flourish() * (1.0 - _open) * free
	var look := peek * (0.55 - 1.15 * _stage(flourish_t(), 0.36, 0.64))
	var scan := sin(1.65 * time) * awake
	var beat := 2.0 * gait_phase
	var trot := run * free * (1.0 - 0.56 * _open)
	var rock := sin(beat - 0.48) * trot
	# Arrest the stock idle between breaths. Counter-pitch the mount's
	# barrel when the forequarters rock onto the supporting diagonal.
	_body.position.y = lerpf(_body.position.y, TALL, sleep) + 0.064 * breath
	_hull.rotation.y = lerp_angle(_hull.rotation.y, _turn, sleep)
	_cradle.rotation.x = lerpf(_cradle.rotation.x, 0.0, sleep) - 0.092 * rock
	_body.rotation.x += 0.092 * rock - 0.036 * breath
	if free > 0.0 and cast_pulse <= 0.0:
		_pose_legs(_stage(_open, 0.1, 0.85) + 0.14 * ease01(_dig), 0.0)
	_neck.rotation.x += 0.18 * sin(beat - 1.22) * trot - 0.17 * breath - 0.16 * peek
	_head.rotation.x += 0.12 * sin(beat - 1.85) * trot + 0.095 * breath - 0.12 * attack_kick
	_head.rotation.y = look + 0.28 * scan
	_ears.rotation.x += (0.34 + 0.29 * sin(beat - 2.28)) * run - 0.46 * peek - 0.32 * attack_kick
	_ears.rotation.y = 0.59 * sin(1.65 * time + 0.81) * awake + 0.45 * look
	var rattle := 0.048 * sin(time * 13.0) * awake
	_front_l.rotation.y += rattle
	_front_r.rotation.y -= rattle
	_follow()
	_tail.rotation.x += 0.35 * absf(flick) + (0.25 + 0.19 * sin(beat - 2.65)) * run
	_tail.rotation.z = 0.98 * flick + 0.52 * sin(gait_phase - 1.38) * run + 0.18 * scan
	# Both beads share a pivot. Tuck one inside the skull as the other opens.
	_eyes.position.x = 0.016 * peek
	_eyes.scale.y += 0.52 * peek
	if _cut_weight > 0.0:
		_from_last(_cut_weight)


func _from_last(weight: float) -> void:
	_neck.transform = _neck.transform.interpolate_with(_last_neck, weight)
	_head.rotation = _head.rotation.lerp(_last_head, weight)
	_ears.rotation = _ears.rotation.lerp(_last_ears, weight)
	_tail.rotation = _tail.rotation.lerp(_last_tail, weight)
	_eyes.position = _eyes.position.lerp(_last_eye, weight)
	_eyes.scale.y = lerpf(_eyes.scale.y, _last_lid, weight)


func _recall_pose(w: float) -> void:
	if not props.has("city"):
		return
	var city: Node3D = props["city"]
	city.visible = w > 0.0
	if w <= 0.0:
		return
	var shut := w * _stage(recall_t, 0.0, 0.83)
	var k := _open * (1.0 - shut)
	var spread := _stage(k, 0.1, 0.85)
	var neck := _neck.transform
	var head_angle := _head.rotation
	var ears := _ears.rotation
	var tail := _tail.rotation
	var eye := _eyes.scale.y
	_fold(k)
	_follow()
	_neck.transform = neck.interpolate_with(_neck.transform, w)
	_head.rotation = head_angle.lerp(_head.rotation, w)
	_ears.rotation = ears.lerp(_ears.rotation, w)
	_tail.rotation = tail.lerp(_tail.rotation, w)
	_eyes.scale.y = lerpf(eye, 0.02, w)
	_eyes.position.x *= 1.0 - w
	_body.position = _body.position.lerp(Vector3.UP * lerpf(TALL, LOW, spread), w)
	_body.rotation *= 1.0 - w
	_hull.rotation *= 1.0 - w
	_pose_legs(spread, 0.0)

	# Split the crossing between the gate and the carriage. Solve the
	# hooves before moving the entire assembly, so no leg takes a step.
	var progress := recall_t / maxf(0.01, recall_t + recall_left)
	var roll := _stage(progress, 0.40, 0.77) * w
	var vanish := _stage(progress, 0.89, 0.94)
	var size := (1.0 - 0.34 * roll) * (1.0 - 0.999 * vanish * w)
	_body.scale = Vector3.ONE * size
	_body.position.y *= size
	_body.position.z -= 1.22 * roll
	var rise := _stage(recall_t, 0.12, 1.48) * (1.0 - _stage(progress, 0.93, 1.0))
	city.position = Vector3(0, -2.43 * (1.0 - rise * w), 2.08 * roll)
	var close := 1.0 - _stage(progress, 0.80, 0.89)
	props["city/leaf_l"].rotation.y = -1.68 * _stage(progress, 0.21, 0.39) * close * w
	props["city/leaf_r"].rotation.y = 1.68 * _stage(progress, 0.24, 0.41) * close * w


func _death_extra(d: float) -> void:
	# Let the front knees buckle before the neck gives. Pull the barrel
	# home to leave a landing place beside it for the wooden muzzle.
	var kneel := _stage(d, 0.04, 0.49)
	var hit := _stage(d, 0.49, 0.54) - _stage(d, 0.54, 0.62)
	var bow := _stage(d, 0.22, 0.61)
	var fold := _stage(d, 0.16, 0.47)
	var k := _open * (1.0 - fold)
	var start := _cut_from[0]
	var settle := _stage(d, 0.0, 0.43)
	var height := lerpf(TALL, LOW, _stage(_open, 0.1, 0.85))
	var target := Vector3(0, lerpf(height, 0.69, kneel) + 0.032 * hit, 0)
	_body.position = start.origin.lerp(target, settle)
	_body.rotation = start.basis.orthonormalized().get_euler().lerp(Vector3(0.67 * kneel - 0.045 * hit, 0, 0), settle)
	if _cut_weight <= 0.0:
		_fold(k)
		_follow()
	# The siege death normally drops the gun first. Blend directly from
	# its captured pitch and extension instead, even during that first cut.
	var pitch := lerpf(PITCH * _stage(k, 0.4, 0.9), -0.08, kneel)
	var extension := RUN * _stage(k, 0.64, 0.96) - 0.40 * fold
	_cradle.rotation.x = lerp_angle(pitch, _cut_from[_cut_parts.find(_cradle)].basis.get_euler().x, _cut_weight)
	_tube_b.position.z = lerpf(extension, _cut_from[_cut_parts.find(_tube_b)].origin.z, _cut_weight)
	_lamp.position.y -= 0.055 * bow
	_neck.position = _neck.position.lerp(Vector3(0.33, 0.32, 0.86), bow)
	_neck.rotation = _neck.rotation.lerp(Vector3(1.03, 0.48, -0.18), bow)
	_head.rotation = _head.rotation.lerp(Vector3(-1.02, -0.18, 0.29), bow)
	_ears.rotation.x -= 0.74 * bow
	_tail.rotation.x -= 0.56 * kneel
	_eyes.position.x = 0.0
	_eyes.scale.y = 0.02
	_from_last(1.0 - _stage(d, 0.0, 0.24))
	_pose_legs(lerpf(_stage(_open, 0.1, 0.85), 0.56, kneel), 0.0)
	_body.scale = start.basis.get_scale().lerp(Vector3.ONE, settle)

	# A single pendulum arc after the hatch bangs against its stop.
	var drop := _stage(d, 0.62, 0.78)
	var swing := _stage(d, 0.64, 0.98)
	_hatch.rotation.x = 1.60 * _stage(d, 0.49, 0.64) + 0.15 * (_stage(d, 0.60, 0.64) - _stage(d, 0.64, 0.71))
	var hull := _body.transform * _hull.transform
	var angle := 0.74 * sin(TAU * swing) * (1.0 - swing)
	var length := clampf((hull * _rope.position).y / (0.96 * cos(angle)), 0.01, 1.0)
	_rope.basis = hull.basis.orthonormalized().inverse() * Basis(Vector3.FORWARD, angle)
	_rope.scale.y = lerpf(0.01, length, drop)


func on_revive() -> void:
	_hatch.rotation.x = 0.0
	_rope.basis = Basis.IDENTITY.scaled(Vector3(1, 0.01, 1))
	_body.scale = Vector3.ONE
	if props.has("city"):
		props["city"].visible = false
	super()


func _fold(k: float) -> void:
	super(k)
	var gates := _stage(k, 0.05, 0.5)
	var rise := _stage(k, 0.24, 0.65)
	var back := _stage(k, 0.0, 0.52)
	_mount.position.y = LIFT * rise
	_cradle.rotation.x = PITCH * _stage(k, 0.4, 0.9)
	_front_l.rotation = Vector3(0, 2.15 * gates, 0)
	_front_r.rotation = -_front_l.rotation
	_side_l.rotation = Vector3(0, 0, -2.2 * _stage(k, 0.3, 0.7))
	_side_r.rotation = -_side_l.rotation
	# The neck lifts clear of the barrel, slides to the rear and sits up.
	_neck.position = NECK_AT.lerp(NECK_BACK, back) + Vector3.UP * 0.10 * sin(PI * back)
	_neck.rotation = Vector3(-0.95 * back, 0, 0)
	_head.rotation = Vector3(0.52 * back, 0, 0)
	_ears.rotation = Vector3(0.75 * _stage(k, 0.4, 0.7), 0, 0)


func _death_pose(d: float) -> void:
	super(d)
	_follow()


## Keeps the gates and the little doors on their hinges, the tail clear of the
## breech door, and the eyes shut or open.
func _follow() -> void:
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var gate := _front_l if s > 0.0 else _front_r
		gate.position = (GATE * side - _mount.position) + gate.basis * ((PLATE_AT - GATE) * side)
		var door := _side_l if s > 0.0 else _side_r
		door.position = FLANK * side + door.basis * ((SIDE_AT - FLANK) * side)
	_tail.rotation = Vector3(0, 0.5 * _breech.rotation.y, 0)
	_eyes.scale.y = lerpf(0.02, 1.0, _stage(_open, 0.45, 0.6)) * (1.0 - 0.98 * clampf(_lid.rotation.x / 1.5, 0.0, 1.0))
