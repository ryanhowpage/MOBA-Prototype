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

signal shadows_enabled_changed(on: bool)
signal post_quality_changed(level: int)
signal ability_light_changed(on: bool)
signal map_atmosphere_changed(on: bool)
signal splash_motion_changed(on: bool)
signal mode_changed(mode: int)
## A switch of EFFECTS changed (key, on).
signal effect_changed(key: String, on: bool)
signal brightness_changed(value: float)
signal antialiasing_changed(level: int)
## A Settings > Camera option was switched (key, on).
signal camera_option_changed(key: String, on: bool)
signal portrait_place_changed(place: String)
## Settings > Video > Menu Background changed (MENU_BG_3D or MENU_BG_CLIPS).
signal menu_background_changed(choice: int)
## Settings > Gameplay > Minimap size, side or icons changed (ui/hud.gd
## re-lays the minimap, ui/minimap.gd redraws).
signal minimap_layout_changed
## Settings > Gameplay > Team Colors changed.
signal team_colors_changed
## The FPS and ping counter was switched on or off (ui/perf_counter.gd).
signal perf_counter_changed(on: bool)
## A setting was changed and saved.
signal settings_saved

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
const FPS_CAPS := [30, 60, 120, 144, 240, 0]
## UI Scale choices in percent; 0 is "Auto" (the default): scales the UI with
## the window height from a 1080p layout (1440p = 133%, 4K = 200%).
const UI_SCALE_AUTO := 0
const UI_SCALES := [UI_SCALE_AUTO, 90, 100, 115, 130, 150, 175, 200]
const SHADOW_NAMES := ["Off", "Low", "High"]
const SHADOW_HIGH := 2
## Settings > Video > Menu Background: the live 3D scene (ui/menu_scene_3d.gd,
## the default) or the older looping fight clips (ui/menu_key_art.gd), which
## cost less on slow graphics cards.
const MENU_BG_3D := 0
const MENU_BG_CLIPS := 1
const MENU_BG_NAMES := ["Live 3D Scene", "Fight Clips"]
## Settings (F10) > Post-Processing: Off, Low or High (visuals/post_fx.gd).
## Off runs no ambient occlusion and no outline pass; Low runs a fast
## half-size ambient occlusion and the ink outline pass; High the full
## ambient occlusion and the outline pass. Every level keeps the map's color
## grade, which costs nothing.
const POST_OFF := 0
const POST_LOW := 1
const POST_HIGH := 2
const POST_NAMES := ["Off", "Low", "High"]
## Settings > Controls > Casting, per ability key (core/player_controller.gd,
## core/cast_aim.gd): Quick casts the moment the key goes down, at the
## cursor; Quick With Indicator shows the ability's shape at the cursor while
## the key is held and casts when it is let go; Normal shows the shape on
## the first press and casts on a left-click (right-click, Esc or the same
## key again cancels).
const CAST_QUICK := 0
const CAST_INDICATOR := 1
const CAST_NORMAL := 2
const CAST_MODE_NAMES := ["Quick Cast", "Quick Cast With Indicator", "Normal Cast"]
const CAST_KEYS := ["Q", "W", "E", "R"]
## Settings > Gameplay > Minimap size (percent of the default) and side.
const MINIMAP_SCALE_MIN := 75
const MINIMAP_SCALE_MAX := 150
const MINIMAP_SIDES := ["right", "left"]
const MINIMAP_SIDE_NAMES := ["Bottom Right", "Bottom Left"]
## Settings > Gameplay > Camera > Edge Pan Speed: a multiplier on the
## unlocked camera's screen-edge and arrow-key pan speed.
const EDGE_PAN_MIN := 0.5
const EDGE_PAN_MAX := 2.5

var fps_cap := 0
var vsync := true
var render_scale := 100
var shadow_quality := SHADOW_HIGH
var post_quality := POST_HIGH
## Settings (F10) > Map Atmosphere: drifting dust, light shafts, water ripples,
## ambient creatures and the ambient sound bed on each map
## (visuals/map_atmosphere.gd), The Delta's turning roof fans
## (map/looks/delta.gd), brush that parts (visuals/brush_sway.gd), footprints
## in The Spire's snow (visuals/snow_prints.gd), and the yards and passing
## ships outside the bases (map/looks/base_life.gd). On by default; turning it
## off saves a little GPU time on slower cards.
var map_atmosphere := true
## Settings (F10) > Ability Light: abilities light up the ground around them
## (visuals/fx_lights.gd). On by default; off saves a little on slower cards.
var ability_light := true
## Settings (F10) > Animated Splash Art: splash pictures move in Voyager
## select, in the menus and on the loading screen (ui/splash_motion.gd). On by
## default, except on graphics built into the processor.
var splash_motion := true
## Settings (F10) > Map Detail: painted wear on every map's floors and walls
## (map/map_paint.gd) and the props along the walls. Off gives slower graphics
## cards the plain floors. On by default, except on graphics built into the
## processor (it adds 6% to 8% to a fight's graphics work).
var map_detail := true
var ui_scale := UI_SCALE_AUTO
## Settings > Video > FPS And Ping Counter (ui/perf_counter.gd).
var perf_counter := true
var menu_background := MENU_BG_3D
## The menu's camera flies from room to room as screens open (ui/menu_scene_3d.gd).
var menu_camera := true

## Settings (F10) > Camera: the extra camera controls, each switchable for
## testing. [key, checkbox text, tooltip, on by default]. Jump to alert and
## Smooth camera return start off (Ryan's call); the rest start on. Read with
## camera_option(key); core/camera_rig.gd, ui/ally_portraits.gd,
## ui/offscreen_arrows.gd, visuals/fx_director.gd and visuals/ult_impact.gd
## check them.
const CAMERA_OPTIONS := [
	["ally_keys", "Ally Camera Keys", "Hold an ally camera key (Alt + 1-4 by default) to look at that ally; let go to look back.", true],
	["ally_portraits", "Ally Portraits", "Your allies' portraits, above the minimap or on a screen edge (Portrait Position). Hold left-click on one to look at that ally.", true],
	["alert_key", "Jump To Alert", "Hold the alert key (Backspace by default) to look at the newest alert: a team ping or an ally in trouble.", false],
	["smooth_return", "Smooth Camera Return", "After a teleport, respawn or long jump, or when you stop looking elsewhere, the camera glides back to your Voyager instead of snapping.", false],
	["offscreen_arrows", "Off-Screen Ally Arrows", "An arrow on the screen edge points to each ally in trouble (low health and taking damage) who is off screen.", true],
	["travel_preview", "Teleport Landing Preview", "While you channel a base teleport or Relay Transit, the camera shows where you will land.", true],
	["screen_impact", "Screen Impact", "When your ultimate hits an enemy Voyager, the camera kicks lightly and the bodies hold still for a split second. Your aim and movement never change. Off also stops the small shakes of big strikes near you.", true],
]

## Settings > Camera "Portrait Position" dropdown: where the ally portraits
## sit (ui/hud.gd places them, ui/ally_portraits.gd lays them out).
const PORTRAIT_PLACES := ["minimap", "left", "right"]
const PORTRAIT_PLACE_NAMES := ["Above Minimap", "Left Edge", "Right Edge"]

## Settings (F10) > Video > Visual Effects: one switch per effect, all on by
## default: [key, checkbox text, tooltip]. Read with effect(key) where the
## effect starts its work, so that off costs nothing. What a player needs to
## read a fight (health, warnings, status signs) never depends on one. The
## last three also need Map Atmosphere (map_effect).
const EFFECTS := [
	["hit_reactions", "Hit Reactions", "Voyagers flinch when a solid hit lands and stagger when something heavy does."],
	["move_weight", "Movement Weight", "Voyagers lean into turns, push off, brake, and aim at their target while their legs keep running."],
	["loose_parts", "Moving Capes And Cables", "Capes, coats, straps, cables and antennas swing as a Voyager runs, turns and stops."],
	["status_bodies", "Ice And Fire On Voyagers", "Ice crusts over frozen Voyagers and flames rise off burning ones. Off, the signs over their heads still show both."],
	["floor_marks", "Floor Marks", "Big abilities leave scorch, cracks or frost on the floor for a few seconds."],
	["tower_damage", "Tower Damage", "Towers crack, burn and lean as they lose health. Off, their health bars still show it."],
	["lost_health", "Lost Health On Bars", "Health a Voyager just lost stays on the bar for a moment as a pale chunk."],
	["ready_glow", "Ability Ready Glow", "Abilities and spells light up when they come off cooldown, and your ultimate glows while it is ready."],
	["minion_looks", "Later Minion Looks", "Later waves wear heavier plating and carry bigger weapons. Changes from the next wave on. Super minions keep their own look."],
	["match_intro", "Match Intro", "The short flight over the map to your team at the start of a match. Any key or click skips it."],
	["minion_deaths", "Minion Deaths", "Heavy abilities throw minions, fire burns them to ash and ice shatters them. Off, they all collapse the same way."],
	["match_ending", "Match End Scene", "The short scene of the losing base coming down and the winning team. Off, the results open right away."],
	["select_entrances", "Lock-In Entrances", "Your Voyager steps in and strikes a pose when you lock in, or when you start a match with bots. Press Space or click to skip it there."],
	["voyager_materials", "Voyager Materials", "Cloth, leather, scratched metal and stains on Voyagers, in matches and close up in the menus. A match keeps what it began with."],
	["map_mood", "Changing Skies", "Each map's sky and light grow more tense late in a match and when a base is close to falling."],
	["brush_sway", "Parting Brush", "Brush opens round whoever walks through it. Needs Map Atmosphere."],
	["snow_prints", "Snow Footprints", "Footprints in The Spire's snow. Needs Map Atmosphere."],
	["base_life", "Base Crews And Ships", "Crews, cranes and passing ships outside the bases. Needs Map Atmosphere."],
	["full_motion", "Full-Rate Animation", "Minions, monsters and towers are animated on every frame. Off, on every other frame, which saves processor time. Voyagers always move on every frame."],
	["full_particles", "Full Particles", "Off, sparks, smoke and embers are half as many. Effects that are already showing keep theirs."],
]

## Settings (F10) > Video > Graphics Preset: one pick for everything that costs
## frames. Which preset is on is read from the settings themselves (preset()),
## so changing a single one shows as Custom. A preset never touches what is
## personal: window mode, FPS cap, VSync, brightness, UI scale, Screen Impact,
## Kill Banners. A new setting that costs frames gets a value in each.
const PRESET_LOW := 0
const PRESET_MEDIUM := 1
const PRESET_HIGH := 2
const PRESET_CUSTOM := 3
const PRESET_NAMES := ["Low", "Medium", "High", "Custom"]
## "off" lists the EFFECTS that are off; every other one is on. High is the
## game's full look and equals the defaults.
const PRESETS := [
	{"render_scale": 75, "antialiasing": AA_LOW, "shadow_quality": 0, "post_quality": POST_OFF,
		"menu_background": MENU_BG_CLIPS, "map_atmosphere": false, "map_detail": false,
		"ability_light": false, "splash_motion": false, "menu_camera": false,
		"off": ["hit_reactions", "move_weight", "loose_parts", "status_bodies", "floor_marks", "minion_deaths", "voyager_materials",
			"map_mood", "select_entrances", "brush_sway", "snow_prints", "base_life", "full_motion", "full_particles"]},
	{"render_scale": 100, "antialiasing": AA_LOW, "shadow_quality": 1, "post_quality": POST_LOW,
		"menu_background": MENU_BG_3D, "map_atmosphere": false, "map_detail": true,
		"ability_light": true, "splash_motion": true, "menu_camera": true,
		"off": ["move_weight", "loose_parts", "brush_sway", "snow_prints", "base_life", "full_motion", "full_particles"]},
	{"render_scale": 100, "antialiasing": AA_HIGH, "shadow_quality": SHADOW_HIGH, "post_quality": POST_HIGH,
		"menu_background": MENU_BG_3D, "map_atmosphere": true, "map_detail": true,
		"ability_light": true, "splash_motion": true, "menu_camera": true,
		"off": []},
]

var mode := MODE_WINDOWED
## The EFFECTS that are switched off, as a set of keys.
var effects_off := {}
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
## The edge-of-screen effect a Flagship skin plays on your kills (KillFlash).
var kill_effects := true
## The banner for multikills and team wipes (KillBanner).
var kill_banners := true
## Mark the recommended talent and relic in their pickers (core/recommended.gd).
var recommended_picks := true
## Friends' messages show in the match's chat (core/friend_messages.gd).
var friend_messages := true
var brightness := 1.0
var antialiasing := AA_DEFAULT
## Settings > Camera switches, key -> bool (see CAMERA_OPTIONS).
var camera_options := {}
## Settings > Controls > Casting: ability key -> CAST_QUICK / CAST_INDICATOR / CAST_NORMAL.
var cast_modes := {"Q": CAST_QUICK, "W": CAST_QUICK, "E": CAST_QUICK, "R": CAST_QUICK}
## Settings > Controls > Attack-Move On Key Press: the attack-move key acts at
## the cursor at once instead of waiting for a left-click.
var attack_move_on_press := false
## Settings > Gameplay > Minimap: size in percent, side (MINIMAP_SIDES) and
## Voyager portraits (instead of letter dots) on it.
var minimap_scale := 100
var minimap_side := "right"
var minimap_portraits := true
## Settings > Gameplay > Colorblind And Team Colors: one of TeamColors.IDS.
## TeamColors.current is the set in use, which follows between matches.
var team_colors := TeamColors.CLASSIC
## Settings > Gameplay > Camera > Edge Pan Speed (1.0 is the old speed).
var edge_pan_speed := 1.0
## False on a headless server or in --headless tests (no window to change).
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	load_settings()
	# Someone who played before and never changed a setting keeps the look they
	# know: the HUD writes its file in the first match.
	if enabled and not FileAccess.file_exists(settings_path) and not FileAccess.file_exists("user://hud.cfg"):
		set_preset(suggested_preset(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name(),
			OS.get_processor_name(), OS.get_processor_count()))
	if enabled:
		_apply.call_deferred()
		get_window().size_changed.connect(_apply_ui_scale)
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


func set_kill_effects(on: bool) -> void:
	kill_effects = on
	save_settings()


func set_kill_banners(on: bool) -> void:
	kill_banners = on
	save_settings()


## Turns the "+N gold" last-hit popup on or off and saves it (the coin
## sound still plays; the Interface volume sets it).
func set_gold_popups(on: bool) -> void:
	gold_popups = on
	save_settings()


## Turns the green Recommended tags on or off and saves it.
func set_recommended_picks(on: bool) -> void:
	recommended_picks = on
	save_settings()


## Shows friends' messages in the match's chat, or keeps them for later.
func set_friend_messages(on: bool) -> void:
	friend_messages = on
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


func set_fps_cap(value: int) -> void:
	if value not in FPS_CAPS:
		return
	fps_cap = value
	if enabled:
		Engine.max_fps = fps_cap
	save_settings()


func set_vsync(on: bool) -> void:
	vsync = on
	if enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)
	save_settings()


func set_render_scale(percent: int) -> void:
	render_scale = clampi(percent, 50, 100)
	if enabled:
		_apply_render_scale()
	save_settings()


## Below 100% the smaller picture is scaled up with FSR 1, which keeps edges
## sharp, instead of a plain stretch.
func _apply_render_scale() -> void:
	var w := get_window()
	w.scaling_3d_mode = scaling_mode(render_scale)
	w.scaling_3d_scale = render_scale / 100.0


## FSR 1 needs the Forward+ renderer; the others keep the plain stretch.
static func scaling_mode(percent: int) -> Viewport.Scaling3DMode:
	if percent < 100 and RenderingServer.get_current_rendering_method() == "forward_plus":
		return Viewport.SCALING_3D_MODE_FSR
	return Viewport.SCALING_3D_MODE_BILINEAR


func set_shadow_quality(level: int) -> void:
	shadow_quality = clampi(level, 0, SHADOW_HIGH)
	if enabled:
		_apply_shadow_quality()
	shadows_enabled_changed.emit(shadow_quality != 0)
	save_settings()


func set_menu_background(choice: int) -> void:
	menu_background = clampi(choice, MENU_BG_3D, MENU_BG_CLIPS)
	menu_background_changed.emit(menu_background)
	save_settings()


func set_menu_camera(on: bool) -> void:
	menu_camera = on
	save_settings()


## Picks the Post-Processing level, tells any open match and saves it.
func set_post_quality(level: int) -> void:
	level = clampi(level, POST_OFF, POST_HIGH)
	post_quality = level
	save_settings()
	post_quality_changed.emit(level)


## Ability key `key`'s cast mode (CAST_QUICK when unknown).
func cast_mode(key: String) -> int:
	return int(cast_modes.get(key, CAST_QUICK))


func set_cast_mode(key: String, m: int) -> void:
	if not key in CAST_KEYS:
		return
	cast_modes[key] = clampi(m, CAST_QUICK, CAST_NORMAL)
	save_settings()


func set_attack_move_on_press(on: bool) -> void:
	attack_move_on_press = on
	save_settings()


func set_minimap_scale(percent: int) -> void:
	minimap_scale = clampi(percent, MINIMAP_SCALE_MIN, MINIMAP_SCALE_MAX)
	save_settings()
	minimap_layout_changed.emit()


func set_minimap_side(side: String) -> void:
	if not side in MINIMAP_SIDES:
		return
	minimap_side = side
	save_settings()
	minimap_layout_changed.emit()


func set_minimap_portraits(on: bool) -> void:
	minimap_portraits = on
	save_settings()
	minimap_layout_changed.emit()


## Picks the team color set and saves it. In a match it waits for the next one
## (see team_colors_waiting).
func set_team_colors(id: String) -> void:
	if not id in TeamColors.IDS:
		return
	team_colors = id
	save_settings()
	if Game.units.is_empty():
		apply_team_colors()
	team_colors_changed.emit()


## Puts the picked set in use. Game.reset() calls it before a world is built.
func apply_team_colors() -> void:
	if not OS.has_feature("dedicated_server"):
		TeamColors.use(team_colors)


## True while the match on screen still shows the set picked before it.
func team_colors_waiting() -> bool:
	return team_colors != TeamColors.current


func set_edge_pan_speed(v: float) -> void:
	edge_pan_speed = clampf(v, EDGE_PAN_MIN, EDGE_PAN_MAX)
	save_settings()


func set_perf_counter(on: bool) -> void:
	perf_counter = on
	save_settings()
	perf_counter_changed.emit(on)


func set_map_atmosphere(on: bool) -> void:
	map_atmosphere = on
	map_atmosphere_changed.emit(on)
	save_settings()


func set_map_detail(on: bool) -> void:
	map_detail = on
	MapPaint.show_detail(on)
	save_settings()


func set_splash_motion(on: bool) -> void:
	splash_motion = on
	splash_motion_changed.emit(on)
	save_settings()


func set_ability_light(on: bool) -> void:
	ability_light = on
	ability_light_changed.emit(on)
	save_settings()


func _apply_shadow_quality() -> void:
	var quality := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if shadow_quality == SHADOW_HIGH else RenderingServer.SHADOW_QUALITY_HARD
	RenderingServer.directional_soft_shadow_filter_set_quality(quality)


func set_ui_scale(percent: int) -> void:
	if percent not in UI_SCALES:
		return
	ui_scale = percent
	if enabled:
		_apply_ui_scale()
	save_settings()


## The UI scale factor in use: the picked percent, or for Auto the window
## height over 1080 in 5% steps, between 100% and 200%.
func ui_scale_factor() -> float:
	if ui_scale != UI_SCALE_AUTO:
		return ui_scale / 100.0
	return auto_ui_scale_factor()


## What Auto would pick for the current window, whatever is picked now.
func auto_ui_scale_factor() -> float:
	var h := 1080
	if enabled:
		h = get_window().size.y
	return clampf(snappedf(h / 1080.0, 0.05), 1.0, 2.0)


func _apply_ui_scale() -> void:
	var f := ui_scale_factor()
	if not is_equal_approx(get_window().content_scale_factor, f):
		get_window().content_scale_factor = f


func set_fullscreen(on: bool) -> void:
	set_mode(MODE_FULLSCREEN if on else MODE_WINDOWED)


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


func _apply() -> void:
	_apply_antialiasing()
	_apply_shadow_quality()
	Engine.max_fps = fps_cap
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	_apply_render_scale()
	_apply_ui_scale()
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if mode == MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## Caught in _input so it works while a text box has focus, and marked
## handled so Alt+Enter doesn't also press Enter (start match, send, join).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen", false, true):
		SpeedTest.stop()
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


## True when the effect `key` of EFFECTS is on.
func effect(key: String) -> bool:
	return not effects_off.has(key)


## The same for an effect that is part of the map's atmosphere.
func map_effect(key: String) -> bool:
	return map_atmosphere and not effects_off.has(key)


## Switches an effect of EFFECTS and saves it.
func set_effect(key: String, on: bool) -> void:
	if on == effect(key) or not EFFECTS.any(func(row: Array) -> bool: return row[0] == key):
		return
	if on:
		effects_off.erase(key)
	else:
		effects_off[key] = true
	save_settings()
	effect_changed.emit(key, on)


## Everything under Settings > Video > Visual Effects at once.
func set_all_effects(on: bool) -> void:
	_hold_save = true
	for row in EFFECTS:
		set_effect(row[0], on)
	set_map_atmosphere(on)
	set_map_detail(on)
	set_ability_light(on)
	set_splash_motion(on)
	set_menu_camera(on)
	set_kill_banners(on)
	set_camera_option("screen_impact", on)
	_hold_save = false
	save_settings()


## Switches everything a preset covers and saves it. Custom changes nothing.
func set_preset(level: int) -> void:
	if level < PRESET_LOW or level > PRESET_HIGH:
		return
	var p: Dictionary = PRESETS[level]
	_hold_save = true
	set_render_scale(p.render_scale)
	set_antialiasing(p.antialiasing)
	set_shadow_quality(p.shadow_quality)
	set_post_quality(p.post_quality)
	if menu_background != p.menu_background:
		set_menu_background(p.menu_background)
	set_map_atmosphere(p.map_atmosphere)
	set_map_detail(p.map_detail)
	set_ability_light(p.ability_light)
	set_splash_motion(p.splash_motion)
	set_menu_camera(p.menu_camera)
	for row in EFFECTS:
		set_effect(row[0], not row[0] in p.off)
	_hold_save = false
	save_settings()


## The preset the settings match now, or PRESET_CUSTOM.
func preset() -> int:
	for level in PRESETS.size():
		var p: Dictionary = PRESETS[level]
		if p.keys().all(func(k: String) -> bool: return k == "off" or get(k) == p[k]) \
				and EFFECTS.all(func(row: Array) -> bool: return effect(row[0]) != (row[0] in p.off)):
			return level
	return PRESET_CUSTOM


## The preset for a computer, from what it says about itself: the lower of what
## its graphics card and its processor can carry. Names nobody listed count as
## new, and get High. Used once, when the game starts without saved settings.
static func suggested_preset(gpu_type: int, gpu: String, cpu: String, threads: int) -> int:
	# A software renderer is a test or a picture tool, which want the full look.
	# OpenGL doesn't say what type a card is, so its name has to tell.
	if gpu_type == RenderingDevice.DEVICE_TYPE_CPU or gpu.to_lower().contains("llvmpipe"):
		return PRESET_HIGH
	return mini(_gpu_preset(gpu_type, gpu.to_lower()), _cpu_preset(cpu.to_lower(), threads))


static func _gpu_preset(type: int, gpu: String) -> int:
	if type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return PRESET_LOW
	# Graphics built into the processor, when the type doesn't say so.
	if gpu.contains("intel") and not gpu.contains("arc") or gpu.contains("radeon(tm) graphics") \
			or _model(gpu, "\\bradeon (?:vega )?(\\d{1,3})m? graphics") > 0:
		return PRESET_LOW
	if _model(gpu, "\\b(\\d{3})mx?\\b") > 0 or _model(gpu, "\\b(?:gt|mx) ?(\\d+)") > 0 or _model(gpu, "\\b(?:hd|r[579]) ?(\\d+)") > 0:
		return PRESET_LOW
	var gtx := _model(gpu, "\\bgtx ?(\\d+)")
	if gtx > 0:
		return PRESET_LOW if gtx < 970 or gtx == 1050 else PRESET_MEDIUM
	var rtx := _model(gpu, "\\brtx ?(\\d{4})\\b")
	if rtx > 0:
		return PRESET_MEDIUM if rtx < 3000 or rtx == 3050 else PRESET_HIGH
	if gpu.contains("rx vega"):
		return PRESET_MEDIUM
	var rx := _model(gpu, "\\brx ?(\\d+)")
	if rx > 0:
		if rx < 1000:
			return PRESET_LOW if rx % 100 < 70 and rx != 590 else PRESET_MEDIUM
		return PRESET_MEDIUM if rx < 6600 else PRESET_HIGH
	return PRESET_HIGH


static func _cpu_preset(cpu: String, threads: int) -> int:
	if threads <= 4 or cpu.contains("amd fx"):
		return PRESET_LOW
	var ryzen := _model(cpu, "\\bryzen \\d (?:pro )?(\\d{4})")
	if ryzen > 0:
		return PRESET_MEDIUM if ryzen < 5000 else PRESET_HIGH
	var core := _model(cpu, "\\bi[3579]-(\\d{3,5})")
	if core > 0:
		# i7-9700K is the 9th generation, i5-12400 the 12th, i7-1165G7 the 11th.
		var generation := core / 1000
		if core < 1000:
			generation = 1
		elif core < 2000:
			generation = core / 100
		if generation <= 5:
			return PRESET_LOW
		return PRESET_MEDIUM if generation <= 10 else PRESET_HIGH
	return PRESET_HIGH


## The first number `pattern` finds in `text`, or 0.
static func _model(text: String, pattern: String) -> int:
	var hit := RegEx.create_from_string(pattern).search(text)
	return hit.get_string(1).to_int() if hit != null else 0


## Read each setting independently so one malformed entry cannot stop loading.
static func setting(cfg: ConfigFile, section: String, key: String, fallback: Variant) -> Variant:
	var value = cfg.get_value(section, key, fallback)
	if fallback is float or fallback is int:
		return value if (value is int or value is float) and is_finite(float(value)) else fallback
	return value if typeof(value) == typeof(fallback) else fallback


func load_settings() -> void:
	var cfg := ConfigFile.new()
	for row in CAMERA_OPTIONS:
		camera_options[row[0]] = row[3]
	portrait_place = "minimap"
	for k in CAST_KEYS:
		cast_modes[k] = CAST_QUICK
	attack_move_on_press = false
	minimap_scale = 100
	minimap_side = "right"
	minimap_portraits = true
	recommended_picks = true
	friend_messages = true
	edge_pan_speed = 1.0
	team_colors = TeamColors.CLASSIC
	var loaded := cfg.load(settings_path) == OK
	fps_cap = int(setting(cfg, "display", "fps_cap", 0))
	if fps_cap not in FPS_CAPS:
		fps_cap = 0
	vsync = bool(setting(cfg, "display", "vsync", true))
	render_scale = clampi(int(setting(cfg, "display", "render_scale", 100)), 50, 100)
	shadow_quality = clampi(int(setting(cfg, "display", "shadow_quality", SHADOW_HIGH)), 0, SHADOW_HIGH)
	# Before Post-Processing there was only an Ambient Occlusion checkbox:
	# off becomes Off, on becomes High.
	var old_ao := bool(setting(cfg, "display", "ambient_occlusion", true))
	post_quality = clampi(int(setting(cfg, "display", "post_quality", POST_HIGH if old_ao else POST_OFF)), POST_OFF, POST_HIGH)
	menu_background = clampi(int(setting(cfg, "display", "menu_background", MENU_BG_3D)), MENU_BG_3D, MENU_BG_CLIPS)
	map_atmosphere = bool(setting(cfg, "display", "map_atmosphere", true))
	ability_light = bool(setting(cfg, "display", "ability_light", true))
	menu_camera = bool(setting(cfg, "display", "menu_camera", true))
	splash_motion = bool(setting(cfg, "display", "splash_motion",
		RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU))
	map_detail = bool(setting(cfg, "display", "map_detail",
		RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU))
	MapPaint.show_detail(map_detail)
	effects_off.clear()
	for row in EFFECTS:
		if not bool(setting(cfg, "effects", row[0], true)):
			effects_off[row[0]] = true
	perf_counter = bool(setting(cfg, "display", "perf_counter", true))
	# "ui_scale_pick" replaced "ui_scale" when Auto became the default: an old
	# 100% (the old default) becomes Auto, any other old pick is kept.
	var old_scale := int(setting(cfg, "display", "ui_scale", 100))
	ui_scale = int(setting(cfg, "display", "ui_scale_pick", UI_SCALE_AUTO if old_scale == 100 else old_scale))
	if ui_scale not in UI_SCALES:
		ui_scale = UI_SCALE_AUTO
	if loaded:
		for row in CAMERA_OPTIONS:
			camera_options[row[0]] = bool(setting(cfg, "camera", row[0], row[3]))
		var place := str(setting(cfg, "camera", "portrait_place", "minimap"))
		portrait_place = place if place in PORTRAIT_PLACES else "minimap"
		mode = clampi(int(setting(cfg, "display", "mode", MODE_WINDOWED)), MODE_WINDOWED, MODE_FULLSCREEN)
		damage_numbers = bool(setting(cfg, "combat_text", "damage_numbers", true))
		gold_popups = bool(setting(cfg, "combat_text", "gold_popups", true))
		kill_effects = bool(setting(cfg, "combat_text", "kill_effects", true))
		kill_banners = bool(setting(cfg, "combat_text", "kill_banners", true))
		recommended_picks = bool(setting(cfg, "help", "recommended_picks", true))
		friend_messages = bool(setting(cfg, "social", "friend_messages", true))
		brightness = clampf(float(setting(cfg, "display", "brightness", 1.0)), BRIGHTNESS_MIN, BRIGHTNESS_MAX)
		antialiasing = clampi(int(setting(cfg, "display", "antialiasing", AA_DEFAULT)), AA_OFF, AA_HIGH)
		for k in CAST_KEYS:
			cast_modes[k] = clampi(int(setting(cfg, "controls", "cast_" + k.to_lower(), CAST_QUICK)), CAST_QUICK, CAST_NORMAL)
		attack_move_on_press = bool(setting(cfg, "controls", "attack_move_on_press", false))
		minimap_scale = clampi(int(setting(cfg, "minimap", "scale", 100)), MINIMAP_SCALE_MIN, MINIMAP_SCALE_MAX)
		var side := str(setting(cfg, "minimap", "side", "right"))
		minimap_side = side if side in MINIMAP_SIDES else "right"
		minimap_portraits = bool(setting(cfg, "minimap", "portraits", true))
		var colors := str(setting(cfg, "team_colors", "set", TeamColors.CLASSIC))
		team_colors = colors if colors in TeamColors.IDS else TeamColors.CLASSIC
		edge_pan_speed = clampf(float(setting(cfg, "camera", "edge_pan_speed", 1.0)), EDGE_PAN_MIN, EDGE_PAN_MAX)
	if Game.units.is_empty():
		apply_team_colors()
	team_colors_changed.emit()


## True while many settings change at once, which are then saved together.
var _hold_save := false
## True while the speed test (core/speed_test.gd) tries settings: none of them
## is saved, and the player's own come back afterwards.
var trying := false


func save_settings() -> void:
	if _hold_save or trying:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fps_cap", fps_cap)
	cfg.set_value("display", "vsync", vsync)
	cfg.set_value("display", "render_scale", render_scale)
	cfg.set_value("display", "shadow_quality", shadow_quality)
	cfg.set_value("display", "post_quality", post_quality)
	cfg.set_value("display", "menu_background", menu_background)
	cfg.set_value("display", "map_atmosphere", map_atmosphere)
	cfg.set_value("display", "ability_light", ability_light)
	cfg.set_value("display", "menu_camera", menu_camera)
	cfg.set_value("display", "splash_motion", splash_motion)
	cfg.set_value("display", "map_detail", map_detail)
	cfg.set_value("display", "perf_counter", perf_counter)
	cfg.set_value("display", "ui_scale_pick", ui_scale)
	cfg.set_value("display", "mode", mode)
	cfg.set_value("display", "brightness", brightness)
	cfg.set_value("display", "antialiasing", antialiasing)
	for row in EFFECTS:
		cfg.set_value("effects", row[0], effect(row[0]))
	cfg.set_value("combat_text", "damage_numbers", damage_numbers)
	cfg.set_value("combat_text", "gold_popups", gold_popups)
	cfg.set_value("combat_text", "kill_effects", kill_effects)
	cfg.set_value("combat_text", "kill_banners", kill_banners)
	cfg.set_value("help", "recommended_picks", recommended_picks)
	cfg.set_value("social", "friend_messages", friend_messages)
	for key in camera_options:
		cfg.set_value("camera", key, camera_options[key])
	cfg.set_value("camera", "portrait_place", portrait_place)
	cfg.set_value("camera", "edge_pan_speed", edge_pan_speed)
	for k in CAST_KEYS:
		cfg.set_value("controls", "cast_" + k.to_lower(), cast_mode(k))
	cfg.set_value("controls", "attack_move_on_press", attack_move_on_press)
	cfg.set_value("minimap", "scale", minimap_scale)
	cfg.set_value("minimap", "side", minimap_side)
	cfg.set_value("minimap", "portraits", minimap_portraits)
	cfg.set_value("team_colors", "set", team_colors)
	cfg.save(settings_path)
	settings_saved.emit()
