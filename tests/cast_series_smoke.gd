extends Node
## The Relay Spectator's full rehearsal: one bot series cast from the draft to
## the last result, on the way a caster goes. Start a server whose matches end
## by themselves, then this:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=20 --series=3 --team-size=2 &
##   godot --headless --path . res://tests/cast_series_smoke.tscn -- --port=7777 --spectator
## Checks: the home screen joins by address, a spectator starts the bots, the
## broadcast draft board shows, each game opens with a Control Window and a
## Stream Deck works it (core/caster_deck.gd), a replay plays and the result
## arrives; the next game starts by itself, and the series ends when won.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _scenes: Array[String] = []
var _port := DedicatedServer.DEFAULT_PORT
var _udp := PacketPeerUDP.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
	get_tree().create_timer(200.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	reparent(get_tree().root)
	get_tree().current_scene = null
	_net = DedicatedServer.instance(get_tree())
	CasterDeck.port = 30000 + _port
	_udp.connect_to_host(CasterDeck.HOST, CasterDeck.port)
	get_tree().change_scene_to_file(SpectatorApp.HOME_SCENE)
	await _until(func() -> bool: return get_tree().current_scene is SpectatorHome, 20.0)
	var home := get_tree().current_scene as SpectatorHome
	if home == null:
		_check(false, "the home screen opens")
		return _finish()
	home._address.text = "127.0.0.1:%d" % _port
	home._watch_address()
	_check(await _until(func() -> bool: return _lobby() != null and _lobby()._start_btn.visible, 30.0), "the home screen leads to the match's lobby")
	if _lobby() == null:
		return _finish()
	_check(_lobby()._start_btn.text == "Watch Bots", "where a caster can start a series of bots")
	_lobby()._start_btn.pressed.emit()
	for game in [1, 2]:
		if not await _game(game):
			return _finish()
	_check(await _until(func() -> bool: return _net.lobby.get("comp", {}).get("series_over", false), 5.0), "the series is decided")
	var game_scenes := [ObsLink.DRAFT, ObsLink.MATCH, ObsLink.REPLAY, ObsLink.MATCH, ObsLink.RESULTS]
	_check(_scenes.filter(func(s: String) -> bool: return s != ObsLink.WAITING) == game_scenes + game_scenes and _scenes[0] == ObsLink.WAITING,
		"OBS is given the right scene all the way through (%s)" % ", ".join(_scenes))
	_finish()


## The scenes OBS would have been on (core/obs_link.gd).
func _process(_delta: float) -> void:
	if _net != null and (_scenes.is_empty() or _scenes.back() != ObsLink.moment(_net)):
		_scenes.append(ObsLink.moment(_net))


func _game(game: int) -> bool:
	_check(await _until(func() -> bool: return _lobby() != null and _lobby()._broadcast != null and _lobby()._broadcast.visible, 40.0),
		"game %d: the broadcast draft board shows" % game)
	await _until(func() -> bool: return _hud() != null and _hud().replay != null and _hud().replay.ready_to_play(), 60.0)
	var hud := _hud()
	if hud == null or hud.replay == null or not hud.replay.ready_to_play():
		_check(false, "game %d: the match opens" % game)
		return false
	await _until(func() -> bool: return hud._stream.label_text() != "", 2.0)
	_check(hud.control != null and hud.control.visible and hud._stream.label_text().contains("GAME %d" % game),
		"game %d: it opens with a Control Window and the series on the bar (%s)" % [game, hud._stream.label_text()])
	var said := await _press("")
	_check(said.get("live", false) and not said.get("on_air", true) and said.get("cameras", []).size() == 4, "game %d: a Stream Deck hears how things stand" % game)
	said = await _press("auto")
	_check(said.get("auto", false) and hud.director, "game %d: its Auto Camera key works" % game)
	said = await _press("cam2")
	_check(said.get("ok", false) and said.get("did", "") == "cam2" and not hud.director, "game %d: its camera key works" % game)
	_check(not (await _press("back")).get("ok", true) and not (await _press("nonsense")).get("ok", true), "game %d: an order that can't be done is refused" % game)
	said = await _press("team")
	_check(said.get("ok", false) and said.get("graphic", "") == "team" and hud.graphics.up == "team", "game %d: its Team Stats key brings the graphic up" % game)
	said = await _press("team")
	_check(said.get("ok", false) and said.get("graphic", "?") == "", "game %d: and puts it away" % game)
	_check(not (await _press("standings")).get("ok", true), "game %d: Standings need a tournament" % game)
	await _wait(6.0)
	await _press("speed")
	said = await _press("recent")
	_check(said.get("on_air", false) and hud.replay.on_air(), "game %d: its replay key puts the last seconds on the air" % game)
	await _wait(2.0)
	await _press("back")
	_check(await _until(func() -> bool: return not hud.replay.on_air(), 6.0), "game %d: and Back To Live ends it" % game)
	_check(await _until(func() -> bool: return is_instance_valid(hud) and hud._post_game != null, 40.0), "game %d: the result shows" % game)
	_check(await _until(func() -> bool: return _lobby() != null, 40.0) and _net.tape != null and not _net.tape.on_air and Engine.time_scale == 1.0,
		"game %d: the lobby comes back" % game)
	var wins: Array = _net.lobby.get("comp", {}).get("series_wins", [])
	_check(wins.size() > 0 and int(wins[0]) == game, "game %d: the win counts (%s)" % [game, wins])
	return true


## Sends one Stream Deck order and returns the app's answer.
func _press(what: String) -> Dictionary:
	while _udp.get_available_packet_count() > 0:
		_udp.get_packet()
	_udp.put_packet(JSON.stringify({"v": CasterDeck.FORMAT, "do": what}).to_utf8_buffer())
	if not await _until(func() -> bool: return _udp.get_available_packet_count() > 0, 3.0):
		return {}
	var got = JSON.parse_string(_udp.get_packet().get_string_from_utf8())
	return got if got is Dictionary else {}


func _lobby() -> LobbyScreen:
	return get_tree().current_scene as LobbyScreen


func _hud() -> SpectatorHud:
	var found := get_tree().root.find_children("*", "SpectatorHud", true, false).filter(func(h) -> bool: return not h.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


## Real seconds, whatever the replay's speed.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	Engine.time_scale = 1.0
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
