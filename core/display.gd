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
## A Settings > Camera option was switched (key, on).
signal camera_option_changed(key: String, on: bool)
signal portrait_place_changed(place: String)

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
## Settings (F10) > Camera: the extra camera controls, each switchable for
## testing. [key, checkbox text, tooltip, on by default]. Jump to alert and
## Smooth camera return start off (Ryan's call); the rest start on. Read with
## camera_option(key); core/camera_rig.gd, ui/ally_portraits.gd,
## ui/offscreen_arrows.gd and visuals/fx_director.gd check them.
const CAMERA_OPTIONS := [
	["ally_keys", "Ally Camera Keys", "Hold an ally camera key (Alt + 1-4 by default) to look at that ally; let go to look back.", true],
	["ally_portraits", "Ally Portraits", "Your allies' portraits, above the minimap or on a screen edge (Portrait Position). Hold left-click on one to look at that ally.", true],
	["alert_key", "Jump To Alert", "Hold the alert key (Backspace by default) to look at the newest alert: a team ping or an ally in trouble.", false],
	["smooth_return", "Smooth Camera Return", "After a teleport, respawn or long jump, or when you stop looking elsewhere, the camera glides back to your Voyager instead of snapping.", false],
	["offscreen_arrows", "Off-Screen Ally Arrows", "An arrow on the screen edge points to each ally in trouble (low health and taking damage) who is off screen.", true],
	["travel_preview", "Teleport Landing Preview", "While you channel a base teleport or Relay Transit, the camera shows where you will land.", true],
]

## Settings > Camera "Portrait Position" dropdown: where the ally portraits
## sit (ui/hud.gd places them, ui/ally_portraits.gd lays them out).
const PORTRAIT_PLACES := ["minimap", "left", "right"]
const PORTRAIT_PLACE_NAMES := ["Above Minimap", "Left Edge", "Right Edge"]

var mode := MODE_WINDOWED
## One of PORTRAIT_PLACES: a row above the minimap, or a column on the left
## or right edge of the screen.
var portrait_place := "minimap"
## Where settings load and save (tests point it at a scratch file).
var settings_path := SETTINGS_PATH
## Floating combat text (visuals/combat_text.gd): damage, heal and shield
## numbers, and the "+N gold" popup on your last hits. Both on by default;
## Settings (F10) > Combat text turns them off.
var damage_numbers := true
var gold_popups := true
var brightness := 1.0
var antialiasing := AA_DEFAULT
## Settings > Camera switches, key -> bool (see CAMERA_OPTIONS).
var camera_options := {}
## False on a headless server or in --headless tests (no window to change).
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	load_settings()
	if enabled:
		_apply.call_deferred()
		# NEW badges on engine tooltips (core/new_content.gd).
		NewContent.install(get_tree())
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


## True when the Settings > Camera option `key` is on (unknown keys: off).
func camera_option(key: String) -> bool:
	return bool(camera_options.get(key, false))


## Moves the ally portraits (one of PORTRAIT_PLACES) and saves it.
func set_portrait_place(place: String) -> void:
	if not place in PORTRAIT_PLACES:
		return
	var changed := place != portrait_place
	portrait_place = place
	save_settings()
	if changed:
		portrait_place_changed.emit(place)


## Switches a Settings > Camera option and saves it.
func set_camera_option(key: String, on: bool) -> void:
	if not camera_options.has(key):
		return
	camera_options[key] = on
	save_settings()
	camera_option_changed.emit(key, on)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	for row in CAMERA_OPTIONS:
		camera_options[row[0]] = row[3]
	portrait_place = "minimap"
	if cfg.load(settings_path) == OK:
		for row in CAMERA_OPTIONS:
			camera_options[row[0]] = bool(cfg.get_value("camera", row[0], row[3]))
		var place := str(cfg.get_value("camera", "portrait_place", "minimap"))
		portrait_place = place if place in PORTRAIT_PLACES else "minimap"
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
	for key in camera_options:
		cfg.set_value("camera", key, camera_options[key])
	cfg.set_value("camera", "portrait_place", portrait_place)
	cfg.save(settings_path)
