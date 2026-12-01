extends Node
## Headless test for posting F3 playtest notes to Discord (core/playtest_relay.gd):
##   godot --headless --path . res://tests/playtest_relay_smoke.tscn
## Runs a fake Discord webhook on 127.0.0.1:PORT (through RELAY_FEEDBACK_WEBHOOK),
## saves two notes (one with a screenshot) and checks: both are posted oldest
## first as embeds with mentions off, the screenshot goes as an attachment,
## sent notes aren't posted again, a failed send leaves the note for the next
## run, and that next run sends it.
## Prints PASS/FAIL lines; exits 1 on any failure.

const PORT := 7804

var _failures := 0
var _server := TCPServer.new()
## Requests the fake webhook got: [{"head", "body"}].
var _got: Array = []
var _reply_code := 204


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var stamp := Time.get_ticks_usec()
	PlaytestReports.folder_override = "user://test_relay_reports_%d" % stamp
	PlaytestRelay.sent_file_override = "user://test_relay_sent_%d.cfg" % stamp
	PlaytestRelay.allow_headless = true
	OS.set_environment(FeedbackReport.ENV_VAR, "http://127.0.0.1:%d/api/webhooks/test" % PORT)
	_server.listen(PORT, "127.0.0.1")
	await _run()
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	_server.stop()
	OS.unset_environment(FeedbackReport.ENV_VAR)
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Answers webhook requests for `seconds`, appending each to _got.
func _serve_for(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		if _server.is_connection_available():
			await _serve(_server.take_connection())
		await _wait(0.05)
		t += 0.05


func _serve(peer: StreamPeerTCP) -> void:
	var data := PackedByteArray()
	var head_end := -1
	var length := 0
	var t := 0.0
	while t < 5.0:
		peer.poll()
		var n := peer.get_available_bytes()
		if n > 0:
			data.append_array(peer.get_data(n)[1])
			var text := data.get_string_from_ascii()
			head_end = text.find("\r\n\r\n")
			if head_end >= 0:
				for line in text.left(head_end).split("\r\n"):
					if line.to_lower().begins_with("content-length:"):
						length = int(line.split(":")[1].strip_edges())
				if data.size() >= head_end + 4 + length:
					break
		await _wait(0.02)
		t += 0.02
	var all := data.get_string_from_ascii()
	_got.append({"head": all.left(head_end), "body": all.substr(head_end + 4)})
	peer.put_data(("HTTP/1.1 %d X\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % _reply_code).to_utf8_buffer())
	await _wait(0.1)
	peer.disconnect_from_host()


func _json_part(body: String) -> Dictionary:
	var start := body.find("{")
	var end := body.find("\r\n--", start)
	var parsed = JSON.parse_string(body.substr(start, end - start) if end > 0 else body.substr(start))
	return parsed if parsed is Dictionary else {}


func _run() -> void:
	var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.3, 0.6))
	var jpg := img.save_jpg_to_buffer(0.7)
	PlaytestReports.save("Shop froze @everyone", {"Player": "Willard", "Voyager": "Ion", "Map": "Prime"}, jpg)
	await _wait(1.1)
	PlaytestReports.save("Minions stuck at tower", {"Player": "Willard"}, PackedByteArray())
	_check(PlaytestRelay.pending().size() == 2, "two saved notes are waiting to be sent")

	PlaytestRelay.kick(get_tree())
	await _serve_for(PlaytestRelay.SEND_GAP + 2.5)
	_check(_got.size() == 2, "both notes reach the webhook (%d requests)" % _got.size())
	if _got.size() == 2:
		var first := _json_part(_got[0]["body"])
		var embed: Dictionary = first.get("embeds", [{}])[0]
		_check(str(embed.get("description", "")).begins_with("Shop froze"), "the oldest note goes first")
		_check(str(embed.get("title", "")).begins_with("Playtest note"), "it's titled as a playtest note")
		_check(first.get("allowed_mentions", {}).get("parse", ["x"]).is_empty(), "mentions are switched off")
		var names := (embed.get("fields", []) as Array).map(func(f): return f.get("name"))
		_check(names.has("Player") and names.has("Voyager") and names.has("Map"), "the embed lists the player, Voyager and map")
		_check(_got[0]["head"].contains("multipart/form-data") and _got[0]["body"].contains("filename=\"screenshot.jpg\""), "the screenshot is attached")
		_check(str(embed.get("image", {}).get("url", "")) == "attachment://screenshot.jpg", "the embed shows the screenshot")
		_check(_got[1]["head"].contains("application/json"), "a note without a screenshot is plain JSON")
	_check(PlaytestRelay.pending().is_empty(), "sent notes are remembered")

	_got.clear()
	PlaytestRelay.kick(get_tree())
	await _serve_for(1.5)
	_check(_got.is_empty(), "sent notes aren't posted again")

	_reply_code = 500
	PlaytestReports.save("Lag spike in mid", {"Player": "Willard"}, PackedByteArray())
	PlaytestRelay.kick(get_tree())
	await _serve_for(1.5)
	_check(_got.size() == 1 and PlaytestRelay.pending().size() == 1, "a failed send leaves the note waiting")

	_got.clear()
	_reply_code = 204
	PlaytestRelay.kick(get_tree())
	await _serve_for(1.5)
	_check(_got.size() == 1 and PlaytestRelay.pending().is_empty(), "the next run sends it")
