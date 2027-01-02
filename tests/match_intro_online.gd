extends Node
## The start of an online match (visuals/match_intro.gd):
##   godot --headless --path . res://net/server.tscn -- --port=7799 --quick-draft --map=prime --team-size=2 &
##   godot --headless --path . res://tests/match_intro_online.tscn -- --port=7799
## Checks: it plays for a player, shows no enemy Voyager on the way, hands over
## to the match camera and HUD, and doesn't play for someone who joins later.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _until(done: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _start() -> void:
	get_tree().current_scene = null
	MatchIntro.enabled = true
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	await _run(port)
	DedicatedServer.instance(get_tree()).leave()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _run(port: int) -> void:
	var net := DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(net.start_client("127.0.0.1", port) == OK, "client starts")
	if not _check(await _until(func() -> bool: return net.my_champ_id != 0, 60.0), "the server gave us a Voyager"):
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	if not _check(await _until(func() -> bool: return world._started, 90.0), "the match starts"):
		return
	var m := MatchIntro.playing
	if not _check(m != null and not world._hud.visible, "with the intro (match clock %.1f s)" % Game.match_time):
		return
	var mine: int = Game.player.team
	_check(m._from.length() > 20.0 and signf(m._from.x) != signf(Game.player.global_position.x), "from the other team's base (%s, player %s)" % [m._from, Game.player.global_position])
	var seen := [false]
	_check(await _until(func() -> bool:
		if Game.units.any(func(u) -> bool: return is_instance_valid(u) and u.is_champion and u.team != mine and u.visible):
			seen[0] = true
		return MatchIntro.playing == null, 15.0), "it ends by itself")
	_check(not seen[0], "no enemy Voyager showed")
	_check(world._hud.visible and Game.camera.current and not FogOverlay.lifted and FogOverlay.share == 1.0, "HUD, camera and fog are back")
	await _until(func() -> bool: return Game.match_time > MatchIntro.LATE + 1.0)
	_check(not MatchIntro.wanted(world._hud), "someone who comes back later plays at once")
