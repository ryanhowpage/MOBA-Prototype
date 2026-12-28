extends Node
## Smoke test for the dedicated server. Start a server first, then run:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/server_smoke.tscn -- --port=7777
## Add --address=<server address> to test a server on another computer
## (for example its Tailscale address), to check friends can reach it.
## It joins as a client, readies up and drafts a champion (--champion=
## res://data/x.tres, default Flashpoint) and checks: the lobby seats us, the draft
## runs, it is given that champion, it sees its own
## team and the structures but not enemy champions across the map (fog of war),
## its private state arrives, our player name comes back on our champion,
## and a move order moves its champion. Against a server on this computer
## (127.0.0.1, the default) it also sends a playtest note (F3) with a
## screenshot and checks the server confirms it saved it; it skips that
## against another address so checks of the live server leave no notes.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _pilot: DraftAutopilot
var _known := {}      ## net id -> spawn description
var _rows := {}       ## net id -> latest snapshot row
var _me := {}
var _snapshots := 0
var _champion := "res://data/coupler.tres"
var _drafts := 0
## Server notices received (text), and whether the server is on this computer.
var _notices: Array = []
var _local := true


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--champion="):
			_champion = a.get_slice("=", 1)
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.units_gone.connect(func(ids): for id in ids: _known.erase(id))
	_net.snapshot_received.connect(_on_snapshot)
	_pilot = DraftAutopilot.new()
	var pilot := _pilot
	pilot.net = _net
	pilot.champion = _champion
	add_child(pilot)
	_net.draft_received.connect(func(_s): _drafts += 1)
	# We stand in for the client scene, which reports when it has loaded.
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.rejected.connect(func(reason): print("FAIL  server rejected us: " + reason))
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_local = address == "127.0.0.1" or address == "localhost"
	_net.notice_received.connect(func(text: String, _c: Color) -> void: _notices.append(text))
	_run()


func _on_snapshot(_tick: int, rows: Array, me: Dictionary) -> void:
	# Private state comes in its own messages, with no rows.
	if not me.is_empty():
		_me = me
		return
	_snapshots += 1
	for r in rows:
		_rows[r[0]] = r


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	var t := 0.0
	while _net.lobby.is_empty() and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.lobby.get("team", -1) >= 0, "the lobby seats us (team %d, seat %d)" % [_net.lobby.get("team", -1), _net.lobby.get("seat", -1)])
	# Alone in the lobby, we must lead it, even if the last match's players
	# all left mid-match (a departed leader used to keep the title).
	var humans := 0
	for row in _net.lobby.get("seats", []):
		for s in row:
			if int(s.get("peer", 0)) != 0:
				humans += 1
	if humans == 1:
		_check(_net.lobby.get("leader", 0) == _net.lobby.get("you", -1),
			"alone in the lobby, we are its leader")
	var seat_name := ""
	if _net.lobby.get("team", -1) >= 0:
		seat_name = str(_net.lobby.seats[_net.lobby.team][_net.lobby.seat].get("name", ""))
	_check(seat_name.begins_with(PlayerProfile.player_name()), "the lobby shows our player name (%s)" % seat_name)
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_drafts > 0, "draft messages arrive (%d)" % _drafts)
	_check(_net.my_champ_id != 0, "server gives us our drafted Voyager after the draft (%.1f s)" % t)
	await _wait(1.0)
	_check(_snapshots > 10, "snapshots arrive (%d in about a second)" % _snapshots)
	_check(_known.has(_net.my_champ_id), "our Voyager was spawned on the client")
	var mine: Dictionary = _known.get(_net.my_champ_id, {})
	_check(mine.get("data", "") == _pilot.locked, "we play the Voyager we picked (%s)" % mine.get("data", "?"))
	var enemy_champs := 0
	var structures := 0
	for id in _known:
		var d: Dictionary = _known[id]
		if d.team != _net.my_team and d.kind == "champion":
			enemy_champs += 1
		if d.kind == "tower" or d.kind == "core":
			structures += 1
	_check(enemy_champs == 0, "enemy Voyagers at their fountain are hidden by fog")
	_check(structures >= 4, "towers and cores are always visible (%d)" % structures)
	_check(_me.has("gold") and _me.has("cooldowns"), "private state arrives (gold %s)" % _me.get("gold"))
	# Player names: ours (PlayerProfile) reaches the server and comes back on
	# our champion; the snapshot carries our mana share.
	_check(str(mine.get("ign", "")).begins_with(PlayerProfile.player_name()), "our Voyager carries our player name (%s)" % mine.get("ign", "?"))
	var my_row: Array = _rows.get(_net.my_champ_id, [])
	# The draft can give us Sharkbite, whose Shark Bar starts empty.
	# Check the public byte against our own private resource values.
	var mana := float(_me.get("mana", -1.0))
	var capacity := float(_me.get("max_mana", -1.0))
	var expected := roundi(255.0 * mana / capacity) if capacity > 0.0 else 0
	_check(mana >= 0.0 and mana <= capacity and my_row.size() > 9 and my_row[9] == expected,
		"snapshots carry our mana share (%s / 255, expected %d from %s / %s)" % [my_row[9] if my_row.size() > 9 else "?", expected, mana, capacity])
	_check(_me.get("items", []).has("scout_ward"), "the free Scout Ward is in our ward slot")

	var row: Array = _rows.get(_net.my_champ_id, [])
	var start := Vector2(row[1], row[2]) if row.size() > 2 else Vector2.ZERO
	# Toward the middle of the map (on The Delta, green's base sits at x = 0).
	var dest := Vector3(0.0, 0.0, 0.0) if absf(start.x) < 5.0 else Vector3(0.0, 0.0, start.y)
	_net.send_move(dest)
	await _wait(2.0)
	row = _rows.get(_net.my_champ_id, [])
	var now := Vector2(row[1], row[2]) if row.size() > 2 else start
	_check(now.distance_to(start) > 3.0, "a move order moves our Voyager (%.1f units)" % now.distance_to(start))

	# Passive gold is paid by the server and arrives with the private state.
	_check(_me.has("assists"), "private state carries assists")
	_check(_me.has("way"), "the server runs Coupler's new passive (progress %s)" % _me.get("way"))
	_check(_me.get("bonds") is Array, "private state carries our pair bonds (%d)" % (_me.get("bonds").size() if _me.get("bonds") is Array else -1))
	var gold0: int = int(_me.get("gold", 0))
	var interval := Shop.rules().passive_gold_interval
	await _wait(interval + 1.5)
	var gained: int = int(_me.get("gold", 0)) - gold0
	_check(gained >= int(Shop.rules().passive_gold), "the server pays passive gold (+%d in %.0f s)" % [gained, interval + 1.5])

	if _local:
		var img := Image.create(320, 180, false, Image.FORMAT_RGB8)
		img.fill(Color(0.3, 0.55, 1.0))
		_net.send_playtest_note("server_smoke playtest note", img.save_jpg_to_buffer(0.7),
			{"Client build": FeedbackReport.game_version(), "Client OS": OS.get_name()})
		var waited := 0.0
		while waited < 5.0 and not _notices.has("Playtest note sent. Thanks!"):
			await _wait(0.1)
			waited += 0.1
		_check(_notices.has("Playtest note sent. Thanks!"), "the server saves a playtest note and says so (%.1f s)" % waited)
		_net.send_playtest_note("second note right away", PackedByteArray(), {})
		await _wait(1.0)
		_check(_notices.any(func(t): return str(t).begins_with("Playtest note not saved")), "the server holds back a second note inside the cooldown")

	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
