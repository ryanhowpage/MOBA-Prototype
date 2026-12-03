extends Node
## Headless test for Salvager's Kit income (the utility quest starter). Run:
##   godot --headless --path . res://tests/quest_gold_smoke.tscn
## 1. Holding it pays passive_gold every passive_gold_interval seconds, not
##    counted toward the quest; selling it stops the payouts.
## 2. Completing the quest pays completion_gold and puts the upgrade in the
##    ward slot, which keeps the passive income until it is sold.
## 3. A bot holding it leaves last hits to an ally without one, but not to an
##    ally that holds one too.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var kit := Shop.get_item("pathfinders_pouch")
	_check(kit != null and kit.effect == "utility_quest", "Salvager's Kit is the utility quest item")
	var pay := kit.param("passive_gold", 0.0)
	var every := kit.param("passive_gold_interval", 0.0)
	var reward := kit.param("completion_gold", 0.0)
	_check(pay > 0.0 and every > 0.0 and reward > 0.0, "it has passive_gold %s, interval %s, completion_gold %s" % [pay, every, reward])

	# Everything below runs without awaiting frames, so nothing else pays gold.
	var me = Game.player
	var inv: Inventory = me.inventory
	for i in Inventory.ITEM_SLOTS:
		inv.slots[i] = null
	inv.slots[0] = kit
	inv.quest_gold = 0.0
	me._passive_gold_carry = 0.0
	me.gold = 0
	me.gold_carry = 0.0

	print("\n== Passive gold")
	_check(is_equal_approx(inv.item_passive_gold(), pay), "item_passive_gold() reports %s" % pay)
	var rules := Shop.rules()
	var rate := rules.passive_gold / rules.passive_gold_interval + pay / every
	var first_coin_tick := ceili(60.0 / rate)
	for tick in range(first_coin_tick - 1):
		Game._tick_passive_gold(1.0 / 60.0)
		inv.tick(1.0 / 60.0)
	_check(me.gold == 0, "the first combined coin is not paid early")
	Game._tick_passive_gold(1.0 / 60.0)
	inv.tick(1.0 / 60.0)
	_check(me.gold == 1, "base and kit accrue at their combined rate")
	me.gold = 0
	me._passive_gold_carry = 0.0
	inv.tick(every / pay)
	_check(me.gold == 1, "the first item coin arrives before the full interval")
	inv.tick(every - every / pay)
	_check(me.gold == int(pay), "%d gold after one interval (has %d)" % [int(pay), me.gold])
	_check(inv.quest_gold == 0.0, "passive gold doesn't count toward the quest")
	inv.tick(every * 2.0)
	_check(me.gold == int(pay) * 3, "two more payouts after two more intervals (has %d)" % me.gold)
	inv.clear_slot(0)
	var before: int = me.gold
	inv.tick(every * 3.0)
	_check(me.gold == before, "no passive gold once it's sold")
	_check(inv.item_passive_gold() == 0.0, "item_passive_gold() is 0 without it")

	print("\n== Quest completion")
	inv.slots[0] = kit
	inv.ward = null
	var goal := kit.param("gold_to_upgrade", 500.0)
	inv.quest_gold = goal - 1.0
	me._passive_gold_carry = 0.0
	me.gold = 0
	me.gold_carry = 0.0
	inv._earn_quest_gold(kit, 4.0)
	var expect_min := int(reward)  # the player keeps the full quest gold; the pool bonus comes on top
	_check(me.gold >= expect_min and me.gold <= expect_min + 4, "completion pays %d plus the last quest gold (has %d)" % [int(reward), me.gold])
	_check(inv.slots[0] == null, "the kit leaves its slot")
	_check(inv.ward != null and inv.ward.id == kit.upgrades_to, "its upgrade is in the ward slot")
	_check(inv.find_effect("utility_quest") == null, "no quest item held afterwards")
	var keep := inv.ward.param("passive_gold", 0.0) if inv.ward != null else 0.0
	_check(keep > 0.0 and is_equal_approx(inv.item_passive_gold(), keep), "Relay Beacon keeps paying %s per interval" % keep)
	var before_beacon: int = me.gold
	inv.tick(every + 0.1)
	_check(me.gold == before_beacon + int(keep), "paid %d after an interval with Relay Beacon (got %d)" % [int(keep), me.gold - before_beacon])
	inv.clear_slot(Inventory.WARD_SLOT)
	before_beacon = me.gold
	inv.tick(every * 2.0)
	_check(me.gold == before_beacon and inv.item_passive_gold() == 0.0, "selling Relay Beacon ends the income")

	print("\n== Bots and last hits")
	var bot_champ = null
	var ally = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == me.team and u != me:
			if bot_champ == null:
				bot_champ = u
			elif ally == null:
				ally = u
	var ai: BotAI = null
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		if n.champ == bot_champ:
			ai = n
	if ai == null or ally == null:
		_check(false, "found a blue bot and a second ally")
		return
	for c in [bot_champ, ally, me]:
		for i in Inventory.ITEM_SLOTS:
			c.inventory.slots[i] = null
	bot_champ.inventory.slots[0] = kit
	# Put the ally right next to the bot, everyone else far away.
	me.global_position = bot_champ.global_position + Vector3(0, 0, 40)
	ally.global_position = bot_champ.global_position + Vector3(1, 0, 0)
	_check(ai.defers_last_hits(), "with the kit and an ally without one nearby, the bot leaves last hits")
	ally.inventory.slots[0] = kit
	_check(not ai.defers_last_hits(), "when that ally holds a kit too, the bot takes last hits itself")
	bot_champ.inventory.slots[0] = null
	_check(not ai.defers_last_hits(), "without the kit, the bot takes last hits")
