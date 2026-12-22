class_name ReplayPlayer
extends CanvasLayer
## Plays a replay file (net/replay.gd) in the normal spectator view. It feeds
## the recorded server messages to DedicatedServer's client handlers
## (_lobby, _welcome, _snapshot...) at their recorded times, with
## DedicatedServer.replaying set so nothing is sent, and opens the online
## match scene (net/client.tscn) as a spectator: free camera, follow a
## Voyager, team vision, scoreboard, all as in ui/spectator_hud.gd.
##
## Controls: K pause / play, [ and ] slower / faster (0.25x to 8x, through
## Engine.time_scale, so smoothing and effects keep pace), Esc leaves. A strip
## at the bottom shows the time, the speed and the keys. Seeking backwards
## isn't supported yet: speed up to skip ahead.
##
## Start one with ReplayPlayer.play(tree, path); it returns "" or why not.

const NODE_NAME := "ReplayPlayer"
const CLIENT_SCENE := "res://net/client.tscn"
## Space below the spectator scoreboard reserved for the playback controls.
const STRIP_HEIGHT := 30.0
const SPEEDS := [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]
## The DedicatedServer client handlers a replay may call.
const HANDLERS := ["_lobby", "_draft", "_welcome", "_spawn", "_gone", "_snapshot", "_roster",
	"_effects", "_died", "_props", "_notice", "_match_over", "_watch"]

var net: DedicatedServer
var header: Dictionary = {}
var messages: Array = []
var _next := 0
var _time := 0.0
var _speed_i := 2
var _paused := false
var _strip: Label
var _length := 0.0


## Loads `path` and starts playing it. Returns "" or why it can't.
static func play(tree: SceneTree, path: String) -> String:
	var data := ReplayRecorder.load_file(path)
	if data.is_empty():
		return "That file isn't a replay this build can read."
	var h: Dictionary = data.header
	if int(h.get("protocol", -1)) != DedicatedServer.PROTOCOL_VERSION:
		return "This replay was recorded with network protocol %s; this build is %d." % [h.get("protocol", "?"), DedicatedServer.PROTOCOL_VERSION]
	var old := tree.root.get_node_or_null(NODE_NAME)
	if old != null:
		old.free()
	var net := DedicatedServer.instance(tree)
	net.leave()
	net.replaying = true
	var p := ReplayPlayer.new()
	p.name = NODE_NAME
	p.net = net
	p.header = h
	p.messages = data.messages
	tree.root.add_child(p)
	return ""


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_length = float(messages[-1][0]) if not messages.is_empty() else 0.0
	_strip = DarkRelay.label("", 15)
	_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip.anchor_left = 0.0
	_strip.anchor_right = 1.0
	_strip.anchor_top = 1.0
	_strip.anchor_bottom = 1.0
	_strip.offset_top = -STRIP_HEIGHT
	_strip.offset_bottom = -8
	_strip.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_strip.add_theme_constant_override("outline_size", 5)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	_feed_start()
	MatchLoading.change(self, CLIENT_SCENE, "Loading Replay", _load_failed)


func _load_failed(message: String) -> void:
	net.leave()
	var menu := get_tree().current_scene as MainMenu
	if menu != null:
		menu.show_load_error(message)
	else:
		MainMenu.notice = message
		get_tree().change_scene_to_file("res://menu.tscn")
	queue_free()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if net == null or not net.replaying:
		# Esc in the match left the replay (DedicatedServer.leave).
		Engine.time_scale = 1.0
		queue_free()
		return
	if not _paused and Game.world is ClientWorld and Game.world._started:
		# delta is already scaled by Engine.time_scale.
		_time = minf(_time + delta, _length)
		_feed_until(_time)
	var state := "paused" if _paused else "%sx" % _speed_text()
	var done := _next >= messages.size()
	_strip.text = "Replay  %s / %s  ·  %s%s  ·  K: pause   [ ]: speed   Esc: leave" % [
		_clock(_time), _clock(_length), state, "  ·  replay over" if done else ""]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_K:
			set_paused(not _paused)
		KEY_BRACKETLEFT:
			set_speed(_speed_i - 1)
		KEY_BRACKETRIGHT:
			set_speed(_speed_i + 1)
		_:
			return
	get_viewport().set_input_as_handled()


func set_paused(on: bool) -> void:
	_paused = on
	Engine.time_scale = 0.0 if on else SPEEDS[_speed_i]


func set_speed(i: int) -> void:
	_speed_i = clampi(i, 0, SPEEDS.size() - 1)
	if not _paused:
		Engine.time_scale = SPEEDS[_speed_i]


## Seconds into the replay.
func time() -> float:
	return _time


func is_done() -> bool:
	return _next >= messages.size()


## Recording the initial lobby can take more than one clock tick.
func _feed_start() -> void:
	for message in messages:
		if message[1] == &"_welcome":
			_feed_until(float(message[0]))
			return
	_feed_until(0.0)


func _feed_until(t: float) -> void:
	while _next < messages.size() and float(messages[_next][0]) <= t:
		var m: Array = messages[_next]
		_next += 1
		# Only the client's own message handlers: a replay file is data and
		# must never call anything else on the node.
		var method := String(m[1])
		if method in HANDLERS and m[2] is Array:
			net.callv(method, m[2])


func _speed_text() -> String:
	var s: float = SPEEDS[_speed_i]
	return str(int(s)) if is_equal_approx(s, roundf(s)) else str(s)


static func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%d:%02d" % [floori(t / 60.0), t % 60]
