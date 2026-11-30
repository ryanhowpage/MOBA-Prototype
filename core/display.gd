extends Node
## Window mode: windowed or fullscreen (borderless, the size of the screen),
## the in-match brightness and the antialiasing quality. Autoloaded as "Display".
##
## F11 or Alt+Enter (the toggle_fullscreen action) switches between the two on
## every screen, and the Display row of the Settings panel (F10,
## ui/audio_settings.gd) picks one. The choice is saved to
## user://display_settings.cfg and applied when the game starts. Pure
## presentation: nothing here touches the simulation, and a headless server
## skips it.

signal mode_changed(mode: int)
signal brightness_changed(value: float)
signal antialiasing_changed(level: int)

const SETTINGS_PATH := "user://display_settings.cfg"
const MODE_WINDOWED := 0
const MODE_FULLSCREEN := 1
const MODE_NAMES := ["Windowed", "Fullscreen"]
## Settings (F10) > Brightness: a multiplier on the match picture, applied
## through the world environment's brightness adjustment (core/main.gd,
## _build_environment). 1.0 is the default look.
const BRIGHTNESS_MIN := 0.7
const BRIGHTNESS_MAX := 1.4
## Settings (F10) > Antialiasing: smooths jagged edges on the map, units and
## effects. Each level sets the main window's multisampling (MSAA, for
## geometry edges) and a screen-space filter (FXAA or SMAA, which also
## catches edges inside shaders and the fog of war). The map shaders blur
## their own fine lines by one pixel at every level (visuals/shader_aa.gd).
const AA_OFF := 0
const AA_LOW := 1
const AA_MEDIUM := 2
const AA_HIGH := 3
const AA_NAMES := ["Off", "Low (FXAA)", "Medium (MSAA 2x + SMAA)", "High (MSAA 4x + SMAA)"]
const AA_DEFAULT := AA_HIGH

var mode := MODE_WINDOWED
## Floating combat text (visuals/combat_text.gd): damage, heal and shield
## numbers, and the "+N gold" popup on your last hits. Both on by default;
## Settings (F10) > Combat text turns them off.
var damage_numbers := true
var gold_popups := true
var brightness := 1.0
var antialiasing := AA_DEFAULT
## False on a headless server or in --headless tests (no window to change).
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	load_settings()
	if enabled:
		_apply.call_deferred()
		DarkRelay.style_tooltips()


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


## Turns damage, heal and shield numbers on or off and saves it.
func set_damage_numbers(on: bool) -> void:
	damage_numbers = on
	save_settings()


## Turns the "+N gold" last-hit popup on or off and saves it (the coin
## sound still plays; the Interface volume sets it).
func set_gold_popups(on: bool) -> void:
	gold_popups = on
	save_settings()


## Sets the in-match brightness (clamped), tells any open match and saves it.
func set_brightness(v: float) -> void:
	v = clampf(v, BRIGHTNESS_MIN, BRIGHTNESS_MAX)
	var changed := not is_equal_approx(v, brightness)
	brightness = v
	save_settings()
	if changed:
		brightness_changed.emit(brightness)


## Sets the antialiasing level, applies it to the window and saves it.
func set_antialiasing(level: int) -> void:
	level = clampi(level, AA_OFF, AA_HIGH)
	var changed := level != antialiasing
	antialiasing = level
	if enabled:
		_apply_antialiasing()
	save_settings()
	if changed:
		antialiasing_changed.emit(antialiasing)


## The (msaa_3d, screen_space_aa) pair for a level.
static func aa_modes(level: int) -> Array:
	match level:
		AA_LOW:
			return [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA]
		AA_MEDIUM:
			return [Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_SMAA]
		AA_HIGH:
			return [Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_SMAA]
	return [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED]


func _apply_antialiasing() -> void:
	var vp := get_tree().root
	var modes := aa_modes(antialiasing)
	vp.msaa_3d = modes[0]
	vp.screen_space_aa = modes[1]


func set_fullscreen(on: bool) -> void:
	set_mode(MODE_FULLSCREEN if on else MODE_WINDOWED)


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


func _apply() -> void:
	_apply_antialiasing()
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
		damage_numbers = bool(cfg.get_value("combat_text", "damage_numbers", true))
		gold_popups = bool(cfg.get_value("combat_text", "gold_popups", true))
		brightness = clampf(float(cfg.get_value("display", "brightness", 1.0)), BRIGHTNESS_MIN, BRIGHTNESS_MAX)
		antialiasing = clampi(int(cfg.get_value("display", "antialiasing", AA_DEFAULT)), AA_OFF, AA_HIGH)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "mode", mode)
	cfg.set_value("display", "brightness", brightness)
	cfg.set_value("display", "antialiasing", antialiasing)
	cfg.set_value("combat_text", "damage_numbers", damage_numbers)
	cfg.set_value("combat_text", "gold_popups", gold_popups)
	cfg.save(SETTINGS_PATH)
