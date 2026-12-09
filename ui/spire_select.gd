extends VBoxContainer

signal chosen(path: String)

var _heading := Label.new()
var _detail := preload("res://ui/voyager_select_detail.gd").new()
var _choices := HFlowContainer.new()
var _options := []
var _mine := ""
var _locked := false


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_heading)
	_choices.alignment = FlowContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("h_separation", 10)
	_choices.add_theme_constant_override("v_separation", 8)
	var offers_scroll := ScrollContainer.new()
	offers_scroll.custom_minimum_size.y = 145
	offers_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	offers_scroll.follow_focus = true
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offers_scroll.add_child(_choices)
	add_child(offers_scroll)
	add_child(_detail)
	_detail.hide()


func display(state: Dictionary, team: int, seat: int) -> void:
	var mine := ""
	if team >= 0 and team < state.teams.size() and seat >= 0 and seat < state.teams[team].size():
		mine = state.teams[team][seat].pick
	var locked: bool = state.confirmed or state.phase != Draft.PHASE_PICK
	_heading.text = "Team Pool: Confirm Your Voyager" if state.shared else "Choose From Your Three Voyagers"
	if state.phase in [Draft.PHASE_FINAL, Draft.PHASE_DONE]:
		_heading.text = "Draft complete"
	elif team < 0:
		_heading.text = "Team Pool" if state.shared else "Personal Pools"
	elif mine != "":
		_heading.text += "\nSelected: " + load(mine).display_name
	if _options == state.options and _mine == mine and _locked == locked:
		return
	_options = state.options.duplicate()
	_mine = mine
	_locked = locked
	_detail.visible = mine != "" or not _options.is_empty()
	if _detail.visible:
		_detail.display(load(mine if mine != "" else _options[0]))
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for path in _options:
		var voyager: ChampionData = load(path)
		var button := Button.new()
		button.text = voyager.display_name
		button.tooltip_text = "%s, %s" % [voyager.champion_class, voyager.attack_style()]
		button.toggle_mode = true
		button.button_pressed = path == mine
		button.icon = AbilityIcons.portrait(voyager)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.custom_minimum_size = Vector2(144, 135)
		button.add_theme_constant_override("icon_max_width", 88)
		button.disabled = locked
		button.focus_entered.connect(_detail.display.bind(voyager))
		button.mouse_entered.connect(_detail.display.bind(voyager))
		button.pressed.connect(func():
			button.set_pressed_no_signal(path == _mine)
			chosen.emit(path))
		_choices.add_child(button)
