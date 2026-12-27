class_name ReplayFetch
extends Node
## Downloads the newest replays from a server that shares them
## (--replay-share, net/replay_share.gd) into this game's replays folder.
## The Replays screen adds one, calls start(), shows `progress` messages
## and refreshes on `finished`. Files already here are skipped.

## A line to show the player.
signal progress(text: String)
## Done: how many new files arrived, and "" or what went wrong.
signal finished(count: int, error: String)

const TIMEOUT := 30.0

var host := ""
var port := 0
var dir := "user://replays"
## At most this many of the server's newest replays are fetched.
var newest := 20
var _http: HTTPRequest
var _queue: Array = []
var _got := 0
var _failures := PackedStringArray()
var _bytes := 0
var _progress_at := 0
const FILE_IDLE_MS := 15000


func start(server_host: String, server_port: int, replay_dir := "user://replays") -> void:
	host = server_host
	port = server_port
	dir = replay_dir
	DirAccess.make_dir_recursive_absolute(dir)
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT
	add_child(_http)
	_http.request_completed.connect(_on_list)
	progress.emit("Asking %s for its replays..." % host)
	if _http.request(_url("/replays")) != OK:
		_done("Couldn't Reach %s." % host)


## Downloads just this replay (Match History).
func start_one(server_host: String, server_port: int, file_name: String, replay_dir := "user://replays") -> void:
	host = server_host
	port = server_port
	dir = replay_dir
	DirAccess.make_dir_recursive_absolute(dir)
	_http = HTTPRequest.new()
	add_child(_http)
	if not ReplayShare.valid_name(file_name):
		_done.call_deferred("That Isn't A Replay.")
		return
	_queue = [file_name]
	_http.request_completed.connect(_on_file)
	_next()


## The names of the replays a server shares now, or null when it doesn't answer.
static func names(parent: Node, server_host: String, server_port: int) -> Variant:
	var http := HTTPRequest.new()
	http.timeout = 8.0
	parent.add_child(http)
	if http.request("http://%s:%d/replays" % [server_host, server_port]) != OK:
		http.queue_free()
		return null
	var reply: Array = await http.request_completed
	http.queue_free()
	var rows = JSON.parse_string(reply[3].get_string_from_utf8()) if reply[0] == HTTPRequest.RESULT_SUCCESS and reply[1] == 200 else null
	return rows.filter(func(r) -> bool: return r is Dictionary).map(func(r: Dictionary) -> String: return str(r.get("name", ""))) if rows is Array else null


func _url(path: String) -> String:
	return "http://%s:%d%s" % [host, port, path]


func _on_list(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http.request_completed.disconnect(_on_list)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_done("The Server Didn't Answer (It May Not Share Replays Yet).")
		return
	var rows = JSON.parse_string(body.get_string_from_utf8())
	if not rows is Array:
		_done("The Server's Replay List Didn't Make Sense.")
		return
	for r in rows.slice(0, newest):
		var file_name := str(r.get("name", "")) if r is Dictionary else ""
		if not ReplayShare.valid_name(file_name):
			continue
		var local := FileAccess.open(dir.path_join(file_name), FileAccess.READ)
		# Earlier servers could share a playable prefix of a live match.
		if local == null or local.get_length() < int(r.get("bytes", 0)):
			_queue.append(file_name)
	if _queue.is_empty():
		_done("")
		return
	_http.request_completed.connect(_on_file)
	_next()


func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	var now := Time.get_ticks_msec()
	var received := _http.get_downloaded_bytes()
	if received > _bytes:
		_bytes = received
		_progress_at = now
	elif now - _progress_at >= FILE_IDLE_MS:
		_http.cancel_request()
		_failed("Download Stalled.")


func _failed(reason: String) -> void:
	var file_name: String = _queue.pop_front()
	DirAccess.remove_absolute(dir.path_join(file_name + ".part"))
	_failures.append("%s: %s" % [file_name, reason])
	_next()


func _next() -> void:
	if _queue.is_empty():
		_done(" ".join(_failures))
		return
	var file_name: String = _queue[0]
	progress.emit("Downloading %s (%d left)..." % [file_name, _queue.size()])
	# Download beside the real name, then rename, so a cut-off download
	# never shows up as a broken replay.
	# The list has a deadline. Files can take longer while bytes keep arriving.
	_http.timeout = 0.0
	_bytes = 0
	_progress_at = Time.get_ticks_msec()
	_http.download_file = dir + "/" + file_name + ".part"
	if _http.request(_url("/replays/" + file_name.uri_encode())) != OK:
		_failed("Couldn't Download.")


func _on_file(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var file_name: String = _queue[0]
	var part := dir + "/" + file_name + ".part"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_failed("Download Failed.")
		return
	var path := dir.path_join(file_name)
	if FileAccess.file_exists(path):
		var problem := ReplayPlayer.playback_error(ReplayRecorder.load_file(part))
		if problem != "":
			_failed(problem)
			return
	if DirAccess.rename_absolute(part, path) != OK:
		_failed("Couldn't Save.")
		return
	_queue.pop_front()
	_got += 1
	_next()


func _done(error: String) -> void:
	finished.emit(_got, error)
	queue_free()


## Closing the screen mid-download leaves no half file behind.
func _exit_tree() -> void:
	if _http == null or _http.download_file == "":
		return
	_http.cancel_request()
	if FileAccess.file_exists(_http.download_file):
		DirAccess.remove_absolute(_http.download_file)
