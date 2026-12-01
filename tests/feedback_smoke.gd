extends Node
## Smoke test for the main menu's Feedback / Report bug form:
##   godot --headless --path . res://tests/feedback_smoke.tscn
## or, with a display, to also save screenshots at 1280x720:
##   godot --path . res://tests/feedback_smoke.tscn -- /tmp/shots
## Runs a fake Discord webhook on 127.0.0.1:PORT (pointed at through the
## RELAY_FEEDBACK_WEBHOOK environment variable), opens the form from the menu,
## sends a bug report with system info and checks what arrived (embed, mentions
## off, log.txt attached), checks the cooldown, a report without system info
## (plain JSON, no attachment), a failed send keeping the text, the message
## cap, that the form fits 1280x720 and that Esc closes it. Also checks which
## feedback.cfg an export bundles when the project folder has none.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const PORT := 7803
const SIZE := Vector2i(1280, 720)

var _failures := 0
var _dir := ""
var _server := TCPServer.new()
## The last request the fake webhook received: {"head": String, "body": String}.
var _got := {}
## HTTP status the fake webhook answers with.
var _reply_code := 204
## True once _serve_one has answered.
var _served := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
		DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	OS.set_environment(FeedbackReport.ENV_VAR, "http://127.0.0.1:%d/api/webhooks/test" % PORT)
	_server.listen(PORT, "127.0.0.1")
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await _wait(0.05)
		t += 0.05
	return cond.call()


func _finish() -> void:
	_server.stop()
	OS.unset_environment(FeedbackReport.ENV_VAR)
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _shot(file: String) -> void:
	if _dir == "" or DisplayServer.get_name() == "headless":
		return
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("wrote ", _dir.path_join(file))


## Serves one HTTP request on the fake webhook, storing it in _got.
func _serve_one() -> void:
	_got = {}
	_served = false
	var ok: bool = await _until(func() -> bool: return _server.is_connection_available(), 10.0)
	if not ok:
		_served = true
		return
	var peer := _server.take_connection()
	var data := PackedByteArray()
	var head_end := -1
	var length := 0
	var t := 0.0
	while t < 5.0:
		peer.poll()
		var n := peer.get_available_bytes()
		if n > 0:
			data.append_array(peer.get_data(n)[1])
			var text := data.get_string_from_utf8()
			head_end = text.find("\r\n\r\n")
			if head_end >= 0:
				for line in text.left(head_end).split("\r\n"):
					if line.to_lower().begins_with("content-length:"):
						length = int(line.split(":")[1].strip_edges())
				if data.size() >= head_end + 4 + length:
					break
		await _wait(0.02)
		t += 0.02
	var all := data.get_string_from_utf8()
	_got = {"head": all.left(head_end), "body": all.substr(head_end + 4)}
	var reason := "No Content" if _reply_code == 204 else "Error"
	peer.put_data(("HTTP/1.1 %d %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % [_reply_code, reason]).to_utf8_buffer())
	await _wait(0.1)
	peer.disconnect_from_host()
	_served = true


func _json_part(body: String) -> Dictionary:
	var start := body.find("{")
	var end := body.find("\r\n--", start)
	var text := body.substr(start, end - start) if end > 0 else body.substr(start)
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


func _press_send(form: FeedbackForm) -> void:
	form._send.pressed.emit()


## The export plugin's choice of feedback.cfg for builds made without one.
func _check_export_config() -> void:
	var dir := OS.get_user_data_dir().path_join("feedback_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var empty := dir.path_join("empty.cfg")
	var good := dir.path_join("good.cfg")
	var f := FileAccess.open(empty, FileAccess.WRITE)
	f.store_string("[discord]\nwebhook_url=\"\"\n")
	f.close()
	f = FileAccess.open(good, FileAccess.WRITE)
	f.store_string("[discord]\nwebhook_url=\"https://example.invalid/api/webhooks/1/x\"\n")
	f.close()
	var saved := OS.get_environment(FeedbackReport.EXPORT_CONFIG_ENV)
	OS.unset_environment(FeedbackReport.EXPORT_CONFIG_ENV)
	_check(FeedbackReport.export_config_path([dir.path_join("missing.cfg"), empty, good]) == good,
		"export skips missing and empty feedback.cfg files and bundles one with a URL")
	_check(FeedbackReport.export_config_path([empty]) == "", "export bundles nothing when no feedback.cfg has a URL")
	OS.set_environment(FeedbackReport.EXPORT_CONFIG_ENV, good)
	_check(FeedbackReport.export_config_path([]) == good, "%s points the export at a feedback.cfg" % FeedbackReport.EXPORT_CONFIG_ENV)
	if saved == "":
		OS.unset_environment(FeedbackReport.EXPORT_CONFIG_ENV)
	else:
		OS.set_environment(FeedbackReport.EXPORT_CONFIG_ENV, saved)


func _run() -> void:
	_check_export_config()
	await _wait(0.5)
	get_tree().root.size = SIZE
	await _wait(0.3)
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return
	var button: Button = null
	for b in menu._main_box.get_children():
		if b is Button and b.text == "Feedback / Report Bug":
			button = b
	_check(button != null, "the main menu has a Feedback / Report bug button")
	if button == null:
		_finish()
		return
	await _shot("feedback_menu.png")
	button.pressed.emit()
	await _wait(0.3)
	var form: FeedbackForm = menu.get_node_or_null("FeedbackForm")
	_check(form != null, "the button opens the form")
	if form == null:
		_finish()
		return
	button.pressed.emit()
	await _wait(0.1)
	var forms := menu.find_children("FeedbackForm*", "", false, false)
	_check(forms.size() == 1, "pressing it again doesn't open a second form")

	_check(form._url.begins_with("http://127.0.0.1"), "the webhook URL comes from %s" % FeedbackReport.ENV_VAR)
	_check(form._send.disabled, "Send is off while the message is empty")
	_check(form.report.kind == FeedbackReport.KIND_BUG and form._bug.button_pressed, "Bug is picked by default")
	_check(form._info.button_pressed, "system info is attached by default")
	_check(form.report.info.has("Game version") and form.report.info.has("OS"), "system info has the version and OS (%s)" % form.report.info.get("Game version", "?"))

	# Fits 1280x720 with the preview open (the tallest the form gets).
	form._toggle_preview()
	await _wait(0.2)
	var r := form._panel.get_global_rect()
	_check(Rect2(Vector2.ZERO, Vector2(SIZE)).encloses(r), "the form fits 1280x720 with the preview open (%s)" % r)
	await _shot("feedback_form_preview.png")
	form._toggle_preview()

	# The message is capped.
	form._text.text = "x".repeat(FeedbackReport.MAX_MESSAGE + 200)
	form._text.text_changed.emit()
	_check(form._text.text.length() == FeedbackReport.MAX_MESSAGE, "the message is capped at %d characters" % FeedbackReport.MAX_MESSAGE)

	# A bug report with system info: multipart with log.txt (when there is a log).
	form._text.text = "Flashpoint's W went through a wall @everyone"
	form._text.text_changed.emit()
	form._name.text = "Tester"
	_check(not form._send.disabled, "Send is on once there is text")
	await _shot("feedback_form.png")
	_reply_code = 204
	_serve_one()
	_press_send(form)
	await _until(func() -> bool: return _served, 12.0)
	_check(not _got.is_empty(), "the report reaches the webhook")
	if not _got.is_empty():
		var head: String = _got["head"]
		var body: String = _got["body"]
		_check(head.begins_with("POST /api/webhooks/test"), "it's a POST to the webhook URL")
		var has_log := form.report.log_text != ""
		if has_log:
			_check(head.contains("multipart/form-data") and body.contains("filename=\"log.txt\""), "the recent log is attached as log.txt")
		else:
			print("NOTE  no log file in this run, so no log.txt to check")
		var p := _json_part(body)
		var embed: Dictionary = p.get("embeds", [{}])[0]
		_check(embed.get("title", "") == "Bug report", "the embed is titled Bug report")
		_check(str(embed.get("description", "")).contains("went through a wall"), "the embed holds the message")
		_check(p.get("allowed_mentions", {}).get("parse", null) == [], "mentions are switched off (no @everyone pings)")
		var names := []
		for f in embed.get("fields", []):
			names.append(f.get("name", ""))
		_check("From" in names and "Game version" in names and "OS" in names, "the embed lists the name and system info (%s)" % ", ".join(names))
	var done: bool = await _until(func() -> bool: return form._status.text.begins_with("Sent"), 3.0)
	_check(done, "the form says it was sent (%s)" % form._status.text)
	_check(form._text.text == "", "the text box clears after sending")

	# Cooldown.
	form._text.text = "Second one"
	form._text.text_changed.emit()
	_press_send(form)
	_check(form._status.text.contains("Try again in"), "a second report right away waits for the cooldown")

	# Without system info: plain JSON, no attachment, no info fields.
	FeedbackForm._last_sent_msec = -1000000
	form._set_kind(FeedbackReport.KIND_FEEDBACK)
	form._info.button_pressed = false
	await _wait(0.1)
	_check(form.report.info.is_empty() and form.report.log_text == "", "unticking system info drops it")
	_serve_one()
	_press_send(form)
	await _until(func() -> bool: return _served, 12.0)
	if not _got.is_empty():
		_check(_got["head"].contains("application/json") and not _got["body"].contains("log.txt"), "without system info it's plain JSON with no log")
		var p2 := _json_part(_got["body"])
		var e2: Dictionary = p2.get("embeds", [{}])[0]
		var only_from := true
		for f in e2.get("fields", []):
			only_from = only_from and f.get("name", "") == "From"
		_check(e2.get("title", "") == "Feedback" and only_from, "the embed is titled Feedback and has no system info fields")
	else:
		_check(false, "the feedback report reaches the webhook")
	await _until(func() -> bool: return not form._sending, 3.0)

	# A rejected send keeps the text.
	FeedbackForm._last_sent_msec = -1000000
	form._text.text = "This one fails"
	form._text.text_changed.emit()
	_reply_code = 500
	_serve_one()
	_press_send(form)
	await _until(func() -> bool: return _served, 12.0)
	var failed: bool = await _until(func() -> bool: return form._status.text.contains("HTTP 500"), 3.0)
	_check(failed, "a rejected report says so (%s)" % form._status.text)
	_check(form._text.text == "This one fails" and not form._send.disabled, "the text is kept and Send is back on to retry")

	# No URL: Send stays off and the form says reports aren't set up.
	OS.unset_environment(FeedbackReport.ENV_VAR)
	if FeedbackReport.webhook_url() == "":
		form.close()
		await _wait(0.2)
		menu._open_feedback()
		await _wait(0.2)
		var f2: FeedbackForm = menu.get_node_or_null("FeedbackForm")
		f2._text.text = "hello"
		f2._text.text_changed.emit()
		_check(f2._send.disabled and f2._status.text.contains("aren't set up"), "with no webhook set up, Send stays off and the form says why")
		form = f2
	else:
		print("NOTE  a feedback.cfg is present, so the not-set-up check is skipped")

	# Esc closes it.
	var ev := InputEventAction.new()
	ev.action = "main_menu"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.3)
	_check(not is_instance_valid(form) or form.is_queued_for_deletion() or menu.get_node_or_null("FeedbackForm") == null, "Esc closes the form")
	_check(menu._main_box.visible, "the main menu is still there")
	_finish()
