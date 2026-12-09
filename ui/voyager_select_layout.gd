extends HBoxContainer
## The local roster sits left of the selection area. Other teams stack on the right.
var allies := VBoxContainer.new()
var selection := VBoxContainer.new()
var opponents := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for column in [allies, selection, opponents]:
		add_child(column)
		column.add_theme_constant_override("separation", 6)
	selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func place_team(panel: Control, local_team: bool) -> void:
	var column := allies if local_team else opponents
	if panel.get_parent() == null:
		column.add_child(panel)
	elif panel.get_parent() != column:
		panel.reparent(column, false)
