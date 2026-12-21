class_name BotVoyagerPicker
extends Control
## The window a bot seat opens to pick its Voyager (ui/champion_select.gd):
## the same cards, search box and class chips as your own pick, in a panel
## in the middle of the screen over a dim backdrop. Click a card to pick it,
## Auto to let the match choose, Cancel or Esc to keep the current pick.
## Voyagers you or another bot already took are dimmed and can't be picked.

## The chosen Voyager's index in `voyagers`, or -1 for Auto.
signal chosen(index: int)
signal cancelled

const CARD = preload("res://ui/voyager_select_card.gd")
const PANEL_SIZE := Vector2(1120, 680)
const COLUMNS := 8

var _filter := preload("res://ui/voyager_filter.gd").new()
var _grid := GridContainer.new()
var _cards: Array = []
var _voyagers: Array = []
var _taken: Array = []
var _current := -1
var _hover := -1
var _title := DarkRelay.label("", DarkRelay.FS_TITLE, VoyagerSelectLayout.TITLE)
var _auto := Button.new()


## Builds the window for `voyagers`. `taken[i]` dims card i; `current` is the
## bot's pick now (-1 for Auto); `auto_name` names who Auto resolves to.
func setup(heading: String, voyagers: Array, taken: Array, current: int, auto_name: String,
		hint_text := "Click a Voyager to give it to this bot.") -> void:
	_voyagers = voyagers
	_taken = taken
	_current = current
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_cancel())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = PANEL_SIZE
	var sb := StyleBoxFlat.new()
	sb.bg_color = VoyagerSelectLayout.BG
	sb.border_color = VoyagerSelectLayout.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(DarkRelay.R_PANEL)
	sb.corner_detail = 1
	sb.set_content_margin_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	_title.text = heading
	col.add_child(_title)
	_filter.changed.connect(_apply_filter)
	col.add_child(_filter)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	for i in voyagers.size():
		var d: ChampionData = voyagers[i]
		var card := CARD.build(d, Vector2(112, 0), 38, true)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.tooltip_text = d.display_name + (" is already taken" if taken[i] else "")
		if taken[i]:
			card.modulate.a = 0.35
			card.mouse_default_cursor_shape = Control.CURSOR_ARROW
			CARD.set_tag(card, d.champion_class + " · Taken")
		card.gui_input.connect(_on_card_input.bind(i))
		card.mouse_entered.connect(func() -> void: _set_hover(i))
		card.mouse_exited.connect(func() -> void: _set_hover(-1))
		_grid.add_child(card)
		_cards.append(card)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	col.add_child(bar)
	var hint := DarkRelay.label(hint_text, DarkRelay.FS_SMALL, VoyagerSelectLayout.DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(hint)
	_auto.text = "Auto (%s)" % auto_name if auto_name != "" else "Auto"
	_auto.tooltip_text = "Let the match pick this bot's Voyager"
	_auto.focus_mode = Control.FOCUS_NONE
	VoyagerSelectLayout.style_button(_auto, current < 0)
	_auto.pressed.connect(func() -> void: chosen.emit(-1))
	bar.add_child(_auto)
	var cancel := Button.new()
	cancel.text = "Cancel  (Esc)"
	cancel.focus_mode = Control.FOCUS_NONE
	VoyagerSelectLayout.style_button(cancel, false)
	cancel.pressed.connect(_cancel)
	bar.add_child(cancel)
	_restyle()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_queued_for_deletion():
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_cancel()


## Picks card `index` as if it were clicked (also used by tests).
func pick(index: int) -> void:
	if index >= 0 and index < _taken.size() and not _taken[index]:
		chosen.emit(index)


func _on_card_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pick(index)


func _set_hover(index: int) -> void:
	_hover = index
	_restyle()


func _restyle() -> void:
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", CARD.style(i == _current or (i == _hover and not _taken[i])))


func _apply_filter() -> void:
	var count := 0
	for i in _cards.size():
		_cards[i].visible = _filter.matches(_voyagers[i])
		if _cards[i].visible:
			count += 1
	_filter.empty.visible = count == 0


func _cancel() -> void:
	cancelled.emit()
