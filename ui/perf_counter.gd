class_name PerfCounter
extends CanvasLayer
## A tiny, faint "144 FPS  32 ms" line in the bottom corner of a match that the
## minimap isn't in (left by default). On small views it runs over the edge of
## the HUD's console. The ping shows only while
## connected to a server. Settings > Video > FPS And Ping
## Counter or the toggle_perf_counter key turns it off. Pure presentation.

const UPDATE_SECONDS := 0.5
const HIGH_PING_MS := 120
const FONT_SIZE := 10

## The connection to read the ping from; null offline.
var net: DedicatedServer = null
var _label: Label
var _wait := 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.name = "PerfCounterLabel"
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_top = -15.0
	_label.offset_bottom = -1.0
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_place()
	Display.minimap_layout_changed.connect(_place)
	Display.perf_counter_changed.connect(_on_changed)
	_on_changed(Display.perf_counter)


func _place() -> void:
	var right := Display.minimap_side == "left"
	_label.anchor_left = 1.0 if right else 0.0
	_label.anchor_right = _label.anchor_left
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	_label.offset_left = -6.0 if right else 6.0
	_label.offset_right = _label.offset_left


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = UPDATE_SECONDS
	var ms := roundi(net.round_trip_ms()) if is_instance_valid(net) else 0
	_label.text = line(roundi(Engine.get_frames_per_second()), ms)
	# A bad connection turns the line warm, but it stays faint.
	_label.modulate = Color(DarkRelay.CRIT_ATTACK, 0.6) if ms > HIGH_PING_MS else Color(1.0, 1.0, 1.0, 0.4)


## The text shown; no ping part when there is no connection (0 ms).
static func line(fps: int, ms: int) -> String:
	return "%d FPS" % fps if ms <= 0 else "%d FPS   %d ms" % [fps, ms]


func _unhandled_key_input(event: InputEvent) -> void:
	if Keybinds.pressed(event, "toggle_perf_counter"):
		Display.set_perf_counter(not Display.perf_counter)
		get_viewport().set_input_as_handled()


func _on_changed(on: bool) -> void:
	_label.visible = on
	_wait = 0.0
	set_process(on)
