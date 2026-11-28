class_name LeavePrompt
extends CanvasLayer
## A small "are you sure?" box over the match (Esc opens it). Emits `confirmed`
## on Leave; Stay or Esc closes it. Never changes game state itself.

signal confirmed

var message := "Leave the match?"


func _ready() -> void:
	layer = 20
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var box := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 14)
	box.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	var l := Label.new()
	l.text = message
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	col.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var leave := Button.new()
	leave.text = "Leave"
	leave.custom_minimum_size = Vector2(140, 40)
	leave.pressed.connect(func() -> void:
		confirmed.emit()
		queue_free())
	row.add_child(leave)
	var stay := Button.new()
	stay.text = "Stay"
	stay.custom_minimum_size = Vector2(140, 40)
	stay.pressed.connect(queue_free)
	row.add_child(stay)
	stay.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		queue_free()
