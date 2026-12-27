extends Node
## Smoke test: the stream app's live feed (core/stream_feed.gd). Plays a bot
## match, listens on a local port like the app does and checks each packet:
## map, mode, own Voyager and K/D/A, the result, and that no name leaks.
##   godot --headless --path . res://tests/stream_feed_smoke.tscn

const TEST_PORT := 47899
const TEST_ITEM := "charged_edge"

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	_check(not StreamFeed.active, "headless: the feed does not start by itself")
	var listener := PacketPeerUDP.new()
	_check(listener.bind(TEST_PORT, "127.0.0.1") == OK, "a listener can take the port")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = load("res://data/keel.tres")
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 20:
		await get_tree().process_frame
	StreamFeed.start(TEST_PORT)
	_check(StreamFeed.active, "start() turns it on")
	Game.player.unit_name = "SecretName"
	Game.player.kills = 4
	Game.player.assists = 7
	Game.player.inventory.slots[1] = load("res://data/items/%s.tres" % TEST_ITEM)
	var got := await _next(listener)
	_check(got.has("v") and not got.has("tips"), "no tooltips until the app answers")
	listener.set_dest_address(listener.get_packet_ip(), listener.get_packet_port())
	listener.put_packet("ok".to_utf8_buffer())
	await get_tree().create_timer(0.1).timeout
	StreamFeed._sent = 0
	got = await _next(listener)
	var m: Dictionary = got.get("match", {})
	var me: Dictionary = m.get("me", {})
	_check(got.get("v") == StreamFeed.FORMAT and got.get("channel") == BuildChannel.id(), "format and channel are sent")
	_check(m.get("map") == "Relay Prime" and m.get("mode") == "5v5", "map and mode (%s, %s)" % [m.get("map"), m.get("mode")])
	_check(me.get("id") == "keel" and me.get("voyager") == "Keel", "own Voyager")
	_check(me.get("kills") == 4 and me.get("assists") == 7, "own K/D/A")
	_check(m.get("kills", []).size() == 2 and m.kills[Game.player.team] == 4, "team kills")
	_check(not m.get("over", true) and not m.has("won"), "no result while the match runs")
	_check(not "SecretName" in JSON.stringify(got), "the player's name is not sent")
	_check_tips(got.get("tips", []))
	Game.end_match(Game.player.team)
	got = await _next(listener)
	_check(got.get("match", {}).get("over", false) and got.match.get("won", false), "a win is sent")
	StreamFeed._heard = 1
	StreamFeed._sent = 0
	got = await _next(listener)
	_check(not got.has("tips"), "tooltips stop when the app stops answering")
	listener.close()
	# Nobody listening: sending must stay harmless.
	StreamFeed._next_send_ms = 0
	for i in 3:
		StreamFeed._process(1.0)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		StreamFeed.snapshot()
	var per := (Time.get_ticks_usec() - t0) / 200.0
	print("snapshot: %.0f us, twice a second" % per)
	_check(per < 2000.0, "a snapshot is cheap (%.0f us)" % per)
	StreamFeed.stop()
	_check(not StreamFeed.active, "stop() turns it off")
	print("StreamFeed smoke: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## Every ability, spell and held item arrives with its text and a box that
## sits on its icon.
func _check_tips(sent: Array) -> void:
	var by_slot := {}
	for t in sent:
		by_slot[t.slot] = t
	_check(by_slot.has_all(["passive", "Q", "W", "E", "R", "spell1", "spell2", "item2"]), "abilities, spells and items are sent (%s)" % [by_slot.keys()])
	var q: AbilityData = Game.player.abilities["Q"]
	_check(q.display_name in by_slot.get("Q", {}).get("text", ""), "Q carries its tooltip")
	var item: ItemData = load("res://data/items/%s.tres" % TEST_ITEM)
	_check(item.display_name in by_slot.get("item2", {}).get("text", ""), "the second slot carries its item")
	_check(not "right-click" in JSON.stringify(sent), "no sell or drag hints")
	var inside := not sent.is_empty()
	for t in sent:
		var b: Array = t.box
		inside = inside and b[0] >= 0.0 and b[1] >= 0.0 and b[2] > 0.0 and b[3] > 0.0 and b[0] + b[2] <= 1.0 and b[1] + b[3] <= 1.0
	_check(inside, "every box is on screen")
	for c in get_tree().get_nodes_in_group(StreamFeed.TIPS_GROUP):
		if c is InventoryBar:
			var screen: Vector2 = c.get_viewport_rect().size
			var mid := Vector2(by_slot.item2.box[0] + by_slot.item2.box[2] / 2.0, by_slot.item2.box[1] + by_slot.item2.box[3] / 2.0) * screen
			_check(c.slot_at(mid) == 1, "the second slot's box is where the game finds it")
	print("tips: %d icons, %d bytes" % [sent.size(), JSON.stringify(sent).length()])


## The next packet sent after this call.
func _next(listener: PacketPeerUDP) -> Dictionary:
	while listener.get_available_packet_count() > 0:
		listener.get_packet()
	StreamFeed._next_send_ms = 0
	for i in 300:
		await get_tree().process_frame
		if listener.get_available_packet_count() > 0:
			var data = JSON.parse_string(listener.get_packet().get_string_from_utf8())
			return data if data is Dictionary else {}
	return {}


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
