extends Node
## Launch the real dedicated server and client. Pass --port=N for an isolated test slot.
var children: Array[int] = []
var status_path := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--wait-status="):
			wait_for_server.call_deferred(arg.trim_prefix("--wait-status="))
			return
	run.call_deferred()


func wait_for_server(path: String) -> void:
	var started := Time.get_ticks_msec()
	while not FileAccess.file_exists(path):
		if Time.get_ticks_msec() - started > 45000:
			get_tree().quit(1)
			return
		await get_tree().create_timer(0.05).timeout
	var port := 7787
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	var net := DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	add_child(pilot)
	net.start_client("127.0.0.1", port)
	# Leave in the middle of a match.
	started = Time.get_ticks_msec()
	while net.my_champ_id == 0 and Time.get_ticks_msec() - started < 90000:
		await get_tree().create_timer(0.1).timeout
	net.leave()
	get_tree().quit()


func launch(scene: String, args: Array) -> int:
	var command := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), scene, "--"])
	command.append_array(PackedStringArray(args))
	var pid := OS.create_process(OS.get_executable_path(), command)
	if pid > 0:
		children.append(pid)
	return pid


func read_status() -> Dictionary:
	if not FileAccess.file_exists(status_path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(status_path))
	return parsed if parsed is Dictionary else {}


func check_single_match_box() -> bool:
	var live := "/run/moba/7777.json"
	if not DedicatedServer.single_match_box("/opt/moba/main/MOBA.x86_64", live) \
			or not DedicatedServer.single_match_box("/opt/moba/beta/MOBA.x86_64", "/run/moba/7778.json") \
			or DedicatedServer.single_match_box("/opt/moba/event/MOBA.x86_64", live) \
			or DedicatedServer.single_match_box("/opt/moba/main/MOBA.x86_64", "user://local.json"):
		return false
	var folder := ProjectSettings.globalize_path("user://cap_%d" % OS.get_process_id())
	if DirAccess.make_dir_absolute(folder) != OK:
		return false
	var ok := not DedicatedServer.extra_match_port(7777) and not DedicatedServer.extra_match_port(7778)
	var existing := folder.path_join("7781.drain")
	var file := FileAccess.open(existing, FileAccess.WRITE)
	file.store_string("deploy")
	file.close()
	DedicatedServer.reserve_extra_ports(folder)
	DirAccess.remove_absolute(folder.path_join("7796.drain"))
	DedicatedServer.reserve_extra_ports(folder)
	ok = ok and FileAccess.get_file_as_string(existing) == "deploy"
	for extra in range(7781, 7797):
		var path := folder.path_join("%d.drain" % extra)
		ok = ok and DedicatedServer.extra_match_port(extra) and FileAccess.file_exists(path)
		DirAccess.remove_absolute(path)
	return DirAccess.remove_absolute(folder) == OK and ok


func run() -> void:
	if not check_single_match_box():
		finish(false, "managed box reservations")
		return
	print("PASS managed box reservations")
	var port := 7787
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	status_path = ProjectSettings.globalize_path("user://status_smoke_%d.json" % OS.get_process_id())
	var port_arg := "--port=%d" % port
	var client := launch("res://tests/status_file_smoke.tscn", [port_arg, "--wait-status=" + status_path])
	var server := launch("res://net/server.tscn", [port_arg, "--quick-draft", "--exit-when-idle=3",
		"--match-name=Smoke", "--status-file=" + status_path])
	var started := Time.get_ticks_msec()
	while read_status().is_empty() and Time.get_ticks_msec() - started < 45000:
		await get_tree().create_timer(0.1).timeout
	var status := read_status()
	if status.get("pid") != server or status.get("port") != port or status.get("name") != "Smoke" or status.get("phase") != "lobby":
		finish(false, "missing initial lobby status")
		return
	started = Time.get_ticks_msec()
	while read_status().get("players", 0) != 1 and Time.get_ticks_msec() - started < 15000:
		await get_tree().create_timer(0.1).timeout
	if read_status().get("players") != 1:
		finish(false, "missing connected player")
		return
	# A graceful ENet disconnect lets the server observe departure immediately.
	while OS.is_process_running(client) and Time.get_ticks_msec() - started < 150000:
		await get_tree().create_timer(0.1).timeout
	if OS.is_process_running(client):
		finish(false, "client did not finish")
		return
	# The status refreshes every 2 s, inside the 3 s idle window, so the
	# departure shows while the server is still up.
	started = Time.get_ticks_msec()
	var saw_departure := false
	while OS.is_process_running(server) and Time.get_ticks_msec() - started < 16000:
		if read_status().get("players", -1) == 0:
			saw_departure = true
		await get_tree().create_timer(0.1).timeout
	# An idle exit removes the status file so the lobby service stops listing it.
	finish(saw_departure and not OS.is_process_running(server) and not FileAccess.file_exists(status_path),
		"server reported departure and exited when idle")


func finish(ok: bool, detail: String) -> void:
	for pid in children:
		if OS.is_process_running(pid):
			OS.kill(pid)
	if FileAccess.file_exists(status_path):
		DirAccess.remove_absolute(status_path)
	print(("PASS " if ok else "FAIL ") + detail)
	get_tree().quit(0 if ok else 1)
