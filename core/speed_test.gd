class_name SpeedTest
extends CanvasLayer
## Settings > Video > "Run Speed Test": finds out what holds the frame rate back
## on this computer, in the match that is being played. For about 40 seconds it
## tries one graphics setting at a time and measures how long a frame takes, and
## how much of that is the game's own work (scripts), handing the picture over
## (drawing) and the graphics card. Then it puts every setting back and shows a
## short text, with a button that copies it, so a player can send it to us.
##
## Nothing is saved while it runs (Display.trying), so a game that is closed in
## the middle starts with the player's own settings. Presentation only: the
## match goes on, and nothing here touches the simulation.

## [name in the report, what it changes]. "" is the player's own settings, which
## come back after every few steps because a match never stands still.
const STEPS := [
	["As You Play", ""],
	["V-Sync And FPS Cap Off", "uncapped"],
	["3D Render Scale 50%", "scale"],
	["Antialiasing Off", "antialiasing"],
	["V-Sync And FPS Cap Off", "uncapped"],
	["Shadows Off", "shadows"],
	["Post-Processing Off", "post"],
	["Visual Effects Off", "effects"],
	["V-Sync And FPS Cap Off", "uncapped"],
	["Interface Hidden", "interface"],
	["3D Picture Hidden", "picture"],
	["Everything Lowest", "lowest"],
	["Other Window Mode", "window"],
	["V-Sync And FPS Cap Off", "uncapped"],
]
## Real seconds a step is measured, and waited for before that.
const MEASURE_S := 1.6
const SETTLE_S := 0.7
## A changed setting can make new shaders: wait until none came for QUIET_S,
## at most SETTLE_MAX_S.
const QUIET_S := 0.4
const SETTLE_MAX_S := 5.0
## On a very slow computer: at least this many frames measured, and waited for
## (the graphics card's times arrive a few frames late), up to SLOW_MAX_S.
const MIN_FRAMES := 12
const MIN_WAIT_FRAMES := 5
const SLOW_MAX_S := 8.0
## Where the box sits under the score bar, and how wide the result is.
const TOP := 110.0
const REPORT_WIDTH := 820.0
## The values put back afterwards: Display's variables and their setters.
const KEPT := {"fps_cap": "set_fps_cap", "vsync": "set_vsync", "render_scale": "set_render_scale", "antialiasing": "set_antialiasing",
	"shadow_quality": "set_shadow_quality", "post_quality": "set_post_quality", "map_detail": "set_map_detail",
	"map_atmosphere": "set_map_atmosphere", "ability_light": "set_ability_light", "splash_motion": "set_splash_motion",
	"menu_camera": "set_menu_camera", "kill_banners": "set_kill_banners", "mode": "set_mode"}

## The one running or showing its result, or null.
static var current: SpeedTest = null

signal finished(text: String)

var measure_s := MEASURE_S
var settle_s := SETTLE_S
## The finished report ("" until then).
var report := ""
## [[name, key, {"frame", "scripts", "drawing", "card"}]] in the order measured.
var rows: Array = []

var _scene: Node
var _kept := {}
var _kept_effects := {}
var _kept_impact := true
var _hud: Node = null
var _hud_shown := true
var _label: Label
var _panel: PanelContainer
var _on := false
## From the start until every setting is back.
var _running := true
var _views: Array[Viewport] = []
## The window as the system has it: Display only knows windowed or fullscreen.
var _maximized := false
var _frames := {}
var _last := 0
var _process_at := 0
var _draw_at := 0


## Starts a test in the match on screen. Null when there is none, or one runs.
static func run(tree: SceneTree) -> SpeedTest:
	if is_instance_valid(current) and current._running or not possible(tree):
		return null
	if is_instance_valid(current):
		current.queue_free()
	var t := SpeedTest.new()
	current = t
	tree.root.add_child(t)
	return t


## Only a match that has begun can be measured.
static func possible(tree: SceneTree) -> bool:
	return not Game.game_over and tree.current_scene != null and Game.world != null and is_instance_valid(Game.world) \
		and tree.get_first_node_in_group("match_loading") == null


## Ends a test that is still measuring and puts every setting back at once: the
## player opened Settings or switched the window, or the match ended.
static func stop() -> void:
	if is_instance_valid(current) and current._running:
		current._restore()
		current.queue_free()


func _ready() -> void:
	name = "SpeedTest"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_go.call_deferred()


func _exit_tree() -> void:
	_restore()
	if current == self:
		current = null


func _go() -> void:
	if not _running:
		return
	_scene = get_tree().current_scene
	_keep()
	var before := processor_ms()
	RenderingServer.frame_pre_draw.connect(_before_draw)
	RenderingServer.frame_post_draw.connect(_after_draw)
	get_tree().process_frame.connect(_frame_begins)
	for v in [get_tree().root] + get_tree().root.find_children("*", "SubViewport", true, false):
		_views.append(v)
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	for i in STEPS.size():
		_label.text = "Speed Test %d Of %d: %s" % [i + 1, STEPS.size(), STEPS[i][0]]
		_put_back()
		_apply(STEPS[i][1])
		if not await _settle() or not await _measure(STEPS[i]):
			queue_free()  # the match ended: _exit_tree puts everything back
			return
	_restore()
	report = compose(rows, _about(before))
	FrameLog.write(report)
	_show_report()
	finished.emit(report)


## Waits until the new setting is in full effect. False when the match is gone.
func _settle() -> bool:
	var t0 := Time.get_ticks_msec()
	var compiles := FrameLog._pipeline_compiles()
	var quiet := t0
	var frames := 0
	while true:
		await get_tree().process_frame
		if not _still_there():
			return false
		frames += 1
		var now := Time.get_ticks_msec()
		var made := FrameLog._pipeline_compiles()
		if made != compiles:
			compiles = made
			quiet = now
		if frames >= MIN_WAIT_FRAMES and now - t0 >= settle_s * 1000.0 and (now - quiet >= minf(QUIET_S, settle_s) * 1000.0 or now - t0 >= SETTLE_MAX_S * 1000.0):
			return true
	return false


func _measure(step: Array) -> bool:
	_frames = {"frame": [], "scripts": [], "drawing": [], "card": []}
	_last = 0
	_on = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < measure_s * 1000.0 \
			or _frames.frame.size() < MIN_FRAMES and Time.get_ticks_msec() - t0 < SLOW_MAX_S * 1000.0:
		await get_tree().process_frame
		if not _still_there():
			return false
	_on = false
	var row := {}
	for k in _frames:
		row[k] = median(_frames[k])
	rows.append([step[0], step[1], row])
	return true


func _still_there() -> bool:
	return _running and is_inside_tree() and is_instance_valid(_scene) and get_tree().current_scene == _scene and not Game.game_over


func _frame_begins() -> void:
	var now := Time.get_ticks_usec()
	if _on:
		if _last > 0:
			_frames.frame.append((now - _last) / 1000.0)
		_last = now
	_process_at = now


func _before_draw() -> void:
	_draw_at = Time.get_ticks_usec()
	if _on:
		_frames.scripts.append((_draw_at - _process_at) / 1000.0)


func _after_draw() -> void:
	if not _on:
		return
	_frames.drawing.append((Time.get_ticks_usec() - _draw_at) / 1000.0)
	var card := 0.0
	for v in _views:
		if is_instance_valid(v):
			card += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	_frames.card.append(card)


static func median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var a := values.duplicate()
	a.sort()
	return a[a.size() / 2]


## How long a fixed piece of script work takes here: compares processors.
static func processor_ms() -> float:
	var best := INF
	for k in 5:
		var t := Time.get_ticks_usec()
		var s := 0.0
		for i in 40000:
			s += sqrt(float(i)) * 0.5
		best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	return best


# --- the settings --------------------------------------------------------------

func _keep() -> void:
	for k in KEPT:
		_kept[k] = Display.get(k)
	_kept_effects = Display.effects_off.duplicate()
	_kept_impact = Display.camera_option("screen_impact")
	_maximized = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED
	var huds := _scene.find_children("*", "Hud", true, false)
	_hud = huds[0] if not huds.is_empty() else null
	Display.trying = true


func _put_back() -> void:
	if _kept.is_empty():
		return
	for k in KEPT:
		if Display.get(k) != _kept[k]:
			Display.call(KEPT[k], _kept[k])
	if _maximized and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	for row in Display.EFFECTS:
		Display.set_effect(row[0], not _kept_effects.has(row[0]))
	if Display.camera_option("screen_impact") != _kept_impact:
		Display.set_camera_option("screen_impact", _kept_impact)
	if is_inside_tree():
		get_tree().root.disable_3d = false
	if is_instance_valid(_hud) and not _hud_shown:
		_hud.visible = true
	_hud_shown = true


func _apply(key: String) -> void:
	if key == "":
		return
	Display.set_vsync(false)
	Display.set_fps_cap(0)
	match key:
		"scale":
			Display.set_render_scale(50)
		"antialiasing":
			Display.set_antialiasing(Display.AA_OFF)
		"shadows":
			Display.set_shadow_quality(0)
		"post":
			Display.set_post_quality(Display.POST_OFF)
		"effects":
			Display.set_all_effects(false)
		"interface":
			_hide_interface()
		"picture":
			get_tree().root.disable_3d = true
		"lowest":
			Display.set_render_scale(50)
			Display.set_antialiasing(Display.AA_OFF)
			Display.set_shadow_quality(0)
			Display.set_post_quality(Display.POST_OFF)
			Display.set_all_effects(false)
		"window":
			Display.set_mode(Display.MODE_WINDOWED if Display.is_fullscreen() else Display.MODE_FULLSCREEN)


func _hide_interface() -> void:
	if is_instance_valid(_hud) and _hud.visible:
		_hud.visible = false
		_hud_shown = false


## Puts everything back for good and stops measuring. Safe to call twice.
func _restore() -> void:
	_on = false
	_running = false
	if _kept.is_empty() or not is_instance_valid(Display):
		return
	_put_back()
	Display.trying = false
	_kept = {}
	# What the player changed meanwhile that the test doesn't touch.
	Display.save_settings()
	for v in _views:
		if is_instance_valid(v):
			RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), false)
	_views.clear()
	RenderingServer.frame_pre_draw.disconnect(_before_draw)
	RenderingServer.frame_post_draw.disconnect(_after_draw)
	if get_tree().process_frame.is_connected(_frame_begins):
		get_tree().process_frame.disconnect(_frame_begins)


# --- the report ----------------------------------------------------------------

## The lines over the numbers: the computer, the settings and the match.
func _about(check_ms: float) -> PackedStringArray:
	var voyagers := 0
	for u in Game.units:
		if is_instance_valid(u) and u is Champion:
			voyagers += 1
	return PackedStringArray([
		"The Relay speed test, %s, %s" % [BuildChannel.id().to_upper().replace("MAIN", "LIVE"), BuildInfo.label()],
		"%s (%d threads, check %.1f ms), %s, %s" % [OS.get_processor_name(), OS.get_processor_count(), check_ms,
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()],
		"Settings: %s" % settings_line(),
		"Match: %s, %s, %d Voyagers, %d units" % [FrameLog.current_phase(), MatchSetup.map_title(Game.map_id), voyagers, Game.units.size()],
	])


## The video settings in one line, also for the frame log.
static func settings_line() -> String:
	var size := DisplayServer.window_get_size()
	var hz := DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name() != "headless" else -1.0
	var off := Display.EFFECTS.filter(func(row: Array) -> bool: return not Display.effect(row[0])).size()
	return "%dx%d %s, screen %s, V-Sync %s, cap %s, render scale %d%%, antialiasing %s, shadows %s, post %s, map detail %s, atmosphere %s, ability light %s, %d of %d effects off" % [
		size.x, size.y, Display.MODE_NAMES[Display.mode].to_lower(),
		"%.0f Hz" % hz if hz > 0.0 else "rate unknown",
		_on_off(Display.vsync), "none" if Display.fps_cap == 0 else str(Display.fps_cap), Display.render_scale,
		str(Display.AA_NAMES[Display.antialiasing]).get_slice(" ", 0), Display.SHADOW_NAMES[Display.shadow_quality],
		Display.POST_NAMES[Display.post_quality], _on_off(Display.map_detail), _on_off(Display.map_atmosphere),
		_on_off(Display.ability_light), off, Display.EFFECTS.size()]


static func _on_off(on: bool) -> String:
	return "on" if on else "off"


## The whole text. Each step is compared with the player's own settings measured
## nearest to it (the two "uncapped" rows around it), not with the first row: a
## fight that starts in the middle would otherwise count as the setting's cost.
static func compose(measured: Array, about: PackedStringArray) -> String:
	var lines := about.duplicate()
	for i in measured.size():
		var row: Array = measured[i]
		var m: Dictionary = row[2]
		var text := "%s: %d FPS, %.1f ms" % [row[0], roundi(1000.0 / maxf(m.frame, 0.001)), m.frame]
		if row[1] in ["", "uncapped"]:
			text += " (scripts %.1f, drawing %.1f, graphics card %.1f)" % [m.scripts, m.drawing, m.card]
		else:
			text += " (%+.1f, graphics card %.1f)" % [m.frame - near(measured, i, "frame"), m.card]
		lines.append(text)
	lines.append("Held back by: %s" % limit(measured))
	return "\n".join(lines)


## The player's own settings around row `i`: the mean of the uncapped rows
## before and after it.
static func near(measured: Array, i: int, what: String) -> float:
	var found: Array = []
	for way in [-1, 1]:
		var k: int = i + way
		while k >= 0 and k < measured.size():
			if measured[k][1] == "uncapped":
				found.append(measured[k][2][what])
				break
			k += way
	return 0.0 if found.is_empty() else found.reduce(func(a, b): return a + b, 0.0) / found.size()


## What a frame waits for: the cap, the graphics card or the processor. Half the
## render scale is a quarter of the pixels, so a frame that gets much shorter
## with it was waiting for the card.
static func limit(measured: Array) -> String:
	var own := -1.0
	# The cap is judged by the uncapped step right after the match as it was
	# played: a later one may come from a calmer moment of the match.
	var free := -1.0
	for i in measured.size():
		var ms: float = measured[i][2].frame
		if measured[i][1] == "":
			own = ms
		elif measured[i][1] == "uncapped" and free < 0.0:
			free = ms
		elif measured[i][1] == "scale":
			var base := near(measured, i, "frame")
			if free > 0.0 and own > free * 1.25:
				return "V-Sync or the FPS cap"
			# A card kept busy by shadows or shapes gains little from fewer pixels.
			if ms < base * 0.85 or near(measured, i, "card") > base * 0.85:
				return "the graphics card"
			return "the processor"
	return "not clear"


# --- on screen -----------------------------------------------------------------

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.theme = DarkRelay.ui_theme()
	var box := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 10)
	box.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = TOP
	# A click on it never moves the Voyager.
	_panel.add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	add_child(_panel)
	_label = DarkRelay.label("Speed Test", DarkRelay.FS_BODY)
	_panel.add_child(_label)


## The verdict and the buttons on top, the whole text under them (it scrolls
## in a small window).
func _show_report() -> void:
	_label.queue_free()
	var view := _panel.get_viewport_rect().size
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var verdict := DarkRelay.label(report.get_slice("\n", report.get_slice_count("\n") - 1), DarkRelay.FS_BODY)
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(verdict)
	var copy := Button.new()
	copy.name = "Copy"
	copy.text = "Copy Result"
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(report)
		copy.text = "Copied")
	row.add_child(copy)
	var close := Button.new()
	close.name = "Close"
	close.text = "Close"
	close.pressed.connect(queue_free)
	row.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var text := DarkRelay.label(report, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = minf(REPORT_WIDTH, view.x - 64.0)
	scroll.add_child(text)
	# About as many lines as the text has, plus the long settings line's wraps.
	var lines := report.get_slice_count("\n") + 3
	scroll.custom_minimum_size.y = minf(lines * (DarkRelay.FS_SMALL * 1.5), view.y - TOP * 2.0 - 60.0)
