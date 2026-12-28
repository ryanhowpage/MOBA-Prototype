class_name DeleteReplaysPrompt
extends CanvasLayer
## Asks before replay files on this computer are deleted, then moves them to
## the Recycle Bin. The Replays lists open one (ui/spectator_home.gd and
## ui/main_menu.gd). Keep or Esc closes the box and changes nothing. Recordings
## on a server are never touched.

## The box is gone and the files were dealt with: how many were deleted, and
## how many couldn't be (another program has them open).
signal finished(deleted: int, failed: int)

## Deleting more files than this takes long enough to say so first.
const MANY := 20

## The question, in the words of the screen that asks.
var message := ""
var delete_text := "Delete"
## Called just before deleting, so the screen can let go of the files.
var before := Callable()
var _paths: Array = []
var _label: Label
var _buttons := HBoxContainer.new()


## `files` are ReplayRecorder.list rows.
func _init(files: Array, question: String) -> void:
	_paths = files.map(func(f: Dictionary) -> String: return f.path)
	message = question
	delete_text = "Delete" if files.size() == 1 else "Delete All"


## What `files` take up: "12.3 MB".
static func size_text(files: Array) -> String:
	return "%.1f MB" % (files.reduce(func(sum: int, f: Dictionary) -> int: return sum + int(f.bytes), 0) / 1048576.0)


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
	box.set_content_margin_all(DarkRelay.SP_6)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_4)
	panel.add_child(col)
	_label = DarkRelay.label(message, DarkRelay.FS_SUB)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_label)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", DarkRelay.SP_4)
	col.add_child(_buttons)
	_button(delete_text, _delete)
	_button("Keep", queue_free).grab_focus.call_deferred()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = text.replace(" ", "")
	b.text = text
	b.custom_minimum_size = Vector2(160.0, DarkRelay.H_MD)
	b.pressed.connect(action)
	_buttons.add_child(b)
	return b


func _delete() -> void:
	if _paths.size() > MANY:
		_buttons.hide()
		_label.text = "Deleting %d Replays…" % _paths.size()
		set_process_unhandled_input(false)
		# The window stands still while the files go, so draw this first.
		for i in 3:
			await get_tree().process_frame
	if before.is_valid():
		before.call()
	var deleted := 0
	for path in _paths:
		if ReplayRecorder.move_to_trash(path):
			deleted += 1
	finished.emit(deleted, _paths.size() - deleted)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		queue_free()
