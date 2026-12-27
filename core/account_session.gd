class_name AccountSession
extends RefCounted

const DEFAULT_URL := "https://accounts.relaymoba.com"
static var _loaded := false
static var _token := ""
static var _claims := {}


static func decode_segment(segment: String) -> PackedByteArray:
	if segment.is_empty() or segment.length() % 4 == 1 or segment.contains("="):
		return PackedByteArray()
	for ch in segment:
		if not ("A" <= ch and ch <= "Z" or "a" <= ch and ch <= "z" or "0" <= ch and ch <= "9" or ch in ["-", "_"]):
			return PackedByteArray()
	var encoded := segment.replace("-", "+").replace("_", "/")
	return Marshalls.base64_to_raw(encoded + "=".repeat((4 - encoded.length() % 4) % 4))


static func json_segment(segment: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(decode_segment(segment).get_string_from_utf8()) != OK:
		return {}
	return parser.data if parser.data is Dictionary else {}


static func token() -> String:
	if not _loaded:
		_loaded = true
		_token = OS.get_environment("RELAY_SESSION_TOKEN")
		if OS.is_debug_build():
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--session-token="):
					_token = arg.trim_prefix("--session-token=")
		var parts := _token.split(".")
		if parts.size() == 3:
			_claims = json_segment(parts[1])
	return _token


static func signed_in() -> bool:
	if token().is_empty() or not _claims.get("sub") is String or _claims.sub.is_empty():
		return false
	var expiry = _claims.get("exp")
	return (expiry is int or expiry is float) and expiry > Time.get_unix_time_from_system()


static func display_name() -> String:
	return str(_claims.get("name", "")) if signed_in() else ""


## The signed-in account's id, or "".
static func account_id() -> String:
	return _claims.sub if signed_in() else ""


## Calls the account service as the signed-in player. Returns {code, data}:
## the HTTP status (0 when nothing answered) and the JSON in the reply, or null.
static func request(parent: Node, method: HTTPClient.Method, path: String, body := "", reply_limit := 16384) -> Dictionary:
	var failed := {"code": 0, "data": null}
	if not signed_in():
		return failed
	var url := OS.get_environment("RELAY_ACCOUNTS_URL").strip_edges().trim_suffix("/")
	if url.is_empty():
		url = DEFAULT_URL
	var http := HTTPRequest.new()
	# Not on a thread: when a threaded request times out, Godot waits for a
	# service that accepted the call but never answers, and the game freezes.
	http.use_threads = false
	http.timeout = 5.0
	http.max_redirects = 0
	http.body_size_limit = reply_limit
	parent.add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + token()])
	if http.request(url + path, headers, method, body) != OK:
		http.queue_free()
		return failed
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS:
		return failed
	var parser := JSON.new()
	var parsed := parser.parse(reply[3].get_string_from_utf8()) == OK
	return {"code": reply[1], "data": parser.data if parsed else null}


static func join_ticket(parent: Node, audience: String) -> String:
	var reply := await request(parent, HTTPClient.METHOD_POST, "/v1/ticket", JSON.stringify({"aud": audience, "channel": BuildChannel.id()}))
	return str(reply.data.get("ticket", "")) if reply.code == 200 and reply.data is Dictionary else ""
