extends Node

const Fixture := preload("res://tests/fixtures/accounts/test_signer.gd")
var listener := TCPServer.new()
var socket: StreamPeerTCP
var received := PackedByteArray()
var port := 0
var expect_guest := false
var required_reject := false
var requested := false
var started := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.trim_prefix("--port=").to_int()
	expect_guest = OS.get_cmdline_user_args().has("--guest")
	required_reject = OS.get_cmdline_user_args().has("--expect-reject")
	AccountSession._loaded = false
	OS.unset_environment("RELAY_SESSION_TOKEN")
	if not expect_guest:
		if listener.listen(0, "127.0.0.1") != OK:
			get_tree().quit(1)
			return
		OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % listener.get_local_port())
		var payload := {"exp": int(Time.get_unix_time_from_system()) + 600, "sub": "a_testaccount", "name": "Test Voyager"}
		OS.set_environment("RELAY_SESSION_TOKEN", "e30." + Fixture.encode(JSON.stringify(payload).to_utf8_buffer()) + ".test")
	var net := DedicatedServer.instance(get_tree())
	net.want_spectate = OS.get_cmdline_user_args().has("--spectator")
	net.lobby_received.connect(_lobby)
	var rejection := "Sign in with Discord in the launcher to play online."
	if OS.get_cmdline_user_args().has("--expect-dev-reject"):
		required_reject = true
		rejection = "DEV is for DEV Testers. Ask for the DEV Tester role in the Relay Discord."
	if OS.get_cmdline_user_args().has("--expect-casters-only"):
		required_reject = true
		net.join_password = "pw"
		rejection = DedicatedServer.CASTERS_ONLY
	if OS.get_cmdline_user_args().has("--expect-wrong-password"):
		required_reject = true
		rejection = "Wrong password for this server."
	net.rejected.connect(func(message): _finish(required_reject and message == rejection))
	started = Time.get_ticks_msec()
	if net.start_client("127.0.0.1", port) != OK:
		_finish(false)


func _lobby(state: Dictionary) -> void:
	if required_reject:
		_finish(false)
		return
	if OS.get_cmdline_user_args().has("--spectator"):
		_finish(requested and state.get("spectator", false) and "Test Voyager" in state.get("spectators", []))
		return
	var remote_name := ""
	for team in state.get("seats", []):
		for seat in team:
			if seat.peer == multiplayer.get_unique_id():
				remote_name = seat.name
	_finish(not remote_name.is_empty() and (remote_name != "Test Voyager" if expect_guest else requested and remote_name == "Test Voyager"))


func _process(_delta: float) -> void:
	if started == 0:
		return
	if Time.get_ticks_msec() - started > 12000:
		_finish(false)
		return
	if socket == null and listener.is_connection_available():
		socket = listener.take_connection()
		received.clear()
		print("Fixture accepted ticket request at %d ms" % (Time.get_ticks_msec() - started))
	if socket == null:
		return
	socket.poll()
	if socket.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		socket = null
		return
	var count := socket.get_available_bytes()
	if count > 0:
		received.append_array(socket.get_data(count)[1])
	if count <= 0:
		return
	var raw := received.get_string_from_utf8()
	var end := raw.find("\r\n\r\n")
	if end < 0:
		return
	var body = JSON.parse_string(raw.substr(end + 4))
	if not body is Dictionary:
		return
	requested = raw.begins_with("POST /v1/ticket ") and body.get("aud") == "127.0.0.1:%d" % port and raw.contains("Bearer " + AccountSession.token())
	var data := JSON.stringify({"ticket": FileAccess.get_file_as_string(Fixture.ticket_path(port))})
	socket.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [data.length(), data]).to_utf8_buffer())
	socket.disconnect_from_host()
	socket = null
	listener.stop()
	print("Fixture returned ticket at %d ms" % (Time.get_ticks_msec() - started))


func _finish(ok: bool) -> void:
	if FileAccess.file_exists(Fixture.ticket_path(port)):
		DirAccess.remove_absolute(Fixture.ticket_path(port))
	print("PASS account join mode" if ok else "FAIL account join mode")
	get_tree().quit(0 if ok else 1)
