extends Node
## Screenshots the Jammer spot pick in the online Voyager select
## (ui/lobby_screen.gd + ui/jammer_pick_panel.gd) from a made-up final-phase
## draft state, no server needed: the captain, a teammate, and a spectator
## with the fog off and on Blue View. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/jammer_pick_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

class TestLobby extends LobbyScreen:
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
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))


func _path(name: String) -> String:
	return "res://data/%s.tres" % name


func _run() -> void:
	var lobby := TestLobby.new()
	add_child(lobby)
	var net := DedicatedServer.new()
	lobby.net = net
	var names := [["Ryan", "NovaPilot", "", "", ""], ["Driftwood", "Kestrel77", "", "", ""]]
	var picks := [["comet", "cordon", "spall", "roche", "shear"], ["bloom", "ion", "vesper", "monolith", "hush"]]
	var team_seats := []
	var draft_seats := []
	for t in 2:
		var seats := []
		var draft := []
		for s in 5:
			var human: bool = names[t][s] != ""
			seats.append({"name": names[t][s] if human else "Bot", "peer": t * 5 + s + 1 if human else 0, "ready": human})
			draft.append({"pick": _path(picks[t][s]), "hover": "", "spells": [], "human": human, "name": names[t][s] if human else "Bot"})
		team_seats.append(seats)
		draft_seats.append(draft)
	net.lobby = {"first_team": 0, "comp": {"draft": "standard", "series": 1}, "phase": DedicatedServer.PHASE_DRAFT,
		"map": MatchSetup.MAP_PRIME, "team_size": 5, "team_count": 2, "seats": team_seats, "you": 1, "leader": 1, "team": 0, "seat": 0}
	var base := {"phase": Draft.PHASE_FINAL, "teams": draft_seats, "time_left": 11.0,
		"bans": [[_path("flashpoint"), _path("glass")], [_path("kite"), _path("lumen")]], "active": [],
		"picking_team": -1, "banning_team": -1, "reserve": [], "team_locks": [[], []]}

	# Captain, hovering spot 2 with spot 4 picked.
	var st := base.duplicate(true)
	st["jammer"] = {"spot": -1, "hover": -1, "captain_seat": 0, "time_left": 11.0}
	net.draft_state = st
	lobby._on_draft(st)
	lobby._jammer.spot_chosen.emit(3)
	await _shot("jammer_captain")
	var bounds := get_viewport().get_visible_rect()
	_check(lobby._jammer.visible, "captain: the Jammer panel replaces the grid")
	_check(not lobby._voyagers.visible, "captain: the Voyager grid is hidden")
	_check(lobby._lock_btn.visible and not lobby._lock_btn.disabled, "captain: Place Jammer is enabled")
	_check(lobby._lock_btn.text == "Place Jammer" and lobby._stage.teams[0].caption.text.contains("(Not Final)"), "captain: the line under the cards names the spot (%s)" % lobby._stage.teams[0].caption.text)
	_check(bounds.encloses(lobby._jammer.get_global_rect()), "captain: the panel is inside the window (%s)" % lobby._jammer.get_global_rect())
	_check(lobby._jammer_left > 9.0 and lobby._jammer_left <= 11.0 and lobby._stage.clock.visible, "captain: the clock follows the Jammer pick's own time")
	_check(lobby._jammer.map.size.x >= 300.0, "captain: the map is at least 300 px (%s)" % lobby._jammer.map.size)

	# The server's spot means it's placed: the button locks.
	st["jammer"] = {"spot": 3, "hover": 3, "captain_seat": 0, "time_left": 8.0}
	lobby._on_draft(st)
	_check(lobby._jammer_placed and not lobby._lock_btn.visible and lobby._locked_panel.visible, "captain: a placed spot opens the Locked In step")

	# Teammate: sees the captain's hover, can't place.
	net.lobby.seat = 1
	lobby._jammer_placed = false
	lobby._jammer_choice = -1
	st = base.duplicate(true)
	st["jammer"] = {"spot": -1, "hover": 1, "captain_seat": 0, "time_left": 9.0, "ping": {"spot": 4, "seat": 1, "id": 1}}
	net.draft_state = st
	lobby._on_draft(st)
	await _shot("jammer_teammate")
	_check(not lobby._lock_btn.visible, "teammate: no Place Jammer button")
	_check(lobby._jammer.role == JammerPickPanel.Role.TEAMMATE, "teammate: panel is in teammate mode")

	# Spectator: both teams live, fog off then Blue View.
	net.spectating = true
	st = base.duplicate(true)
	st.erase("jammer")
	st["jammer"] = {"time_left": 6.0}
	st["jammer_teams"] = [{"spot": 3, "hover": -1, "captain_seat": 0}, {"spot": -1, "hover": 4, "captain_seat": 0}]
	net.draft_state = st
	lobby._on_draft(st)
	await _shot("jammer_spectator")
	_check(lobby._jammer.role == JammerPickPanel.Role.SPECTATOR, "spectator: panel is in spectator mode")
	_check(lobby._jammer.map.shown_teams.size() == 2, "spectator: both teams' rings show with fog off")
	_check(lobby._broadcast == null or not lobby._broadcast.visible, "spectator: the broadcast board doesn't cover the Jammer pick")
	_check(lobby._jammer._status_text(0) == "Placed", "spectator: a team with a spot shows Placed")
	lobby._jammer._set_fog(0)
	await _shot("jammer_spectator_blue_view")
	_check(lobby._jammer.map.shown_teams == [0], "spectator: Blue View hides red's rings")
	_check(Game.spectate_team == -1, "spectator: the pick's fog leaves the match vision alone")
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
