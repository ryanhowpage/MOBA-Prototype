extends ServerMain
## Test-only ranked server (tests/ranked_server.tscn). It is also the account
## service its clients and itself talk to: the same port number, on TCP. It
## hands out join tickets, the ranked seats, and prints the reports it gets.
## --end-after=SECONDS ends the match (blue wins); without it, a player who
## leaves the draft gets only two seconds to come back. With --unranked-queue
## it hands itself an unranked match with two players and two bots, once the
## lobby is empty, and gives a lobby in the way three seconds.

const Signer := preload("res://tests/fixtures/accounts/test_signer.gd")
const NAMES := {"a_alpha": "Alpha Pilot", "a_bravo": "Bravo Pilot", "a_charlie": "Charlie Pilot"}

static var _signer = null
static var _listener: TCPServer = null
static var _port := 0
static var _sockets: Array = []
var _end_after := 0.0
## The first cancel gets no answer: the server must stay up to send it again.
static var _cancel_lost := false
## Times the server asked for work with people in its lobby.
static var _asks := 0
## Tickets given to a_charlie, and when (ms) the second one came: the lobby is
## held from the first walk-in until just after the next one tried.
static var _walk_ins := 0
static var _walked_in_at := 0


func smoke_public_keys(port: int) -> Dictionary:
	_signer = Signer.new()
	_port = port
	_listener = TCPServer.new()
	if _listener.listen(port, "127.0.0.1") != OK:
		return {}
	return _signer.public_keys()


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end-after="):
			_end_after = a.get_slice("=", 1).to_float()
	super._boot()
	var net := DedicatedServer.instance(get_tree())
	if net.ranked != null and _end_after <= 0.0:
		net.ranked.rules = net.ranked.rules.duplicate()
		net.ranked.rules.draft_grace = 2.0
	for child in net.get_children():
		if child is QueueHost:
			child.lobby_time = 3.0


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	if _end_after <= 0.0:
		return
	get_tree().create_timer(_end_after).timeout.connect(func() -> void:
		if is_inside_tree() and not Game.game_over:
			Game.end_match(Game.TEAM_BLUE))


func _process(_delta: float) -> void:
	if _listener == null:
		return
	while _listener.is_connection_available():
		_sockets.append([_listener.take_connection(), PackedByteArray()])
	for entry in _sockets.duplicate():
		var socket: StreamPeerTCP = entry[0]
		socket.poll()
		if socket.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_sockets.erase(entry)
			continue
		# Closing right after the answer can reset the connection before the
		# client has read it, so an answered socket stays a moment.
		if entry.size() > 2:
			if Time.get_ticks_msec() > entry[2]:
				_sockets.erase(entry)
			continue
		if socket.get_available_bytes() > 0:
			entry[1].append_array(socket.get_data(socket.get_available_bytes())[1])
		var raw: String = entry[1].get_string_from_utf8()
		var end := raw.find("\r\n\r\n")
		if end < 0:
			continue
		var length := 0
		for line in raw.left(end).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = line.get_slice(":", 1).strip_edges().to_int()
		if entry[1].size() < end + 4 + length:
			continue
		if raw.get_slice(" ", 1).ends_with("/cancel") and not _cancel_lost:
			_cancel_lost = true
			entry.append(Time.get_ticks_msec() + 6000)
			continue
		var answer := _answer(raw.get_slice(" ", 0), raw.get_slice(" ", 1), raw.left(end), JSON.parse_string(raw.substr(end + 4)) if length > 0 else {})
		var data := JSON.stringify(answer)
		socket.put_data(("HTTP/1.1 %d Answer\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [
			403 if answer.has("error") else 200, data.length(), data]).to_utf8_buffer())
		entry.append(Time.get_ticks_msec() + 1000)


func _answer(method: String, path: String, head: String, body) -> Dictionary:
	if path == "/v1/ticket":
		for account in NAMES:
			if head.contains("Bearer " + session_token(account)):
				if account == "a_charlie":
					_walk_ins += 1
					_walked_in_at = Time.get_ticks_msec()
				return {"ticket": _signer.make_ticket(_port, {"sub": account, "name": NAMES[account]})}
	elif path == "/v1/ranked/servers":
		_asks += 0 if body.idle else 1
		if _asks == 0 or not body.idle:
			return {"open": true, "match": "", "wanted": not body.idle}
		if _walk_ins < 2 or Time.get_ticks_msec() - _walked_in_at < 2000:
			print("RankedSmoke: holds the server")
			return {"open": true, "match": "", "wanted": false, "held": true}
		print("RankedSmoke: gives %s its match" % body.address)
		return {"open": true, "match": "casual", "wanted": false, "map": "prime", "team_size": 2}
	elif path == "/v1/ranked/matches/casual":
		return {"match": "casual", "held": [], "seats": [
			{"account": "a_alpha", "name": NAMES.a_alpha, "team": 0, "seat": 0, "pair": 0, "rank": -1, "step": 0},
			{"account": "a_bravo", "name": NAMES.a_bravo, "team": 1, "seat": 0, "pair": 0, "rank": -1, "step": 0}]}
	elif path == "/v1/ranked/matches/smoke" and method == "GET":
		return {"match": "smoke", "held": ["flashpoint"], "seats": [
			{"account": "a_alpha", "name": NAMES.a_alpha, "team": 0, "seat": 0, "pair": 0, "rank": 2, "step": 1},
			{"account": "a_bravo", "name": NAMES.a_bravo, "team": 1, "seat": 0, "pair": 0, "rank": -1, "step": 0}]}
	elif path == "/v1/ranked/matches/smoke/cancel":
		print("RankedSmoke: cancel %s %s" % [body.get("reason"), body.get("accounts")])
	elif path == "/v1/matches":
		var away: Dictionary = body.get("ranked", {}).get("away", {})
		print("RankedSmoke: result id %s" % body.match_id)
		for line in body.get("chat", []):
			print("RankedSmoke: chat from %s all %s: %s" % [line.account, line.all, line.text])
		print("RankedSmoke: report %s winner %d bravo away %s alpha away %s" % [body.get("ranked", {}).get("match"), int(body.winner),
			float(away.get("a_bravo", 0.0)) > 1.0, away.has("a_alpha")])
		print("RankedSmoke: replay in the report: %s" % ReplayShare.valid_name(str(body.get("replay", ""))))
	return {}


static func session_token(account: String) -> String:
	return "e30." + Signer.encode(JSON.stringify({"exp": 4102444800, "sub": account, "name": NAMES[account]}).to_utf8_buffer()) + ".test"
