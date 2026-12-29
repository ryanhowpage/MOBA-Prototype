class_name GameAccountService
extends Node

signal revocations_changed

var pending_dir := "user://pending_reports"
const PINNED := "res://data/accounts/keys.json"
var tickets := AccountTickets.new()
var mode := "off"
var url := AccountSession.DEFAULT_URL
var instance_name := ""
var _busy := {}
# A rejected payload stays on disk for recovery after a restart. A
# successful unrelated submission must not keep resending it meanwhile.
var _rejected := {}
## Voyager ids that need a Voyager Key this week. Empty until the account
## service has answered, and while unlocks are off for this channel: then
## everyone can play everything.
var locked: Array[String] = []



func configure(port: int) -> bool:
	mode = OS.get_environment("ACCOUNTS_MODE").strip_edges().to_lower()
	if mode.is_empty():
		mode = "off"
	var override_url := OS.get_environment("ACCOUNTS_PUBLIC_URL")
	if not override_url.is_empty():
		url = override_url
	var require_dev := OS.get_environment("ACCOUNTS_REQUIRE_DEV").strip_edges().to_lower() in ["true", "1", "yes", "on"]
	var smoke_keys := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--accounts="):
			mode = arg.trim_prefix("--accounts=")
		elif arg == "--accounts-require-dev":
			require_dev = true
		elif arg.begins_with("--accounts-url="):
			url = arg.trim_prefix("--accounts-url=")
		elif arg == "--accounts-test-keys" and OS.is_debug_build() and OS.has_feature("editor") and get_tree().current_scene != null and get_tree().current_scene.scene_file_path in ["res://tests/account_server.tscn", "res://tests/ranked_server.tscn", "res://tests/loaded_draft_server.tscn"]:
			smoke_keys = true
	if mode not in ["off", "optional", "required"]:
		push_error("Unknown accounts mode")
		return false
	if mode == "off":
		return true
	instance_name = OS.get_environment("ACCOUNTS_INSTANCE")
	if instance_name.is_empty():
		instance_name = "local"
	url = url.trim_suffix("/")
	tickets.channel = "dev" if instance_name == "beta" else "main"
	tickets.require_dev = mode == "required" and require_dev
	tickets.port = port
	if smoke_keys:
		tickets.add_keys(get_tree().current_scene.smoke_public_keys(port))
		tickets.audiences.append("127.0.0.1")
	for host in OS.get_environment("ACCOUNTS_AUDIENCE").to_lower().split(",", false):
		var normalized := AccountTickets.audience_host(host)
		if not normalized.is_empty():
			tickets.audiences.append(normalized)
	if not smoke_keys and FileAccess.file_exists(PINNED):
		var document = JSON.parse_string(FileAccess.get_file_as_string(PINNED))
		if document is Dictionary:
			tickets.add_keys(document)
	if tickets.keys.is_empty():
		if mode == "required":
			push_error("Accounts required but no verification keys could be loaded")
			return false
		print("Accounts optional but no verification keys could be loaded. Running with accounts off.")
		mode = "off"
		return true
	_poll.call_deferred("/v1/keys", 600.0)
	_poll.call_deferred("/v1/revoked", 60.0)
	_poll.call_deferred("/v1/progression?channel=" + tickets.channel, 120.0)
	_retry_pending.call_deferred()
	return true


## Asks the account service for `path` (or posts `body` to it). Also for other
## server parts that talk to it (net/ranked_match.gd).
func fetch(path: String, body := "") -> Dictionary:
	if not is_inside_tree():
		return {}
	var http := HTTPRequest.new()
	# Not on a thread: when a threaded request times out, Godot waits for a
	# service that accepted the call but never answers, and the game freezes.
	http.use_threads = false
	http.timeout = 5.0
	http.max_redirects = 0
	http.body_size_limit = 2097152
	add_child(http)
	var err := http.request(url + path, ["Content-Type: application/json"], HTTPClient.METHOD_GET if body.is_empty() else HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		return {}
	var result: Array = await http.request_completed
	http.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {}
	return {"code": result[1], "body": result[3].get_string_from_utf8()}


## True while a match report is still on its way.
func is_sending() -> bool:
	return not _busy.is_empty()


## Fetches `path` every `interval` seconds, and sooner after a miss: the first
## try can time out while the server is still warming up its maps.
func _poll(path: String, interval: float) -> void:
	while is_inside_tree():
		var wait := minf(interval, 15.0)
		var reply := await fetch(path)
		if not is_inside_tree():
			return
		if reply.get("code", 0) == 200:
			wait = interval
			var document = JSON.parse_string(reply.body)
			if document is Dictionary:
				if path == "/v1/keys":
					tickets.add_keys(document)
				elif path.begins_with("/v1/progression"):
					update_locked(document)
				elif tickets.update_revocations(document):
					revocations_changed.emit()
		if not is_inside_tree():
			return
		await get_tree().create_timer(wait, true, false, true).timeout


func update_locked(document: Dictionary) -> void:
	if not document.get("locked") is Array:
		return
	locked.assign(document.locked.filter(func(id) -> bool: return id is String))


## The Voyagers a player with this ticket progress can't pick, as resource
## paths. Someone without an account has the open ones only.
func locks_for(progress: Dictionary) -> Dictionary:
	var out := {}
	if mode == "off" or progress.get("everything", false):
		return out
	for id in locked:
		if not progress.get("owned", {}).has(id):
			out["res://data/%s.tres" % id] = true
	return out


## A random UUIDv4.
static func new_match_id() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.left(8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20)]


## Sends a match's result, under its own "match_id" or a new one.
func submit(result: Dictionary) -> void:
	if mode == "off":
		return
	var report := result.duplicate(true)
	var id: String = result.get("match_id", "")
	if id == "":
		id = new_match_id()
	report.match_id = id
	report.instance = instance_name
	# Persist before the first request so a server restart retains in-flight reports.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pending_dir))
	var path := pending_dir.path_join(id + ".json")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Cannot persist account match report")
		return
	file.store_string(JSON.stringify(report))
	file.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		push_error("Cannot finalize pending account match report")
		return
	_rejected.erase(path)
	_send_report(path)


func _retry_pending() -> void:
	var dir := DirAccess.open(pending_dir)
	if dir != null:
		for name in dir.get_files():
			if name.ends_with(".json"):
				_send_report(pending_dir.path_join(name))


func _send_report(path: String) -> void:
	if _busy.has(path) or _rejected.has(path):
		return
	_busy[path] = true
	var body := FileAccess.get_file_as_string(path)
	for delay in [0, 5, 30, 120]:
		if not is_inside_tree():
			break
		if delay > 0:
			await get_tree().create_timer(delay, true, false, true).timeout
		if not is_inside_tree():
			break
		var reply := await fetch("/v1/matches", body)
		if not is_inside_tree():
			break
		if reply.get("code", 0) in [400, 413, 422]:
			_rejected[path] = true
			break
		if reply.get("code", 0) in [200, 201]:
			if DirAccess.remove_absolute(path) == OK:
				_retry_pending.call_deferred()
			break
	_busy.erase(path)
