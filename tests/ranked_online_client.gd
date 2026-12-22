extends Node
## Ranked online tests, run through tools/ci/run_tests.py (ranked_online,
## ranked_draft_leaver_online) against tests/ranked_server.tscn. --as=ACCOUNT
## says who we are; --stranger expects to be refused, --drop leaves the match
## for two seconds and comes back, --quit-draft leaves the draft for good and
## --expect-called-off waits for the message about it.

const RankedServer := preload("res://tests/ranked_server.gd")

var _failures := 0
var _net: DedicatedServer
var _port := 0
var _account := "a_alpha"
var _rejected := ""
var _over := ""
var _is_over := false
var _drafts: Array = []
var _lobbies: Array = []
var _notices: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# The first frame's delta covers the whole load and would time out the
	# ticket request at once.
	await get_tree().process_frame
	await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			_port = arg.get_slice("=", 1).to_int()
		elif arg.begins_with("--as="):
			_account = arg.get_slice("=", 1)
	var args := OS.get_cmdline_user_args()
	AccountSession._loaded = false
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % _port)
	OS.set_environment("RELAY_SESSION_TOKEN", RankedServer.session_token(_account))
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(why): _rejected = why)
	_net.ranked_over.connect(func(why):
		_over = why
		_is_over = true)
	_net.lobby_received.connect(func(l): _lobbies.append(l.duplicate(true)))
	_net.draft_received.connect(func(st): if not st.is_empty(): _drafts.append(st))
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.notice_received.connect(func(text, _color): _notices.append(text))
	_net.start_client("127.0.0.1", _port)
	if "--stranger" in args:
		_check(await _until(func(): return _rejected != "", 10.0), "someone who isn't in the match is refused")
		_check(_rejected == "This ranked match is for other players.", "and told why (%s)" % _rejected)
		_finish()
		return
	if not await _until(func(): return not _lobbies.is_empty(), 10.0):
		_check(false, "joined the ranked match (%s)" % _rejected)
		_finish()
		return
	var mine := 0 if _account == "a_alpha" else 1
	_check(_net.lobby.get("ranked") == "smoke" and _net.lobby.team == mine and not _net.lobby.admin, "in our own seat, with no lobby leader rights")
	# Nobody can change anything.
	_net.send_seat(1 - mine, 0)
	_net.send_spectate(true)
	if not await _until(func(): return not _drafts.is_empty(), 20.0):
		_check(false, "the draft starts by itself once everyone is here")
		_finish()
		return
	var draft: Dictionary = _drafts[0]
	_check(draft.tournament and draft.reserve == [0.0, 0.0], "tournament order with no pick reserve")
	_check(draft.time_left <= 20.0, "ranked ban clock")
	_check(draft.held == ["res://data/flashpoint.tres"], "a new Voyager is held back")
	_check(draft.teams[1 - mine][0].name == "Player 1", "the other team's names are hidden in the draft")
	_check(draft.teams[mine][0].name == RankedServer.NAMES[_account], "our own name isn't")
	if "--quit-draft" in args:
		_net.leave()
		_finish()
		return
	if "--expect-called-off" in args:
		_check(await _until(func(): return _is_over, 20.0), "the match is called off after the grace time")
		_check(_over.contains("left the draft"), "with the reason (%s)" % _over)
		_finish()
		return
	_net.send_lock("res://data/flashpoint.tres")
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.press_start = false
	pilot.champion = "res://data/beepis.tres" if mine == 0 else "res://data/comet.tres"
	add_child(pilot)
	pilot._on_draft(_net.draft_state)
	if not await _until(func(): return _net.my_champ_id != 0, 60.0):
		_check(false, "the match started")
		_finish()
		return
	_check(_notices.has("That Voyager isn't in this draft.") or mine != draft.get("banning_team"), "a held Voyager can't be locked")
	await _until(func(): return _net.lobby.get("phase") == DedicatedServer.PHASE_MATCH, 5.0)
	var seat: Dictionary = _net.lobby.seats[0][0]
	_check(seat.name == "Alpha Pilot" and seat.rank == 2 and seat.step == 1, "names and ranks show once the match loads")
	var known := func() -> Array: return _net.lobby.get("report", {}).get("people", {}).values().map(func(p: Array) -> String: return p[0])
	_check(await _until(func(): return "a_alpha" in known.call() and "a_bravo" in known.call(), 5.0) and _net.lobby.report.match.length() == 36, "both can be reported (%s)" % [known.call()])
	if mine == 0:
		# Typed chat goes with the match report; quick lines don't.
		_net.send_chat(Chat.ALL, "typed line")
		_net.send_chat(Chat.TEAM, "", 0)
	if "--drop" in args:
		await get_tree().create_timer(1.0).timeout
		_net.leave()
		await get_tree().create_timer(2.5).timeout
		_net.start_client("127.0.0.1", _port)
		_check(await _until(func(): return _net.my_champ_id != 0 and _net.my_team == mine, 10.0), "back in the same seat after a disconnect")
	_check(await _until(func(): return _net.winner_team == 0, 60.0), "the match ends")
	_check(await _until(func(): return _is_over, 30.0), "the server says the ranked match is over")
	_check(_over == "", "with nothing to explain")
	_finish()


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


func _finish() -> void:
	get_tree().quit(1 if _failures > 0 else 0)
