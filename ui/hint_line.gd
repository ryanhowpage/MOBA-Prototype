class_name HintLine
extends HFlowContainer
## A line of help text with its keys drawn as keycaps. "{key:recall}" shows the
## key bound to that action, and *words between stars* are bright.


func show_text(text: String, font_size := DarkRelay.FS_BODY) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", 0)
	add_theme_constant_override("v_separation", 2)
	var bright := false
	for word in text.split(" ", false):
		var tail := ""
		if word.begins_with("{key:"):
			tail = word.get_slice("}", 1)
			add_child(_cap(Keybinds.label(word.get_slice("}", 0).trim_prefix("{key:")), font_size))
			word = tail
		if word.begins_with("*"):
			bright = true
			word = word.substr(1)
		var ends := word.contains("*")
		var l := DarkRelay.label(word.replace("*", "") + " ", font_size, DarkRelay.SIGNAL if bright else DarkRelay.TEXT_2)
		if bright:
			l.add_theme_font_override("font", DarkRelay.ui_font(700))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		if ends:
			bright = false


func _cap(key: String, font_size: int) -> Label:
	var l := DarkRelay.label(key if key != "" else "Unbound", font_size - 2)
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = DarkRelay.INSET
	box.border_color = DarkRelay.TEXT_3
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = 8
	box.content_margin_right = 8
	l.add_theme_stylebox_override("normal", box)
	return l
