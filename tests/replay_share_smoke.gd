extends Node
## Smoke test for downloading a server's replays (--replay-share). Record a
## match on a sharing server, then run this against it:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=20 \
##     --record --replay-dir=/tmp/relay_share --replay-share --decision-log --admin-password=ref &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=25
##   godot --headless --path . res://tests/replay_share_smoke.tscn -- --port=7777 --into=/tmp/relay_got
## It checks: the list request answers with the server's replays; ReplayFetch
## downloads them into --into and they load as replays; a second fetch gets
## nothing new; requests for anything but a replay file (other paths, "..",
## other files) are refused; only replay-looking names pass valid_name;
## /dlogs answers only with the right X-Relay-Key (--key, default "ref").
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _port := DedicatedServer.DEFAULT_PORT
var _into := "/tmp/relay_got"
var _key := "ref"


func _ready() -> void:
	var transfer := {"age": 9.0, "left": 12}
	_check(ReplayShare._transfer_active(transfer, 2.0, 13) and transfer.age == 0.0, "Progress resets the send timeout")
	_check(not ReplayShare._transfer_active(transfer, ReplayShare.SEND_IDLE_TIMEOUT, 12), "Stalled downloads release their slots")
	_slow_reader()
	_run.call_deferred()


## Someone who asks for a long list and never reads it can't hold up the match.
func _slow_reader() -> void:
	var server := TCPServer.new()
	server.listen(0, "127.0.0.1")
	var reader := StreamPeerTCP.new()
	reader.connect_to_host("127.0.0.1", server.get_local_port())
	while not server.is_connection_available():
		OS.delay_msec(1)
	var share := ReplayShare.new()
	var body := PackedByteArray()
	body.resize(16 * 1024 * 1024)
	var c := {"peer": server.take_connection(), "request": "", "age": 0.0, "file": null, "left": 0}
	var from := Time.get_ticks_msec()
	var sending := share._reply(c, 200, "application/json", body)
	for i in 100:
		sending = sending and share._step(c, 0.01)
	var took := Time.get_ticks_msec() - from
	_check(sending and c.left > 0 and took < 1000, "a viewer who doesn't read the list never stalls the server (%d ms for 100 frames)" % took)
	share.free()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--into="):
			_into = a.get_slice("=", 1)
		elif a.begins_with("--key="):
			_key = a.get_slice("=", 1)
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

	await _check_dlogs()

	for f in DirAccess.get_files_at(_into) if DirAccess.dir_exists_absolute(_into) else []:
		DirAccess.remove_absolute(_into + "/" + f)
	var names = await ReplayFetch.names(self, "127.0.0.1", _port)
	if not names is Array:
		_check(false, "the share returned a replay list")
		_finish()
		return
	_check(rows is Array and names.size() == rows.size() and ReplayShare.valid_name(names[0]), "Match History sees the shared replays (%d)" % names.size())
	var one := await _fetch(names[0])
	_check(one == [1, ""] and FileAccess.file_exists(_into + "/" + names[0]), "one replay downloads by its name (%s)" % [one])
	var gone := await _fetch("replay_gone.rrep")
	_check(gone[0] == 0 and gone[1] != "" and not FileAccess.file_exists(_into + "/replay_gone.rrep"), "a replay that is gone says so (%s)" % [gone])
	DirAccess.remove_absolute(_into + "/" + names[0])
	var closed := ReplayFetch.new()
	add_child(closed)
	closed.start_one("127.0.0.1", _port, names[0], _into)
	FileAccess.open(_into + "/" + names[0] + ".part", FileAccess.WRITE).store_string("half")
	closed.free()
	_check(DirAccess.get_files_at(_into).is_empty(), "closing mid-download leaves no half file")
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


## The key-gated decision-log listing and download (--decision-log).
func _check_dlogs() -> void:
	_check(ReplayShare.valid_dlog_name("replay_2026-12-13T03-09-30_prime-7778-2.dlog"), "a decision log's name is valid")
	_check(not ReplayShare.valid_dlog_name("replay_x.rrep"), "a replay name is not a decision log")
	_check(ReplayShare.key_matches("ref", "ref") and not ReplayShare.key_matches("ref", "reg")
		and not ReplayShare.key_matches("", ""), "key_matches needs a set, equal key")
	var no_key := await _http_get("/dlogs")
	_check(no_key[0] == 404, "/dlogs without a key is refused (%d)" % no_key[0])
	var wrong := await _http_get("/dlogs", "nope")
	_check(wrong[0] == 404, "/dlogs with a wrong key is refused (%d)" % wrong[0])
	var list := await _http_get("/dlogs", _key)
	_check(list[0] == 200, "/dlogs with the key answers (%d)" % list[0])
	var rows = JSON.parse_string(list[1].get_string_from_utf8()) if list[0] == 200 else null
	_check(rows is Array and rows.size() >= 1, "it lists the decision logs (%s)" % [rows.size() if rows is Array else "none"])
	if rows is Array and rows.size() >= 1:
		var one := await _http_get("/dlogs/" + str(rows[0].name), _key)
		_check(one[0] == 200 and (one[1] as PackedByteArray).size() == int(rows[0].bytes),
			"a decision log downloads whole (%d, %d bytes)" % [one[0], (one[1] as PackedByteArray).size()])
		var locked := await _http_get("/dlogs/" + str(rows[0].name))
		_check(locked[0] == 404, "a decision log without the key is refused (%d)" % locked[0])
	for path in ["/dlogs/..%2Fclient.cfg", "/dlogs/../../project.godot", "/dlogs/nope.dlog"]:
		var r := await _http_get(path, _key)
		_check(r[0] == 404, "%s is refused (%d)" % [path, r[0]])


func _fetch(only := "") -> Array:
	var f := ReplayFetch.new()
	add_child(f)
	var out := [-1, "no answer"]
	f.finished.connect(func(n: int, e: String) -> void:
		out[0] = n
		out[1] = e)
	if only != "":
		f.start_one("127.0.0.1", _port, only, _into)
	else:
		f.start("127.0.0.1", _port, _into)
	while out[1] == "no answer":
		await get_tree().process_frame
	return out


## A raw GET (no URL clean-up, so ".." reaches the server as typed):
## [status code, body].
func _http_get(path: String, key := "") -> Array:
	var tcp := StreamPeerTCP.new()
	tcp.connect_to_host("127.0.0.1", _port)
	var end := Time.get_ticks_msec() + 5000
	while tcp.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < end:
		tcp.poll()
		await get_tree().process_frame
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return [0, PackedByteArray()]
	var extra := ("X-Relay-Key: %s\r\n" % key) if key != "" else ""
	tcp.put_data(("GET %s HTTP/1.1\r\nHost: x\r\n%s\r\n" % [path, extra]).to_ascii_buffer())
	var buf := PackedByteArray()
	while Time.get_ticks_msec() < end:
		tcp.poll()
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var n := tcp.get_available_bytes()
		if n > 0:
			buf.append_array(tcp.get_data(n)[1])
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
