class_name AudioSettings
extends CanvasLayer
## Volume settings, opened and closed with F10 (Esc also closes it). One
## slider per bus (Master, Effects, Interface, Music, Voice) and a mute box.
## Changes apply at once and are saved when the panel closes. Owned by the
## Audio autoload (core/audio.gd), so it works on every screen.

const LABELS := {"Master": "Master", "SFX": "Effects", "UI": "Interface", "Music": "Music", "Voice": "Voice"}

var _panel: PanelContainer
var _sliders := {}
var _mute: CheckBox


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
	title.text = "AUDIO"
	title.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)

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
	_mute.text = "Mute all"
	_mute.button_pressed = Audio.muted
	_mute.toggled.connect(func(on): Audio.set_muted(on))
	box.add_child(_mute)

	var hint := Label.new()
	hint.text = "F10 or Esc to close"
	hint.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.55))
	hint.add_theme_font_size_override("font_size", 12)
	box.add_child(hint)

	_panel.visible = false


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
		# Centre it on the screen (anchors alone keep its top-left corner there).
		_panel.reset_size()
		_panel.position = (_panel.get_viewport_rect().size - _panel.size) * 0.5
	else:
		Audio.save_settings()
	Audio.play_ui("ui_open" if open else "ui_close")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("audio_settings"):
		toggle()
		get_viewport().set_input_as_handled()


## Esc closes the panel before anything else (the leave-match prompt) sees it.
func _input(event: InputEvent) -> void:
	if _panel.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu")):
		set_open(false)
		get_viewport().set_input_as_handled()
