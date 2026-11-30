class_name ReplayShare
extends Node
## Lets players download a server's replays (--replay-share). A tiny
## read-only web server on TCP, on the same port number as the game's UDP
## port, answering two requests:
##   GET /replays          -> JSON list [{name, bytes}], newest first
##   GET /replays/<name>   -> that .rrep file
## Nothing else is served: names must look like replay files the recorder
## writes (no paths), so no other file on the server can be read. The
## Replays screen's "Get replays from the BETA server" button
## (net/replay_fetch.gd) uses it.
##
## Small on purpose: a few connections at a time, each dropped if its
## request doesn't arrive within REQUEST_TIMEOUT, files sent a slice per
## frame so the game tick never waits on a slow download.

const MAX_CONNECTIONS := 4
const REQUEST_TIMEOUT := 5.0
const SEND_SLICE := 64 * 1024
const NAME_PATTERN := "^replay_[A-Za-z0-9_\\-]+\\.rrep$"

var dir := "user://replays"
## The file the server is recording right now: left out of the list until
## it's finished, so nobody downloads half a match.
var recording_path := ""
var _server := TCPServer.new()
## {peer: StreamPeerTCP, request: String, age: float, file: FileAccess, left: int}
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


func _process(delta: float) -> void:
	while _server.is_connection_available():
		var peer := _server.take_connection()
		if _conns.size() >= MAX_CONNECTIONS:
			peer.disconnect_from_host()
		else:
			_conns.append({"peer": peer, "request": "", "age": 0.0, "file": null, "left": 0})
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
	if c.file != null:
		return _send_slice(c)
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
	return _answer(c)


func _answer(c: Dictionary) -> bool:
	var first: String = c.request.get_slice("\n", 0).strip_edges()
	var parts := first.split(" ")
	if parts.size() < 2 or parts[0] != "GET":
		_reply(c.peer, 405, "text/plain", "GET only".to_utf8_buffer())
		return false
	var path := parts[1].get_slice("?", 0).uri_decode()
	if path == "/replays" or path == "/replays/":
		var rows := []
		for f in ReplayRecorder.list(dir):
			if f.path == recording_path:
				continue
			rows.append({"name": f.name, "bytes": f.bytes})
		_reply(c.peer, 200, "application/json", JSON.stringify(rows).to_utf8_buffer())
		return false
	if path.begins_with("/replays/"):
		var file_name := path.trim_prefix("/replays/")
		if not valid_name(file_name) or dir + "/" + file_name == recording_path:
			_reply(c.peer, 404, "text/plain", "not found".to_utf8_buffer())
			return false
		var f := FileAccess.open(dir + "/" + file_name, FileAccess.READ)
		if f == null:
			_reply(c.peer, 404, "text/plain", "not found".to_utf8_buffer())
			return false
		_head(c.peer, 200, "application/octet-stream", f.get_length(), file_name)
		c.file = f
		c.left = f.get_length()
		return _send_slice(c)
	_reply(c.peer, 404, "text/plain", "not found".to_utf8_buffer())
	return false


func _send_slice(c: Dictionary) -> bool:
	if c.left <= 0:
		return false
	var chunk: PackedByteArray = c.file.get_buffer(mini(SEND_SLICE, c.left))
	if chunk.is_empty():
		return false
	var res: Array = c.peer.put_partial_data(chunk)
	var sent: int = res[1] if res[0] == OK else -1
	if sent < 0:
		return false
	if sent < chunk.size():
		# The socket is full: rewind what didn't go and try next frame.
		c.file.seek(c.file.get_position() - (chunk.size() - sent))
	c.left -= sent
	return c.left > 0


## True for a bare replay file name (no folders, no ..).
static func valid_name(file_name: String) -> bool:
	return RegEx.create_from_string(NAME_PATTERN).search(file_name) != null


func _head(peer: StreamPeerTCP, code: int, kind: String, length: int, file_name := "") -> void:
	var status: String = {200: "OK", 404: "Not Found", 405: "Method Not Allowed"}.get(code, "OK")
	var h := "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: close\r\n" % [code, status, kind, length]
	if file_name != "":
		h += "Content-Disposition: attachment; filename=\"%s\"\r\n" % file_name
	peer.put_data((h + "\r\n").to_ascii_buffer())


func _reply(peer: StreamPeerTCP, code: int, kind: String, body: PackedByteArray) -> void:
	_head(peer, code, kind, body.size())
	peer.put_data(body)


func _close(c: Dictionary) -> void:
	if c.file != null:
		c.file.close()
		c.file = null
	(c.peer as StreamPeerTCP).disconnect_from_host()
