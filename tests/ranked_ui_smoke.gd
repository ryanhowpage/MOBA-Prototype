extends Node
## Ranked on the client, without an account service: the Ranked button, the
## Ranked screen, the queue bar and the Match Found box in every state the
## service can answer, and the lines about points and waits.
##   godot --headless --path . res://tests/ranked_ui_smoke.tscn
## With a window, `-- --shots=DIR` saves a picture of each state.

const RankedServer := preload("res://tests/ranked_server.gd")

## The lobby screen without a server behind it.
class TestLobby extends LobbyScreen:
	var left := false

	func _back_to_menu(_notice: String) -> void:
		left = true

	func _boot() -> void:
		pass


var _failures := 0
var _shots := ""
var _client: RankedClient
var _menu: MainMenu


static func answer(changes := {}) -> Dictionary:
	var now := 1767200000
	var out := {
		"open": true, "closed": "", "message": "", "change_at": now + 7200, "now": now,
		"hours": {"any": false, "days": ["Friday", "Saturday", "Sunday"], "from": 19, "to": 23},
		"season": {"number": 1, "name": "Preseason"},
		"ranks": [{"id": "orbit", "name": "Orbit", "from": 0}, {"id": "lunar", "name": "Lunar", "from": 1050}, {"id": "solar", "name": "Solar", "from": 1350},
			{"id": "stellar", "name": "Stellar", "from": 1650}, {"id": "galactic", "name": "Galactic", "from": 1950}],
		"you": {"placed": true, "matches": 41, "wins": 23, "placements": 10, "placements_left": 0, "rank": 2, "step": 2, "rating": 1512, "best": 2},
		"level": 22, "entry_level": 15, "penalty": "", "penalty_until": 0, "last": null,
		"queue": {"state": "idle", "searching": 14}, "pair": {"friend": "", "members": [], "leader": true, "invite": ""},
		"unranked": {"open": false, "message": "", "searching": 0, "penalty": "", "penalty_until": 0, "party": 5, "bots_after": 180, "server_free": true},
	}
	out.merge(changes, true)
	return out


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.get_slice("=", 1)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	AccountSession._loaded = false
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:9")
	OS.set_environment("RELAY_SESSION_TOKEN", RankedServer.session_token("a_alpha"))
	_check_texts()
	_client = RankedClient.instance(get_tree())
	_client.set_process(false)
	_menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(_menu)
	get_tree().current_scene = _menu
	await _frames(4)
	_menu._show_list()
	_check(not _menu._ranked_button.visible, "no Ranked button before the service answers")
	_give(answer({"open": false, "closed": "off", "message": "Ranked isn't open yet."}))
	_check(not _menu._ranked_button.visible, "no Ranked button while ranked is switched off")
	_give(answer())
	_check(_menu._ranked_button.visible, "the Ranked button shows once ranked is on")
	await _shot("menu")
	_menu._ranked_button.pressed.emit()
	await _frames(3)
	var screen: RankedScreen = _menu.get_node_or_null("RankedScreen")
	_check(screen != null and _client.watching, "it opens the Ranked screen")
	_check(screen._rank.text == "Solar II" and screen._rating.text == "1512", "with our rank and rating (%s)" % screen._rank.text)
	_check(not screen._queue_button.disabled and screen._queue_button.text == "Find Match", "ready to queue")
	screen.show_top([{"name": "Alpha Pilot", "rating": 2210, "matches": 80, "wins": 55}, {"name": "Second Pilot", "rating": 2104, "matches": 66, "wins": 40}])
	await _shot("placed")

	_give(answer({"you": {"placed": false, "matches": 4, "wins": 3, "placements": 10, "placements_left": 6, "rank": -1, "step": 0, "rating": 0, "best": -1},
		"last": {"match": "m", "outcome": "win", "placements_left": 6, "rank_before": -1, "rank": -1, "step_before": 0, "step": 0},
		"pair": {"friend": "", "members": [], "leader": true, "invite": "Bravo Pilot"}}))
	_check(screen._rank.text == "Unranked" and screen._pips.visible and not screen._rating.visible, "placements hide the rating")
	_check(screen.party._accept.visible and screen.party._leave.text == "Decline", "an invite can be joined or declined")
	await _shot("placements")

	_give(answer({"pair": {"friend": "Bravo Pilot", "members": ["Bravo Pilot", "Alpha Pilot"], "leader": false, "invite": ""}}))
	_check(screen._queue_button.disabled and screen._status.text.contains("starts the queue"), "the invited friend can't start the queue")
	for closed: Array in [
		[{"closed": "hours", "open": false}, "Friday, Saturday and Sunday, 7 PM to 11 PM ET"],
		[{"level": 9}, "account level 15"],
		[{"penalty": "left", "penalty_until": 1767200000 + 7000}, "1 hour 57 minutes"],
	]:
		_give(answer(closed[0]))
		_check(screen._queue_button.disabled and screen._status.text.contains(closed[1]), "can't queue: %s" % screen._status.text)
	await _shot("waiting")

	_give(answer({"queue": {"state": "queued", "since": 1767200000 - 192, "searching": 14}}))
	_check(screen._queue_button.text == "Leave Queue" and screen._queue_text.text.begins_with("3:1"), "the queue clock runs (%s)" % screen._queue_text.text)
	var overlay: RankedOverlay = _client.get_child(0)
	_check(not overlay._bar.visible, "no queue bar over the Ranked screen")
	await _shot("queued")
	screen.close()
	await _frames(3)
	_check(overlay._bar.visible and overlay._bar_text.text.contains(" 3:1") and overlay._bar_text.text.contains("14 Players"), "the queue bar shows elsewhere (%s)" % overlay._bar_text.text)
	_check(_menu._art.visible, "and the menu's background is back")
	await _shot("bar")

	_give(answer({"queue": {"state": "found", "since": 1767200000 - 200, "searching": 4, "until": 1767200000 + 17, "accepted": false, "count": 6, "needed": 10}}))
	await _frames(2)
	_check(overlay._found.visible and not overlay._accept.disabled and overlay._decline.visible, "Match Found asks")
	_check(overlay._found_text.text == "6 Of 10 Accepted", "how many accepted (%s)" % overlay._found_text.text)
	await _shot("found")
	_give(answer({"queue": {"state": "found", "since": 1767200000 - 200, "searching": 4, "until": 1767200000 + 12, "accepted": true, "count": 7, "needed": 10}}))
	_check(overlay._accept.disabled and not overlay._decline.visible, "once accepted there is nothing left to press")
	_give(answer({"queue": {"state": "queued", "since": 1767200000 - 200, "searching": 13, "note": "kept"}}))
	_check(not overlay._found.visible and _client.note.contains("didn't accept"), "a missed accept puts us back in the queue")

	# A match we never expected in this session waits for the Rejoin button.
	_give(answer({"queue": {"state": "ready", "match": "m", "address": "127.0.0.1:9"}}))
	_check(_client._joining == "" and overlay._bar.visible and overlay._bar_button.text == "Rejoin", "a running match offers Rejoin")
	_give(answer({"queue": {"state": "starting", "until": 0, "accepted": true, "count": 10, "needed": 10}}))
	_check(overlay._found.visible and not overlay._accept.visible, "the server is starting")
	_client._at -= 11000
	overlay._show_state()
	var back := overlay._found.find_child("RankedBack", true, false) as Button
	_check(back != null and back.is_visible_in_tree(), "W8: stalled start has a way out")
	if back != null:
		back.pressed.emit()
		overlay._show_state()
		_check(not overlay._found.visible and _client._expecting, "W8: dismissal keeps polling for a ready match")
	_give(answer({"queue": {"state": "ready", "match": "m", "address": "127.0.0.1:9"}}))
	_check(_client._joining == "127.0.0.1:9", "a match we accepted is joined by itself")
	_menu.open_profile()
	var row := {"port": 7781, "name": "Match 2", "phase": "match", "map": "prime", "team_size": 5, "players": 10, "max_players": 10, "protocol": DedicatedServer.PROTOCOL_VERSION}
	_menu._directory._listed(HTTPRequest.RESULT_SUCCESS, 200, [], JSON.stringify({"matches": [row, row.merged({"event_match": "ranked"})]}).to_utf8_buffer())
	_check(_menu._directory.rows.get_child_count() == 1, "ranked matches aren't in the public match list")
	_client._try_join(0.1)
	await _frames(2)
	_check(_client._joining == "" and _menu._join_box.visible and _menu._connect_target == "127.0.0.1:9", "from the main menu, closing what covers it")
	_check(not _menu.get_children().any(func(c: Node) -> bool: return c is ProfileScreen), "the profile closed")
	_check(_menu._net.expected_match == "m", "the connection carries the accepted match ID")
	_menu._on_rejected(DedicatedServer.MATCH_GONE)
	_check(_client.queue_state() == "idle" and _client._look_in == 0.0 and not overlay._bar.visible, "a stale assignment hides Rejoin until the next poll")
	_check(_menu._net.expected_match == "" and _menu._status.text.contains(DedicatedServer.MATCH_GONE), "rejection explains why and clears the join ID")
	_menu._leave_join()
	_check(_menu._play_box.visible, "leaving the connection goes back to Play")

	_check(await _client.act("queue") != "" and _client.note.contains("didn't answer"), "an error shows as a message")
	var post := PostGameScreen.new()
	post.online = true
	post.map_name = "Relay Prime"
	post.winner_team = 0
	get_tree().root.add_child(post)
	post.show_ranked({"match": "m", "outcome": "win", "placements_left": 0, "rank_before": 2, "rank": 2, "step": 1, "points": 24, "rating": 1552})
	_check(post.ranked_text == "Win. +24 points, Solar I", "points after the match (%s)" % post.ranked_text)
	await _shot("post_game")
	post.queue_free()
	_give(answer())
	await _check_loading()
	await _check_draft()
	_finish()


## A ranked server as the client sees it, with `phase`.
func _ranked_net(phase: String) -> DedicatedServer:
	var net := DedicatedServer.instance(get_tree())
	var seats := []
	var draft := []
	for t in 2:
		seats.append(range(5).map(func(i: int) -> Dictionary: return {"name": "Pilot %d" % (t * 5 + i), "peer": t * 5 + i + 1, "ready": true, "held": false, "card": ["founder", "", 22] if i == 1 else [], "rank": t * 5 + i - 2 if t * 5 + i < 7 else 1, "step": 0 if t * 5 + i == 6 else i % 3 + 1}))
		draft.append(range(5).map(func(i: int) -> Dictionary: return {"pick": "", "hover": "", "spells": [], "human": true, "name": "Player %d" % (i + 1)}))
	net.lobby = {"ranked": "m", "queue_mode": "ranked", "first_team": 0, "comp": {"draft": "tournament", "series": 1}, "phase": phase, "map": MatchSetup.MAP_PRIME,
		"team_size": 5, "team_count": 2, "seats": seats, "you": 1, "leader": 1, "admin": false, "team": 0, "seat": 0}
	net.draft_state = {"tournament": true, "phase": Draft.PHASE_PICK, "teams": draft, "bans": [[], []], "active": [[0, 0, -1]], "picking_team": 0, "banning_team": -1,
		"reserve": [0.0, 0.0], "team_locks": [[], []], "turn": 3, "turns": 10, "held": ["res://data/hawser.tres"]}
	return net


func _check_loading() -> void:
	var net := _ranked_net(DedicatedServer.PHASE_MATCH)
	var all := ChampionSelect.find_champions()
	var cards := LoadingCards.new()
	cards.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(cards)
	cards.populate([all.slice(0, 5), all.slice(5, 10)], MatchSetup.MAP_PRIME, net)
	var card: LoadingCards.Seat = cards.seats[0][4]
	_check(card.ranked and card.rank == 2 and card.step == 2 and cards.mode_name.ends_with("Ranked"), "loading cards show each player's rank")
	await _shot("loading")
	net.lobby.queue_mode = "unranked"
	for row in net.lobby.seats:
		for seat in row:
			seat.erase("rank")
	cards.populate([all.slice(0, 5), all.slice(5, 10)], MatchSetup.MAP_PRIME, net)
	_check(not cards.seats[0][4].ranked and cards.mode_name.ends_with("Unranked"), "and none in an unranked match")
	net.lobby.queue_mode = ""
	cards.populate([all.slice(0, 5), all.slice(5, 10)], MatchSetup.MAP_PRIME, net)
	_check(cards.mode_name.ends_with("Draft"), "or in a custom one")
	cards.free()


func _check_draft() -> void:
	var net := _ranked_net(DedicatedServer.PHASE_LOBBY)
	var lobby := TestLobby.new()
	lobby.net = net
	get_tree().root.add_child(lobby)
	await _frames(2)
	lobby._refresh()
	_check(not lobby._ready_btn.visible and not lobby._start_btn.visible and not lobby._spectate_btn.visible and lobby._lobby_panel.ready_count.text == "10 Of 10 Here" and not lobby._lobby_panel.settings_row.visible and not lobby._lobby_panel.comp_row.visible, "nothing to press while the ten arrive")
	net.lobby.seats[0][0].peer = 0
	lobby._refresh()
	await _frames(2)
	var vacant: Control = lobby._stage.teams[0].cards[0]
	_check(vacant.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND and vacant.tooltip_text != "Move to this seat", "W28: a queue seat is assigned")
	net.lobby.seats[0][0].peer = 1
	net.spectating = true
	lobby._leave()
	_check(lobby.left and lobby.get_node_or_null("LeavePrompt") == null, "W27: spectators leave without a penalty warning")
	net.spectating = false
	lobby._leave()
	var prompt := lobby.get_node("LeavePrompt") as LeavePrompt
	_check("45 seconds" not in prompt.message, "W14: no draft deadline while players arrive")
	prompt.free()
	lobby._refresh()
	await _shot("arriving")
	net.lobby.phase = DedicatedServer.PHASE_DRAFT
	lobby._on_draft(net.draft_state)
	var tile: VoyagerTile = lobby._voyagers.by_path["res://data/hawser.tres"]
	_check(tile.why.contains("a week after") and tile.gone == "Too New" and not lobby._stage.teams[0].caption.text.contains("Reserve"), "a new Voyager is held back, and no pick reserve shows")
	await _shot("draft")
	lobby._leave()
	_check("45 seconds" in lobby.get_node("LeavePrompt").message, "W14: leaving a ranked draft explains the deadline")
	await _shot("leave_draft")
	lobby.free()


func _check_texts() -> void:
	var ranks: Array = answer().ranks
	for row: Array in [
		[{"outcome": "win", "placements_left": 1, "rank_before": -1, "rank": -1}, "Win. 1 placement match to go"],
		[{"outcome": "loss", "placements_left": 0, "rank_before": -1, "rank": 1, "step": 3}, "Loss. You placed in Lunar III"],
		[{"outcome": "win", "rank_before": 1, "rank": 2, "step": 3, "points": 21}, "Win. +21 points, Solar III. You ranked up!"],
		[{"outcome": "short_loss", "rank_before": 4, "rank": 4, "step": 0, "points": -9}, "Loss with a teammate gone, so you lose fewer points. -9 points, Galactic"],
		[{"outcome": "left_draft", "rank_before": 0, "rank": 0, "step": 1, "points": -15}, "You left the draft. -15 points, Orbit I"],
		[{}, ""],
	]:
		_check(RankedClient.result_text(row[0]) == row[1], "result line: %s" % RankedClient.result_text(row[0]))
	_check(is_equal_approx(RankedClient.step_progress(ranks, {"rank": 2, "step": 2, "rating": 1500.0}), 0.5), "halfway through Solar II")
	_check(RankedClient.step_progress(ranks, {"rank": 2, "step": 3, "rating": 1330.0}) == 0.0, "a rating in the drop margin shows an empty bar")
	_check(RankedClient.points_to_next(ranks, {"rank": 0, "step": 1, "rating": 1010.0}) == 40.0, "Orbit I to Lunar")
	_check(RankedClient.step_progress(ranks, {"rank": 4, "step": 0, "rating": 2000.0}) == 1.0, "the last rank has no next step")
	_check(RankedClient.long_wait(30.0) == "1 minute" and RankedClient.long_wait(90000.0) == "1 day 1 hour", "waits in words")
	_check(not RankedClient.valid({"closed": ""}) and not RankedClient.valid(null) and RankedClient.valid(answer()), "a broken answer is ignored")
	for id in RankIcon.IDS:
		_check(ResourceLoader.exists("res://art/ranked/%s.svg" % id), "%s has an emblem" % id)
	# The client's ladder and the account service's list the same ranks.
	var rules = JSON.parse_string(FileAccess.get_file_as_string("res://tools/accounts/ranked.json"))
	_check(rules is Dictionary and rules.ranks.map(func(r): return r.id) == Array(RankIcon.IDS), "same ranks as tools/accounts/ranked.json")


func _give(data: Dictionary) -> void:
	_client.apply(data)
	_client._owner = AccountSession.account_id()
	_client.changed.emit()


func _shot(title: String) -> void:
	if _shots == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(12)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("Ranked UI smoke: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)
