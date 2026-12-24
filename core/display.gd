extends Node
## Window mode: windowed or fullscreen (borderless, the size of the screen),
## and the in-match brightness. Autoloaded as "Display".
##
## F11 or Alt+Enter (the toggle_fullscreen action) switches between the two on
## every screen, and the Display row of the Settings panel (F10,
## ui/audio_settings.gd) picks one. The choice is saved to
## user://display_settings.cfg and applied when the game starts. Pure
## presentation: nothing here touches the simulation, and a headless server
## skips it.

signal mode_changed(mode: int)
signal brightness_changed(value: float)
signal shadows_enabled_changed(on: bool)
signal post_quality_changed(level: int)
signal map_atmosphere_changed(on: bool)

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
const SHADOW_NAMES := ["Off", "Low", "High"]
const SHADOW_HIGH := 2
## Settings (F10) > Post-Processing: Off, Low or High (visuals/post_fx.gd).
## Off runs no ambient occlusion and no outline pass; Low runs a fast
## half-size ambient occlusion and the ink outline pass; High the full
## ambient occlusion and the outline pass. Every level keeps the map's color
## grade, which costs nothing.
const POST_OFF := 0
const POST_LOW := 1
const POST_HIGH := 2
const POST_NAMES := ["Off", "Low", "High"]

var mode := MODE_WINDOWED
var brightness := 1.0
var render_scale := 100
var shadow_quality := SHADOW_HIGH
var post_quality := POST_HIGH
## Settings (F10) > Map Atmosphere: drifting dust, light shafts, water ripples,
## ambient creatures and the ambient sound bed on each map
## (visuals/map_atmosphere.gd). On by
## default; turning it off saves a little GPU time on slower cards.
var map_atmosphere := true
var antialiasing := AA_DEFAULT
## False on a headless server or in --headless tests (no window to change).
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	load_settings()
	if enabled:
		_apply.call_deferred()
		_apply_antialiasing()
		_apply_shadow_quality()
		get_window().scaling_3d_scale = render_scale / 100.0
		# NEW badges on engine tooltips (core/new_content.gd).
		NewContent.install(get_tree())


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
	antialiasing = level
	if enabled:
		_apply_antialiasing()
	save_settings()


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


## How sharp the 3D picture is drawn, in percent of the window (50 to 100).
func set_render_scale(percent: int) -> void:
	render_scale = clampi(percent, 50, 100)
	if enabled:
		get_window().scaling_3d_scale = render_scale / 100.0
	save_settings()


func set_shadow_quality(level: int) -> void:
	shadow_quality = clampi(level, 0, SHADOW_HIGH)
	if enabled:
		_apply_shadow_quality()
	shadows_enabled_changed.emit(shadow_quality != 0)
	save_settings()


func _apply_shadow_quality() -> void:
	var quality := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if shadow_quality == SHADOW_HIGH else RenderingServer.SHADOW_QUALITY_HARD
	RenderingServer.directional_soft_shadow_filter_set_quality(quality)


## Picks the Post-Processing level, tells any open match and saves it.
func set_post_quality(level: int) -> void:
	post_quality = clampi(level, POST_OFF, POST_HIGH)
	save_settings()
	post_quality_changed.emit(post_quality)


## Dust, light shafts, ripples and creatures (visuals/map_atmosphere.gd).
func set_map_atmosphere(on: bool) -> void:
	map_atmosphere = on
	map_atmosphere_changed.emit(on)
	save_settings()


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
		brightness = clampf(float(cfg.get_value("display", "brightness", 1.0)), BRIGHTNESS_MIN, BRIGHTNESS_MAX)
		render_scale = clampi(int(cfg.get_value("display", "render_scale", 100)), 50, 100)
		shadow_quality = clampi(int(cfg.get_value("display", "shadow_quality", SHADOW_HIGH)), 0, SHADOW_HIGH)
		post_quality = clampi(int(cfg.get_value("display", "post_quality", POST_HIGH)), POST_OFF, POST_HIGH)
		map_atmosphere = bool(cfg.get_value("display", "map_atmosphere", true))
		antialiasing = clampi(int(cfg.get_value("display", "antialiasing", AA_DEFAULT)), AA_OFF, AA_HIGH)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	# Keeps whatever else is in the file (newer builds save more there).
	cfg.load(SETTINGS_PATH)
	cfg.set_value("display", "mode", mode)
	cfg.set_value("display", "brightness", brightness)
	cfg.set_value("display", "render_scale", render_scale)
	cfg.set_value("display", "shadow_quality", shadow_quality)
	cfg.set_value("display", "post_quality", post_quality)
	cfg.set_value("display", "map_atmosphere", map_atmosphere)
	cfg.set_value("display", "antialiasing", antialiasing)
	cfg.save(SETTINGS_PATH)
