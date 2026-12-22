class_name KeybindMenu
extends CanvasLayer
## The Key bindings window, opened from Settings (F10, or Settings on the
## main menu), so it works on the menu and in a match. Lists every
## remappable action (core/keybinds.gd) by group with a primary and a
## secondary binding.
##
## Click a binding, then press a key (with Ctrl / Shift / Alt if you like) or
## a spare mouse button to bind it. Esc or a click cancels. Right-click a
## binding to clear it; the arrow puts one action back on its default keys.
## A key another action already uses moves to this one and that action gets
## the key it replaced (or goes unbound, shown in red); a note says what
## moved. "Reset all to defaults" asks for a second click. Every change saves
## straight away to user://keybinds.cfg.
##
## While it's open, keys don't reach the match. It's added to the scene
## tree's root (open() does this) so it sees input before the match and the
## fullscreen hotkey.


## Opens the window over everything; returns it.
static func open(tree: SceneTree) -> KeybindMenu:
	for n in tree.root.get_children():
		if n is KeybindMenu:
			return n
	var m := KeybindMenu.new()
	tree.root.add_child(m)
	return m

signal closed

const COL_DIM := DarkRelay.TEXT_2
const COL_CHANGED := DarkRelay.GOLD
const COL_UNBOUND := Color(1.0, 0.42, 0.38)
const CAPTURE_TEXT := "Press A Key..."

var _panel: PanelContainer
var _scroll: ScrollContainer
var _status: Label
var _reset_all: Button
## action -> {"label": Label, "buttons": [Button, Button], "reset": Button}
var _rows := {}
## [action, slot] while waiting for a key, else [].
var _capture: Array = []
var _reset_armed_until := 0.0


func _ready() -> void:
	add_to_group(SettingsSync.EDITORS)
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", DarkRelay.window_style())
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Key Bindings"
	title.add_theme_font_override("font", DarkRelay.display_font())
	title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	box.add_child(title)
	var hint := _small("Click a binding, then press a key (Ctrl / Shift / Alt combos work) or a spare mouse button. "
			+ "Esc cancels. Right-click a binding to clear it. Changes save straight away.", COL_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var h_action := _small("Action", COL_DIM)
	h_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(h_action)
	for t in ["Primary", "Secondary"]:
		var h := _small(t, COL_DIM)
		h.custom_minimum_size = Vector2(160, 0)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(h)
	var h_pad := Control.new()
	h_pad.custom_minimum_size = Vector2(32, 0)
	header.add_child(h_pad)
	list.add_child(header)

	var group := ""
	for row in Keybinds.rows():
		if row[2] != group:
			group = row[2]
			list.add_child(_heading(group))
		list.add_child(_make_row(row[0]))
	list.add_child(_heading("Fixed"))
	for action in Keybinds.FIXED:
		var r := HBoxContainer.new()
		r.add_child(_small(Keybinds.FIXED[action], COL_DIM))
		list.add_child(r)

	_status = _small("", COL_CHANGED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 36)
	box.add_child(_status)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	_reset_all = Button.new()
	_reset_all.text = "Reset All To Defaults"
	_reset_all.custom_minimum_size = Vector2(220, 36)
	_reset_all.pressed.connect(_on_reset_all)
	bottom.add_child(_reset_all)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(140, 36)
	close.pressed.connect(close_menu)
	bottom.add_child(close)

	_fit()
	get_viewport().size_changed.connect(_fit)
	refresh()
	Audio.play_ui("ui_open")


## Sizes the window to the screen: wide enough for three columns, and the
## list scrolls inside whatever height is left.
func _fit() -> void:
	if _panel == null or not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	_panel.custom_minimum_size = Vector2(minf(680.0, vp.x - 40.0), 0)
	_scroll.custom_minimum_size = Vector2(0, maxf(200.0, vp.y - 290.0))


func _make_row(action: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = Keybinds.label_of(action)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	r.add_child(l)
	var buttons := []
	for slot in Keybinds.SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(160, 30)
		b.clip_text = true
		b.tooltip_text = "Click, then press a key. Right-click to clear."
		b.pressed.connect(_start_capture.bind(action, slot))
		b.gui_input.connect(_on_binding_gui_input.bind(action, slot))
		r.add_child(b)
		buttons.append(b)
	var reset := Button.new()
	reset.text = "↺"
	reset.custom_minimum_size = Vector2(32, 30)
	reset.theme_type_variation = DarkRelay.ICON_BUTTON
	reset.tooltip_text = "Back to the default key"
	reset.pressed.connect(func() -> void:
		_cancel_capture()
		var note := Keybinds.reset_action(action)
		_say(note if note != "" else "%s is back on %s." % [Keybinds.label_of(action), Keybinds.labels(action)])
		refresh())
	r.add_child(reset)
	_rows[action] = {"label": l, "buttons": buttons, "reset": reset}
	return r


## Redraws every row from the current bindings.
func refresh() -> void:
	for action in _rows:
		var row: Dictionary = _rows[action]
		var unbound := Keybinds.is_unbound(action)
		var changed := Keybinds.is_customized(action)
		(row["label"] as Label).add_theme_color_override("font_color",
				COL_UNBOUND if unbound else (COL_CHANGED if changed else DarkRelay.SIGNAL))
		(row["label"] as Label).tooltip_text = "Unbound: this action has no key." if unbound else ""
		(row["reset"] as Button).disabled = not changed
		for slot in Keybinds.SLOTS:
			var b: Button = row["buttons"][slot]
			if _capture == [action, slot]:
				b.text = CAPTURE_TEXT
			else:
				var t := Keybinds.label(action, slot)
				b.text = t if t != "" else "-"


func is_capturing() -> bool:
	return not _capture.is_empty()


func _start_capture(action: String, slot: int) -> void:
	_capture = [action, slot]
	_say("Press a key for %s (Esc cancels)." % Keybinds.label_of(action))
	refresh()


func _cancel_capture() -> void:
	if _capture.is_empty():
		return
	_capture = []
	_say("")
	refresh()


## Binds the captured event (from _input) to the action being edited.
func _finish_capture(ev: InputEvent) -> void:
	var action: String = _capture[0]
	var slot: int = _capture[1]
	_capture = []
	var note := Keybinds.bind(action, slot, ev)
	_say(note if note != "" else "%s: %s." % [Keybinds.label_of(action), Keybinds.event_text(ev)])
	Audio.play_ui("ui_click")
	refresh()


func _on_binding_gui_input(event: InputEvent, action: String, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and _capture.is_empty():
		Keybinds.clear(action, slot)
		_say("%s: cleared." % Keybinds.label_of(action) if Keybinds.is_unbound(action) else "")
		refresh()
		get_viewport().set_input_as_handled()


func _on_reset_all() -> void:
	_cancel_capture()
	var now := Time.get_ticks_msec() / 1000.0
	if now > _reset_armed_until:
		_reset_armed_until = now + 3.0
		_reset_all.text = "Click Again To Reset All"
		get_tree().create_timer(3.0, true, false, true).timeout.connect(func() -> void:
			if is_instance_valid(_reset_all):
				_reset_all.text = "Reset All To Defaults")
		return
	_reset_armed_until = 0.0
	_reset_all.text = "Reset All To Defaults"
	Keybinds.reset_all()
	_say("Every key is back on its default.")
	refresh()


func _say(text: String) -> void:
	if _status != null:
		_status.text = text


func close_menu() -> void:
	_capture = []
	Audio.play_ui("ui_close")
	closed.emit()
	queue_free()


## Runs before the GUI and the match: a capture takes the next key or spare
## mouse button; Esc (or a left / right click) cancels it. Otherwise Esc
## closes the window and other keys are swallowed so they don't cast or buy.
func _input(event: InputEvent) -> void:
	var cancel: bool = event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
	if not _capture.is_empty():
		if cancel:
			_cancel_capture()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed \
				and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_cancel_capture()
			get_viewport().set_input_as_handled()
			return
		var ev := Keybinds.make_binding(event)
		if ev != null:
			_finish_capture(ev)
		if event is InputEventKey or (event is InputEventMouseButton and not event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]):
			get_viewport().set_input_as_handled()
		return
	if cancel:
		close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(DarkRelay.UI_LINE, 0.85))
	l.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	return l


func _small(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return l
