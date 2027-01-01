class_name ReplayPlayer
extends CanvasLayer
## Plays a replay file (net/replay.gd) in the normal spectator view. It feeds
## the recorded server messages to DedicatedServer's client handlers
## (_lobby, _welcome, _snapshot...) at their recorded times, with
## DedicatedServer.replaying set so nothing is sent, and opens the online
## match scene (net/client.tscn) as a spectator: free camera, follow a
## Voyager, team vision, scoreboard, all as in ui/spectator_hud.gd.
##
## Controls: K pause / play, J and L ten seconds back / ahead, [ and ] slower
## / faster (0.25x to 8x, through Engine.time_scale, so smoothing and effects
## keep pace), Esc leaves. The bar at the bottom (ui/replay_bar.gd) shows the
## match: drag or click it to go anywhere, or press one of its Top Plays.
##
## Jumping: the recording holds changes, not pictures, so a worker thread
## saves pictures of the match (ReplayIndex) while the replay plays. seek()
## takes the last one before the new moment, works out the rest, hands it to
## ClientWorld.rewind_to() a few seconds early (PRE_ROLL), and plays quickly
## and silently up to the moment, so shots and zones already in the air are
## there when it shows.
##
## Start one with ReplayPlayer.play(tree, path); it returns "" or why not.
## `at` opens it at that many seconds into the recording.

const NODE_NAME := "ReplayPlayer"
const CLIENT_SCENE := "res://net/client.tscn"
## Space below the spectator scoreboard reserved for the playback controls.
const STRIP_HEIGHT := 46.0
const SPEEDS := [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]
## Seconds J and L jump.
const STEP := 10.0
## Seconds played quickly before the moment a jump lands on, and how quickly.
const PRE_ROLL := 4.0
const PRE_ROLL_SPEED := 8.0
## The DedicatedServer client handlers a replay may call.
const HANDLERS := ["_lobby", "_draft", "_welcome", "_spawn", "_gone", "_snapshot", "_roster",
	"_effects", "_died", "_props", "_notice", "_match_over", "_watch"]

## The pictures and Top Plays are ready.
signal indexed

var net: DedicatedServer
var header: Dictionary = {}
var messages: Array = []
## The best moments (net/top_plays.gd), once the worker has found them.
var plays: Array = []
var _next := 0
var _time := 0.0
var _speed_i := 2
var _paused := false
var _paused_at_end := false
var _bar: ReplayBar
var _veil: ColorRect
var _length := 0.0
## When the first units are on the map: a jump never lands before it.
var _start := 0.0
## Where to go once the world is up, or -1.
var _open_at := -1.0
## The moment a jump is playing up to, or -1.
var _landing := -1.0
var _last_usec := 0
var _index := ReplayIndex.new()
var _task := -1


## Check before leaving the current connection or replacing a local copy.
static func playback_error(data: Dictionary) -> String:
	if data.is_empty():
		return "That file isn't a replay this build can read."
	var h: Dictionary = data.header
	if int(h.get("protocol", -1)) != DedicatedServer.PROTOCOL_VERSION:
		return "This replay was recorded with network protocol %s; this build is %d." % [h.get("protocol", "?"), DedicatedServer.PROTOCOL_VERSION]
	var welcomed := false
	for m in data.messages:
		var args = m[2]
		if m[1] == "_welcome":
			if not (args is Array and args.size() >= 2 and args[0] == 0 and args[1] == -1):
				break
			welcomed = true
		elif welcomed and m[1] == "_snapshot" and args is Array and args.size() == 2 \
				and args[0] is int and args[1] is PackedByteArray \
				and not DedicatedServer.unpack_rows(args[1], {}).is_empty():
			return ""
	return "This replay is incomplete. It has no playable opening."


## Loads `path` and starts playing it. Returns "" or why it can't.
static func play(tree: SceneTree, path: String, at := -1.0) -> String:
	var data := ReplayRecorder.load_file(path)
	var error := playback_error(data)
	if error != "":
		return error
	var h: Dictionary = data.header
	var old := tree.root.get_node_or_null(NODE_NAME)
	if old != null:
		old.free()
	var net := DedicatedServer.instance(tree)
	net.leave()
	net.match_name = ""
	net.replaying = true
	var p := ReplayPlayer.new()
	p.name = NODE_NAME
	p.net = net
	p.header = h
	p.messages = data.messages
	p._open_at = at
	tree.root.add_child(p)
	return ""


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_length = float(messages[-1][0]) if not messages.is_empty() else 0.0
	_veil = ColorRect.new()
	_veil.color = DarkRelay.VOID
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate.a = 0.0
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar = ReplayBar.new()
	_bar.player = self
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_top = -STRIP_HEIGHT
	_feed_start()
	_start = _first_picture()
	_index.messages = messages
	_task = WorkerThreadPool.add_task(_build_index, false, "Replay index")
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
	_set_landing(-1.0)
	Engine.time_scale = 1.0
	_index.stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(delta: float) -> void:
	if net == null or not net.replaying:
		# Esc in the match left the replay (DedicatedServer.leave).
		Engine.time_scale = 1.0
		queue_free()
		return
	# In real time: a paused replay clears up too.
	var now := Time.get_ticks_usec()
	_veil.modulate.a = 1.0 if _landing >= 0.0 else move_toward(_veil.modulate.a, 0.0, 6.0 * (now - _last_usec) / 1000000.0)
	_last_usec = now
	var world := _world()
	if world == null:
		return
	if world.fixed_rate <= 0.0:
		world.fixed_rate = tick_rate(messages)
	if _open_at >= 0.0:
		seek(_open_at)
		_open_at = -1.0
	if _paused and _landing < 0.0:
		return
	# delta is already scaled by Engine.time_scale.
	_time = minf(_time + delta, _length)
	_feed_until(_time)
	if _landing >= 0.0 and _time >= _landing:
		_set_landing(-1.0)
	if is_done() and not _paused:
		set_paused(true)
		_paused_at_end = true


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if not Keybinds.replay_shortcut(event):
		return
	# Honor spectator shortcuts saved before replay keys were reserved.
	for row in Keybinds.ACTIONS:
		if row[3] == "spectate" and Keybinds.pressed(event, row[0]):
			return
	match event.physical_keycode:
		KEY_K:
			set_paused(not _paused)
		KEY_J:
			seek(time() - STEP)
		KEY_L:
			seek(time() + STEP)
		KEY_BRACKETLEFT:
			set_speed(_speed_i - 1)
		KEY_BRACKETRIGHT:
			set_speed(_speed_i + 1)
		_:
			return
	get_viewport().set_input_as_handled()


func set_paused(on: bool) -> void:
	_paused_at_end = false
	# Play at the end starts over.
	if not on and is_done() and _landing < 0.0:
		seek(_start)
	_paused = on
	_apply_speed()


## Running up to the moment a jump goes to.
func is_landing() -> bool:
	return _landing >= 0.0


## Stopped because the recording has run out.
func ran_out() -> bool:
	return _paused_at_end


func is_paused() -> bool:
	return _paused


func set_speed(i: int) -> void:
	_speed_i = clampi(i, 0, SPEEDS.size() - 1)
	_apply_speed()


func _apply_speed() -> void:
	if _landing >= 0.0:
		Engine.time_scale = PRE_ROLL_SPEED
	else:
		Engine.time_scale = 0.0 if _paused else SPEEDS[_speed_i]


## Seconds into the replay. During a jump, where it is going.
func time() -> float:
	return _landing if _landing >= 0.0 else _time


func length() -> float:
	return _length


func start_time() -> float:
	return _start


func is_done() -> bool:
	return _next >= messages.size()


## Goes to `t` seconds into the replay, back or ahead.
func seek(t: float) -> void:
	var world := _world()
	if world == null:
		_open_at = t
		return
	t = clampf(t, _start, _length)
	if _paused_at_end and t < _length:
		_paused_at_end = false
		_paused = false
		_apply_speed()
	var from := maxf(_start, t - PRE_ROLL)
	var state := _index.state_at(from)
	net.load_replay_state(state)
	world.rewind_to(state)
	_next = first_after(messages, from)
	# Rewind clears the results. A post-match picture has already passed
	# the event that supplied the winner, stats and results screen.
	if state.over:
		for i in range(_next - 1, -1, -1):
			if messages[i][1] == "_match_over":
				# The match ended before this moment: straight to the results.
				MatchEnding.held_off = true
				net.callv("_match_over", messages[i][2])
				MatchEnding.held_off = false
				break
	_time = from
	_set_landing(t if t > from else -1.0)


## Goes to a Top Play and points the camera at it.
func show_play(play: Dictionary) -> void:
	seek(play.from)
	set_paused(false)
	var hud := _world()._spec_hud if _world() != null else null
	if hud != null:
		hud.set_follow(null)
		if hud.cam != null:
			hud.cam.look_at_point(Vector3(play.x, 0.0, play.z))


## Starts (or ends, -1) the quick, silent run up to where a jump lands.
func _set_landing(t: float) -> void:
	var changed := (t >= 0.0) != (_landing >= 0.0)
	_landing = t
	if not changed:
		return
	Audio.hushed = t >= 0.0
	if is_inside_tree() and net != null and net.replaying:
		_apply_speed()


func _build_index() -> void:
	_index.build()
	if not _index.stop:
		_indexed.call_deferred()


func _indexed() -> void:
	plays = _index.plays
	indexed.emit()


func _world() -> ClientWorld:
	var w = Game.world
	return w if w is ClientWorld and is_instance_valid(w) and w._started else null


## Recording the initial lobby can take more than one clock tick.
func _feed_start() -> void:
	for message in messages:
		if message[1] == &"_welcome":
			_feed_until(float(message[0]))
			return
	_feed_until(0.0)


## The Voyagers in the replay being opened, a row per team, for the loading
## screen to prepare. The recording's first scoreboard comes after the match
## has opened, so a live match's way of finding them has nothing yet.
static func lineups(tree: SceneTree) -> Array:
	var rows := []
	for entry in scoreboard(tree):
		var team := clampi(int(entry[1]), 0, Game.TEAMS.size() - 1)
		while rows.size() <= team:
			rows.append([])
		rows[team].append(DedicatedServer.load_champion(entry[2]))
	return rows


## The first scoreboard in the replay being opened, or [].
static func scoreboard(tree: SceneTree) -> Array:
	var p := tree.root.get_node_or_null(NODE_NAME) as ReplayPlayer
	return [] if p == null else scoreboard_in(p.messages)


static func scoreboard_in(list: Array) -> Array:
	for m in list:
		if String(m[1]) != "_roster" or not (m[2] is Array) or m[2].is_empty() or not (m[2][0] is Dictionary):
			continue
		var full = m[2][0].get("full")
		if not (full is Array):
			continue
		# A damaged recording can hold anything, and an exported game closes
		# when a loop is given what a failed function returns.
		var roster: Array = full.filter(func(r) -> bool:
			return r is Array and r.size() > 2 and r[1] is int and r[2] is String)
		if not roster.is_empty():
			return roster
	return []


func _first_picture() -> float:
	for m in messages:
		if String(m[1]) == "_snapshot":
			return float(m[0])
	return 0.0


func _feed_until(t: float) -> void:
	while _next < messages.size() and float(messages[_next][0]) <= t:
		var m: Array = messages[_next]
		_next += 1
		# Only the client's own message handlers: a replay file is data and
		# must never call anything else on the node.
		var method := String(m[1])
		if method in HANDLERS and m[2] is Array:
			net.callv(method, m[2])


## The index of the first message after `t`.
static func first_after(list: Array, t: float) -> int:
	var lo := 0
	var hi := list.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(list[mid][0]) <= t:
			lo = mid + 1
		else:
			hi = mid
	return lo


## Server ticks per second of recording, from the first and last snapshots.
static func tick_rate(list: Array) -> float:
	var a := []
	var b := []
	for m in list:
		if String(m[1]) == "_snapshot":
			a = m
			break
	for i in range(list.size() - 1, -1, -1):
		if String(list[i][1]) == "_snapshot":
			b = list[i]
			break
	if a.is_empty() or float(b[0]) - float(a[0]) < 0.5:
		return 60.0
	return clampf((int(b[2][0]) - int(a[2][0])) / (float(b[0]) - float(a[0])), 10.0, 60.0)


func speed_text() -> String:
	var s: float = SPEEDS[_speed_i]
	return str(int(s)) if is_equal_approx(s, roundf(s)) else str(s)


static func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%d:%02d" % [floori(t / 60.0), t % 60]
