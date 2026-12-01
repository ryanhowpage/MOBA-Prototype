class_name PlaytestRelay
extends Node
## Sends saved F3 playtest notes (core/playtest_reports.gd) to the same
## Discord webhook as the Feedback / Report Bug form (FeedbackReport.webhook_url()),
## each as one embed with its screenshot attached.
##
## Every note is saved on this computer first (offline and online), and this
## node posts the ones Discord hasn't had yet, oldest first, one every
## SEND_GAP seconds. Sent notes are remembered in user://playtest_sent.cfg, so
## notes saved before this existed, or while offline or without a webhook, go
## out the next time the game starts. A failed send stops the run; the rest
## wait for the next kick() (next note or next launch).
##
## One instance lives under the tree root; call PlaytestRelay.kick(tree).
## Does nothing on a dedicated server, in a headless run (unless a test asks)
## or without a webhook. Mentions are switched off. Never touches the simulation.

const NODE_NAME := "PlaytestRelay"
const SENT_FILE := "user://playtest_sent.cfg"
const SEND_GAP := 2.5
const REQUEST_TIMEOUT := 20.0
const COLOR := 0xB388FF
## Details shown as embed fields, in this order.
const FIELDS := ["Player", "Voyager", "Team", "Map", "Match time", "Phase", "Client build", "Client OS", "Received"]

## Tests set these: a headless run normally skips sending, and the sent-file
## path can be moved.
static var allow_headless := false
static var sent_file_override := ""

var _http: HTTPRequest
var _queue: Array = []
var _busy := false
var _current := {}
var _url := ""
## Notes posted in this run (tests read it).
var sent_count := 0


## Starts (or tops up) a send run. Safe to call often.
static func kick(tree: SceneTree) -> void:
	if tree == null or not _should_run():
		return
	var node := tree.root.get_node_or_null(NODE_NAME) as PlaytestRelay
	if node == null:
		node = PlaytestRelay.new()
		node.name = NODE_NAME
		tree.root.add_child.call_deferred(node)
		node.ready.connect(node._refill, CONNECT_ONE_SHOT)
		return
	node._refill()


static func _should_run() -> bool:
	if OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args():
		return false
	if DisplayServer.get_name() == "headless" and not allow_headless:
		return false
	return FeedbackReport.webhook_url() != ""


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT
	_http.request_completed.connect(_on_done)
	add_child(_http)


## The folders notes can be in: PlaytestReports.folder() and the user-folder
## fallback it uses when the game's own folder is read-only.
static func folders() -> Array:
	var out: Array = [PlaytestReports.folder()]
	var fallback := "user://" + PlaytestReports.FOLDER_NAME
	if not out.has(fallback) and PlaytestReports.folder_override == "":
		out.append(fallback)
	return out


static func _sent_path() -> String:
	return sent_file_override if sent_file_override != "" else SENT_FILE


## A note's identity in the sent file: its folder and .txt name.
static func note_key(dir: String, rec: Dictionary) -> String:
	return (ProjectSettings.globalize_path(dir) + "/" + str(rec.get("file", ""))).md5_text()


static func is_sent(key: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(_sent_path())
	return cfg.has_section_key("sent", key)


static func mark_sent(key: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(_sent_path())
	cfg.set_value("sent", key, Time.get_datetime_string_from_system(true))
	cfg.save(_sent_path())


## Every saved note Discord hasn't had yet, oldest first:
## [{"key", "dir", "rec"}].
static func pending() -> Array:
	var out: Array = []
	var cfg := ConfigFile.new()
	cfg.load(_sent_path())
	for dir in folders():
		for rec in PlaytestReports.load_all(dir):
			var key := note_key(dir, rec)
			if not cfg.has_section_key("sent", key):
				out.append({"key": key, "dir": dir, "rec": rec})
	return out


func _refill() -> void:
	_url = FeedbackReport.webhook_url()
	if _url == "":
		return
	var queued := {}
	for item in _queue:
		queued[item["key"]] = true
	if not _current.is_empty():
		queued[_current["key"]] = true
	for item in pending():
		if not queued.has(item["key"]):
			_queue.append(item)
	_next()


func _next() -> void:
	if _busy or _queue.is_empty():
		return
	_current = _queue.pop_front()
	var parts := request_parts(_current["rec"], _current["dir"])
	var err := _http.request_raw(_url, parts["headers"], HTTPClient.METHOD_POST, parts["body"])
	if err != OK:
		_queue.push_front(_current)
		_current = {}
		return
	_busy = true


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	var item := _current
	_current = {}
	if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
		mark_sent(item["key"])
		sent_count += 1
		if not _queue.is_empty():
			await get_tree().create_timer(SEND_GAP).timeout
			_next()
		return
	# Rate limited or failed: this note and the rest stay unsent, and the
	# next kick() picks them up again.
	_queue.clear()


## The webhook message for a saved note (Discord's "payload_json").
static func payload(rec: Dictionary, has_shot: bool) -> Dictionary:
	var d: Dictionary = rec.get("details", {}) if rec.get("details") is Dictionary else {}
	var fields: Array = []
	for k in FIELDS:
		var v := str(d.get(k, "")).strip_edges()
		if v != "":
			fields.append({"name": k, "value": v.left(1024), "inline": true})
	var embed := {
		"title": "Playtest note (F3)",
		"description": str(rec.get("note", "")).strip_edges().left(PlaytestReports.MAX_TEXT),
		"color": COLOR,
		"fields": fields,
	}
	if has_shot:
		embed["image"] = {"url": "attachment://screenshot.jpg"}
	var out := {
		"username": "%s playtest notes" % ProjectSettings.get_setting_with_override("application/config/name"),
		"embeds": [embed],
		"allowed_mentions": {"parse": []},
	}
	if has_shot:
		out["attachments"] = [{"id": 0, "filename": "screenshot.jpg"}]
	return out


## {"headers", "body"}: JSON, or multipart with the screenshot when it exists.
static func request_parts(rec: Dictionary, dir: String) -> Dictionary:
	var jpg := PackedByteArray()
	var shot := str(rec.get("screenshot", ""))
	if shot != "" and FileAccess.file_exists(dir.path_join(shot)):
		jpg = FileAccess.get_file_as_bytes(dir.path_join(shot))
		if not PlaytestReports.valid_jpg(jpg):
			jpg = PackedByteArray()
	var json := JSON.stringify(payload(rec, not jpg.is_empty()))
	if jpg.is_empty():
		return {
			"headers": PackedStringArray(["Content-Type: application/json"]),
			"body": json.to_utf8_buffer(),
		}
	var boundary := "----RelayPlaytest%d%d" % [Time.get_ticks_usec(), randi()]
	var body := PackedByteArray()
	body.append_array(("--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"payload_json\"\r\n".to_utf8_buffer())
	body.append_array("Content-Type: application/json\r\n\r\n".to_utf8_buffer())
	body.append_array(json.to_utf8_buffer())
	body.append_array(("\r\n--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"files[0]\"; filename=\"screenshot.jpg\"\r\n".to_utf8_buffer())
	body.append_array("Content-Type: image/jpeg\r\n\r\n".to_utf8_buffer())
	body.append_array(jpg)
	body.append_array(("\r\n--%s--\r\n" % boundary).to_utf8_buffer())
	return {
		"headers": PackedStringArray(["Content-Type: multipart/form-data; boundary=" + boundary]),
		"body": body,
	}
