extends Node
## Headless test for player names (IGN) and mana bars over champions. Run from
## the project folder:
##   godot --headless --path . res://tests/player_names_smoke.tscn
## 1. PlayerProfile accepts 3 to 16 letters, digits, spaces, - _ and ., trims
##    and collapses spaces, rejects the rest, and saves and loads the name.
## 2. Single player: your champion shows your name over its head, bots show
##    their champion's name marked "(Bot)".
## 3. Every champion has a mana bar under its health bar that follows its
##    mana; a champion with no mana has none.
## 4. The Delta: all three teams' champions get names and mana bars.
## 5. Online: the server cleans up names, keeps them unique, puts the name in
##    the unit description and the roster, and the client shows it; other
##    champions' mana share reaches the client in the snapshot.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	print("\n== Name rules")
	var P := PlayerProfile
	_check(P.sanitize("Ryan") == "Ryan", "a plain name is kept")
	_check(P.sanitize("  Space   Cadet  ") == "Space Cadet", "edges are trimmed and runs of spaces collapse")
	_check(P.sanitize("x_X-9.z") == "x_X-9.z", "digits, - _ and . are allowed")
	_check(P.sanitize("ab") == "", "two characters is too short")
	_check(P.sanitize("a".repeat(17)) == "", "17 characters is too long")
	_check(P.sanitize("a".repeat(16)) == "a".repeat(16), "16 characters is fine")
	_check(P.sanitize("bad<b>") == "", "markup characters are refused")
	_check(P.sanitize("tab\tname") == "", "tabs are refused")
	_check(P.sanitize("---") == "", "a name needs a letter or digit")
	_check(P.problem("ab") != "" and P.problem("Ryan") == "", "problem() explains a bad name and is empty for a good one")
	var saved_before := P.player_name()
	_check(not P.save_name("no"), "an invalid name isn't saved")
	_check(P.save_name("  Tester  One "), "a valid name saves")
	P._cached = ""
	_check(P.player_name() == "Tester One", "the saved name loads back cleaned up (%s)" % P.player_name())

	print("\n== Single player")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	var me = Game.player
	_check(me != null and me.player_name == "Tester One", "your champion carries your name")
	_check(me._name_label.text.begins_with("Tester One  Lv"), "your name floats over your champion (%s)" % me._name_label.text)
	var bot = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u != me:
			bot = u
			break
	_check(bot != null and bot._name_label.text.begins_with("%s (Bot)  Lv" % bot.unit_name), "a bot shows its champion's name marked as a bot (%s)" % (bot._name_label.text if bot else "none"))

	print("\n== Mana bars")
	_check(me._mana_root != null and me._mana_root.visible, "your champion has a mana bar")
	_check(me._mana_root.get_parent() == me._bar_root and me._mana_root.position.y < 0.0, "it sits under the health bar")
	_check(bot._mana_root != null and bot._mana_root.visible, "bots have mana bars too")
	me.mana = me.max_mana * 0.25
	await _frames(2)
	_check(absf(me._mana_fill.scale.x - 0.25) < 0.01, "the bar follows mana (25%% -> %.2f)" % me._mana_fill.scale.x)
	me.mana = 0.0
	me._update_bar()  # straight away, before mana regenerates
	_check(not me._mana_fill.visible, "an empty mana bar shows no fill")
	me.mana = me.max_mana
	bot.max_mana = 0.0
	bot.mana = 0.0
	await _frames(2)
	_check(not bot._mana_root.visible and bot.mana_ratio() == 0.0, "a champion without mana has no mana bar")

	print("\n== Online")
	var net := DedicatedServer.new()
	add_child(net)
	net._peers[11] = {"name": "Ryan"}
	_check(net._unique_name("ryan", "Player 2") == "ryan 2", "a taken name (any case) gets a number")
	_check(net._unique_name("<>", "Player 2") == "Player 2", "an invalid name falls back to Player N")
	net._peers[12] = {"name": "A".repeat(16)}
	var long_dupe := net._unique_name("A".repeat(16), "Player 3")
	_check(long_dupe.length() <= PlayerProfile.MAX_LENGTH and long_dupe.ends_with(" 2"), "a numbered long name still fits (%s)" % long_dupe)
	me.set_meta("net_id", 501)
	bot.set_meta("net_id", 502)
	var d: Dictionary = net._describe(me)
	_check(d.get("ign", "") == "Tester One", "the unit description carries the player's name")
	_check(net._describe(bot).get("ign", "x") == "", "a bot's description carries no name")
	var roster: Array = net._roster_rows()
	var by_id := {}
	for r in roster:
		by_id[r[0]] = r
	_check(by_id.has(501) and by_id[501].size() > 14 and by_id[501][14] == "Tester One", "the roster carries the player's name")
	_check(by_id.has(502) and by_id[502][14] == "", "and an empty one for bots")
	bot.max_mana = 200.0
	bot.mana = 50.0
	var row := DedicatedServer._quantize_row(502, bot)
	_check(row[9] == 64, "the snapshot carries a champion's mana share (%d / 255)" % row[9])
	var back: Array = DedicatedServer.unpack_rows(DedicatedServer._pack_row(row, DedicatedServer.ROW_ALL), {})
	_check(back.size() == 1 and back[0][9] == 64, "and it survives packing")
	net.queue_free()
	# Puppet side: a name from the roster shows; the net mana share drives the bar.
	bot.player_name = "Friend"
	bot.net_mana_ratio = 0.5
	await _frames(2)
	_check(bot._name_label.text.begins_with("Friend  Lv"), "a named champion online shows the name")
	_check(bot._mana_root.visible and absf(bot._mana_fill.scale.x - 0.5) < 0.01, "the mana share from the server fills the bar")
	_check(DedicatedServer.PROTOCOL_VERSION >= 24, "protocol version bumped (%d)" % DedicatedServer.PROTOCOL_VERSION)

	print("\n== The Delta (three teams)")
	var setup3: MatchSetup = load("res://data/match_setup.tres")
	setup3.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup3.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	_check(Game.team_count == 3, "the match has three teams")
	var teams_ok := {}
	var all_ok := true
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion:
			continue
		teams_ok[u.team] = true
		var want: String = "Tester One" if u == Game.player else "%s (Bot)" % u.unit_name
		if not u._name_label.text.begins_with(want + "  Lv") or u._mana_root == null or not u._mana_root.visible:
			all_ok = false
			print("  %s: '%s'" % [u.unit_name, u._name_label.text])
	_check(teams_ok.size() == 3 and all_ok, "every champion on all three teams has its name and a mana bar")
	setup3.mode = MatchSetup.Mode.CLASSIC

	P.save_name(saved_before)
