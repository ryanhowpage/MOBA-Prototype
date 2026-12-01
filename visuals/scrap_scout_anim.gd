class_name ScrapScoutAnim
extends MonsterAnim
## Poses a Scrap scout's model (ScrapScoutModel) from what its monster is
## doing (MonsterAnim does the timing, online and offline alike).
##
## - Idle: head ticks side to side scanning, the dish wobbles (Rig idles).
## - Walk: quick bird steps, reverse knees folding, body bobbing.
## - Wind-up: crouches, pulls its head back and cocks the salvage claw.
## - Strike: darts forward, pecks with the snout and snaps the claw shut,
##   with an amber flash at the eye.
## - Scatter (ScrapScoutBrain's dash, seen as `knocked` offline or a burst of
##   speed on a puppet): ducks low into a sprint, legs blurring, satchel
##   bouncing.
## - Death: legs buckle, it pitches onto its side, the eye flickers out and
##   the satchel spills; then the wreck shrinks away.

var _sprint := 0.0
var _prev = null           ## Unit position last pose, or null.


func _init() -> void:
	super()
	model_id = "scrap_scout"


func _on_strike() -> void:
	var world := _world()
	if world == null or not _rig.is_visible_in_tree():
		return
	var e = _parts.get("eye")
	if e != null:
		var s: float = _rig.global_transform.basis.get_scale().x
		NpcFx.muzzle(world, e.global_position, ScrapScoutModel.SENSOR, s * 0.5, false)


func _pose(c: float, k: float, walk: float) -> void:
	var u = _rig.get_parent()
	var dt := get_process_delta_time()
	var speed := 0.0
	if u is Unit:
		if _prev != null and dt > 0.0:
			speed = Game.flat_dist(u.global_position, _prev) / dt
		_prev = u.global_position
	# A dash much faster than its walk reads as the scatter sprint.
	var dashing: bool = u is Unit and (u.get("knocked") == true or speed > 7.0)
	_sprint = move_toward(_sprint, 1.0 if dashing else 0.0, dt * (12.0 if dashing else 4.0))
	var w := maxf(walk, _sprint)
	var r := _sprint
	# Steps: faster and longer while sprinting.
	var step_rate := 11.0 + 9.0 * r
	var step := sin(_t * step_rate)
	_rig.bob_offset = Vector3(0, -0.12 * k - 0.18 * r + absf(step) * 0.05 * w, -0.12 * k + 0.4 * c)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.12 * w + 0.35 * r + 0.15 * k + 0.25 * c, 0.0, step * 0.06 * w)
	var neck = _parts.get("neck")
	if neck != null:
		neck.rotation.x = -0.5 * k + 0.8 * c - 0.2 * r
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = 0.3 * k - 0.35 * c + 0.25 * r
	var claw = _parts.get("claw")
	if claw != null:
		claw.rotation.x = -0.9 * k + 1.1 * c
		claw.scale = Vector3.ONE * (1.0 + 0.15 * c)
	var eye = _parts.get("eye")
	if eye != null:
		eye.scale = Vector3.ONE * (1.0 + 0.6 * k + 0.5 * c)
	var satchel = _parts.get("satchel")
	if satchel != null:
		satchel.position.y = 0.42 + absf(step) * 0.05 * r
		satchel.rotation.x = -0.15 * r * absf(step)
	for key in ["l", "r"]:
		var phase := 0.0 if key == "l" else PI
		var leg = _parts.get("leg_" + key)
		var shin = _parts.get("shin_" + key)
		var swing := sin(_t * step_rate + phase)
		if leg != null:
			leg.rotation.x = swing * (0.45 + 0.35 * r) * w - 0.3 * k
		if shin != null:
			shin.rotation.x = maxf(0.0, -swing) * 0.6 * w + 0.35 * k + 0.2 * r


func _death_pose(e: float, p: float) -> void:
	_rig.bob_offset = Vector3(0, -0.75 * e, 0.1 * e)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.4 * e, 0.0, 1.35 * e)
	var neck = _parts.get("neck")
	if neck != null:
		neck.rotation.x = 0.7 * e
	var eye = _parts.get("eye")
	if eye != null:
		# Flickers, then goes dark.
		var flick := 1.0 if fmod(p * DEATH_TIME * 22.0, 2.0) < 1.0 else 0.4
		eye.scale = Vector3.ONE * maxf(0.05, (1.0 - p) * flick)
	var satchel = _parts.get("satchel")
	if satchel != null:
		satchel.rotation = Vector3(-0.2 * e, 0.0, -0.9 * e)
		satchel.position = Vector3(0.18 * e, 0.42 - 0.1 * e, -0.22 - 0.15 * e)
	for key in ["l", "r"]:
		var leg = _parts.get("leg_" + key)
		var shin = _parts.get("shin_" + key)
		if leg != null:
			leg.rotation.x = (0.6 if key == "l" else -0.3) * e
		if shin != null:
			shin.rotation.x = 1.1 * e
