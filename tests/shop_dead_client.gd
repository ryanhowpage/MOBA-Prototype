extends Node
## Online test for shopping while dead. Start the test server first (it kills
## each player's champion in mid lane a few seconds into the match), then:
##   godot --headless --path . res://tests/shop_dead_server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/shop_dead_client.tscn -- --port=7777
## Options: --address=<server>  --port=N
## It joins and drafts like client_smoke, waits for its champion to die away
## from the fountain, then, through the same calls the shop panel and item bar
## make, checks the server lets it buy, drag items between slots, sell and undo
## while dead, and that gold and items sync back.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _cheapest_buyable(c, skip := "") -> ItemData:
	var best: ItemData = null
	for it in Shop.all_items():
		if it.id != skip and it.cost > 0 and not it.is_consumable() and not it.ward_slot \
				and Shop.can_buy(c, it) and (best == null or it.cost < best.cost):
			best = it
	return best


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a champion after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null and is_instance_valid(me), "our champion is on screen")
	if me == null:
		_finish()
		return

	t = 0.0
	while me.alive and t < 30.0:
		await _wait(0.1)
		t += 0.1
	await _wait(0.5)
	_check(not me.alive, "our champion died")
	_check(not me.at_fountain(), "it died away from the fountain")
	_check(me.can_shop(), "the shop is open to us while dead")
	# Start from empty slots so the swap below is predictable.
	for i in Inventory.ITEM_SLOTS:
		if me.inventory.get_slot(i) != null:
			me.order_sell(i)
			await _wait(0.3)

	var first := _cheapest_buyable(me)
	_check(first != null, "something is affordable (gold %d)" % me.gold)
	if first == null:
		_finish()
		return
	var gold_before := me.gold
	_check(me.order_buy(first.id), "buy order for %s is sent" % first.display_name)
	await _wait(0.6)
	_check(me.inventory.has_item(first.id) and me.gold < gold_before,
		"the server sold us %s while dead (gold %d -> %d)" % [first.display_name, gold_before, me.gold])
	var second := _cheapest_buyable(me, first.id)
	if second != null:
		me.order_buy(second.id)
		await _wait(0.6)
	var a := me.inventory.find_slot_with(first.id, [])
	var b := me.inventory.find_slot_with(second.id, [a]) if second != null else (a + 1) % Inventory.ITEM_SLOTS
	me.order_swap_slots(a, b)
	await _wait(0.6)
	_check(me.inventory.get_slot(b) == first, "dragging an item to another slot syncs while dead")

	var g := me.gold
	_check(me.order_sell(b), "sell order is sent")
	await _wait(0.6)
	_check(not me.inventory.has_item(first.id) and me.gold > g,
		"the server bought back %s while dead (gold %d -> %d)" % [first.display_name, g, me.gold])
	g = me.gold
	_check(me.order_undo(), "undo order is sent")
	await _wait(0.6)
	_check(me.inventory.has_item(first.id) and me.gold < g, "undo while dead gives it back (gold %d -> %d)" % [g, me.gold])
	_check(not me.alive, "still dead throughout")
	_finish()
