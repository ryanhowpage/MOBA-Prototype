class_name FeedbackForm
extends CanvasLayer
## The Feedback / Report bug form, opened from the main menu. The player picks
## Bug or Feedback, writes a message, optionally adds their name, and chooses
## whether to attach system info (version, OS, screen, GPU, the last log
## lines). "See what's attached" shows exactly what will be sent. Send posts it
## to Ryan's Discord channel through FeedbackReport (ui/feedback_report.gd).
##
## One report every SEND_COOLDOWN seconds. A failed send keeps the text so the
## player can try again. Esc or Cancel closes it. Sized to fit 1280x720.

signal closed

## Seconds between reports from this copy of the game.
const SEND_COOLDOWN := 30.0
const REQUEST_TIMEOUT := 15.0
const PLACEHOLDER_BUG := "What happened, and what did you expect instead? Steps to make it happen again help a lot."
const PLACEHOLDER_FEEDBACK := "What do you enjoy, what feels off, what would you change?"

## Ticks (msec) of the last successful send; survives reopening the menu.
static var _last_sent_msec := -1000000

var report := FeedbackReport.new()
var _url := ""
var _panel: PanelContainer
var _bug: Button
var _feedback: Button
var _text: TextEdit
var _name: LineEdit
var _info: CheckBox
var _preview_toggle: Button
var _preview: TextEdit
var _count: Label
var _status: Label
var _send: Button
var _http: HTTPRequest
var _sending := false


func _ready() -> void:
	layer = 40
	_url = FeedbackReport.webhook_url()
	_build()
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	_set_kind(FeedbackReport.KIND_BUG)
	_refresh_info()
	if _url == "":
		_set_status("Reports aren't set up in this build yet (no feedback.cfg).", true)
	_text.grab_focus.call_deferred()
	Audio.play_ui("ui_open")


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", DarkRelay.window_style())
	_panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Feedback / Report Bug"
	title.add_theme_font_override("font", DarkRelay.display_font())
	title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	box.add_child(title)

	var kind_row := HBoxContainer.new()
	kind_row.add_theme_constant_override("separation", 8)
	box.add_child(kind_row)
	var group := ButtonGroup.new()
	_bug = _kind_button("Bug", group, FeedbackReport.KIND_BUG)
	kind_row.add_child(_bug)
	_feedback = _kind_button("Feedback", group, FeedbackReport.KIND_FEEDBACK)
	kind_row.add_child(_feedback)

	_text = TextEdit.new()
	_text.custom_minimum_size = Vector2(0, 160)
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.text_changed.connect(_on_text_changed)
	box.add_child(_text)
	_count = Label.new()
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_count.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.55))
	box.add_child(_count)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	box.add_child(name_row)
	var name_label := Label.new()
	name_label.text = "Your Name (Optional)"
	name_label.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	name_row.add_child(name_label)
	_name = LineEdit.new()
	_name.max_length = FeedbackReport.MAX_NAME
	_name.placeholder_text = "Your Discord name, so Ryan can reply"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 10)
	box.add_child(info_row)
	_info = CheckBox.new()
	_info.text = "Attach System Info And Recent Log"
	_info.button_pressed = true
	_info.tooltip_text = "Game version, OS, CPU, graphics card, screen and window size, and the last %d lines of the game's log." % FeedbackReport.LOG_LINES
	_info.toggled.connect(func(_on: bool) -> void: _refresh_info())
	info_row.add_child(_info)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(spacer)
	_preview_toggle = Button.new()
	_preview_toggle.text = "See What's Attached"
	_preview_toggle.flat = true
	_preview_toggle.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	_preview_toggle.pressed.connect(_toggle_preview)
	info_row.add_child(_preview_toggle)

	_preview = TextEdit.new()
	_preview.editable = false
	_preview.custom_minimum_size = Vector2(0, 150)
	_preview.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_preview.visible = false
	box.add_child(_preview)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(520, 0)
	box.add_child(_status)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(140, 44)
	cancel.pressed.connect(close)
	buttons.add_child(cancel)
	_send = Button.new()
	_send.text = "Send"
	_send.custom_minimum_size = Vector2(140, 44)
	_send.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	_send.pressed.connect(send)
	buttons.add_child(_send)
	_update_send()


func _kind_button(text: String, group: ButtonGroup, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(140, 38)
	# Make the picked one obvious: lit border and text.
	b.add_theme_stylebox_override("pressed", DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 6))
	b.add_theme_color_override("font_pressed_color", DarkRelay.UI_LINE)
	b.add_theme_color_override("font_hover_pressed_color", DarkRelay.UI_LINE)
	b.pressed.connect(_set_kind.bind(kind))
	return b


func _set_kind(kind: String) -> void:
	report.kind = kind
	_bug.set_pressed_no_signal(kind == FeedbackReport.KIND_BUG)
	_feedback.set_pressed_no_signal(kind == FeedbackReport.KIND_FEEDBACK)
	_text.placeholder_text = PLACEHOLDER_BUG if kind == FeedbackReport.KIND_BUG else PLACEHOLDER_FEEDBACK


func _on_text_changed() -> void:
	if _text.text.length() > FeedbackReport.MAX_MESSAGE:
		var col := _text.get_caret_column()
		var line := _text.get_caret_line()
		_text.text = _text.text.left(FeedbackReport.MAX_MESSAGE)
		_text.set_caret_line(mini(line, _text.get_line_count() - 1))
		_text.set_caret_column(col)
	_update_send()


func _refresh_info() -> void:
	report.include_info = _info.button_pressed
	report.collect(get_tree())
	_preview.text = report.info_preview()


func _toggle_preview() -> void:
	_preview.visible = not _preview.visible
	_preview_toggle.text = "Hide What's Attached" if _preview.visible else "See What's Attached"


func _update_send() -> void:
	_text.editable = not _sending
	var n := _text.text.strip_edges().length()
	_count.text = "%d / %d" % [_text.text.length(), FeedbackReport.MAX_MESSAGE]
	_send.disabled = _sending or _url == "" or n == 0


func _set_status(text: String, is_error := false) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5) if is_error else Color(0.6, 1.0, 0.75))


## Seconds until another report may be sent (0 when it may).
static func cooldown_left() -> float:
	return maxf(0.0, SEND_COOLDOWN - (Time.get_ticks_msec() - _last_sent_msec) / 1000.0)


func send() -> void:
	if _sending or _url == "":
		return
	if _text.text.strip_edges() == "":
		_set_status("Write a few words first.", true)
		return
	var wait := cooldown_left()
	if wait > 0.0:
		_set_status("You just sent one. Try again in %d seconds." % ceili(wait), true)
		return
	report.message = _text.text
	report.player_name = _name.text
	_refresh_info()
	var parts := report.request_parts()
	var err := _http.request_raw(_url, parts["headers"], HTTPClient.METHOD_POST, parts["body"])
	if err != OK:
		_set_status("Couldn't start sending (error %d). Check your connection and try again." % err, true)
		return
	_sending = true
	_update_send()
	_set_status("Sending...")


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_sending = false
	if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
		_last_sent_msec = Time.get_ticks_msec()
		_text.text = ""
		_update_send()
		_set_status("Sent. Thanks! Ryan reads every one.")
		Audio.play_ui("ui_confirm")
		return
	_update_send()
	if result != HTTPRequest.RESULT_SUCCESS:
		_set_status("Couldn't reach the report server. Check your internet connection and try again; your text is still here.", true)
	elif code == 429:
		_set_status("Too many reports right now. Wait a minute and try again; your text is still here.", true)
	else:
		_set_status("The report wasn't accepted (HTTP %d). Your text is still here; let Ryan know if this keeps happening." % code, true)


func close() -> void:
	if _http != null:
		_http.cancel_request()
	Audio.play_ui("ui_close")
	closed.emit()
	queue_free()


## Esc closes the form before the menu (or anything else) sees it.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu"):
		# The Settings panel (F10) sits on top and closes first.
		if Audio._settings_panel != null and Audio._settings_panel.is_open():
			return
		close()
		get_viewport().set_input_as_handled()
