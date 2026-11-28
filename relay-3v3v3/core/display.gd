extends Node
## Window mode: windowed or fullscreen (borderless, the size of the screen).
## Autoloaded as "Display".
##
## F11 or Alt+Enter (the toggle_fullscreen action) switches between the two on
## every screen, and the Display row of the Settings panel (F10,
## ui/audio_settings.gd) picks one. The choice is saved to
## user://display_settings.cfg and applied when the game starts. Pure
## presentation: nothing here touches the simulation, and a headless server
## skips it.

signal mode_changed(mode: int)

const SETTINGS_PATH := "user://display_settings.cfg"
const MODE_WINDOWED := 0
const MODE_FULLSCREEN := 1
const MODE_NAMES := ["Windowed", "Fullscreen"]

var mode := MODE_WINDOWED
## False on a headless server or in --headless tests (no window to change).
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	load_settings()
	if enabled:
		_apply.call_deferred()


func is_fullscreen() -> bool:
	return mode == MODE_FULLSCREEN


## Switches mode, applies it and saves it.
func set_mode(m: int) -> void:
	m = clampi(m, MODE_WINDOWED, MODE_FULLSCREEN)
	var changed := m != mode
	mode = m
	if enabled:
		_apply()
	save_settings()
	if changed:
		mode_changed.emit(mode)


func set_fullscreen(on: bool) -> void:
	set_mode(MODE_FULLSCREEN if on else MODE_WINDOWED)


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


func _apply() -> void:
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if mode == MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## Caught in _input so it works while a text box has focus, and marked
## handled so Alt+Enter doesn't also press Enter (start match, send, join).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen", false, true):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		mode = clampi(int(cfg.get_value("display", "mode", MODE_WINDOWED)), MODE_WINDOWED, MODE_FULLSCREEN)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "mode", mode)
	cfg.save(SETTINGS_PATH)
