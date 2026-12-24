extends Node
## Paired online test for Relay cells (Power and Signal Cells) on Relay Prime:
##   godot --headless --path . res://tests/relay_cell_online_server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/relay_cell_online_client.tscn -- --port=N
## The test server stores a Power Cell for our team, two for the enemy's and
## a Signal Cell for ours; we plant that one with G, then a teammate spends
## the Power Cell. Checks the client counts our cells and never the enemy's,
## shows the cell rising from the camp, and hears about each in a notice.
## Prints PASS/FAIL lines; exits 1 on any failure.
var net: DedicatedServer
var world: ClientWorld
var _failures := 0


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/beepis.tres"
	add_child(pilot)
	world = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.my_champ_id > 0, 80.0):
		check(false, "server connection/draft")
		return finish()
	add_child(world)
	if not await wait_for(func(): return world.player != null, 20.0):
		check(false, "our champion never arrived")
		return finish()
	check(Game.map_id == MatchSetup.MAP_PRIME, "playing Relay Prime (%s)" % Game.map_id)
	var me = world.player
	var said := []
	net.notice_received.connect(func(text: String, _color): said.append(text))
	var foe: int = Game.TEAM_RED if me.team == Game.TEAM_BLUE else Game.TEAM_BLUE
	var rose := [false]
	world.child_entered_tree.connect(func(n: Node): rose[0] = rose[0] or n is RelayCell)
	check(await wait_for(func(): return TeamCells.stored(me.team, "power") == 1, 25.0), "1. a Power Cell our team stored is counted")
	check(await wait_for(func(): return said.any(func(t): return t.contains("stored a Power Cell (1 / 2)")), 3.0), "our team is told (%s)" % str(said))
	check(rose[0], "the cell rises where it was won")
	await get_tree().create_timer(5.0).timeout
	check(TeamCells.stored(foe, "power") == 0 and said.filter(func(t): return t.contains("Power Cell")).size() == 1,
		"2. the enemy's cells stay their secret")
	check(await wait_for(func(): return TeamCells.stored(me.team, "signal") == 1, 8.0), "3. a stored Signal Cell is counted")
	check(await wait_for(func(): return TeamCells.action_at(me).get("action", "") == "plant", 5.0), "the client knows G plants it here")
	me.order_interact()
	check(await wait_for(func(): return me.is_channeling() and me.channel_label == "Planting", 3.0), "G starts planting")
	check(await wait_for(func(): return TeamCells.stored(me.team, "signal") == 0, 5.0), "planting it uses it up")
	check(TeamCells.stored(me.team, "power") == 1, "the Power Cell is still there")
	check(await wait_for(func(): return TeamCells.stored(me.team, "power") == 0, 10.0), "4. a teammate can spend the Power Cell we earned")
	check(await wait_for(func(): return said.any(func(t): return t.contains("cashed in a Power Cell")), 3.0), "and we are told who did (%s)" % str(said))
	finish()
