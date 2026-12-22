class_name TutorialPanel
extends CanvasLayer

var skip := Button.new()
var exit_button := Button.new()
var proceed := Button.new()
var heading := Label.new()
var prompt := Label.new()
var arrow := Label.new()


func _ready() -> void:
	layer = 12
	var card := PanelContainer.new()
	# Clicks on the card never move the Voyager underneath (Hud.mouse_over_ui).
	card.add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.offset_left = -240
	card.offset_right = 240
	card.offset_top = TopBar.bar_size().y + 8
	card.add_theme_stylebox_override("panel", DarkRelay.window_style())
	var margin := MarginContainer.new()
	card.add_child(margin)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", DarkRelay.SP_2)
	margin.add_child(column)
	column.add_child(heading)
	heading.add_theme_font_override("font", DarkRelay.display_font())
	heading.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	column.add_child(prompt)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_color_override("font_color", DarkRelay.TEXT_2)
	DarkRelay.make_primary(proceed)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", DarkRelay.SP_2)
	column.add_child(buttons)
	for button in [proceed, skip, exit_button]:
		buttons.add_child(button)
		button.focus_mode = Control.FOCUS_NONE
	skip.text = "Skip Step"
	exit_button.text = "Exit Tutorial"
	add_child(arrow)
	arrow.text = "▼"
	arrow.add_theme_font_size_override("font_size", DarkRelay.FS_DISPLAY)
	arrow.add_theme_constant_override("outline_size", 4)
	arrow.modulate = Color.GOLD
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.hide()


func present(number: int, total: int, title: String, text: String, trigger: String) -> void:
	heading.text = "%d / %d   %s" % [number, total, title]
	prompt.text = text
	var finished := trigger == "finish"
	proceed.visible = trigger == "continue" or finished
	proceed.text = "Play A Bot Match" if finished else "Continue"
	skip.disabled = finished
	exit_button.text = "Main Menu" if finished else "Exit Tutorial"


func point_at(camera: Camera3D, target: Variant) -> void:
	arrow.visible = target is Vector3 and camera != null and not camera.is_position_behind(target)
	if arrow.visible:
		var pulse := sin(Time.get_ticks_msec() * 0.006)
		arrow.position = camera.unproject_position(target + Vector3.UP) - Vector2(arrow.size.x / 2, 40 + pulse * 5)
