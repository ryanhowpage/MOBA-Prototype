class_name ReplayShare
extends Node
## Lets players download a server's replays (--replay-share). A tiny
## read-only web server on TCP, on the same port number as the game's UDP
## port, answering two requests:
##   GET /replays          -> JSON list [{name, bytes} and the header fields in LISTED],
##                            newest first
##   GET /replays/<name>   -> that .rrep file
## and, only for a request carrying the server's referee password
## (bundled server_admin.cfg or --admin-password) in an X-Relay-Key header,
## the anonymous bot-training decision logs (--decision-log):
##   GET /dlogs            -> JSON list [{name, bytes}], newest first
##   GET /dlogs/<name>     -> that .dlog file
## The nightly Pull DEV decision logs workflow uses that; players never see
## the logs. With no password set the /dlogs paths answer 404.
## Nothing else is served: names must look like replay files the recorder
## writes (no paths), so no other file on the server can be read. The
## Replays screen's "Get Replays From The DEV Server" button
## (net/replay_fetch.gd) uses it.
##
## Small on purpose: a few connections at a time, each dropped if its
## request doesn't arrive within REQUEST_TIMEOUT, files and lists sent a slice
## per frame so the game tick never waits on a slow download.

const MAX_CONNECTIONS := 4
const REQUEST_TIMEOUT := 5.0
const SEND_IDLE_TIMEOUT := 10.0
const SEND_SLICE := 64 * 1024
const NAME_PATTERN := "^replay_[A-Za-z0-9_\\-]+\\.rrep$"
## What the list says about each replay, from its header.
const LISTED := ["protocol", "build", "map", "team_size", "team_count", "team_names"]
const DLOG_PATTERN := "^replay_[A-Za-z0-9_\\-]+\\.dlog$"

var dir := "user://replays"
## The file the server is recording right now: left out of the list until
## it's finished, so nobody downloads half a match.
var recording_path := ""
## The decision log being written right now (left out like recording_path).
var decisions_path := ""
## Required in the X-Relay-Key header for /dlogs; empty = /dlogs is off.
var access_key := ""
var _server := TCPServer.new()
## Each listed file's row from its header, by name: a finished file never changes.
var _headers := {}
const FILES_PER_FRAME := 4
var _refresh_at := 0
var _pending := PackedStringArray()
var _rows := {}
var _building := {}
var _lists := {"rrep": "[]".to_utf8_buffer(), "dlog": "[]".to_utf8_buffer()}
var _ready_lists := false
## {peer: StreamPeerTCP, request: String, age: float, left: int (bytes still to
## send), and what they come from: file: FileAccess, or body: PackedByteArray}
var _conns: Array = []


## Opens the TCP port. OK or an error code.
func listen(port: int, replay_dir: String) -> Error:
	dir = replay_dir
	var err := _server.listen(port)
	if err == OK:
		print("ReplayShare: serving replays from %s on TCP %d" % [ProjectSettings.globalize_path(dir), port])
	else:
		push_warning("ReplayShare: could not open TCP port %d (error %d)" % [port, err])
	return err


func _exit_tree() -> void:
	for c in _conns:
		_close(c)
	_conns.clear()
	_server.stop()


## Completed recordings are immutable. Scan names periodically, opening
## only a bounded number of new files per frame, independent of traffic.
func _refresh_lists(now: int) -> void:
	if _pending.is_empty():
		if now < _refresh_at:
			return
		if DirAccess.dir_exists_absolute(dir):
			_pending = DirAccess.get_files_at(dir)
		_building = {}
	var budget := FILES_PER_FRAME
	while not _pending.is_empty() and budget > 0:
		var filename := _pending[_pending.size() - 1]
		_pending.resize(_pending.size() - 1)
		var path := dir.path_join(filename)
		if path == recording_path or path == decisions_path:
			continue
		if _rows.has(filename):
			_building[filename] = _rows[filename]
			continue
		if not valid_name(filename) and not valid_dlog_name(filename):
			continue
		budget -= 1
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null or file.get_length() == 0:
			continue
		var row := {"name": filename, "bytes": file.get_length()}
		if filename.ends_with(".rrep"):
			row = _about(row.merged({"path": path}))
		_building[filename] = row
	if not _pending.is_empty():
		return
	_rows = _building
	for filename in _headers.keys():
		if not _rows.has(filename):
			_headers.erase(filename)
	var lists := {"rrep": [], "dlog": []}
	for filename in _rows:
		lists[filename.get_extension()].append(_rows[filename])
	for ext in lists:
		_lists[ext] = JSON.stringify(lists[ext]).to_utf8_buffer()
	_ready_lists = true
	_refresh_at = now + 3000


func _process(delta: float) -> void:
	_refresh_lists(Time.get_ticks_msec())
	while _server.is_connection_available():
		var peer := _server.take_connection()
		if _conns.size() >= MAX_CONNECTIONS:
			peer.disconnect_from_host()
		else:
			_conns.append({"peer": peer, "request": "", "age": 0.0, "file": null, "body": PackedByteArray(), "left": 0})
	for c in _conns.duplicate():
		if not _step(c, delta):
			_close(c)
			_conns.erase(c)


## Moves one connection on; false once it's finished or broken.
func _step(c: Dictionary, delta: float) -> bool:
	var peer: StreamPeerTCP = c.peer
	peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	if c.left > 0:
		var before: int = c.left
		if not _send_slice(c):
			return false
		return _transfer_active(c, delta, before)
	c.age += delta
	var n := peer.get_available_bytes()
	if n > 0:
		var got := peer.get_data(mini(n, 4096))
		if got[0] == OK:
			c.request += (got[1] as PackedByteArray).get_string_from_ascii()
	if c.request.length() > 8192 or c.age > REQUEST_TIMEOUT:
		return false
	if not c.request.contains("\r\n\r\n") and not c.request.contains("\n\n"):
		return true
	c.age = 0.0
	return _answer(c)


func _answer(c: Dictionary) -> bool:
	var first: String = c.request.get_slice("\n", 0).strip_edges()
	var parts := first.split(" ")
	if parts.size() < 2 or parts[0] != "GET":
		return _reply(c, 405, "text/plain", "GET only".to_utf8_buffer())
	var path := parts[1].get_slice("?", 0).uri_decode()
	if path == "/replays" or path == "/replays/":
		if not _ready_lists:
			return true
		return _reply(c, 200, "application/json", _lists["rrep"])
	if path.begins_with("/replays/"):
		var file_name := path.trim_prefix("/replays/")
		if not valid_name(file_name) or dir + "/" + file_name == recording_path:
			return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())
		var f := FileAccess.open(dir + "/" + file_name, FileAccess.READ)
		if f == null:
			return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())
		c.peer.put_data(_head(200, "application/octet-stream", f.get_length(), file_name))
		c.file = f
		c.left = f.get_length()
		return _send_slice(c)
	if path == "/dlogs" or path == "/dlogs/" or path.begins_with("/dlogs/"):
		return _answer_dlogs(c, path)
	return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())


## A replay's row in the list: its name and size, and what its header says, so a
## viewer knows before downloading whether their version can play it.
func _about(f: Dictionary) -> Dictionary:
	if not _headers.has(f.name):
		var h := ReplaySummary.header(f.path)
		var kept := {}
		for key in LISTED:
			if h.has(key):
				kept[key] = h[key]
		if kept.is_empty():
			return {"name": f.name, "bytes": f.bytes}
		_headers[f.name] = kept
	return _headers[f.name].merged({"name": f.name, "bytes": f.bytes}, true)


func _answer_dlogs(c: Dictionary, path: String) -> bool:
	if not key_matches(access_key, header_value(c.request, "x-relay-key")):
		return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())
	if path == "/dlogs" or path == "/dlogs/":
		if not _ready_lists:
			return true
		return _reply(c, 200, "application/json", _lists["dlog"])
	var file_name := path.trim_prefix("/dlogs/")
	if not valid_dlog_name(file_name) or dir + "/" + file_name == decisions_path:
		return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())
	var f := FileAccess.open(dir + "/" + file_name, FileAccess.READ)
	if f == null:
		return _reply(c, 404, "text/plain", "not found".to_utf8_buffer())
	c.peer.put_data(_head(200, "application/octet-stream", f.get_length(), file_name))
	c.file = f
	c.left = f.get_length()
	return _send_slice(c)


## The finished .dlog files in dir: [{path, name, bytes}], newest first.
static func list_dlogs(from_dir: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(from_dir):
		return out
	for n in DirAccess.get_files_at(from_dir):
		if valid_dlog_name(n):
			var p := from_dir + "/" + n
			var f := FileAccess.open(p, FileAccess.READ)
			var bytes := f.get_length() if f != null else 0
			if bytes > 0:
				out.append({"path": p, "name": n, "bytes": bytes})
	out.sort_custom(func(a, b) -> bool: return a.name > b.name)
	return out


## A header's value from a raw request ("" when it isn't there).
static func header_value(request: String, header: String) -> String:
	for line in request.split("\n"):
		var i := line.find(":")
		if i > 0 and line.substr(0, i).strip_edges().to_lower() == header:
			return line.substr(i + 1).strip_edges()
	return ""


## True when a key is set and given matches it (same time for any mismatch).
static func key_matches(key: String, given: String) -> bool:
	if key == "" or given.length() != key.length():
		return false
	var a := key.to_utf8_buffer()
	var b := given.to_utf8_buffer()
	if a.size() != b.size():
		return false
	var diff := 0
	for i in a.size():
		diff |= a[i] ^ b[i]
	return diff == 0


## True for a bare decision-log file name (no folders, no ..).
static func valid_dlog_name(file_name: String) -> bool:
	return RegEx.create_from_string(DLOG_PATTERN).search(file_name) != null


static func _transfer_active(c: Dictionary, delta: float, before: int) -> bool:
	c.age = 0.0 if c.left < before else c.age + delta
	return c.age < SEND_IDLE_TIMEOUT


func _send_slice(c: Dictionary) -> bool:
	if c.left <= 0:
		return false
	var size := mini(SEND_SLICE, c.left)
	var from: int = c.body.size() - c.left
	var chunk: PackedByteArray = c.file.get_buffer(size) if c.file != null else c.body.slice(from, from + size)
	if chunk.is_empty():
		return false
	var res: Array = c.peer.put_partial_data(chunk)
	var sent: int = res[1] if res[0] == OK else -1
	if sent < 0:
		return false
	if sent < chunk.size() and c.file != null:
		# The socket is full: rewind what didn't go and try next frame.
		c.file.seek(c.file.get_position() - (chunk.size() - sent))
	c.left -= sent
	return c.left > 0


## True for a bare replay file name (no folders, no ..).
static func valid_name(file_name: String) -> bool:
	return RegEx.create_from_string(NAME_PATTERN).search(file_name) != null


static func _head(code: int, kind: String, length: int, file_name := "") -> PackedByteArray:
	var status: String = {200: "OK", 404: "Not Found", 405: "Method Not Allowed"}.get(code, "OK")
	var h := "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: close\r\n" % [code, status, kind, length]
	if file_name != "":
		h += "Content-Disposition: attachment; filename=\"%s\"\r\n" % file_name
	return (h + "\r\n").to_ascii_buffer()


## Starts sending a whole answer; true while some of it is left for later frames.
func _reply(c: Dictionary, code: int, kind: String, body: PackedByteArray) -> bool:
	c.body = _head(code, kind, body.size()) + body
	c.left = c.body.size()
	return _send_slice(c)


func _close(c: Dictionary) -> void:
	if c.file != null:
		c.file.close()
		c.file = null
	(c.peer as StreamPeerTCP).disconnect_from_host()
