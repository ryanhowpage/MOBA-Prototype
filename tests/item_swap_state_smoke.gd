extends Node
## Item state that outlived the item (QA sweep 2026-12-02): selling Inertia
## Plating kept its built-up move speed, and swapping ward-slot items at the
## fountain refilled ward charges for free.

var failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	var me: Champion = Game.player
	var inv: Inventory = me.inventory
	me.global_position = me.spawn_point
	me.stop()
	await _frames(2)
	_check(me.can_shop(), "we can shop at the fountain")

	# --- N30: Inertia Plating's speed goes away when it is sold.
	me.gold = 5000
	var base_speed := me.move_speed
	_check(me.order_buy("inertia_plating"), "buy Inertia Plating")
	inv._undo.clear()
	inv._momentum = 0.95
	inv._last_pos = me.global_position + Vector3(1, 0, 0)
	inv._tick_momentum(0.5)
	_check(me.timed_stats.has("item_momentum") and me.move_speed > base_speed + 0.5,
			"full momentum gives its speed (%.2f -> %.2f)" % [base_speed, me.move_speed])
	_check(me.order_sell(inv.find_slot_with("inertia_plating", [])), "sell it")
	inv._tick_momentum(0.016)
	_check(not me.timed_stats.has("item_momentum"), "the momentum bonus is gone after the sale")
	_check(is_equal_approx(me.move_speed, base_speed),
			"move speed is back to normal (%.2f, was %.2f)" % [me.move_speed, base_speed])
	# Undo the sale and charge it again: it still works, then undo the buy.
	_check(me.order_undo(), "undo the sale")
	inv._momentum = 0.95
	inv._last_pos = me.global_position + Vector3(1, 0, 0)
	inv._tick_momentum(0.5)
	_check(me.timed_stats.has("item_momentum"), "the bonus builds again once it is back")
	me.order_sell(inv.find_slot_with("inertia_plating", []))
	inv._tick_momentum(0.016)
	_check(not me.timed_stats.has("item_momentum") and is_equal_approx(me.move_speed, base_speed),
			"selling it again still drops the bonus")

	# --- N32: swapping ward-slot items doesn't refill spent charges.
	inv._undo.clear()
	if inv.ward == null or inv.ward.id != "scout_ward":
		_swap(me, "scout_ward")
	inv._tick_ward_charges(0.016)
	_check(inv.ward_item() != null and inv.ward_item().id == "scout_ward", "holding the Sensor Buoy")
	inv.ward_charges = 0
	inv.ward_recharge_left = 40.0
	_check(_swap(me, "sweeper_lens"), "swap to the Sweeper Lens")
	inv._tick_ward_charges(0.016)
	_check(inv.ward_charges == 0, "the lens starts with no charge after spending the buoy's (%d)" % inv.ward_charges)
	_check(inv.ward_recharge_left <= 40.0, "and the recharge timer keeps going (%.1f s left)" % inv.ward_recharge_left)
	_check(_swap(me, "scout_ward"), "swap back to the Sensor Buoy")
	inv._tick_ward_charges(0.016)
	_check(inv.ward_charges == 0, "swapping back doesn't refill it either (%d)" % inv.ward_charges)
	# Sell the ward item, then buy one again much later: charges came back.
	me.order_sell(Inventory.WARD_SLOT)
	inv._tick_ward_charges(0.016)
	_check(inv.ward_item() == null and inv.ward_charges == 0, "no ward item, no charges")
	var t0 := Game.match_time
	Game.match_time = t0 + 600.0
	me.order_buy("sweeper_lens")
	inv._tick_ward_charges(0.016)
	var lens := inv.ward_item()
	_check(inv.ward_charges == int(lens.param("start_charges", 1.0)),
			"after a long wait a ward item starts with its usual charges (%d)" % inv.ward_charges)
	Game.match_time = t0
	_swap(me, "scout_ward")
	inv._tick_ward_charges(0.016)
	inv.ward_charges = 1
	inv.ward_recharge_left = 40.0
	_swap(me, "sweeper_lens")
	inv._tick_ward_charges(0.016)
	_swap(me, "scout_ward")
	inv._tick_ward_charges(0.016)
	_check(inv.ward_charges == 1 and absf(inv.ward_recharge_left - 40.0) < 0.1,
			"the second Scout Ward charge keeps its partial recharge across swaps")
	_swap(me, "sweeper_lens")
	inv._tick_ward_charges(0.016)
	# Full charges carry as the new item's usual start, like before.
	inv.ward_charges = int(lens.param("charges", 2.0))
	_swap(me, "scout_ward")
	inv._tick_ward_charges(0.016)
	var buoy := inv.ward_item()
	_check(inv.ward_charges == mini(int(lens.param("charges", 2.0)), int(buoy.param("start_charges", 1.0))),
			"a swap with charges left starts the new item as usual (%d)" % inv.ward_charges)


## Sells whatever is in the ward slot (0 gold) and buys `id` there, with a
## frame's tick in between like a player clicking twice.
func _swap(me: Champion, id: String) -> bool:
	if me.inventory.ward != null:
		me.order_sell(Inventory.WARD_SLOT)
		me.inventory._undo.clear()
		me.inventory._tick_ward_charges(0.016)
	var ok := me.order_buy(id)
	me.inventory._undo.clear()
	return ok
