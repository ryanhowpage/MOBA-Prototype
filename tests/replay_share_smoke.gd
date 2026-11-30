extends Node
## Smoke test for downloading a server's replays (--replay-share). Record a
## match on a sharing server, then run this against it:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=20 \
##     --record --replay-dir=/tmp/relay_share --replay-share &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=25
##   godot --headless --path . res://tests/replay_share_smoke.tscn -- --port=7777 --into=/tmp/relay_got
## It checks: the list request answers with the server's replays; ReplayFetch
## downloads them into --into and they load as replays; a second fetch gets
## nothing new; requests for anything but a replay file (other paths, "..",
## other files) are refused; only replay-looking names pass valid_name.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _port := DedicatedServer.DEFAULT_PORT
var _into := "/tmp/relay_got"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--into="):
			_into = a.get_slice("=", 1)
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_check(ReplayShare.valid_name("replay_2026-11-30T03-09-30_spire.rrep"), "a recorder's file name is valid")
	for bad in ["../client.cfg", "replay_x.rrep/../../a", "replay_..rrep.cfg", "x.rrep", "replay_a b.rrep", "/etc/passwd"]:
		_check(not ReplayShare.valid_name(bad), "\"%s\" is refused" % bad)

	var list := await _http_get("/replays")
	_check(list[0] == 200, "the list answers (%d)" % list[0])
	var rows = JSON.parse_string(list[1].get_string_from_utf8()) if list[0] == 200 else null
	_check(rows is Array and rows.size() >= 1, "it lists the recorded replays (%s)" % [rows.size() if rows is Array else "none"])
	for path in ["/replays/..%2Fclient.cfg", "/replays/../../project.godot", "/project.godot", "/replays/nope.rrep"]:
		var r := await _http_get(path)
		_check(r[0] == 404, "%s is refused (%d)" % [path, r[0]])

	for f in DirAccess.get_files_at(_into) if DirAccess.dir_exists_absolute(_into) else []:
		DirAccess.remove_absolute(_into + "/" + f)
	var got := await _fetch()
	_check(got[1] == "" and got[0] == (rows.size() if rows is Array else -1),
		"ReplayFetch downloads every replay (%d, %s)" % [got[0], got[1]])
	var files := ReplayRecorder.list(_into)
	var ok := not files.is_empty()
	for f in files:
		var data := ReplayRecorder.load_file(f.path)
		ok = ok and not data.is_empty() and data.messages.size() > 10
	_check(ok, "the downloaded files load as replays (%d)" % files.size())
	_check(Array(DirAccess.get_files_at(_into)).all(func(n): return not n.ends_with(".part")), "no partial files are left")
	var again := await _fetch()
	_check(again[0] == 0 and again[1] == "", "a second fetch gets nothing new")
	_finish()


func _fetch() -> Array:
	var f := ReplayFetch.new()
	add_child(f)
	var out := [-1, "no answer"]
	f.finished.connect(func(n: int, e: String) -> void:
		out[0] = n
		out[1] = e)
	f.start("127.0.0.1", _port, _into)
	while out[1] == "no answer":
		await get_tree().process_frame
	return out


## A raw GET (no URL clean-up, so ".." reaches the server as typed):
## [status code, body].
func _http_get(path: String) -> Array:
	var tcp := StreamPeerTCP.new()
	tcp.connect_to_host("127.0.0.1", _port)
	var end := Time.get_ticks_msec() + 5000
	while tcp.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < end:
		tcp.poll()
		await get_tree().process_frame
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return [0, PackedByteArray()]
	tcp.put_data(("GET %s HTTP/1.1\r\nHost: x\r\n\r\n" % path).to_ascii_buffer())
	var buf := PackedByteArray()
	while Time.get_ticks_msec() < end:
		tcp.poll()
		var n := tcp.get_available_bytes()
		if n > 0:
			buf.append_array(tcp.get_data(n)[1])
		elif tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		await get_tree().process_frame
	var text := buf.get_string_from_ascii()
	var split := text.find("\r\n\r\n")
	var code := text.get_slice(" ", 1).to_int()
	return [code, buf.slice(split + 4) if split >= 0 else PackedByteArray()]


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
