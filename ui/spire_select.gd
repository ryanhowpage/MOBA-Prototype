extends VBoxContainer

signal chosen(path: String)

var _heading := Label.new()
var _clock := Label.new()
var _choices := HFlowContainer.new()
var _options := []
var _mine := ""
var _locked := false


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	for label in [_heading, _clock]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
	_choices.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(_choices)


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
		button.add_theme_constant_override("icon_max_width", 42)
		button.disabled = locked
		button.pressed.connect(func():
			button.set_pressed_no_signal(path == _mine)
			chosen.emit(path))
		_choices.add_child(button)


func show_time(seconds: float) -> void:
	_clock.text = "%d s" % ceili(maxf(seconds, 0.0))
