extends Node
## Headless test for shopping while dead (single player). Run from the
## project folder:
##   godot --headless --path . res://tests/shop_while_dead_smoke.tscn
## 1. Alive and outside the fountain: buy, sell and undo are refused.
## 2. Dead, wherever the champion fell: buy, sell and undo work, and dragging
##    items between slots still works.
## 3. Undo history from while dead lasts through the respawn in the fountain
##    and clears when the champion walks out.
## 4. A dead bot buys its next item while waiting to respawn.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _clear(c) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	c.inventory.counts.fill(0)
	c.inventory._undo = []
	c.inventory.notify_changed()


## A spot well away from `c`'s fountain, toward the enemy base.
func _mid_lane(c) -> Vector3:
	var own: Vector3 = Game.map_info[c.team]["fountain"]
	var other: Vector3 = Game.map_info[1 - c.team]["fountain"]
	return own.lerp(other, 0.5)


func _cheapest_buyable(c) -> ItemData:
	var best: ItemData = null
	for it in Shop.all_items():
		if it.cost > 0 and not it.is_consumable() and not it.ward_slot and Shop.can_buy(c, it) \
				and (best == null or it.cost < best.cost):
			best = it
	return best


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		if n.champ == Game.player:
			n.queue_free()
	await _frames(1)
	var me = Game.player
	_check(me != null and is_instance_valid(me), "the player's champion is in the match")
	if me == null:
		return

	print("\n== Alive, away from the fountain")
	_clear(me)
	me.gold = 5000
	_put(me, _mid_lane(me))
	await _frames(1)
	_check(me.alive and not me.at_fountain() and not me.can_shop(), "alive in mid lane: can't shop")
	var item := Shop.get_item("ruby_shard") if Shop.get_item("ruby_shard") != null else _cheapest_buyable(me)
	me.inventory.slots[0] = item
	me.inventory.notify_changed()
	_check(Shop.why_cannot_buy(me, item) == "Only at your fountain or while dead", "buying is refused with a reason")
	_check(not me.order_buy(item.id), "order_buy is refused")
	_check(not me.order_sell(0), "order_sell is refused")
	_clear(me)

	print("\n== Dead, where the champion fell")
	me.die(null)
	me.respawn_left = 60.0
	await _frames(1)
	_check(not me.alive and not me.at_fountain(), "dead outside the fountain")
	_check(me.can_shop(), "can_shop is true while dead")
	var gold_before: int = me.gold
	var pick := _cheapest_buyable(me)
	_check(pick != null, "something is buyable while dead")
	if pick == null:
		return
	_check(me.order_buy(pick.id) and me.inventory.has_item(pick.id), "bought %s while dead" % pick.display_name)
	_check(me.gold == gold_before - pick.cost, "it cost %d gold (%d -> %d)" % [pick.cost, gold_before, me.gold])
	var second := _cheapest_buyable(me)
	me.order_buy(second.id)
	var a: int = me.inventory.find_slot_with(pick.id, [])
	var b: int = me.inventory.find_slot_with(second.id, [a])
	_check(me.order_swap_slots(a, b) and me.inventory.get_slot(a) == second and me.inventory.get_slot(b) == pick,
		"dragging swaps item slots while dead")
	var g2: int = me.gold
	_check(me.order_sell(a) and me.gold == g2 + Shop.sell_price(second), "sold %s while dead" % second.display_name)
	_check(me.order_undo() and me.inventory.has_item(second.id) and me.gold == g2, "undo while dead gives it back")
	# The inventory keeps ticking while dead in a full match; undo must survive it.
	me.inventory.tick(0.1)
	_check(me.inventory.can_undo(), "undo history lasts while dead")

	print("\n== Respawn")
	me.respawn_left = 0.01
	await _frames(10)
	_check(me.alive and me.at_fountain(), "respawned in the fountain")
	me.inventory.tick(0.1)
	_check(me.inventory.can_undo(), "undo from while dead still works in the fountain")
	_put(me, _mid_lane(me))
	me.inventory.tick(0.1)
	_check(not me.inventory.can_undo() and not me.can_shop(), "walking out ends the visit: no undo, no shop")

	print("\n== Bots")
	var bot_champ = null
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n.champ.team == me.team:
			bot_champ = n.champ
			break
	_check(bot_champ != null, "found an allied bot")
	if bot_champ == null:
		return
	_put(bot_champ, _mid_lane(bot_champ))
	bot_champ.gold = 4000
	var before: int = bot_champ.inventory.free_slot_count()
	bot_champ.die(null)
	bot_champ.respawn_left = 30.0
	await get_tree().create_timer(0.8).timeout
	_check(not bot_champ.alive and not bot_champ.at_fountain(), "the bot is dead in mid lane")
	_check(bot_champ.gold < 4000 or bot_champ.inventory.free_slot_count() < before,
		"the dead bot shopped (gold 4000 -> %d)" % bot_champ.gold)
