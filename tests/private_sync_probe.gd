extends Node
## Measures how long a player's own state (gold, items, ranks, cooldowns:
## the "private" message) takes to show a change after an order. Joins a
## server like a player, buys the cheapest item at the fountain, then moves
## it between two slots over and over and times each move from the order to
## the private state that shows it. On a local connection every answer
## should take a frame or two; a slow one means an update was missed and the
## client waited for a later one.
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/private_sync_probe.tscn -- --port=7777
## Options: --address=  --port=N  --trials=N (default 150)  --max-slow=N
## Prints a PRIVATE_SYNC_JSON line; exits 1 if it could not measure, or if
## more than --max-slow answers (default: no limit) took over SLOW_MS.

const SLOW_MS := 150.0

var _net: DedicatedServer
var _trials := 150
var _max_slow := -1


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--port="):
			port = v.to_int()
		elif a.begins_with("--address="):
			address = v
		elif a.begins_with("--trials="):
			_trials = maxi(1, v.to_int())
		elif a.begins_with("--max-slow="):
			_max_slow = v.to_int()
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		print("FAIL  timed out")
		get_tree().quit(1))
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	if _net.start_client(address, port) != OK:
		print("FAIL  client starts")
		get_tree().quit(1)
		return
	_run()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _items() -> Array:
	return _net._private_whole.get("items", [])


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 90.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		print("FAIL  never got a Voyager")
		get_tree().quit(1)
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(2.0)
	var me: NetChampion = world.player
	if me == null:
		print("FAIL  no Voyager on screen")
		get_tree().quit(1)
		return
	# Something to move: the cheapest item we can afford (a bot before us
	# may already have bought one).
	var slot := -1
	for i in Inventory.ITEM_SLOTS:
		if me.inventory.get_slot(i) != null:
			slot = i
	if slot < 0:
		var best: ItemData = null
		for it in Shop.all_items():
			if Shop.can_buy(me, it) and (best == null or it.cost < best.cost):
				best = it
		if best != null:
			me.order_buy(best.id)
		t = 0.0
		while slot < 0 and t < 5.0:
			await _wait(0.1)
			t += 0.1
			for i in Inventory.ITEM_SLOTS:
				if me.inventory.get_slot(i) != null:
					slot = i
	if slot < 0:
		print("FAIL  no item to move between slots")
		get_tree().quit(1)
		return
	var other := (slot + 1) % Inventory.ITEM_SLOTS
	var times: Array = []
	var slow := 0
	var lost := 0
	for i in _trials:
		var before := _items().duplicate()
		var t0 := Time.get_ticks_usec()
		_net.send_swap_slots(slot, other)
		var ms := 0.0
		while _items() == before and ms < 3000.0:
			await get_tree().process_frame
			ms = (Time.get_ticks_usec() - t0) / 1000.0
		if _items() == before:
			lost += 1
		times.append(ms)
		if ms > SLOW_MS:
			slow += 1
			print("  trial %d: %.0f ms" % [i, ms])
		var s := slot
		slot = other
		other = s
		# Uneven gaps, so trials don't line up with the server's send cycle.
		await _wait(0.12 + 0.2 * randf())
	times.sort()
	var summary := {"trials": times.size(), "slow_over_%d_ms" % int(SLOW_MS): slow, "never_arrived": lost,
		"p50_ms": snappedf(times[times.size() / 2], 0.1), "p95_ms": snappedf(times[int(times.size() * 0.95)], 0.1),
		"max_ms": snappedf(times[-1], 0.1)}
	print("private sync: %d trials, median %.0f ms, p95 %.0f ms, max %.0f ms, %d slower than %d ms"
		% [times.size(), summary.p50_ms, summary.p95_ms, summary.max_ms, slow, int(SLOW_MS)])
	print("PRIVATE_SYNC_JSON " + JSON.stringify(summary))
	get_tree().quit(1 if _max_slow >= 0 and slow > _max_slow else 0)
