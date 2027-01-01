extends Node
## Paired with net/server.tscn -- --map=prime --port=N. Drives the real
## online Voyager select (ui/lobby_screen.gd) to the Jammer pick: the panel
## replaces the grid for our captain, a click reaches the server as the
## team's hover, and Place Jammer fixes the spot.
var net: DedicatedServer


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func fail(what: String) -> void:
	printerr("FAIL " + what)
	get_tree().quit(1)


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	add_child(pilot)
	if net.start_client("127.0.0.1", port) != OK:
		return fail("server connection")
	var lobby := LobbyScreen.new()
	add_child(lobby)
	var jam := func() -> Dictionary: return net.draft_state.get("jammer", {}) if net.draft_state.get("phase", "") == Draft.PHASE_FINAL else {}
	if not await wait_for(func(): return not jam.call().is_empty(), 120.0):
		return fail("the draft never reached the Jammer pick")
	await get_tree().process_frame
	if not lobby._jammer.visible or lobby._voyagers.visible:
		return fail("the Jammer panel doesn't replace the grid")
	if lobby._jammer.role != JammerPickPanel.Role.CAPTAIN:
		return fail("the only human isn't the captain (captain seat %s, ours %s)" % [jam.call().get("captain_seat"), net.lobby.get("seat")])
	print("PASS the online draft opens the Jammer pick for our captain")
	lobby._jammer.spot_chosen.emit(1)
	if not await wait_for(func(): return int(jam.call().get("hover", -1)) == 1, 5.0):
		return fail("the captain's choice didn't reach the server as the hover (%s)" % jam.call())
	if int(jam.call().get("spot", -1)) != -1:
		return fail("choosing a spot placed it before Place Jammer")
	print("PASS a click reaches the server as the team's hover")
	lobby._place_jammer()
	if not await wait_for(func(): return int(jam.call().get("spot", -1)) == 1 or net.draft_state.get("phase", "") != Draft.PHASE_FINAL, 5.0):
		return fail("Place Jammer didn't fix the spot (%s)" % jam.call())
	print("PASS Place Jammer fixes the spot on the server")
	if net.draft_state.has("jammer_teams"):
		return fail("a player got both teams' Jammer rows")
	print("PASS players only get their own team's Jammer")
	get_tree().quit()
