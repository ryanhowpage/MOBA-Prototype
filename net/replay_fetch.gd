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
		_done("Couldn't reach %s." % host)


func _url(path: String) -> String:
	return "http://%s:%d%s" % [host, port, path]


func _on_list(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http.request_completed.disconnect(_on_list)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_done("The server didn't answer (it may not share replays yet).")
		return
	var rows = JSON.parse_string(body.get_string_from_utf8())
	if not rows is Array:
		_done("The server's replay list didn't make sense.")
		return
	for r in rows.slice(0, newest):
		var file_name := str(r.get("name", "")) if r is Dictionary else ""
		if ReplayShare.valid_name(file_name) and not FileAccess.file_exists(dir + "/" + file_name):
			_queue.append(file_name)
	if _queue.is_empty():
		_done("")
		return
	_http.request_completed.connect(_on_file)
	_next()


func _next() -> void:
	if _queue.is_empty():
		_done("")
		return
	var file_name: String = _queue[0]
	progress.emit("Downloading %s (%d left)..." % [file_name, _queue.size()])
	# Download beside the real name, then rename, so a cut-off download
	# never shows up as a broken replay.
	_http.download_file = dir + "/" + file_name + ".part"
	if _http.request(_url("/replays/" + file_name.uri_encode())) != OK:
		_done("Couldn't download %s." % file_name)


func _on_file(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var file_name: String = _queue.pop_front()
	var part := dir + "/" + file_name + ".part"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(part)
		_done("Downloading %s failed." % file_name)
		return
	DirAccess.rename_absolute(part, dir + "/" + file_name)
	_got += 1
	_next()


func _done(error: String) -> void:
	finished.emit(_got, error)
	queue_free()
