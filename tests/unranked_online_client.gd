extends Node
## Unranked queue online test, run through tools/ci/run_tests.py
## (unranked_online) against tests/ranked_server.tscn --unranked-queue.
## --as=ACCOUNT says who we are. --walk-in joins the open lobby and is moved
## out for the queue, --late is refused while a match waits for its players,
## --stranger expects to be refused during the queue's
## match, --quit-draft leaves the draft for good and a bot takes over.

const RankedServer := preload("res://tests/ranked_server.gd")

var _failures := 0
var _net: DedicatedServer
var _rejected := ""
var _over := false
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
	var port := 0
	var account := "a_alpha"
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
		elif arg.begins_with("--as="):
			account = arg.get_slice("=", 1)
	AccountSession._loaded = false
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % port)
	OS.set_environment("RELAY_SESSION_TOKEN", RankedServer.session_token(account))
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(why): _rejected = why)
	_net.ranked_over.connect(func(_why): _over = true)
	_net.lobby_received.connect(func(l): _lobbies.append(l.duplicate(true)))
	_net.draft_received.connect(func(st): if not st.is_empty(): _drafts.append(st))
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.notice_received.connect(func(text, _color): _notices.append(text))
	_net.start_client("127.0.0.1", port)
	if "--walk-in" in args:
		_check(await _until(func(): return not _lobbies.is_empty(), 10.0), "the lobby is open to anyone while the queue is empty (%s)" % _rejected)
		_check(_net.queue_mode() == "" and _net.lobby.get("map") == "spire" and _net.lobby.get("admin", false), "with its own settings and a leader")
		_check(await _until(func(): return _notices.has(QueueHost.LOBBY_NOTICE), 10.0), "it hears that the queue waits")
		_check(await _until(func(): return _rejected == QueueHost.LOBBY_CLOSED, 10.0), "and closes when no draft starts (%s)" % _rejected)
		_finish()
		return
	if "--late" in args:
		_check(await _until(func(): return _rejected == QueueHost.TAKEN, 10.0) and _lobbies.is_empty(), "nobody walks in while the players of a found match accept (%s)" % _rejected)
		_finish()
		return
	if "--stranger" in args:
		_check(await _until(func(): return _rejected == "This unranked match is for other players.", 10.0), "someone who isn't in the match is refused (%s)" % _rejected)
		_finish()
		return
	if not await _until(func(): return not _lobbies.is_empty(), 10.0):
		_check(false, "joined the match (%s)" % _rejected)
		_finish()
		return
	var mine := 0 if account == "a_alpha" else 1
	var l := _net.lobby
	_check(_net.queue_mode() == "unranked" and l.ranked == "casual" and l.team == mine and not l.admin, "in our own seat, with no lobby leader rights")
	_check(l.map == "prime" and l.team_size == 2, "on the queue's map and size, whatever the lobby had")
	if not await _until(func(): return not _drafts.is_empty(), 20.0):
		_check(false, "the draft starts by itself once both players are here")
		_finish()
		return
	var draft: Dictionary = _drafts[0]
	_check(not draft.tournament and draft.get("held", []).is_empty(), "the normal draft with every Voyager")
	_check(draft.teams[0][0].name == "Alpha Pilot" and draft.teams[1][0].name == "Bravo Pilot", "names are no secret")
	_check(not draft.teams[0][1].human and not draft.teams[1][1].human, "bots have the empty seats")
	if "--quit-draft" in args:
		_net.leave()
		_finish()
		return
	_check(await _until(func(): return not _net.draft_state.get("teams", [[], [{"human": true}]])[1][0].human, 10.0), "a bot drafts for the player who left")
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.press_start = false
	pilot.champion = "res://data/beepis.tres"
	add_child(pilot)
	pilot._on_draft(_net.draft_state)
	if not await _until(func(): return _net.my_champ_id != 0, 80.0):
		_check(false, "the match started")
		_finish()
		return
	await _until(func(): return _net.lobby.get("phase") == DedicatedServer.PHASE_MATCH, 5.0)
	_check(not _net.lobby.seats[0][0].has("rank"), "no ranks in an unranked match")
	_check(await _until(func(): return _net.winner_team == 0, 60.0), "the match ends")
	_check(await _until(func(): return _over, 30.0), "and the server sends us back")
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
