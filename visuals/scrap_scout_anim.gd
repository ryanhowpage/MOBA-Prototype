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
	_always = true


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
	# Use one continuous phase through walk and scatter. Faster wingbeats
	# and a longer stride mark the dash without restarting the step.
	var phase := _gait * 1.62
	var step := sin(phase)
	var sink := 0.14 * k + 0.12 * r + 0.075 * w * step * step
	var drive := -0.09 * k + 0.19 * c
	_rig.bob_offset = Vector3(0, -sink, drive)
	# Rig applies its own idle bob before the pose. Anchor the hip carrier
	# at the height used by both leg solves in this same frame.
	var torso: Node3D = _parts.get("body")
	if torso != null and torso.get_parent() != _rig:
		torso.get_parent().position = Vector3(0, 1.0 - sink, drive)
	var idle := (1.0 - w) * (1.0 - k) * (1.0 - c)
	var scan := clampf(2.8 * sin(_t * 2.15), -1.0, 1.0) * idle
	var beat := sin(phase - 0.74) * w
	var flap := sin(phase * 2.0 - 0.9) * r
	if torso != null:
		torso.rotation = Vector3(0.14 * w + 0.37 * r + 0.17 * k + 0.32 * c,
				0.16 * scan + 0.08 * beat, step * 0.09 * w)
	_turn("tail", Vector3(0.21 * beat + 0.38 * r - 0.31 * k + 0.57 * c, -0.26 * scan, -0.21 * beat))
	var fan := 0.16 * w + 0.62 * r + 0.28 * flap + 0.34 * k + 1.07 * c
	_turn("wing_l", Vector3(-0.12 * beat, fan, -0.39 * fan))
	_turn("wing_r", Vector3(0.12 * beat, -fan, 0.39 * fan))
	_turn("flap", Vector3(0.28 * absf(beat) + 0.36 * r + 0.25 * flap + 0.47 * c, 0, 0))
	_turn("jaw", Vector3(0.28 * k + 0.63 * c + 0.18 * r, 0, 0))
	_turn("lid", Vector3(1.38 * pow(maxf(0.0, cos(_t * 2.4)), 68.0) * idle, 0, 0))
	_turn("grip", Vector3(0.48 * k - 0.74 * c, 0.18 * beat, 0))
	var pinch := 0.16 * c - 0.51 * k - 0.12 * idle
	_turn("finger_l", Vector3(0, 0, pinch))
	_turn("finger_r", Vector3(0, 0, -pinch))
	_turn("mast", Vector3(-0.23 * r - 0.1 * beat + 0.31 * c, 0, 0.14 * scan + 0.21 * beat))
	_turn("pennant", Vector3(0.37 * r + 0.23 * flap, 0.37 * beat + 0.19 * sin(4.0 * _t), 0.36 * c))
	var neck = _parts.get("neck")
	if neck != null:
		neck.rotation.x = -0.5 * k + 0.8 * c - 0.2 * r
	var head = _parts.get("head")
	if head != null:
		head.rotation = Vector3(0.3 * k - 0.55 * c - 0.14 * r, 0.55 * scan, -0.12 * scan)
	var claw = _parts.get("claw")
	if claw != null:
		claw.rotation.x = 0.64 * k - 0.76 * c - 0.18 * beat
		claw.scale = Vector3.ONE * (1.0 + 0.15 * c)
	var eye = _parts.get("eye")
	if eye != null:
		eye.scale = Vector3.ONE * (1.0 + 0.6 * k + 0.5 * c)
	var satchel = _parts.get("satchel")
	if satchel != null:
		satchel.position.y = 0.42 + absf(step) * 0.05 * r
		satchel.rotation.x = -0.15 * r * absf(step)
	_step_leg("l", phase, w, r, sink, drive)
	_step_leg("r", phase + PI, w, r, sink, drive)


func _turn(key: String, angles: Vector3) -> void:
	var part: Node3D = _parts.get(key)
	if part != null:
		part.rotation = angles


func _step_leg(side: String, phase: float, w: float, r: float, sink: float, drive: float) -> void:
	var leg: Node3D = _parts.get("leg_" + side)
	var shin: Node3D = _parts.get("shin_" + side)
	var foot: Node3D = _parts.get("foot_" + side)
	if leg == null or shin == null:
		return
	# Hip at 0.90, sole 0.082 below the ankle. Keep the support foot
	# horizontal while the other ankle lifts and passes through.
	var lift := maxf(0.0, cos(phase)) * (0.16 + 0.12 * r) * w
	var height := 0.818 - sink - lift
	var ahead := -0.04 + sin(phase) * (0.28 + 0.14 * r) * w - drive
	var thigh := shin.position.length()
	var ankle := foot.position if foot != null else Vector3(0, -0.45, 0.13)
	var calf := ankle.length()
	var reach := clampf(Vector2(height, ahead).length(), absf(thigh - calf) + 0.001, thigh + calf - 0.001)
	var hip_angle := acos(clampf((thigh * thigh + reach * reach - calf * calf) / (2.0 * thigh * reach), -1.0, 1.0))
	var bend := acos(clampf((reach * reach - thigh * thigh - calf * calf) / (2.0 * thigh * calf), -1.0, 1.0))
	var upper := atan2(-ahead, height) + hip_angle
	leg.rotation.x = upper - atan2(-shin.position.z, -shin.position.y)
	shin.rotation.x = upper - bend - atan2(-ankle.z, -ankle.y) - leg.rotation.x
	if foot != null:
		foot.rotation.x = -leg.rotation.x - shin.rotation.x + 0.54 * lift


func _death_pose(e: float, p: float) -> void:
	# The rig's idle bob and antenna scan must not run on the fallen wreck.
	if _rig is NpcModels.Rig:
		for track in _rig._anims:
			track[2] = 0.0
	var spill := sin(PI * p)
	_rig.bob_offset = Vector3(0, -0.72 * e + 0.06 * spill, 0.1 * e)
	_turn("tail", Vector3(0.67 * spill, 0.4 * e, 0))
	_turn("wing_l", Vector3(0, 0.84 * spill, -0.42 * e))
	_turn("wing_r", Vector3(0, -0.32 * spill, 0.14 * e))
	_turn("flap", Vector3(1.55 * e + 0.38 * spill, 0, 0))
	_turn("head", Vector3(0.24 * e, 0, -0.16 * e))
	_turn("jaw", Vector3(0.36 * e, 0, 0))
	_turn("lid", Vector3(1.65 * smoothstep(0.36, 0.94, p), 0, 0))
	_turn("grip", Vector3(0.45 * e, 0, 0))
	_turn("claw", Vector3(-0.6 * e, 0, 0.52 * e))
	_turn("finger_l", Vector3(0, 0, -0.32 * e))
	_turn("finger_r", Vector3(0, 0, 0.32 * e))
	_turn("mast", Vector3(-0.36 * e, 0, 0))
	_turn("pennant", Vector3(0.37 * spill, -0.71 * e, 0))
	_turn("foot_l", Vector3(-0.63 * e, 0, 0))
	_turn("foot_r", Vector3(-0.41 * e, 0, 0))
	var body = _parts.get("body")
	if body != null:
		if body.get_parent() != _rig:
			body.get_parent().position = Vector3.UP + _rig.bob_offset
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
	for key in 2:
		var suffix := "l" if key == 0 else "r"
		var leg = _parts.get("leg_" + suffix)
		var shin = _parts.get("shin_" + suffix)
		if leg != null:
			leg.rotation.x = (0.6 if key == 0 else -0.3) * e
		if shin != null:
			shin.rotation.x = 1.1 * e
