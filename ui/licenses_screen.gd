class_name LicensesScreen
extends CanvasLayer
## The licenses of what the game is built with: the Godot engine, the parts
## inside it and the text font. Their terms ask for these notices to come with
## every copy of the game. Opened from Settings > Gameplay > About, over the
## Settings panel. Esc or Close shuts it.

const FONT_LICENSE := "res://art/fonts/OFL-Inter.txt"
const PANEL_SIZE := Vector2(760, 620)
const SCREEN_MARGIN := 16.0

var text_box := TextEdit.new()
var _panel := PanelContainer.new()


## Opens the window over everything; returns it.
static func open(tree: SceneTree) -> LicensesScreen:
	for n in tree.root.get_children():
		if n is LicensesScreen and not n.is_queued_for_deletion():
			return n
	var s := LicensesScreen.new()
	tree.root.add_child(s)
	return s


## Every notice, the engine's own first.
static func notices() -> String:
	var parts: PackedStringArray = [
		"The Relay is made with Godot Engine (godotengine.org).",
		Engine.get_license_text().strip_edges(),
		"THE INTER FONT",
		FileAccess.get_file_as_string(FONT_LICENSE).strip_edges(),
		"PARTS INSIDE GODOT ENGINE",
	]
	for part: Dictionary in Engine.get_copyright_info():
		var lines: PackedStringArray = [part.name]
		for piece: Dictionary in part.parts:
			for holder: String in piece.copyright:
				lines.append("© " + holder)
			lines.append("License: " + piece.license)
		parts.append("\n".join(lines))
	var texts := Engine.get_license_info()
	for id: String in texts:
		parts.append("LICENSE: %s\n\n%s" % [id, String(texts[id]).strip_edges()])
	return "\n\n".join(parts)


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel.add_theme_stylebox_override("panel", DarkRelay.window_style())
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_5)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DarkRelay.SP_3)
	margin.add_child(box)
	box.add_child(DarkRelay.title_label("Licenses", DarkRelay.FS_TITLE))
	text_box.editable = false
	text_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_box.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	text_box.add_theme_color_override("font_readonly_color", DarkRelay.TEXT_2)
	text_box.text = notices()
	box.add_child(text_box)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(160, DarkRelay.H_MD)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(queue_free)
	box.add_child(close)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_panel.custom_minimum_size = PANEL_SIZE.min(get_viewport().get_visible_rect().size - Vector2.ONE * SCREEN_MARGIN * 2.0)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		queue_free()


## Keys must not reach the match under it.
func _unhandled_input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
