class_name AudioSettings
extends CanvasLayer
## Settings for the client. Esc opens it in a match (the HUD's Menu button
## too), the main menu has a Settings button, and F10 still toggles it. The match actions stay below the tabs while each page scrolls.
const LEAVE_GROUP := "match_leave"

const LABELS := {"Master": "Master", "SFX": "Effects", "UI": "Interface", "Music": "Music"}

## The viewport delivers unhandled input in reverse tree order. Put this
## receiver above the active scene so GUI controls get first use of events
## and the match never receives the remainder.
class ModalInput extends Node:
	var settings: AudioSettings

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu") or Keybinds.pressed(event, "audio_settings"):
			get_viewport().set_input_as_handled()
			settings.set_open(false)

	func _unhandled_input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()


var _modal: ModalInput
var _dim: ColorRect
var _panel: PanelContainer
var _sliders := {}
var _slider_readouts := {}
var _display_mode: OptionButton
var _brightness: HSlider
var _antialiasing: OptionButton
var _tabs: TabContainer
## Calls that put each control back in step with its saved setting when the
## panel opens. The panel is built before Display loads the saved settings
## (Audio autoloads first), so controls built from Display must refresh here.
var _refreshers: Array[Callable] = []
var _fps: OptionButton
var _vsync: CheckBox
var _post_quality: OptionButton
var _preset: OptionButton
var _render_scale: HSlider
var _shadows: OptionButton
var _ui_scale: OptionButton
## Controls tab: every key binding by group, read-only (Edit Key Bindings
## opens ui/keybind_menu.gd to change them).
var _key_summary: GridContainer
var _key_summary_version := -1
## Quit To Desktop: in a match only (the main menu has its own Quit).
var _quit: Button
var _resume: Button
var _match_row: HBoxContainer
var _leave_match: Button
## Match row: start a surrender vote (or vote yes), when the scene allows it.
var _surrender: Button
## Second match row: the clickable versions of the old F keys. Each button
## shows only where it does something; the keys still work and can be rebound.
var _tools_row: HBoxContainer
var _change_voyager: Button
var _pause: Button
var _controls: Button
var _send_note: Button
## Settings > Camera switches, key -> CheckBox.
var _camera_boxes := {}
## Settings > Camera "Portrait Position" dropdown (Display.PORTRAIT_PLACES).
var _portrait_place: OptionButton
var _account_box: CheckBox
var _account_line: Label
## Space kept free above and below the panel, in pixels.
const SCREEN_MARGIN := 16.0
const PANEL_SIZE := Vector2(720, 680)
## Every setting has the same label column and row height.
const LABEL_WIDTH := 190.0
const ROW_HEIGHT := 34.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.5)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.hide()
	add_child(_dim)
	_panel = PanelContainer.new()
	var panel_box := DarkRelay.window_style()
	panel_box.bg_color = Color(DarkRelay.UI_BG, 0.98)
	_panel.add_theme_stylebox_override("panel", panel_box)
	_panel.set_anchors_preset(Control.PRESET_CENTER)

	add_child(_panel)
	get_viewport().size_changed.connect(func() -> void:
		if _panel.visible:
			_refresh_auto_scale_label()
			_fit())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_5)
	margin.add_child(box)
	_panel.add_child(margin)

	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_override("font", DarkRelay.display_font())
	title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	box.add_child(title)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	var video := _page("Video")
	var audio := _page("Audio")
	var gameplay := _page("Gameplay")
	var controls := _page("Controls")

	video.add_child(_heading("Display"))
	_display_mode = _picker(video, "Window Mode", Display.MODE_NAMES, Display.mode, Display.set_mode)
	var update_hint := func() -> void:
		_display_mode.tooltip_text = "Switch between windowed and fullscreen. Keys: %s" % Keybinds.labels("toggle_fullscreen")
	update_hint.call()
	_display_mode.mouse_entered.connect(update_hint)
	_display_mode.focus_entered.connect(update_hint)
	Display.mode_changed.connect(_display_mode.select)
	var fps_names := []
	for value in Display.FPS_CAPS:
		fps_names.append("Unlimited" if value == 0 else str(value))
	_fps = _picker(video, "FPS Cap", fps_names, Display.FPS_CAPS.find(Display.fps_cap),
		func(i: int): Display.set_fps_cap(Display.FPS_CAPS[i]))
	_vsync = CheckBox.new()
	_vsync.text = "VSync"
	_vsync.set_pressed_no_signal(Display.vsync)
	_vsync.toggled.connect(Display.set_vsync)
	_toggle_row(video, _vsync)
	var scale_names := []
	for value in Display.UI_SCALES:
		scale_names.append("Auto (%d%%)" % roundi(Display.auto_ui_scale_factor() * 100.0) if value == Display.UI_SCALE_AUTO else "%d%%" % value)
	_ui_scale = _picker(video, "UI Scale", scale_names, Display.UI_SCALES.find(Display.ui_scale),
		func(i: int) -> void:
			Display.set_ui_scale(Display.UI_SCALES[i])
			_refresh_auto_scale_label())
	var counter := CheckBox.new()
	counter.text = "FPS And Ping Counter"
	counter.set_pressed_no_signal(Display.perf_counter)
	counter.toggled.connect(Display.set_perf_counter)
	Display.perf_counter_changed.connect(counter.set_pressed_no_signal)
	var counter_hint := func() -> void:
		counter.tooltip_text = "A small, faint line in the bottom corner that the minimap isn't in. The ping shows in online matches. Key: %s" % Keybinds.labels("toggle_perf_counter")
	counter_hint.call()
	counter.mouse_entered.connect(counter_hint)
	_toggle_row(video, counter)
	# Same label column as the rows above, so the two sliders line up.
	var bright_row := _labeled_row(video, "Brightness")
	_brightness = HSlider.new()
	_brightness.min_value = Display.BRIGHTNESS_MIN
	_brightness.max_value = Display.BRIGHTNESS_MAX
	_brightness.step = 0.05
	_brightness.value = Display.brightness
	_brightness.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brightness.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_brightness.tooltip_text = NewContent.tag_feature("How bright the match looks. The middle mark (100%) is the default; menus and the HUD don't change.", "brightness")
	bright_row.add_child(_brightness)
	var bright_value := Label.new()
	bright_value.custom_minimum_size = Vector2(48, 0)
	bright_value.text = "%d%%" % roundi(Display.brightness * 100.0)
	bright_row.add_child(bright_value)
	_brightness.value_changed.connect(func(v: float) -> void:
		Display.set_brightness(v)
		bright_value.text = "%d%%" % roundi(v * 100.0))
	var menu_background := _picker(video, "Menu Background", Display.MENU_BG_NAMES, Display.menu_background, Display.set_menu_background)
	menu_background.tooltip_text = "The main menu's background: a live 3D scene with a featured Voyager, or looping fight clips (lighter on slower graphics cards)."
	video.add_child(_heading("Graphics"))
	_preset = _picker(video, "Graphics Preset", Display.PRESET_NAMES, Display.preset(), func(level: int) -> void:
		Display.set_preset(level)
		for r in _refreshers:
			r.call())
	_preset.name = "GraphicsPreset"
	_preset.set_item_disabled(Display.PRESET_CUSTOM, true)
	_preset.tooltip_text = NewContent.tag_feature("Sets everything in this section and the Visual Effects below at once. Low is for laptops and older computers, Medium for computers a few years old, High is the full look.\nIt shows Custom once you change a setting yourself. The first time the game starts, it picks one for your computer.", "graphics_preset")
	Display.settings_saved.connect(_show_preset)
	_refreshers.append(_show_preset)
	var scale_row := _labeled_row(video, "3D Render Scale")
	_render_scale = HSlider.new()
	_render_scale.min_value = 50
	_render_scale.max_value = 100
	_render_scale.step = 1
	_render_scale.value = Display.render_scale
	_render_scale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_render_scale.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scale_row.add_child(_render_scale)
	var percent := Label.new()
	percent.custom_minimum_size.x = 48
	percent.text = "%d%%" % Display.render_scale
	scale_row.add_child(percent)
	_render_scale.value_changed.connect(func(v: float):
		Display.set_render_scale(roundi(v))
		percent.text = "%d%%" % roundi(v))
	_antialiasing = _picker(video, "Antialiasing", Display.AA_NAMES, Display.antialiasing, Display.set_antialiasing)
	_antialiasing.tooltip_text = NewContent.tag_feature("Smooths jagged edges on the map, Voyagers and effects.", "antialiasing")
	_shadows = _picker(video, "Shadow Quality", Display.SHADOW_NAMES, Display.shadow_quality, Display.set_shadow_quality)
	_post_quality = _picker(video, "Post-Processing", Display.POST_NAMES, Display.post_quality, Display.set_post_quality)
	_post_quality.tooltip_text = "Soft contact shadows (ambient occlusion) where Voyagers, walls and props meet the ground, and a clean dark outline round everything that stands up. Low uses faster shadows; Off turns both off for more frames on slower graphics cards. Each map's color grade stays on at every level."
	_add_effect_rows(video)
	video.add_child(_heading("Cursor"))
	_add_cursor_rows(video)
	video.add_child(_heading("Troubleshooting"))
	# Slow-frame log (core/frame_log.gd): on by default in DEV, off in LIVE.
	var frame_log := CheckBox.new()
	frame_log.text = "Log Slow Frames"
	frame_log.tooltip_text = "Writes every frame over %d ms, and a once-a-minute FPS summary, to a file in the game's\nfolder (frame_logs), so hitches can be traced. On by default in the DEV client." % int(FrameLog.SLOW_MS)
	frame_log.set_pressed_no_signal(FrameLog.active)
	frame_log.toggled.connect(FrameLog.set_enabled)
	_refreshers.append(func() -> void:
		_display_mode.select(Display.mode)
		_fps.select(Display.FPS_CAPS.find(Display.fps_cap))
		_vsync.set_pressed_no_signal(Display.vsync)
		_ui_scale.select(Display.UI_SCALES.find(Display.ui_scale))
		_brightness.set_value_no_signal(Display.brightness)
		menu_background.select(Display.menu_background)
		_render_scale.set_value_no_signal(Display.render_scale)
		_antialiasing.select(Display.antialiasing)
		_shadows.select(Display.shadow_quality)
		_post_quality.select(Display.post_quality)
		bright_value.text = "%d%%" % roundi(Display.brightness * 100.0)
		percent.text = "%d%%" % Display.render_scale
		counter.set_pressed_no_signal(Display.perf_counter)
		frame_log.set_pressed_no_signal(FrameLog.active))
	_toggle_row(video, frame_log)
	# What holds the frame rate back on this computer (core/speed_test.gd).
	var speed := Button.new()
	speed.name = "SpeedTest"
	speed.text = "Run Speed Test"
	speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed.custom_minimum_size.y = DarkRelay.H_MD
	speed.pressed.connect(func() -> void:
		set_open(false)
		SpeedTest.run(get_tree()))
	_labeled_row(video, "Speed Test").add_child(speed)
	_refreshers.append(func() -> void:
		speed.disabled = not SpeedTest.possible(get_tree())
		speed.tooltip_text = "Open this in a match to run it." if speed.disabled else \
			"Takes about 40 seconds. Tries one graphics setting after another and shows what holds your FPS back. The screen flickers and the\ninterface goes away for a moment, so stand somewhere safe. Your settings come back afterwards, and you can copy the result.")

	gameplay.add_child(_heading("New Players"))
	var help_grid := _check_grid(gameplay)
	var plan := CheckBox.new()
	plan.name = "FirstMatchesPlan"
	plan.text = "First Matches Plan"
	plan.tooltip_text = NewContent.tag_feature("Four matches against bots that show a few new things at a time and set the rest for you. Turning it on starts at match 1.\nThe next Voyager select uses the change.", "first_matches")
	plan.set_pressed_no_signal(FirstMatches.stage() > 0)
	plan.toggled.connect(func(on: bool) -> void:
		FirstMatches.set_on(on)
		get_tree().call_group("first_matches_menu", "_fill_play_box"))
	help_grid.add_child(plan)
	var marks := CheckBox.new()
	marks.name = "RecommendedPicks"
	marks.text = "Show Recommended Picks"
	marks.tooltip_text = NewContent.tag_feature("Marks the recommended talent and relic in green when you choose one, with a line on what the choice does.", "recommended_picks")
	marks.set_pressed_no_signal(Display.recommended_picks)
	marks.toggled.connect(Display.set_recommended_picks)
	help_grid.add_child(marks)
	_refreshers.append(func() -> void:
		plan.set_pressed_no_signal(FirstMatches.stage() > 0)
		marks.set_pressed_no_signal(Display.recommended_picks))

	gameplay.add_child(_heading("Friends"))
	var friends := CheckBox.new()
	friends.text = "Friends' Messages In Matches"
	friends.tooltip_text = NewContent.tag_feature("Shows what friends write to you in the match's chat, where you can answer.\nOff, it waits until your match is over. In official matches it always waits.", "friend_messages")
	friends.set_pressed_no_signal(Display.friend_messages)
	friends.toggled.connect(Display.set_friend_messages)
	_check_grid(gameplay).add_child(friends)
	_refreshers.append(func() -> void: friends.set_pressed_no_signal(Display.friend_messages))

	# Combat text.
	gameplay.add_child(_heading("Combat Text"))
	var text_grid := _check_grid(gameplay)
	var numbers := CheckBox.new()
	numbers.text = "Damage Numbers"
	numbers.tooltip_text = "Numbers over what you hit (Kinetic orange, Energy violet, true damage white, crits with \"!\"),\ndamage you take in red, and heals and shields you give or get."
	numbers.button_pressed = Display.damage_numbers
	numbers.toggled.connect(func(on: bool) -> void: Display.set_damage_numbers(on))
	text_grid.add_child(numbers)
	var popups := CheckBox.new()
	popups.text = "Gold On Last Hits"
	popups.tooltip_text = "\"+N gold\" over anything you last hit. The coin sound plays either way."
	popups.button_pressed = Display.gold_popups
	popups.toggled.connect(func(on: bool) -> void: Display.set_gold_popups(on))
	text_grid.add_child(popups)
	var kills := CheckBox.new()
	kills.text = "Skin Effects On Kills"
	kills.tooltip_text = "Flagship skins draw an effect round the edge of your own screen for a second after you take down a Voyager.\nNobody else sees it, and it never plays in tournament matches."
	kills.set_pressed_no_signal(Display.kill_effects)
	kills.toggled.connect(Display.set_kill_effects)
	text_grid.add_child(kills)
	_refreshers.append(func() -> void:
		numbers.set_pressed_no_signal(Display.damage_numbers)
		popups.set_pressed_no_signal(Display.gold_popups)
		kills.set_pressed_no_signal(Display.kill_effects))

	# Camera extras (core/camera_rig.gd), each switchable for testing.
	gameplay.add_child(_heading("Camera"))
	var cam_grid := _check_grid(gameplay)
	for row in Display.CAMERA_OPTIONS:
		var key: String = row[0]
		if key == "screen_impact":
			continue  # With the other visual effects, on the Video page.
		var cb := CheckBox.new()
		cb.text = row[1]
		cb.tooltip_text = NewContent.tag_feature(row[2], "camera_" + key)
		cb.button_pressed = Display.camera_option(key)
		cb.toggled.connect(func(on: bool) -> void: Display.set_camera_option(key, on))
		_refreshers.append(func() -> void: cb.set_pressed_no_signal(Display.camera_option(key)))
		cam_grid.add_child(cb)
		_camera_boxes[key] = cb
	_portrait_place = _picker(gameplay, "Portrait Position", Display.PORTRAIT_PLACE_NAMES, maxi(Display.PORTRAIT_PLACES.find(Display.portrait_place), 0),
		func(i: int) -> void: Display.set_portrait_place(Display.PORTRAIT_PLACES[i]))
	_portrait_place.tooltip_text = NewContent.tag_feature("Where the ally portraits sit: in a row above the minimap, or in a column on the left or right edge of the screen.", "camera_portrait_place")
	_refreshers.append(func() -> void: _portrait_place.select(maxi(Display.PORTRAIT_PLACES.find(Display.portrait_place), 0)))
	var pan_speed := _slider_row(gameplay, "Edge Pan Speed", Display.EDGE_PAN_MIN, Display.EDGE_PAN_MAX, 0.1, Display.edge_pan_speed,
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0), func(v: float) -> void: Display.set_edge_pan_speed(v),
		NewContent.tag_feature("How fast the unlocked camera pans at the screen edge and with the arrow keys.", "edge_pan_speed"))
	_refreshers.append(func() -> void: pan_speed.value = Display.edge_pan_speed)

	# Minimap (ui/hud.gd places it, ui/minimap.gd draws it).
	gameplay.add_child(_heading("Minimap"))
	var map_size := _slider_row(gameplay, "Minimap Size", Display.MINIMAP_SCALE_MIN, Display.MINIMAP_SCALE_MAX, 5, Display.minimap_scale,
		func(v: float) -> String: return "%d%%" % roundi(v), func(v: float) -> void: Display.set_minimap_scale(roundi(v)),
		NewContent.tag_feature("How big the minimap is. It never grows past the item bar.", "minimap_size"))
	_refreshers.append(func() -> void: map_size.value = Display.minimap_scale)
	var side := _picker(gameplay, "Minimap Side", Display.MINIMAP_SIDE_NAMES, maxi(Display.MINIMAP_SIDES.find(Display.minimap_side), 0),
		func(i: int) -> void: Display.set_minimap_side(Display.MINIMAP_SIDES[i]))
	side.tooltip_text = NewContent.tag_feature("Which bottom corner the minimap sits in.", "minimap_side")
	_refreshers.append(func() -> void: side.select(maxi(Display.MINIMAP_SIDES.find(Display.minimap_side), 0)))
	var faces := CheckBox.new()
	faces.text = "Voyager Portraits On The Minimap"
	faces.tooltip_text = NewContent.tag_feature("Show each Voyager on the minimap as their portrait in a team-colored ring, instead of a dot with their first letter.", "minimap_portraits")
	faces.set_pressed_no_signal(Display.minimap_portraits)
	faces.toggled.connect(Display.set_minimap_portraits)
	_refreshers.append(func() -> void: faces.set_pressed_no_signal(Display.minimap_portraits))
	_toggle_row(gameplay, faces)
	gameplay.add_child(_heading("Colorblind And Team Colors"))
	_add_team_color_rows(gameplay)
	gameplay.add_child(_heading("Account"))
	_add_account_rows(gameplay)
	gameplay.add_child(_heading("About"))
	var licenses := Button.new()
	licenses.name = "Licenses"
	licenses.text = "Licenses"
	licenses.tooltip_text = "The licenses of the engine and the font the game is built with."
	licenses.custom_minimum_size.x = 160
	licenses.pressed.connect(func() -> void: LicensesScreen.open(get_tree()))
	_labeled_row(gameplay, "").add_child(licenses)

	# Same label column, full-width sliders and percent readouts as the
	# Video tab's sliders.
	audio.add_child(_heading("Volume"))
	for bus in LABELS:
		var row := _labeled_row(audio, LABELS[bus])
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value = Audio.get_volume(bus)
		row.add_child(s)
		var readout := Label.new()
		readout.custom_minimum_size.x = 48
		readout.text = "%d%%" % roundi(s.value * 100.0)
		row.add_child(readout)
		s.value_changed.connect(func(v: float) -> void:
			Audio.set_volume(bus, v)
			readout.text = "%d%%" % roundi(v * 100.0))
		_sliders[bus] = s
		_slider_readouts[bus] = readout

	var mute := CheckBox.new()
	mute.text = "Mute All"
	mute.button_pressed = Audio.muted
	mute.toggled.connect(func(on): Audio.set_muted(on))
	_toggle_row(audio, mute)
	_refreshers.append(func() -> void:
		mute.set_pressed_no_signal(Audio.muted)
		for bus in _sliders:
			_sliders[bus].set_value_no_signal(Audio.get_volume(bus))
			_slider_readouts[bus].text = "%d%%" % roundi(Audio.get_volume(bus) * 100.0))

	# Casting modes per ability key (core/cast_aim.gd).
	controls.add_child(_heading("Casting"))
	for k in Display.CAST_KEYS:
		var pick := _picker(controls, "Ability %s" % k, Display.CAST_MODE_NAMES, Display.cast_mode(k),
			func(i: int) -> void: Display.set_cast_mode(k, i))
		_refreshers.append(func() -> void: pick.select(Display.cast_mode(k)))
		pick.tooltip_text = NewContent.tag_feature("Quick Cast: casts the moment the key goes down, at the cursor.\nQuick Cast With Indicator: shows the ability's shape at the cursor while the key is held; casts when you let go.\nNormal Cast: shows the shape; left-click to cast (the minimap works too), right-click, Esc or the key again to cancel.", "cast_modes")
	var am := CheckBox.new()
	am.text = "Attack-Move On Key Press"
	am.tooltip_text = NewContent.tag_feature("The attack-move key acts at the cursor at once, without a left-click after it.", "attack_move_on_press")
	am.set_pressed_no_signal(Display.attack_move_on_press)
	am.toggled.connect(Display.set_attack_move_on_press)
	_refreshers.append(func() -> void: am.set_pressed_no_signal(Display.attack_move_on_press))
	_toggle_row(controls, am)
	controls.add_child(_heading("Key Bindings"))

	var keys := Button.new()
	keys.text = "Edit Key Bindings"
	keys.tooltip_text = "Change the keys for abilities, spells, items, talents, camera, shop and more."
	keys.pressed.connect(open_keybinds)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_labeled_row(controls, "Change Keys").add_child(keys)
	# Every binding at a glance, right in the tab (refreshed on open).
	_key_summary = GridContainer.new()
	_key_summary.columns = 2
	_key_summary.add_theme_constant_override("h_separation", 18)
	_key_summary.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	controls.add_child(_key_summary)
	_tabs.tab_changed.connect(func(_i: int) -> void: _fit())

	box.add_child(HSeparator.new())
	_tools_row = HBoxContainer.new()
	_tools_row.add_theme_constant_override("separation", 8)
	box.add_child(_tools_row)
	_change_voyager = _tool_button("Change Voyager", "SettingsChangeVoyager")
	_change_voyager.pressed.connect(_on_change_voyager)
	_pause = _tool_button("Pause", "SettingsPause")
	_pause.pressed.connect(_on_pause)
	_controls = _tool_button("Controls", "SettingsControls")
	_controls.pressed.connect(_on_controls)
	_send_note = _tool_button("Send Note", "SettingsSendNote")
	_send_note.pressed.connect(_on_send_note)

	_match_row = HBoxContainer.new()
	_match_row.add_theme_constant_override("separation", 8)
	box.add_child(_match_row)
	_leave_match = _row_button("Leave Match", "SettingsLeaveMatch")
	_leave_match.pressed.connect(_on_leave_match)
	_surrender = _row_button("Surrender", "SettingsSurrender")
	_surrender.pressed.connect(_on_surrender)
	var quit := _row_button("Quit To Desktop", "SettingsQuitToDesktop")
	_quit = quit
	quit.tooltip_text = "Close The Game"
	quit.pressed.connect(_on_quit_to_desktop)
	_resume = _row_button("Resume", "SettingsResume")
	_resume.tooltip_text = "Close Settings"
	DarkRelay.make_primary(_resume)
	_resume.pressed.connect(func() -> void: set_open(false))

	_panel.visible = false


func _page(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)
	return page


## The preset the settings match now: a change of your own shows Custom.
func _show_preset() -> void:
	_preset.select(Display.preset())


## Settings > Video > Visual Effects: a box for everything that only changes how
## the game looks, and two buttons for all of them at once.
func _add_effect_rows(video: VBoxContainer) -> void:
	video.add_child(_heading("Visual Effects"))
	var all := _labeled_row(video, "All Effects")
	for row in [["Turn All On", true], ["Turn All Off", false]]:
		var b := Button.new()
		b.text = row[0]
		b.name = "EffectsOn" if row[1] else "EffectsOff"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = NewContent.tag_feature("Switches every box below at once. Turning them off can help a little on slower computers.", "visual_effects")
		b.pressed.connect(func() -> void:
			Display.set_all_effects(row[1])
			for r in _refreshers:
				r.call())
		all.add_child(b)
	var grid := _check_grid(video)
	_effect_box(grid, "Map Atmosphere", "Drifting dust, light shafts, water ripples, ambient creatures, turning roof fans, and a quiet ambient sound on each map. Parting Brush, Snow Footprints and Base Crews And Ships need it.", "",
		func() -> bool: return Display.map_atmosphere, Display.set_map_atmosphere)
	_effect_box(grid, "Map Detail", "Cracks, rust, rubble and growth on the map's floors and walls, and pipes, plants and machinery along the walls.", "map_detail",
		func() -> bool: return Display.map_detail, Display.set_map_detail)
	_effect_box(grid, "Ability Light", "Abilities light up the ground around them in their own color.", "ability_light",
		func() -> bool: return Display.ability_light, Display.set_ability_light)
	for row in Display.CAMERA_OPTIONS:
		if row[0] == "screen_impact":
			_camera_boxes[row[0]] = _effect_box(grid, row[1], row[2], "camera_screen_impact",
				func() -> bool: return Display.camera_option("screen_impact"), func(on: bool) -> void: Display.set_camera_option("screen_impact", on))
	for row in Display.EFFECTS:
		var key: String = row[0]
		_effect_box(grid, row[1], row[2], "visual_effects",
			func() -> bool: return Display.effect(key), func(on: bool) -> void: Display.set_effect(key, on))
	_effect_box(grid, "Kill Banners", "A short banner under the score bar when a Voyager gets two or more kills in a row, or a whole team is down.\nOff, only the normal announcements show.", "kill_banners",
		func() -> bool: return Display.kill_banners, Display.set_kill_banners)
	_effect_box(grid, "Animated Splash Art", "Voyagers breathe, capes sway and lights move in the splash art of Voyager select, the menus and the loading screen. Turn off for still pictures. It starts off on computers without a separate graphics card.", "splash_motion",
		func() -> bool: return Display.splash_motion, Display.set_splash_motion)
	_effect_box(grid, "Menu Camera Movement", "The main menu's camera flies through the ship to the screen you open. Turn off to open every screen at once.", "menu_camera",
		func() -> bool: return Display.menu_camera, Display.set_menu_camera)


## One box of the Visual Effects. `feature` is its NEW tag, "" for none.
func _effect_box(grid: GridContainer, title: String, tip: String, feature: String, is_on: Callable, switch: Callable) -> CheckBox:
	var box := CheckBox.new()
	box.text = title
	box.tooltip_text = tip if feature == "" else NewContent.tag_feature(tip, feature)
	box.set_pressed_no_signal(is_on.call())
	box.toggled.connect(switch)
	_refreshers.append(func() -> void: box.set_pressed_no_signal(is_on.call()))
	grid.add_child(box)
	return box


## Settings > Video > Custom Cursor and Cursor Size (core/game_cursor.gd).
## They refresh themselves whenever the panel shows, since GameCursor may load
## after this panel is built.
func _add_cursor_rows(video: VBoxContainer) -> void:
	var on := CheckBox.new()
	on.text = "Custom Cursor"
	on.tooltip_text = NewContent.tag_feature("The game's own cursors: a blade on enemies, a shield on allies, a reticle while aiming.\nTurn off to use your system's cursor.", "custom_cursor")
	on.set_pressed_no_signal(GameCursor.enabled)
	on.toggled.connect(GameCursor.set_enabled)
	_toggle_row(video, on)
	var row := _labeled_row(video, "Cursor Size")
	var s := HSlider.new()
	s.min_value = GameCursor.SCALE_MIN
	s.max_value = GameCursor.SCALE_MAX
	s.step = 5
	s.value = GameCursor.scale_pct
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = NewContent.tag_feature("How big the custom cursor is. 100% is 32 px at 1080p and 64 px at 4K.", "custom_cursor")
	row.add_child(s)
	var readout := Label.new()
	readout.custom_minimum_size.x = 48
	readout.text = "%d%%" % GameCursor.scale_pct
	row.add_child(readout)
	s.value_changed.connect(func(v: float) -> void:
		readout.text = "%d%%" % roundi(v)
		GameCursor.set_scale_pct(roundi(v)))
	var sync := func() -> void:
		on.set_pressed_no_signal(GameCursor.enabled)
		s.set_value_no_signal(GameCursor.scale_pct)
		readout.text = "%d%%" % GameCursor.scale_pct
		s.editable = GameCursor.enabled
	on.toggled.connect(func(_on: bool) -> void: sync.call())
	sync.call()
	on.visibility_changed.connect(sync)


## Settings > Gameplay > Save Settings To My Account (core/settings_sync.gd),
## with a line saying how that is going.
func _add_account_rows(page: VBoxContainer) -> void:
	var on := CheckBox.new()
	on.text = "Save Settings To My Account"
	on.tooltip_text = NewContent.tag_feature("Keeps your key bindings, sound, gameplay, camera and cursor settings, item builds, Reactor pages and draft plans\nwith your account, so they follow you to another computer. Window and graphics settings stay on each computer.", "settings_sync")
	on.toggled.connect(SettingsSync.set_on)
	_toggle_row(page, on)
	var line := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_labeled_row(page, "").add_child(line)
	_account_box = on
	_account_line = line
	SettingsSync.status_changed.connect(_refresh_account)
	_refreshers.append(_refresh_account)
	_refresh_account()


func _refresh_account() -> void:
	_account_box.set_pressed_no_signal(SettingsSync.is_on())
	_account_box.disabled = SettingsSync.status == SettingsSync.Status.SIGNED_OUT
	_account_line.text = SettingsSync.status_text()


## One setting: its name in the label column, then its control.
func _labeled_row(parent: VBoxContainer, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	parent.add_child(row)
	var label := DarkRelay.label(title, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	label.custom_minimum_size.x = LABEL_WIDTH
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


## The team color set, a swatch per team, and what it does. The pick shows in
## the world from the next match on (core/team_colors.gd).
func _add_team_color_rows(parent: VBoxContainer) -> void:
	var pick := _picker(parent, "Team Colors", TeamColors.labels(), maxi(TeamColors.IDS.find(Display.team_colors), 0),
		func(i: int) -> void: Display.set_team_colors(TeamColors.IDS[i]))
	pick.tooltip_text = NewContent.tag_feature("The colors of the teams on health bars, the minimap, structures, lights and the scoreboard. It only changes your own screen, and team names follow the colors you pick.", "team_colors")
	var row := _labeled_row(parent, "")
	var swatches: Array[Label] = []
	for t in Game.TEAMS:
		var l := DarkRelay.label("", DarkRelay.FS_BODY)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		swatches.append(l)
	var note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
	_refreshers.append(func() -> void:
		var picked: Dictionary = TeamColors.SETS[Display.team_colors]
		pick.select(maxi(TeamColors.IDS.find(Display.team_colors), 0))
		for t in swatches.size():
			var col: Color = picked.teams[t]
			var box := StyleBoxFlat.new()
			box.bg_color = col
			box.set_corner_radius_all(DarkRelay.R_CTL)
			swatches[t].add_theme_stylebox_override("normal", box)
			swatches[t].text = picked.names[t]
			swatches[t].add_theme_color_override("font_color", Color.WHITE if col.get_luminance() < 0.35 else DarkRelay.VOID)
		note.text = "Your new colors show from the next match." if Display.team_colors_waiting() \
			else "The third color is for The Delta. Only your own screen changes.")
	_refreshers[-1].call()
	Display.team_colors_changed.connect(_refresh_team_colors)


func _refresh_team_colors() -> void:
	for r in _refreshers:
		r.call()


## Two even columns of check boxes, for groups of on/off options.
func _check_grid(parent: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	grid.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	grid.child_entered_tree.connect(func(n: Node) -> void:
		(n as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	parent.add_child(grid)
	return grid


## A check box in the control column, in line with the dropdowns and sliders.
func _toggle_row(parent: VBoxContainer, box: CheckBox) -> void:
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_labeled_row(parent, "").add_child(box)


func _picker(parent: VBoxContainer, title: String, names: Array, index: int, select: Callable) -> OptionButton:
	var row := _labeled_row(parent, title)
	var pick := OptionButton.new()
	for label in names:
		pick.add_item(label)
	pick.select(index)
	pick.item_selected.connect(select)
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pick)
	return pick


## A labeled slider with a readout (`fmt` turns the value into its text).
func _slider_row(parent: VBoxContainer, title: String, lo: float, hi: float, step: float, value: float,
		fmt: Callable, changed: Callable, tip := "") -> HSlider:
	var row := _labeled_row(parent, title)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = tip
	row.add_child(s)
	var readout := Label.new()
	readout.custom_minimum_size.x = 48
	readout.text = fmt.call(value)
	row.add_child(readout)
	s.value_changed.connect(func(v: float) -> void:
		changed.call(v)
		readout.text = fmt.call(v))
	return s


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", DarkRelay.display_font())
	l.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	l.custom_minimum_size.y = DarkRelay.H_MD
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


## Opens the Key bindings window (ui/keybind_menu.gd) over this panel.
func open_keybinds() -> KeybindMenu:
	var menu := KeybindMenu.open(get_tree())
	if not menu.closed.is_connected(_fill_key_summary):
		menu.closed.connect(_fill_key_summary)
	return menu


## The match scene that can open a leave box, or null outside a match.
func _match_scene() -> Node:
	if not is_inside_tree():
		return null
	var n := get_tree().get_first_node_in_group(LEAVE_GROUP)
	return n if n != null and n.has_method("open_leave_prompt") else null


func _row_button(text: String, node_name: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = DarkRelay.H_MD
	_match_row.add_child(b)
	return b


func _tool_button(text: String, node_name: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = DarkRelay.H_MD
	_tools_row.add_child(b)
	return b


## The match's HUD (ui/hud.gd), for Controls and Send Note.
func _hud() -> Node:
	if not is_inside_tree():
		return null
	# The current scene only: a match that is still freeing after Leave
	# Match or Play Again keeps its old HUD under the root for a few frames.
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var found := scene.find_children("*", "Hud", true, false)
	return found[0] if not found.is_empty() else null


## Shows the tool buttons that apply to this scene, with their keys.
func _refresh_tools(scene: Node) -> void:
	var hud := _hud() if scene != null else null
	_change_voyager.visible = scene != null and scene.has_method("can_change_voyager") and scene.can_change_voyager()
	_change_voyager.tooltip_text = "Back to Voyager select (the match restarts). Key: %s" % Keybinds.label("champion_select")
	_pause.visible = scene != null and scene.has_method("can_pause") and scene.can_pause()
	_pause.text = "Resume Match" if Game.paused else "Pause"
	_pause.tooltip_text = "Pause or resume the match, where the match rules allow it. Key: %s" % Keybinds.label("pause_match")
	_controls.visible = hud != null
	_controls.tooltip_text = "Show or hide the controls list. Key: %s" % Keybinds.label("toggle_controls")
	_send_note.visible = hud != null and BuildChannel.is_dev()
	_send_note.tooltip_text = "Send a playtest note with a screenshot. Key: %s" % Keybinds.label("playtest_note")
	_tools_row.visible = _change_voyager.visible or _pause.visible or _controls.visible or _send_note.visible


func _on_change_voyager() -> void:
	var scene := _match_scene()
	set_open(false)
	if scene != null and scene.has_method("change_voyager"):
		scene.change_voyager()


func _on_pause() -> void:
	var scene := _match_scene()
	set_open(false)
	if scene != null and scene.has_method("toggle_pause"):
		scene.toggle_pause()


func _on_controls() -> void:
	var hud := _hud()
	set_open(false)
	if hud != null:
		hud.toggle_controls()


func _on_send_note() -> void:
	var hud := _hud()
	set_open(false)
	if hud == null:
		return
	# Wait for a frame without this panel so the screenshot shows the match.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(hud):
		hud.open_playtest_note()


func _on_leave_match() -> void:
	var scene := _match_scene()
	set_open(false)
	if scene != null:
		scene.leave_match()


func _on_surrender() -> void:
	var scene := _match_scene()
	set_open(false)
	if scene != null and scene.has_method("surrender"):
		scene.surrender()


func _on_quit_to_desktop() -> void:
	var scene := _match_scene()
	if scene != null:
		scene.quit_to_desktop()
	else:
		get_tree().quit()


func is_open() -> bool:
	return _panel.visible


func toggle() -> void:
	set_open(not _panel.visible)


func set_open(open: bool) -> void:
	if open == _panel.visible:
		return
	_panel.visible = open
	_dim.visible = open
	if open:
		SpeedTest.stop()  # so the rows show the player's own settings
		_modal = ModalInput.new()
		_modal.settings = self
		_modal.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child(_modal)
		_tabs.current_tab = 0
		_tabs.get_tab_bar().grab_focus()
		var scene := _match_scene()
		_leave_match.visible = scene != null
		_quit.visible = scene != null
		_fill_key_summary()
		_resume.text = "Resume" if scene != null else "Close"
		for refresh in _refreshers:
			refresh.call()
		_refresh_auto_scale_label()
		if scene != null:
			_leave_match.tooltip_text = scene.leave_note()
		_refresh_tools(scene)
		_surrender.visible = scene != null and scene.has_method("can_surrender") and scene.can_surrender()
		_surrender.tooltip_text = "Start a surrender vote for your team, or vote yes on the one running (%s). Available from %s on the match clock." \
			% [Keybinds.label("surrender"), SurrenderVote.clock((load(SurrenderRules.PATH) as SurrenderRules).earliest_seconds)]
		_fit()
		_fit.call_deferred()
	else:
		_remove_modal()
		Audio.save_settings()
	Audio.play_ui("ui_open" if open else "ui_close")


## Sizes the panel to its tallest tab (up to PANEL_SIZE), so it keeps one size
## while you switch tabs, then centers it.
func _fit() -> void:
	var view := _panel.get_viewport_rect().size
	var want := 300.0
	for i in _tabs.get_tab_count():
		var page := _tabs.get_tab_control(i) as ScrollContainer
		if page == null or page.get_child_count() == 0:
			continue
		var content := (page.get_child(0) as Control).get_combined_minimum_size().y
		var chrome := _panel.get_combined_minimum_size().y - page.get_combined_minimum_size().y
		want = maxf(want, minf(content + chrome + 8.0, PANEL_SIZE.y))
	_panel.size = Vector2(PANEL_SIZE.x, want).min(view - Vector2.ONE * SCREEN_MARGIN * 2.0)
	_panel.position = (view - _panel.size) * 0.5


## Shows what Auto would pick for this window on the UI Scale dropdown.
func _refresh_auto_scale_label() -> void:
	if _ui_scale != null:
		_ui_scale.set_item_text(0, "Auto (%d%%)" % roundi(Display.auto_ui_scale_factor() * 100.0))


## Fills the Controls tab's binding list (only when a binding changed).
func _fill_key_summary() -> void:
	if _key_summary == null or _key_summary_version == Keybinds.version:
		return
	_key_summary_version = Keybinds.version
	for c in _key_summary.get_children():
		_key_summary.remove_child(c)
		c.queue_free()
	var group := ""
	for row in Keybinds.rows():
		if row[3] == "spectate":
			continue
		if row[2] != group:
			group = row[2]
			var h := _heading(group)
			_key_summary.add_child(h)
			_key_summary.add_child(Control.new())
		var name_label := Label.new()
		name_label.text = row[1]
		name_label.add_theme_color_override("font_color", DarkRelay.TEXT_2)
		name_label.custom_minimum_size.x = LABEL_WIDTH + 60.0
		_key_summary.add_child(name_label)
		var key_label := Label.new()
		key_label.text = Keybinds.labels(row[0]).capitalize() if Keybinds.is_unbound(row[0]) else Keybinds.labels(row[0])
		_key_summary.add_child(key_label)


func _unhandled_input(event: InputEvent) -> void:
	if Keybinds.pressed(event, "audio_settings"):
		toggle()
		get_viewport().set_input_as_handled()


func _remove_modal() -> void:
	if is_instance_valid(_modal):
		_modal.set_process_input(false)
		_modal.set_process_unhandled_input(false)
		_modal.queue_free()
		_modal = null


func _exit_tree() -> void:
	_remove_modal()
