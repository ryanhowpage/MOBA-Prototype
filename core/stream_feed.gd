extends Node
## Live match info for Ryan's stream app (launcher/stream, its Play mode).
## Autoloaded as "StreamFeed". Twice a second the client sends one small JSON
## packet to PORT on this same computer; if the app isn't open nobody receives
## it and nothing else happens. Only what the player's own screen already shows
## goes in: map, mode, their Voyager, K/D/A, CS, clock and team kills, plus the
## tooltips of their items and abilities and where those icons sit on screen
## (the app hands them to the Twitch extension, tools/twitch_extension). Never
## names, accounts, lobby codes or server addresses.
## Never runs in the Spectator, on a dedicated server or headless unless a test starts it.

const HOST := "127.0.0.1"
const PORT := 47833
const INTERVAL_MS := 500
## Tooltips go in every this many packets: they change far less often, and
## only while the app answers, so players without it never pay for them.
const TIPS_EVERY := 4
const HEARD_FOR := 10
## Controls in this group offer stream_tips(): [[slot, box, text], ...] with
## the box in their own coordinates.
const TIPS_GROUP := "stream_tips"
## Raise when a field changes meaning; the app ignores versions it can't read.
const FORMAT := 1

var active := false
var _udp := PacketPeerUDP.new()
var _next_send_ms := 0
var _sent := 0
## Packets left until the app counts as closed; any answer from it resets this.
var _heard := 0
## The winning team of the current match, -1 until it ends.
var _winner := -1
var _result := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	Game.match_ended.connect(_on_match_ended)
	if SpectatorApp.on() or OS.has_feature("dedicated_server") or DisplayServer.get_name() == "headless":
		return
	start()


func start(port := PORT) -> void:
	_udp.close()
	active = _udp.connect_to_host(HOST, port) == OK
	_next_send_ms = 0
	_sent = 0
	_heard = 0
	set_process(active)


func stop() -> void:
	active = false
	set_process(false)
	_udp.close()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_send_ms:
		return
	_next_send_ms = now + INTERVAL_MS
	var packet := snapshot()
	_heard = maxi(0, _heard - 1)
	while _udp.get_available_packet_count() > 0:
		_udp.get_packet()
		_heard = HEARD_FOR
	if _heard > 0 and _sent % TIPS_EVERY == 0:
		packet["tips"] = tips()
	_sent += 1
	# Refused while the app is closed: the next packet simply tries again.
	_udp.put_packet(JSON.stringify(packet).to_utf8_buffer())


func _on_match_ended(winner_team: int) -> void:
	_winner = winner_team
	# Top Plays take over the live world before the next packet may be due.
	if active and FrameLog.current_phase() == "online match":
		_result = _match_info()


## What the app gets. "phase" is FrameLog's: menu, lobby, loading, match,
## online match, practice, tutorial, replay, ...
func snapshot() -> Dictionary:
	if not Game.game_over:
		_winner = -1
		_result = {}
	var out := {
		"v": FORMAT,
		"channel": BuildChannel.id(),
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"phase": FrameLog.current_phase(),
	}
	if out.phase != "online match":
		_result = {}
	if out.phase in ["match", "online match", "practice", "tutorial", "replay"]:
		out["match"] = _match_info() if _result.is_empty() else _result.duplicate(true)
	return out


## Every item and ability icon on the HUD: its slot, its box as fractions of
## the window (x, y, width, height), and what its tooltip says.
func tips() -> Array:
	var out := []
	for c in get_tree().get_nodes_in_group(TIPS_GROUP):
		if not c.is_visible_in_tree():
			continue
		var screen: Vector2 = c.get_viewport_rect().size
		var place: Transform2D = c.get_global_transform_with_canvas()
		for tip in c.stream_tips():
			var box: Rect2 = place * (tip[1] as Rect2)
			out.append({"slot": tip[0], "text": tip[2], "box": [
				snappedf(box.position.x / screen.x, 0.0001), snappedf(box.position.y / screen.y, 0.0001),
				snappedf(box.size.x / screen.x, 0.0001), snappedf(box.size.y / screen.y, 0.0001)]})
	return out


func _match_info() -> Dictionary:
	var sizes := {}
	var kills := {}
	for t in Game.teams():
		sizes[t] = 0
		kills[t] = 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion and not u.is_pet and sizes.has(u.team):
			sizes[u.team] += 1
			kills[u.team] += u.kills
	var out := {
		"map": Game.map_name(),
		"mode": "v".join(sizes.values().map(func(n) -> String: return str(n))),
		"time": int(Game.match_time),
		"kills": kills.values(),
		"over": Game.game_over,
		"spectating": Game.spectating,
	}
	var me = Game.player
	if me == null or not is_instance_valid(me) or me.data == null or Game.spectating:
		return out
	out["me"] = {
		"id": me.data.resource_path.get_file().get_basename(),
		"voyager": me.data.display_name,
		"title": me.data.title,
		"team": me.team,
		"level": me.level,
		"kills": me.kills, "deaths": me.deaths, "assists": me.assists,
		"cs": me.cs,
		"alive": me.alive,
	}
	if Game.game_over and _winner >= 0:
		out["won"] = _winner == me.team
	return out
