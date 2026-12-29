extends Node
## Screenshots the online draft (ui/lobby_screen.gd) from a made-up server
## state, no server needed: a 5v5 pick turn with bans, the lobby before the
## draft, and a Spire pool. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/lobby_screenshot.tscn -- /tmp/shots
## Saves lobby_draft, lobby_seats and lobby_spire PNGs, prints PASS/FAIL lines
## and exits with code 1 if anything failed.

class TestLobby extends LobbyScreen:
	func _net_call(_method: String, _arg) -> void:
		pass

	func _boot() -> void:
		pass


var _dir := "user://"
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _shot(file: String) -> void:
	for f in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file.get_basename(), sz.x, sz.y]))


func _path(name: String) -> String:
	return "res://data/%s.tres" % name


func _draft_fixture() -> TestLobby:
	var lobby := TestLobby.new()
	add_child(lobby)
	var net := DedicatedServer.new()
	lobby.net = net
	var names := [["Ryan", "NovaPilot", "", "", ""], ["Driftwood", "Kestrel77", "", "", ""]]
	var picks := [["", "cordon", "", "", ""], ["bloom", "ion", "", "", ""]]
	var team_seats := []
	var draft_seats := []
	for t in 2:
		var seats := []
		var draft := []
		for s in 5:
			var human: bool = names[t][s] != ""
			seats.append({"name": names[t][s] if human else "Bot", "peer": t * 5 + s + 1 if human else 0, "ready": human})
			draft.append({"pick": _path(picks[t][s]) if picks[t][s] != "" else "", "hover": _path("comet") if t == 0 and s == 0 else "",
				"spells": [], "human": human, "name": names[t][s] if human else "Bot"})
		team_seats.append(seats)
		draft_seats.append(draft)
	net.lobby = {"first_team": 0, "comp": {"draft": "standard", "series": 1}, "phase": DedicatedServer.PHASE_DRAFT,
		"map": MatchSetup.MAP_PRIME, "team_size": 5, "team_count": 2, "seats": team_seats, "you": 1, "leader": 1, "team": 0, "seat": 0}
	net.draft_state = {"phase": Draft.PHASE_PICK, "teams": draft_seats,
		"bans": [[_path("flashpoint"), _path("glass")], [_path("kite"), _path("lumen")]], "active": [[0, 0, -1]],
		"picking_team": 0, "banning_team": -1, "reserve": [], "team_locks": [[], []], "turn": 3, "turns": 10}
	lobby._selected = _path("comet")
	lobby._time_left = 25
	lobby._refresh()
	return lobby


func _run() -> void:
	var lobby := _draft_fixture()
	var net := lobby.net
	await _shot("lobby_draft.png")
	var bounds := get_viewport().get_visible_rect()
	_check(bounds.encloses(lobby._lock_btn.get_global_rect()), "draft: Lock In is inside the window (%s)" % lobby._lock_btn.get_global_rect())
	_check(bounds.encloses(lobby._spell_picker.get_global_rect()), "draft: the spells are inside the window")
	_check(bounds.encloses(lobby._team_boxes[1].panel.get_global_rect()), "draft: the red team is inside the window (%s)" % lobby._team_boxes[1].panel.get_global_rect())
	net.lobby.phase = DedicatedServer.PHASE_LOBBY
	lobby._refresh()
	await _shot("lobby_seats.png")
	_check(bounds.encloses(lobby._ready_btn.get_global_rect()), "lobby: Ready is inside the window")
	# A captain draft loaded into the lobby (net/loaded_draft.gd).
	var plain: Dictionary = net.lobby.duplicate(true)
	var drafted := [["coil", "kessler", "oort", "rivet", "cadence"], ["tachyon", "salvor", "flashpoint", "hush", "bulkhead"]]
	net.lobby.loaded = {"code": "K7RQ4M", "best": 5, "game": 2, "names": ["Ryan", "Driftwood"], "wins": [1, 0], "can_remove": true,
		"voyagers": drafted.map(func(row: Array) -> Array: return row.map(_path))}
	net.lobby.merge({"admin": true, "countdown": -1.0}, true)
	net.lobby.seats[1][1].ready = false
	lobby._refresh()
	await _shot("lobby_loaded.png")
	_check(bounds.encloses(lobby._remove_draft.get_global_rect()) and bounds.encloses(lobby._team_boxes[1].panel.get_global_rect()), "loaded draft: Remove Draft and both teams are inside the window")
	for row in net.lobby.seats:
		for seat in row:
			seat.merge({"peer": 0, "ready": false, "name": ""}, true)
	net.spectating = true
	net.lobby.merge({"spectator": true, "can_watch_bots": true, "team": -1, "seat": -1, "spectators": ["Ryan", "Driftwood"]}, true)
	lobby._refresh()
	await _shot("lobby_loaded_watch.png")
	net.spectating = false
	net.lobby = plain
	net.lobby.phase = DedicatedServer.PHASE_DRAFT
	net.draft_state.spire = true
	net.draft_state.shared = false
	net.draft_state.confirmed = false
	net.draft_state.options = [_path("comet"), _path("epoch"), _path("hush")]
	lobby._refresh()
	await _shot("lobby_spire.png")
	# First Selection (two-team tournament): the holder's window, then the
	# other team's second step.
	net.draft_state = {}
	Game.team_labels = ["Nebula Wolves", "Static Kings", ""]
	net.lobby.comp = {"draft": "tournament", "series": 3, "team_names": Game.team_labels.duplicate()}
	net.lobby.phase = DedicatedServer.PHASE_SELECTION
	net.lobby.selection = {"holder": 0, "stage": 1, "first": "", "left": 24.0, "chooser": 0, "options": ["blue", "red", "first", "second"]}
	lobby._refresh()
	await _shot("lobby_selection.png")
	_check(lobby._first_sel.visible and bounds.encloses(lobby._first_sel._buttons["second"].get_global_rect()), "selection: the window and its buttons are inside the window")
	_check(not lobby._first_sel._buttons["blue"].disabled, "selection: the holder's player can choose")
	net.lobby.selection = {"holder": 0, "stage": 2, "first": "blue", "left": 17.0, "chooser": 1, "options": ["first", "second"]}
	lobby._refresh()
	await _shot("lobby_selection_2.png")
	_check(lobby._first_sel._buttons["first"].disabled and not lobby._first_sel._buttons["blue"].visible, "selection: the waiting team sees the other team's step")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	lobby.queue_free()
	net.free()
	get_tree().quit(1 if _failures > 0 else 0)
