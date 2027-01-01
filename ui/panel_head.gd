class_name PanelHead
extends MarginContainer
## The heading of the right panel in Voyager select: a title, and a dimmer line
## beside it.

var title := DarkRelay.title_label("", 23)
var line := DarkRelay.label("", 16, DarkRelay.TEXT_2)


func _init(words := "") -> void:
	title.text = words
	for edge in [["margin_left", 4], ["margin_right", 4], ["margin_top", 3], ["margin_bottom", 0]]:
		add_theme_constant_override(edge[0], edge[1])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	row.add_child(title)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(line)


func show_words(words: String, more: String) -> void:
	title.text = words
	line.text = more


func fit(sizes: Dictionary) -> void:
	title.add_theme_font_size_override("font_size", sizes.heading)
	line.add_theme_font_size_override("font_size", sizes.body)
