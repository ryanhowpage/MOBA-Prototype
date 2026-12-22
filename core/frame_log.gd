extends Node
## Slow-frame log: finds what made a frame hitch. Autoloaded as "FrameLog".
##
## Every frame it reads one clock and compares the time since the last frame
## against SLOW_MS (a few microseconds). Only a frame over that limit gets a
## line, with the phase (menu, loading and its stage, match...), the process
## and physics time of that frame, shader pipeline compiles during it, node,
## unit and draw-call counts, memory, and the ability casts and effects of
## the last second. Once a minute it also writes an FPS summary (average,
## 1% low, worst frame, frames over 33 and 50 ms, time per phase).
##
## Lines are handed to a background thread that does the formatting of the
## summary and all file writes, so logging never causes a hitch itself.
## Files: user://frame_logs/frames-<date>_<time>.log, one per game session,
## newest KEEP_FILES kept. On Windows the DEV client's user:// folder is
## %APPDATA%\Godot\app_userdata\Ryan's Relay BETA.
##
## On by default in the DEV client (BuildChannel.is_dev(), which includes the
## Voyager Test build) and off in the main/LIVE client. Settings > Video >
## "Log Slow Frames" switches it; the choice is saved in user://frame_log.cfg.
## "--frame-log=on" or "--frame-log=off" after "--" overrides both. Never
## runs on a dedicated server or headless unless a test starts it.

const SLOW_MS := 50.0
const SUMMARY_EVERY_S := 60.0
## At most this many slow-frame lines per summary minute (a long loading
## screen can hitch many frames in a row); the rest are only counted.
const MAX_LINES_PER_MINUTE := 120
## Effects and casts older than this are left out of a slow-frame line.
const RECENT_S := 1.0
const RECENT_SIZE := 24
const KEEP_FILES := 20
const DIR := "user://frame_logs"
const SETTINGS_PATH := "user://frame_log.cfg"

## True while frames are being watched.
var active := false
## Where this session's file goes (set by start()).
var file_path := ""
var settings_path := SETTINGS_PATH

var _last_usec := 0
var _phase := "boot"
var _closing := false
## Frame times (ms) of the current summary minute.
var _frames := PackedFloat32Array()
var _minute_start_usec := 0
var _phase_ms := {}
var _lines_this_minute := 0
var _dropped_this_minute := 0
## Ring buffer of [usec, text] for recent casts and effects.
var _recent: Array = []
var _recent_next := 0
var _compiles_last := 0

var _thread: Thread
var _mutex := Mutex.new()
var _sem := Semaphore.new()
## Jobs for the writer thread: ["line", text] or ["summary", data] or ["stop"].
var _queue: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	# The gap between two _process calls of this node is the whole frame,
	# wherever it sits in the tree.
	if OS.has_feature("dedicated_server") or DisplayServer.get_name() == "headless":
		return
	if wanted():
		start()


## Whether logging should run in this client: the saved setting, else on in
## DEV and off in main; "--frame-log=on|off" wins over both.
func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--frame-log=on" in args:
		return true
	if "--frame-log=off" in args:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK and cfg.has_section_key("log", "enabled"):
		return bool(cfg.get_value("log", "enabled"))
	return BuildChannel.is_dev()


## Settings checkbox: saves the choice and starts or stops logging.
func set_enabled(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("log", "enabled", on)
	cfg.save(settings_path)
	if on and not active:
		start()
	elif not on and active:
		stop()


## Starts watching frames and opens a new log file in `dir`.
func start(dir := DIR) -> void:
	if active:
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	file_path = "%s/frames-%s.log" % [dir, stamp]
	# A restart in the same second (the setting switched off and on) gets
	# its own file instead of overwriting the one just written.
	var n := 2
	while FileAccess.file_exists(file_path):
		file_path = "%s/frames-%s-%d.log" % [dir, stamp, n]
		n += 1
	_prune(dir)
	_recent.resize(RECENT_SIZE)
	_recent.fill(null)
	_recent_next = 0
	_frames = PackedFloat32Array()
	_phase_ms = {}
	_lines_this_minute = 0
	_dropped_this_minute = 0
	_last_usec = Time.get_ticks_usec()
	_minute_start_usec = _last_usec
	_compiles_last = _pipeline_compiles()
	_queue = [["line", _header()]]
	_thread = Thread.new()
	_thread.start(_writer)
	_sem.post()
	if not Game.fx.is_connected(_on_fx):
		Game.fx.connect(_on_fx)
	active = true
	set_process(true)


## Writes what is pending and the last partial-minute summary, then stops.
func stop() -> void:
	if not active:
		return
	active = false
	set_process(false)
	if Game.fx.is_connected(_on_fx):
		Game.fx.disconnect(_on_fx)
	_flush_summary(Time.get_ticks_usec())
	_push(["stop"])
	_thread.wait_to_finish()
	_thread = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_closing = true
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		stop()


func _process(_delta: float) -> void:
	if not active:
		return
	var now := Time.get_ticks_usec()
	record_frame(now - _last_usec, now)
	_last_usec = now


## One frame of `usec` microseconds ended at `now` (ticks usec). Public so
## tests can feed frames without waiting for real ones.
func record_frame(usec: int, now: int) -> void:
	var compiles := _pipeline_compiles()
	var new_compiles := compiles - _compiles_last
	_compiles_last = compiles
	var ms := usec / 1000.0
	_frames.append(ms)
	var phase := current_phase()
	_phase_ms[phase] = _phase_ms.get(phase, 0.0) + ms
	if ms >= SLOW_MS:
		if _lines_this_minute < MAX_LINES_PER_MINUTE:
			_lines_this_minute += 1
			_push(["line", _slow_line(ms, now, phase, new_compiles)])
		else:
			_dropped_this_minute += 1
	_phase = phase
	if now - _minute_start_usec >= int(SUMMARY_EVERY_S * 1000000.0):
		_flush_summary(now)


## "loading: <stage>", "menu", "lobby", "match", "practice", "tutorial",
## "online match", "replay", "scene change", "closing" or the scene's name.
func current_phase() -> String:
	if _closing:
		return "closing"
	var tree := get_tree()
	var loading := tree.get_first_node_in_group("match_loading")
	if loading != null and loading.visible:
		return "loading"
	var scene := tree.current_scene
	if scene == null:
		return "scene change"
	var path := scene.scene_file_path
	match path:
		"res://menu.tscn":
			return "menu"
		"res://net/lobby.tscn":
			return "lobby"
		"res://main.tscn":
			return "match"
		"res://practice.tscn":
			return "practice"
		"res://tutorial.tscn", "res://delta_tutorial.tscn":
			return "tutorial"
		"res://net/client.tscn":
			var net := tree.root.get_node_or_null(DedicatedServer.NODE_NAME) as DedicatedServer
			return "replay" if net != null and net.replaying else "online match"
	return path.get_file().get_basename() if path != "" else str(scene.name)


## Notes a presentation event for the "recent" part of slow-frame lines.
## Online, ClientWorld passes each server effect kind here.
func note(text: String) -> void:
	if not active:
		return
	_recent[_recent_next] = [Time.get_ticks_usec(), text]
	_recent_next = (_recent_next + 1) % RECENT_SIZE


## Online: a decoded server event (FxDirector.decode) from ClientWorld.
func note_event(ev: Dictionary) -> void:
	var who := ""
	var u = ev.get("unit")
	if u != null and is_instance_valid(u) and u.get("unit_name") != null:
		who = str(u.unit_name)
	note(("%s %s %s" % [ev.get("e", "?"), who, ev.get("st", "")]).strip_edges())


func _on_fx(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
	var who := ""
	if unit != null and is_instance_valid(unit):
		who = str(unit.get("unit_name")) if unit.get("unit_name") != null else str(unit.name)
	if kind == "cast":
		var a = info.get("ability")
		var ability_name := ""
		if a != null and is_instance_valid(a) and a.get("display_name") != null:
			ability_name = str(a.display_name)
		else:
			var it = info.get("item")
			if it is Object and is_instance_valid(it) and it.get("display_name") != null:
				ability_name = str(it.display_name)
		note("cast %s %s %s" % [who, str(info.get("key", "")), ability_name])
	else:
		note("%s %s" % [kind, who] if who != "" else kind)


func _slow_line(ms: float, now: int, phase: String, new_compiles: int) -> String:
	var where := phase if phase == _phase else "%s (was %s)" % [phase, _phase]
	var loading := get_tree().get_first_node_in_group("match_loading")
	if loading != null and loading.visible and loading.get("stage") is Label:
		where += " [%s]" % loading.stage.text
	var recent: Array = []
	for i in RECENT_SIZE:
		var e = _recent[(_recent_next + i) % RECENT_SIZE]
		if e != null and now - int(e[0]) <= int((RECENT_S + ms / 1000.0) * 1000000.0):
			recent.append("-%.2fs %s" % [(now - int(e[0])) / 1000000.0, e[1]])
	var mt := Game.match_time
	return "%s  SLOW %.1f ms  phase=%s  match_t=%d:%02d  process=%.1f ms  physics=%.1f ms  pipeline_compiles=%d  nodes=%d  units=%d  draw_calls=%d  mem=%d MB  fps=%d  recent=[%s]" % [
		Time.get_time_string_from_system(), ms, where, int(mt) / 60, int(mt) % 60,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		new_compiles,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		Game.units.size(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		Engine.get_frames_per_second(),
		"; ".join(recent)]


## Total shader pipelines compiled so far (all kinds), 0 where the renderer
## doesn't count them.
func _pipeline_compiles() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)


## Hands the minute's frame times to the writer thread (it sorts them) and
## starts a new minute.
func _flush_summary(now: int) -> void:
	if _frames.is_empty():
		return
	_push(["summary", {
		"time": Time.get_time_string_from_system(),
		"seconds": (now - _minute_start_usec) / 1000000.0,
		"frames": _frames,
		"phases": _phase_ms,
		"dropped": _dropped_this_minute,
		"cap": Engine.max_fps,
		"vsync": DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
		"mem": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"units": Game.units.size(),
	}])
	_frames = PackedFloat32Array()
	_phase_ms = {}
	_lines_this_minute = 0
	_dropped_this_minute = 0
	_minute_start_usec = now


func _push(job: Array) -> void:
	if _thread == null:
		return
	_mutex.lock()
	_queue.append(job)
	_mutex.unlock()
	_sem.post()


func _header() -> String:
	var refresh := DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name() != "headless" else -1.0
	return "# The Relay frame log. %s, %s client, started %s\n# %s, %s, %d CPU threads, GPU: %s, screen %.0f Hz\n# One SLOW line per frame over %.0f ms; one SUMMARY line a minute. Phase \"(was X)\" = the phase changed during that frame.\n# pipeline_compiles = shader pipelines compiled during the frame; recent = casts and effects in the last second." % [
		BuildInfo.label(), BuildChannel.id().to_upper(), Time.get_datetime_string_from_system(false, true),
		OS.get_name(), OS.get_processor_name(), OS.get_processor_count(), RenderingServer.get_video_adapter_name(), refresh, SLOW_MS]


## Writer thread: takes jobs off the queue, formats summaries and appends
## to the file, flushing after each batch so a crash keeps what was logged.
func _writer() -> void:
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	while true:
		_sem.wait()
		_mutex.lock()
		var jobs := _queue.duplicate()
		_queue.clear()
		_mutex.unlock()
		var stop_now := false
		for job in jobs:
			match job[0]:
				"line":
					if f != null:
						f.store_line(job[1])
				"summary":
					if f != null:
						f.store_line(summary_line(job[1]))
				"stop":
					stop_now = true
		if f != null:
			f.flush()
		if stop_now:
			break
	if f != null:
		f.close()


## One SUMMARY line from a minute's data. Static so tests can check it.
static func summary_line(d: Dictionary) -> String:
	var frames: PackedFloat32Array = d.frames
	var n := frames.size()
	var total := 0.0
	var over33 := 0
	var over50 := 0
	for ms in frames:
		total += ms
		if ms >= 33.3:
			over33 += 1
		if ms >= SLOW_MS:
			over50 += 1
	var sorted := frames.duplicate()
	sorted.sort()
	# 1% low: average FPS over the slowest 1% of frames.
	var worst := maxi(1, n / 100)
	var worst_total := 0.0
	for i in worst:
		worst_total += sorted[n - 1 - i]
	var avg_fps := n / (total / 1000.0) if total > 0.0 else 0.0
	var low_fps := worst / (worst_total / 1000.0) if worst_total > 0.0 else 0.0
	var phases: Array = []
	var ph: Dictionary = d.phases
	for k in ph:
		phases.append("%s %.0fs" % [k, ph[k] / 1000.0])
	return "%s  SUMMARY %.0fs  frames=%d  avg_fps=%.1f  1%%_low_fps=%.1f  median=%.1f ms  worst=%.1f ms  over_33ms=%d  over_50ms=%d  not_logged=%d  fps_cap=%s  vsync=%s  units=%d  mem=%d MB  phases=[%s]" % [
		d.get("time", ""), float(d.get("seconds", 0.0)), n, avg_fps, low_fps, sorted[n / 2] if n > 0 else 0.0,
		sorted[n - 1] if n > 0 else 0.0, over33, over50, int(d.get("dropped", 0)),
		"unlimited" if int(d.get("cap", 0)) == 0 else str(d.get("cap")), "on" if d.get("vsync", false) else "off",
		int(d.get("units", 0)), int(d.get("mem", 0)), ", ".join(phases)]


## Keeps the newest KEEP_FILES - 1 logs so the new one makes KEEP_FILES.
func _prune(dir: String) -> void:
	var names: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("frames-") and f.ends_with(".log"):
			names.append(f)
	names.sort()
	while names.size() >= KEEP_FILES:
		DirAccess.remove_absolute("%s/%s" % [dir, names.pop_front()])
