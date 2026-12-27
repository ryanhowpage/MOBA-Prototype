class_name ClipPlayer
extends Node
## Plays a finished match's Top Plays (net/top_plays.gd) in the match scene
## that's still open behind the results (ClientWorld.open_clips), for
## ui/top_plays_view.gd. Like ReplayPlayer it starts each clip a little early
## and plays quickly and silently up to its first moment; unlike it, the live
## connection stays open, so the clip's messages go straight to the scene.
##
## The camera follows the play and keeps it in the middle of `view`, the part
## of the screen the results leave open.

## Seconds a clip's last picture stays before the next one starts.
const HOLD := 0.8
## Units further than this from the star don't pull the camera, in meters.
const NEAR := 16.0
const CAMERA_EASE := 3.0
## Share of the view's height a normal camera's picture fills.
const FRAMING := 0.8
const ZOOM_RANGE := Vector2(0.7, 2.2)

## A server notice came in while the HUD is hidden.
signal noticed(text: String, col: Color)

var world: ClientWorld
## Clips as TopPlays.unpack() gives them, best first.
var clips: Array = []
## The clip that's on, or -1.
var index := -1
## Where on the screen the clip shows, in viewport pixels.
var view := Rect2()
var _time := 0.0
var _next := 0
var _rows := {}
var _roster: Array = []
var _running := false
var _paused := false
var _landing := false
var _held := 0.0
var _look := Vector3.INF
var _last_usec := 0


func _ready() -> void:
	name = "ClipPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# After the scene has moved the units, like the camera.
	process_priority = 90


func _exit_tree() -> void:
	stop()


## Starts clip `i` from its beginning.
func play(i: int) -> void:
	if i < 0 or i >= clips.size():
		return
	index = i
	var clip: Dictionary = clips[i]
	var state: ReplayState = clip.state
	world.fixed_rate = clip.rate
	world.rewind_to(state)
	_rows = state.rows.duplicate()
	_roster = state.roster
	_time = state.time
	_next = 0
	_held = 0.0
	_look = Vector3.INF
	_running = true
	_paused = false
	_set_landing(_time < clip.play.from)
	_aim(0.0)


## Stops feeding the scene and puts sound and speed back.
func stop() -> void:
	_running = false
	_paused = false
	_set_landing(false)


func set_paused(on: bool) -> void:
	# Play on a clip that has ended starts it over.
	if not on and not _running and index >= 0:
		play(index)
		return
	_paused = on
	_apply_speed()


## Nothing is moving: paused, stopped or at the end of the last clip.
func is_idle() -> bool:
	return _paused or not _running


## The clip is still being worked out up to its first moment.
func is_landing() -> bool:
	return _landing


## Seconds into the clip, and its length.
func time() -> float:
	return clampf(_time - clips[index].play.from, 0.0, length()) if index >= 0 else 0.0


func length() -> float:
	return clips[index].play.to - clips[index].play.from if index >= 0 else 0.0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real := (now - _last_usec) / 1000000.0 if _last_usec > 0 else 0.0
	_last_usec = now
	if index < 0 or Game.world != world:
		return
	# Finish the hidden lead-in even if pause was requested while opening.
	if _running and (_landing or not _paused):
		var clip: Dictionary = clips[index]
		# delta is already scaled by Engine.time_scale.
		_time = minf(_time + delta, clip.play.from) if _paused else _time + delta
		var list: Array = clip.messages
		while _next < list.size() and list[_next][0] <= _time:
			_feed(list[_next])
			_next += 1
		if _landing and _time >= clip.play.from:
			_set_landing(false)
		if _time >= clip.play.to:
			_held += real
			if _held >= HOLD:
				if index + 1 < clips.size():
					play(index + 1)
				else:
					stop()
	_aim(real)


## Hands one recorded message to the scene.
func _feed(m: Array) -> void:
	var args: Array = m[2]
	match String(m[1]):
		"_spawn":
			world._on_spawned(args[0])
		"_gone":
			for id in args[0]:
				_rows.erase(id)
			world._on_gone(args[0])
		"_snapshot":
			world._on_snapshot(args[0], DedicatedServer.unpack_rows(args[1], _rows), {})
		"_roster":
			_roster = DedicatedServer.merge_roster(_roster, args[0])
			world._apply_roster(_roster)
		"_effects":
			world._on_effects(args[0])
		"_died":
			world._on_died(args[0], args[1], args[2])
		"_props":
			world._on_props(args[0])
		"_watch":
			world._on_watch(args[0])


func _set_landing(on: bool) -> void:
	_landing = on
	Audio.hushed = on
	_apply_speed()


func _apply_speed() -> void:
	Engine.time_scale = ReplayPlayer.PRE_ROLL_SPEED if _landing else 0.0 if _paused else 1.0


## Keeps the star, and whoever is fighting them, in the middle of the view.
func _aim(real: float) -> void:
	var cam: CameraRig = Game.camera
	if cam == null or not is_instance_valid(cam) or not view.has_area():
		return
	var play: Dictionary = clips[index].play
	var goal := Vector3(play.x, 0.0, play.z)
	var star = world.unit(play.champ)
	if star != null and star.alive:
		goal = star.global_position
	var others := Vector3.ZERO
	var count := 0
	for id in play.units:
		var u = world.unit(id)
		if u != null and u != star and Game.flat_dist(u.global_position, goal) <= NEAR:
			others += u.global_position
			count += 1
	if count > 0:
		goal = goal.lerp(others / count, 0.5)
	goal.y = 0.0
	_look = goal if _look == Vector3.INF or _landing else _look.lerp(goal, 1.0 - exp(-CAMERA_EASE * real))
	var screen := get_viewport().get_visible_rect().size
	cam.frame(_look, view.get_center(), clampf(FRAMING * screen.y / view.size.y, ZOOM_RANGE.x, ZOOM_RANGE.y))
