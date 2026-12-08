class_name AudioSettings
extends CanvasLayer
## The Settings panel, opened and closed with F10, and with Esc in a match
## (Esc closes it anywhere). In a match it also has a Match row with what the
## old Esc box had: Resume (close), Leave Match and Quit To Desktop.
## Display: windowed or fullscreen (core/display.gd; F11 or Alt+Enter also
## switch), a Brightness slider for the match picture and an Antialiasing
## quality picker. Combat text: damage numbers and "+N gold" on last hits
## (visuals/combat_text.gd), saved with the display settings. Camera: the
## extra camera controls (Display.CAMERA_OPTIONS), each switchable for testing. Audio: one slider per bus (Master, Effects, Interface, Music,
## Voice) and a mute box. Controls: the Key bindings window
## (ui/keybind_menu.gd). Changes apply at once; the display mode saves
## straight away and volumes when the panel closes. Owned by the Audio
## autoload (core/audio.gd), so it works on every screen.

## The match scene (core/main.gd, net/client_world.gd) joins this group and
## has `leave_match()`, `quit_to_desktop()` and `leave_note()`; the Match row
## shows only while one is in the tree.
const LEAVE_GROUP := "match_leave"

const LABELS := {"Master": "Master", "SFX": "Effects", "UI": "Interface", "Music": "Music", "Voice": "Voice"}

var _panel: PanelContainer
var _sliders := {}
var _mute: CheckBox
var _display_mode: OptionButton
var _brightness: HSlider
var _antialiasing: OptionButton
var _damage_numbers: CheckBox
var _gold_popups: CheckBox
var _match_heading: Label
var _match_row: HBoxContainer
var _leave_match: Button
## Match row: start a surrender vote (or vote yes), when the scene allows it.
var _surrender: Button
## Settings > Camera switches, key -> CheckBox.
var _camera_boxes := {}
## Settings > Camera "Portrait Position" dropdown (Display.PORTRAIT_PLACES).
var _portrait_place: OptionButton
## Holds the whole list so it scrolls in short windows (1280x720).
var _scroll: ScrollContainer
## Space kept free above and below the panel, in pixels.
const SCREEN_MARGIN := 16.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.6), 1, 10))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(360, 0)
	add_child(_panel)
	get_viewport().size_changed.connect(func() -> void:
		if _panel.visible:
			_fit())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_child(box)
	# The list is taller than a 720p window: scroll it when it doesn't fit.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(margin)
	_panel.add_child(_scroll)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)

	box.add_child(_heading("Display"))
	var display_row := HBoxContainer.new()
	display_row.add_theme_constant_override("separation", 14)
	box.add_child(display_row)
	var mode_label := Label.new()
	mode_label.text = "Window"
	mode_label.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	display_row.add_child(mode_label)
	_display_mode = OptionButton.new()
	for i in Display.MODE_NAMES.size():
		_display_mode.add_item(Display.MODE_NAMES[i], i)
	_display_mode.select(Display.mode)
	_display_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_display_mode.tooltip_text = "Fullscreen is borderless and covers the whole screen. F11 or Alt+Enter switches."
	_display_mode.item_selected.connect(func(i: int) -> void: Display.set_mode(i))
	display_row.add_child(_display_mode)
	Display.mode_changed.connect(func(m: int) -> void: _display_mode.select(m))
	var aa_row := HBoxContainer.new()
	aa_row.add_theme_constant_override("separation", 14)
	box.add_child(aa_row)
	var aa_label := Label.new()
	aa_label.text = "Antialiasing"
	aa_label.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	aa_row.add_child(aa_label)
	_antialiasing = OptionButton.new()
	for i in Display.AA_NAMES.size():
		_antialiasing.add_item(Display.AA_NAMES[i], i)
	_antialiasing.select(Display.antialiasing)
	_antialiasing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_antialiasing.tooltip_text = NewContent.tag_feature("Smooths jagged edges on the map, Voyagers and effects. High looks best; pick a lower level if the match runs slowly.", "antialiasing")
	_antialiasing.item_selected.connect(func(i: int) -> void: Display.set_antialiasing(i))
	aa_row.add_child(_antialiasing)
	var bright_row := HBoxContainer.new()
	bright_row.add_theme_constant_override("separation", 14)
	box.add_child(bright_row)
	var bright_label := Label.new()
	bright_label.text = "Brightness"
	bright_label.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	bright_row.add_child(bright_label)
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
	bright_value.custom_minimum_size = Vector2(44, 0)
	bright_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bright_value.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	bright_value.text = "%d%%" % roundi(Display.brightness * 100.0)
	bright_row.add_child(bright_value)
	_brightness.value_changed.connect(func(v: float) -> void:
		Display.set_brightness(v)
		bright_value.text = "%d%%" % roundi(v * 100.0))

	box.add_child(_heading("Combat text"))
	_damage_numbers = CheckBox.new()
	_damage_numbers.text = "Damage Numbers"
	_damage_numbers.tooltip_text = "Numbers over what you hit (Kinetic orange, Energy violet, true damage white, crits with \"!\"),\ndamage you take in red, and heals and shields you give or get."
	_damage_numbers.button_pressed = Display.damage_numbers
	_damage_numbers.toggled.connect(func(on: bool) -> void: Display.set_damage_numbers(on))
	box.add_child(_damage_numbers)
	_gold_popups = CheckBox.new()
	_gold_popups.text = "Gold On Last Hits"
	_gold_popups.tooltip_text = "\"+N gold\" over anything you last hit. The coin sound plays either way."
	_gold_popups.button_pressed = Display.gold_popups
	_gold_popups.toggled.connect(func(on: bool) -> void: Display.set_gold_popups(on))
	box.add_child(_gold_popups)

	# Camera extras (core/camera_rig.gd), each switchable for testing.
	box.add_child(_heading("Camera"))
	var cam_grid := GridContainer.new()
	cam_grid.columns = 2
	cam_grid.add_theme_constant_override("h_separation", 14)
	box.add_child(cam_grid)
	for row in Display.CAMERA_OPTIONS:
		var key: String = row[0]
		var cb := CheckBox.new()
		cb.text = row[1]
		cb.tooltip_text = NewContent.tag_feature(row[2], "camera_" + key)
		cb.button_pressed = Display.camera_option(key)
		cb.toggled.connect(func(on: bool) -> void: Display.set_camera_option(key, on))
		cam_grid.add_child(cb)
		_camera_boxes[key] = cb
	var place_row := HBoxContainer.new()
	place_row.add_theme_constant_override("separation", 14)
	box.add_child(place_row)
	var place_label := Label.new()
	place_label.text = "Portrait Position"
	place_label.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	place_row.add_child(place_label)
	_portrait_place = OptionButton.new()
	for i in Display.PORTRAIT_PLACE_NAMES.size():
		_portrait_place.add_item(Display.PORTRAIT_PLACE_NAMES[i], i)
	_portrait_place.select(maxi(Display.PORTRAIT_PLACES.find(Display.portrait_place), 0))
	_portrait_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_place.tooltip_text = NewContent.tag_feature("Where the ally portraits sit: in a row above the minimap, or in a column on the left or right edge of the screen.", "camera_portrait_place")
	_portrait_place.item_selected.connect(func(i: int) -> void: Display.set_portrait_place(Display.PORTRAIT_PLACES[i]))
	place_row.add_child(_portrait_place)

	box.add_child(_heading("Audio"))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for bus in Audio.BUSES:
		if bus == "Voice" and not _has_voice_files():
			continue  # Hidden until voice lines exist (audio/voice/ only has a README).
		var l := Label.new()
		l.text = LABELS[bus]
		l.add_theme_color_override("font_color", DarkRelay.SIGNAL)
		grid.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(220, 20)
		s.value = Audio.get_volume(bus)
		s.value_changed.connect(func(v): Audio.set_volume(bus, v))
		grid.add_child(s)
		_sliders[bus] = s

	_mute = CheckBox.new()
	_mute.text = "Mute All"
	_mute.button_pressed = Audio.muted
	_mute.toggled.connect(func(on): Audio.set_muted(on))
	box.add_child(_mute)

	box.add_child(_heading("Controls"))
	var keys := Button.new()
	keys.text = "Key Bindings..."
	keys.tooltip_text = "Change the keys for abilities, spells, items, talents, camera, shop and more."
	keys.pressed.connect(open_keybinds)
	box.add_child(keys)

	_match_heading = _heading("Match")
	box.add_child(_match_heading)
	_match_row = HBoxContainer.new()
	_match_row.add_theme_constant_override("separation", 8)
	box.add_child(_match_row)
	var resume := _row_button("Resume", "SettingsResume")
	resume.tooltip_text = "Close Settings and keep playing."
	resume.pressed.connect(func() -> void: set_open(false))
	_surrender = _row_button("Surrender", "SettingsSurrender")
	_surrender.pressed.connect(_on_surrender)
	_leave_match = _row_button("Leave Match", "SettingsLeaveMatch")
	_leave_match.pressed.connect(_on_leave_match)
	var quit := _row_button("Quit To Desktop", "SettingsQuitToDesktop")
	quit.tooltip_text = "Close the game."
	quit.pressed.connect(_on_quit_to_desktop)
	_match_heading.visible = false
	_match_row.visible = false

	var hint := Label.new()
	hint.text = "F11 or Alt+Enter: fullscreen.  F10 or Esc to close"
	hint.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.55))
	hint.add_theme_font_size_override("font_size", 12)
	box.add_child(hint)

	_panel.visible = false


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(DarkRelay.UI_LINE, 0.8))
	l.add_theme_font_size_override("font_size", 15)
	return l


## Opens the Key bindings window (ui/keybind_menu.gd) over this panel.
func open_keybinds() -> KeybindMenu:
	return KeybindMenu.open(get_tree())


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
	_match_row.add_child(b)
	return b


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
	if open:
		for bus in _sliders:
			_sliders[bus].set_value_no_signal(Audio.get_volume(bus))
		_mute.set_pressed_no_signal(Audio.muted)
		_display_mode.select(Display.mode)
		_brightness.set_value_no_signal(Display.brightness)
		_antialiasing.select(Display.antialiasing)
		_damage_numbers.set_pressed_no_signal(Display.damage_numbers)
		_gold_popups.set_pressed_no_signal(Display.gold_popups)
		var scene := _match_scene()
		_match_heading.visible = scene != null
		_match_row.visible = scene != null
		if scene != null:
			_leave_match.tooltip_text = scene.leave_note()
		_surrender.visible = scene != null and scene.has_method("can_surrender") and scene.can_surrender()
		_surrender.tooltip_text = "Start a surrender vote for your team, or vote yes on the one running (%s). Available from %s on the match clock." \
			% [Keybinds.label("surrender"), SurrenderVote.clock((load(SurrenderRules.PATH) as SurrenderRules).earliest_seconds)]
		_fit()
	else:
		Audio.save_settings()
	Audio.play_ui("ui_open" if open else "ui_close")


## Sizes the scroll box to the list, capped to the window height, and
## centers the panel on the screen (anchors alone keep its top-left corner there).
func _fit() -> void:
	var view := _panel.get_viewport_rect().size
	var content := _scroll.get_child(0) as Control
	var want := content.get_combined_minimum_size()
	var frame := _panel.get_combined_minimum_size() - _scroll.get_combined_minimum_size()
	var room := maxf(view.y - 2.0 * SCREEN_MARGIN - frame.y, 120.0)
	var bar := _scroll.get_v_scroll_bar().get_combined_minimum_size().x if want.y > room else 0.0
	_scroll.custom_minimum_size = Vector2(want.x + bar, minf(want.y, room))
	_panel.reset_size()
	_panel.position = (view - _panel.size) * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if Keybinds.pressed(event, "audio_settings"):
		toggle()
		get_viewport().set_input_as_handled()


## Esc closes the panel before anything else (the leave-match prompt) sees it.
func _input(event: InputEvent) -> void:
	if _panel.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu")):
		set_open(false)
		get_viewport().set_input_as_handled()


## True once audio/voice/ holds a champion or announcer folder (voice lines live in subfolders).
func _has_voice_files() -> bool:
	var dir := DirAccess.open(Audio.VOICE_DIR)
	return dir != null and dir.get_directories().size() > 0
