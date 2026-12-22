class_name ControlsCard
extends VBoxContainer
## The in-match controls list (the HUD's Controls button): one group per kind
## of action, each line a key cap and what it does. Short lines share a row in
## two columns. The Hud owns the wording (Hud.controls_sections), so the list
## always shows the player's own keys. Read-only.

const GAP := 10.0

## [title, [[keys, action], ...]] per group.
var _sections: Array = []


func _init() -> void:
	add_theme_constant_override("separation", 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Rebuilds the list for a card `width` px wide.
func set_sections(sections: Array, width: float) -> void:
	if sections == _sections and get_child_count() > 0:
		return
	_sections = sections
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var half := (width - GAP) * 0.5
	for section in sections:
		var head := DarkRelay.label(section[0], DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
		head.add_theme_font_override("font", DarkRelay.display_font())
		head.custom_minimum_size.y = 22
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		add_child(head)
		# Lines that fit half the card pair up; the long ones take a full row.
		var short: Array = section[1].filter(func(e) -> bool: return _entry_width(e) <= half)
		var row: HBoxContainer = null
		for e in short:
			if row == null:
				row = HBoxContainer.new()
				row.add_theme_constant_override("separation", int(GAP))
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(row)
				row.add_child(_entry(e, half))
			else:
				row.add_child(_entry(e, half))
				row = null
		for e in section[1]:
			if not short.has(e):
				add_child(_entry(e, width))


static func _entry_width(e: Array) -> float:
	var caps := DarkRelay.ui_font(700).get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 12.0
	return caps + 8.0 + DarkRelay.ui_font().get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x


## A key cap, then what the key does.
func _entry(e: Array, width: float) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = width
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := DarkRelay.label(e[0], DarkRelay.FS_MICRO, DarkRelay.SIGNAL)
	cap.add_theme_font_override("font", DarkRelay.ui_font(700))
	var box := DarkRelay.inset_style(DarkRelay.R_CHIP)
	box.bg_color = DarkRelay.HULL
	box.border_color = DarkRelay.HULL_EDGE.lightened(0.15)
	box.set_border_width_all(1)
	box.border_width_bottom = 2
	box.set_content_margin_all(2)
	box.content_margin_left = 6
	box.content_margin_right = 6
	cap.add_theme_stylebox_override("normal", box)
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cap)
	var what := DarkRelay.label(e[1], DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(what)
	return row
