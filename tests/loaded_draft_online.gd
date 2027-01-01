extends Node
## A captain draft played on an online server, run through tools/ci/run_tests.py
## (loaded_draft_online, watch_loaded_draft_online) against
## tests/loaded_draft_server.tscn. --as=a_alpha goes through the real screens:
## the draft, Load Into Custom Match, the lobby, the match, and back to the
## draft (--watch: Watch Bots Play It). --as=a_bravo is the other captain and
## plays another Voyager of their side. --as=a_charlie isn't a captain: --busy
## comes while the lobby has another draft.

const RankedServer := preload("res://tests/ranked_server.gd")
const DraftServer := preload("res://tests/loaded_draft_server.gd")
const CODE := DraftServer.CODE

var _failures := 0
var _net: DedicatedServer
var _rejected := ""
var _notices: Array = []
var _port := 0


func _ready() -> void:
	# The runner outlives the screens it goes through.
	get_tree().current_scene = null
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var account := "a_alpha"
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--port="):
			_port = arg.get_slice("=", 1).to_int()
		elif arg.begins_with("--as="):
			account = arg.get_slice("=", 1)
	AccountSession._loaded = false
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % _port)
	OS.set_environment("RELAY_SESSION_TOKEN", RankedServer.session_token(account))
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(why: String) -> void: _rejected = why)
	_net.notice_received.connect(func(text: String, _color: Color) -> void: _notices.append(text))
	if account == "a_alpha":
		await _captain("--watch" in args)
	elif account == "a_bravo":
		await _other_captain()
	else:
		await _stranger()
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)


# ------------------------------------------------- Alpha: every screen

func _captain(watch: bool) -> void:
	MainMenu.draft_server = "127.0.0.1:%d" % _port
	get_tree().change_scene_to_file("res://menu.tscn")
	await _until(func() -> bool: return get_tree().current_scene is MainMenu and get_tree().current_scene._net != null, 20.0)
	(get_tree().current_scene as MainMenu).open_captain_draft(CODE)
	await _until(func() -> bool: return CaptainDrafts.current != null and _button("Load Into Custom Match") != null, 10.0)
	_check(_button("Load Into Custom Match") != null and _button("Watch Bots Play It") != null and _button("Say Who Won") != null, "three ways to settle the game")
	_press("Watch Bots Play It" if watch else "Load Into Custom Match")
	if not await _until(func() -> bool: return get_tree().current_scene is LobbyScreen and not _net.lobby.get("loaded", {}).is_empty(), 20.0):
		_check(false, "the lobby opened with the draft (%s)" % _rejected)
		return
	var l := _net.lobby
	_check(l.map == "prime" and l.team_size == 5 and l.comp.draft == "standard" and l.comp.team_names == ["Alpha Pilot", "Bravo Pilot", ""], "the draft sets the map, size and team names")
	await _frames(3)
	_check(_says("Captain Draft Loaded") and _says("Alpha Pilot vs Bravo Pilot  ·  Game 1 Of 5  ·  Bravo Pilot Leads 1-0") and _says("There is no second draft."), "the lobby says what it is")
	_check(_says("Alpha Pilot's Team") and _says("Coil") and _says("Bulkhead") and _button("Remove Draft") != null and not _says("Team Size"), "every seat shows its Voyager, and the settings are gone")
	if watch:
		_check(l.spectator and _says("Press Watch Bots when everyone is here to watch."), "we watch")
		_press("Watch Bots")
	else:
		_check(l.team == 0 and _says("Click the Voyager you want to play."), "on our own side")
		_net.send_lobby_settings("spire", 2)
		_check(await _until(func() -> bool: return _notices.has(LoadedDraft.LOCKED), 3.0) and _net.lobby.map == "prime", "nobody changes the map under a draft")
		await _until(func() -> bool: return _net.lobby.seats[1].any(func(s: Dictionary) -> bool: return s.name == "Bravo Pilot"), 40.0)
		_net.send_seat(0, 3)
		await _until(func() -> bool: return _net.lobby.seat == 3, 3.0)
		_net.send_ready(true)
	_check(await _until(func() -> bool: return not _net.draft_state.is_empty(), 20.0), "it starts")
	var st := _net.draft_state
	_check(st.phase == Draft.PHASE_FINAL and st.turns == 0 and st.teams[1][2].pick == "res://data/flashpoint.tres" and st.bans[1].has("res://data/vela.tres"), "nobody picks again")
	if not watch:
		_check(st.time_left > 3.0 and st.has("jammer") and get_tree().current_scene._jammer.visible, "time for spells, Reactor page and Jammer")
		_net.send_jammer_spot(1)
	if not await _until(func() -> bool: return _net.lobby.get("phase") == DedicatedServer.PHASE_MATCH and (watch or _net.my_champ_id != 0), 90.0):
		_check(false, "the match started")
		return
	if not watch:
		await _until(func() -> bool: return _net.known_units.has(_net.my_champ_id), 20.0)
		_check(str(_net.known_units.get(_net.my_champ_id, {})).contains("rivet"), "we play the Voyager of our seat")
	_check(await _until(func() -> bool: return _net.winner_team == 0, 90.0), "the match ends")
	_check(await _until(func() -> bool: return _notices.any(func(t: String) -> bool: return t.contains("captain draft")), 5.0), "the result goes back to the draft")
	_check(await _until(func() -> bool: return _net.lobby.get("phase") == DedicatedServer.PHASE_LOBBY and get_tree().current_scene is LobbyScreen, 60.0), "back in the lobby")
	await _frames(5)
	_check(_net.lobby.loaded.is_empty() and _net.lobby.map == "spire" and _net.lobby.team_size == 2 and _net.lobby.comp.team_names == ["", "", ""], "which is a normal one again")
	_press("Back To The Draft")
	await _until(func() -> bool: return CaptainDrafts.current != null, 20.0)
	await _frames(3)
	_check(CaptainDrafts.current != null and CaptainDrafts.current.state.phase == "next" and _says("Alpha Pilot Won Game 1"), "the draft opens again with the result")
	_check(MainMenu.draft_code == "", "once")


# ------------------------------------------------------------- the others

func _other_captain() -> void:
	_load(true)
	if not await _until(func() -> bool: return not _net.lobby.is_empty(), 20.0):
		_check(false, "the other captain gets in (%s)" % _rejected)
		return
	_check(_net.lobby.loaded.code == CODE and _net.lobby.team == 1 and not _net.lobby.spectator, "on their own side")
	_check(_net.lobby.loaded.can_remove and not _net.lobby.admin, "either captain can remove the draft")
	_net.send_seat(1, 2)
	await _until(func() -> bool: return _net.lobby.seat == 2, 5.0)
	_net.send_ready(true)
	_check(await _until(func() -> bool: return _net.draft_state.get("phase", "") == Draft.PHASE_FINAL, 30.0), "the choices open")
	_net.send_jammer_spot(0)
	_net.welcomed.connect(func(_c: int, _t: int) -> void: _net.send_loaded())
	_check(await _until(func() -> bool: return _net.my_champ_id != 0, 60.0), "the match starts")


func _stranger() -> void:
	if "--busy" not in OS.get_cmdline_user_args():
		_load(true)
		_check(await _until(func() -> bool: return _rejected.begins_with("Only the two captains"), 10.0) and _net.lobby.is_empty(), "a draft that isn't yours stays out (%s)" % _rejected)
		return
	await get_tree().create_timer(4.0).timeout
	_load(true)
	_check(await _until(func() -> bool: return _rejected in [LoadedDraft.OTHER_DRAFT, LoadedDraft.PLAYING], 10.0) and _net.lobby.is_empty(), "nobody else takes the lobby over (%s)" % _rejected)


func _load(play: bool) -> void:
	_net.want_spectate = true
	_net.start_client("127.0.0.1", _port)
	_net.want_draft = {"code": CODE, "play": play}


# ---------------------------------------------------------------- helpers

func _button(text: String) -> Button:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == text and not b.disabled:
			return b
	return null


func _press(text: String) -> void:
	var b := _button(text)
	_check(b != null, "there is a \"%s\" button to press" % text)
	if b != null:
		b.pressed.emit()


func _says(text: String) -> bool:
	var words := get_tree().root.find_children("*", "Label", true, false) + get_tree().root.find_children("*", "RichTextLabel", true, false)
	return words.any(func(l: Control) -> bool: return l.is_visible_in_tree() and l.text.contains(text))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(what: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return what.call()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
