class_name PlaytestNote
extends PanelContainer
## The in-match playtest note box (F3 by default, action "playtest_note").
## The HUD takes a screenshot of the match as the key is pressed (capture()),
## then opens this small box in the lower middle of the screen. The player
## types one line; Enter sends it, Esc (or the key again with an empty box)
## cancels. The match keeps running underneath and mouse clicks still reach
## the game; only the keyboard goes to the box while it is open. It emits
## `submitted`; the HUD sends it to the server (online) or saves it locally
## (PlaytestReports). Never touches game state itself.

signal submitted(text: String, jpg: PackedByteArray)
signal closed

const WIDTH := 560.0
## Screenshots are scaled down to at most this wide before JPEG encoding,
## which keeps one around 60-150 KB.
const SHOT_WIDTH := 1024
const SHOT_QUALITY := 0.65

var line: LineEdit
var _shot_label: Label
var _jpg := PackedByteArray()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 10)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.label("PLAYTEST NOTE", DarkRelay.FS_BODY, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_shot_label = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	head.add_child(_shot_label)
	line = LineEdit.new()
	line.max_length = PlaytestReports.MAX_TEXT
	line.placeholder_text = "What happened, or what felt off? Enter sends, Esc cancels"
	line.custom_minimum_size = Vector2(WIDTH - 24, 34)
	line.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	# Tab stays in the box instead of moving focus away.
	line.focus_next = NodePath(".")
	line.focus_previous = NodePath(".")
	line.text_submitted.connect(func(_t: String) -> void: _submit())
	col.add_child(line)
	var sent := DarkRelay.label("Sent with your name, Voyager, map, match time and a screenshot. The match keeps running.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	sent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sent)


func is_open() -> bool:
	return visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible and is_inside_tree():
		_keep_typing.call_deferred()


## The match ending hides the HUD, which takes the cursor out of the text box:
## back to the note that was being written.
func _keep_typing() -> void:
	if is_visible_in_tree() and line != null and not line.has_focus():
		line.grab_focus()


## Opens the box with the screenshot taken as the key was pressed (may be empty).
func open(jpg: PackedByteArray) -> void:
	_jpg = jpg
	_shot_label.text = "Screenshot Taken" if not jpg.is_empty() else "No Screenshot"
	line.text = ""
	visible = true
	line.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	line.release_focus()
	_jpg = PackedByteArray()
	closed.emit()


func _submit() -> void:
	var t := PlaytestReports.clean_text(line.text)
	if t == "":
		close()
		return
	var jpg := _jpg
	close()
	submitted.emit(t, jpg)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	# Esc closes the box before anything else sees it (no leave prompt).
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		close()
	elif Keybinds.pressed(event, "playtest_note") and line.text.strip_edges() == "":
		get_viewport().set_input_as_handled()
		close()


## Keys the text box didn't use (F-keys, for example) stop here, so typing
## never casts, buys, restarts or opens anything in the match.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey:
		get_viewport().set_input_as_handled()


## The match as it looks right now, as a JPEG no wider than SHOT_WIDTH, or
## empty when there is nothing to capture (a headless run).
static func capture(vp: Viewport) -> PackedByteArray:
	if vp == null or DisplayServer.get_name() == "headless":
		return PackedByteArray()
	var tex := vp.get_texture()
	if tex == null:
		return PackedByteArray()
	var img := tex.get_image()
	if img == null or img.is_empty():
		return PackedByteArray()
	if img.get_width() > SHOT_WIDTH:
		var h := int(round(img.get_height() * float(SHOT_WIDTH) / img.get_width()))
		img.resize(SHOT_WIDTH, h, Image.INTERPOLATE_BILINEAR)
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	var jpg := img.save_jpg_to_buffer(SHOT_QUALITY)
	if jpg.size() > PlaytestReports.MAX_JPG_BYTES:
		jpg = img.save_jpg_to_buffer(0.4)
	return jpg if jpg.size() <= PlaytestReports.MAX_JPG_BYTES else PackedByteArray()
