class_name AudioSettings
extends CanvasLayer
## The Settings panel, opened and closed with F10 (Esc also closes it).
## Display: windowed or fullscreen (core/display.gd; F11 or Alt+Enter also
## switch), a Brightness slider for the match picture and the graphics
## options (antialiasing, shadows, post-processing, 3D resolution, map
## atmosphere). Audio: one slider per bus (Master, Effects, Interface, Music,
## Voice) and a mute box. Controls: the Key bindings window
## (ui/keybind_menu.gd). Changes apply at once; the display mode saves
## straight away and volumes when the panel closes. Owned by the Audio
## autoload (core/audio.gd), so it works on every screen.

const LABELS := {"Master": "Master", "SFX": "Effects", "UI": "Interface", "Music": "Music", "Voice": "Voice"}

var _panel: PanelContainer
var _sliders := {}
var _mute: CheckBox
var _display_mode: OptionButton
var _brightness: HSlider
## The graphics dropdowns: [OptionButton, func returning the option in use].
var _picks: Array = []
const RENDER_SCALES := [100, 90, 80, 70, 60, 50]


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.6), 1, 10))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(360, 0)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_child(box)
	_panel.add_child(margin)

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

	_pick(box, "Antialiasing", Display.AA_NAMES, func() -> int: return Display.antialiasing, Display.set_antialiasing,
		"Smooths jagged edges. Lower it first if the game runs slowly.")
	_pick(box, "Shadows", Display.SHADOW_NAMES, func() -> int: return Display.shadow_quality, Display.set_shadow_quality,
		"Shadows cast by Voyagers, towers and walls.")
	_pick(box, "Post-Processing", Display.POST_NAMES, func() -> int: return Display.post_quality, Display.set_post_quality,
		"Contact shadows and the ink outline. Off is fastest.")
	_pick(box, "3D Resolution", RENDER_SCALES.map(func(p: int) -> String: return "%d%%" % p),
		func() -> int: return maxi(0, RENDER_SCALES.find(Display.render_scale)),
		func(i: int) -> void: Display.set_render_scale(RENDER_SCALES[i]),
		"Draws the match smaller and scales it up. Menus and the HUD stay sharp.")
	_pick(box, "Map Atmosphere", ["Off", "On"], func() -> int: return int(Display.map_atmosphere),
		func(i: int) -> void: Display.set_map_atmosphere(i == 1), "Drifting dust, light shafts, ripples and creatures on each map.")

	box.add_child(_heading("Audio"))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for bus in Audio.BUSES:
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

	var hint := Label.new()
	hint.text = "F11 or Alt+Enter: fullscreen.  F10 or Esc to close"
	hint.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.55))
	hint.add_theme_font_size_override("font_size", 12)
	box.add_child(hint)

	_panel.visible = false



## A labeled dropdown row. `current` returns the option in use, `pick` takes
## the one chosen.
func _pick(box: Node, text: String, names: Array, current: Callable, pick: Callable, tip: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	row.add_child(l)
	var o := OptionButton.new()
	for n in names:
		o.add_item(n)
	o.select(current.call())
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.tooltip_text = tip
	o.item_selected.connect(func(i: int) -> void: pick.call(i))
	row.add_child(o)
	_picks.append([o, current])


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(DarkRelay.UI_LINE, 0.8))
	l.add_theme_font_size_override("font_size", 15)
	return l


## Opens the Key bindings window (ui/keybind_menu.gd) over this panel.
func open_keybinds() -> KeybindMenu:
	return KeybindMenu.open(get_tree())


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
		for p in _picks:
			p[0].select(p[1].call())
		# Center it on the screen (anchors alone keep its top-left corner there).
		_panel.reset_size()
		_panel.position = (_panel.get_viewport_rect().size - _panel.size) * 0.5
	else:
		Audio.save_settings()
	Audio.play_ui("ui_open" if open else "ui_close")


func _unhandled_input(event: InputEvent) -> void:
	if Keybinds.pressed(event, "audio_settings"):
		toggle()
		get_viewport().set_input_as_handled()


## Esc closes the panel before anything else (the leave-match prompt) sees it.
func _input(event: InputEvent) -> void:
	if _panel.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu")):
		set_open(false)
		get_viewport().set_input_as_handled()
