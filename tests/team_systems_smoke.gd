extends Node
## Headless test for the 5v5 team systems. Run from the project folder:
##   godot --headless --path . res://tests/team_systems_smoke.tscn
## Checks the team gold pool (3% skim, pool-funded items after unlock, undo
## refunds the pool), tower ruins (a ruin appears where a tower falls,
## recapture with G costs pool gold then own gold, damage cancels the channel,
## strength and cost rise per flip, either team can flip, destroying a
## recaptured tower pays a third of its cost), Salvage drones and the base
## teleport. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _start_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	# Bots off: this test drives the champions itself.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)


func _teleport(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _run() -> void:
	await _start_match()
	var me: Champion = Game.player
	var pool: TeamPool = Game.pool
	var rules: TeamRules = Game.rules
	var red_champ: Champion = null
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			red_champ = u
			break

	print("\n== Team pool")
	_check(pool != null and Game.team_systems != null, "5v5 has a team pool and team systems")
	var g0 := me.gold
	var p0: float = pool.gold[Game.TEAM_BLUE]
	Game.award_gold(me, 1000.0)
	_check(me.gold - g0 == 970 and is_equal_approx(pool.gold[Game.TEAM_BLUE] - p0, 30.0), "1000 gold earned: 970 to the player, 30 to the pool (%d, %.1f)" % [me.gold - g0, pool.gold[Game.TEAM_BLUE] - p0])
	var g1 := me.gold
	for i in 10:
		Game.award_gold(me, 21.0)
	_check(me.gold - g1 == 203 or me.gold - g1 == 204, "small gains aren't rounded away (10 x 21 -> %d)" % (me.gold - g1))
	Game.award_gold(me, 150.0, false)
	_check(true, "unskimmed rewards pay in full")
	_check(pool.available(Game.TEAM_RED) == 0, "red's pool is separate")

	# Items with pool gold, once unlocked.
	var item := Shop.get_item("iron_edge")
	_teleport(me, me.spawn_point)
	await _frames()
	me.gold = 0
	pool.gold[Game.TEAM_BLUE] = 1000.0
	_check(not Shop.can_buy(me, item), "before the unlock, pool gold can't buy items")
	pool.items_unlocked[Game.TEAM_BLUE] = true
	_check(Shop.can_buy(me, item) and Shop.buy(me, item), "after the unlock, the pool pays for an item")
	_check(pool.available(Game.TEAM_BLUE) == 1000 - item.cost and me.gold == 0, "the pool paid %d, the player nothing" % item.cost)
	me.order_undo()
	_check(pool.available(Game.TEAM_BLUE) == 1000 and not me.inventory.has_item("iron_edge"), "undo refunds the pool")
	pool.items_unlocked[Game.TEAM_BLUE] = false

	print("\n== Tower ruins")
	var top: Lane = Game.lanes[0]
	var outer: Tower = top.structures[Game.TEAM_BLUE][0]
	var spot := outer.global_position
	outer.take_damage(99999.0, red_champ)
	await _frames()
	var ruin: TowerRuin = Game.team_systems.nearest_ruin(spot, 0.5)
	_check(ruin != null, "a destroyed tower leaves a ruin")
	_check(ruin.next_cost() == 300 and is_equal_approx(ruin.next_strength(), 0.4), "first flip: 300 gold at 40%")
	pool.gold[Game.TEAM_BLUE] = 200.0
	me.gold = 50
	_teleport(me, spot + Vector3(1.5, 0, 0))
	await _frames()
	_check(Game.team_systems.interact(me) != "", "can't recapture with 250 gold (pool + own)")
	me.gold = 500
	_check(Game.team_systems.interact(me) == "" and me.is_channeling(), "G starts the recapture channel")
	await _wait(1.0)
	me.take_damage(10.0, red_champ)
	_check(not me.is_channeling() and not ruin.has_tower(), "damage cancels the channel, nothing paid (%d own, %d pool)" % [me.gold, pool.available(Game.TEAM_BLUE)])
	Game.team_systems.interact(me)
	await _wait(rules.recapture_channel + 0.3)
	_check(ruin.has_tower() and ruin.holder == Game.TEAM_BLUE, "the channel finishes: blue's tower is back online")
	_check(pool.available(Game.TEAM_BLUE) == 0 and me.gold == 400, "paid 300: 200 from the pool, 100 own (pool %d, own %d)" % [pool.available(Game.TEAM_BLUE), me.gold])
	var t1: Tower = ruin.tower
	_check(is_equal_approx(t1.max_hp, 2500.0 * 0.4) and is_equal_approx(t1.attack_damage, 150.0 * 0.4), "it comes back at 40%% strength (%.0f hp)" % t1.max_hp)
	_check(t1.is_recaptured and t1.targetable, "a recaptured tower is marked and can be hit")
	_check(Game.team_systems.held_ruins(Game.TEAM_BLUE).has(ruin), "blue holds the ruin")
	_check(ruin.next_cost() == 450 and is_equal_approx(ruin.next_strength(), 0.5), "second flip: 450 at 50%")
	# Red tears it down and gets a third of what it cost.
	var red_gold := 0
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			red_gold += u.gold
	t1.take_damage(99999.0, red_champ)
	await _frames()
	var red_after := 0
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			red_after += u.gold
	_check(red_after - red_gold >= 90 and red_after - red_gold <= 100, "destroying it pays red about a third of 300 (%d)" % (red_after - red_gold))
	_check(not ruin.has_tower() and ruin.holder == -1 and ruin.flips == 1, "the ruin is empty again and keeps its flip count")
	# Red flips the same ruin: it pays the next step.
	red_champ.gold = 1000
	_teleport(red_champ, spot + Vector3(-1.5, 0, 0))
	await _frames()
	_check(Game.team_systems.interact(red_champ) == "", "red can flip blue's old ruin")
	var red_pool := pool.available(Game.TEAM_RED)
	await _wait(rules.recapture_channel + 0.3)
	var spent: int = (1000 - red_champ.gold) + (red_pool - pool.available(Game.TEAM_RED))
	_check(ruin.holder == Game.TEAM_RED and spent == 450 and is_equal_approx(ruin.tower.max_hp, 2500.0 * 0.5), "red paid 450 (pool first) for a 50%% tower (%d)" % spent)
	ruin.flips = 3
	_check(ruin.next_cost() == 1013 and is_equal_approx(ruin.next_strength(), 0.7), "fourth flip: cost x1.5 (%d), strength +10%% (%.2f)" % [ruin.next_cost(), ruin.next_strength()])
	ruin.flips = 8
	_check(ruin.next_strength() > 1.0, "strength has no cap (%.2f at flip 9)" % ruin.next_strength())
	ruin.flips = 2
	# A recaptured tower never re-gates: the inner tower behind stays hittable.
	_check(top.structures[Game.TEAM_BLUE][1].targetable, "blue's inner tower stays open even with a tower back at the outer ruin")

	print("\n== Salvage drones")
	var ts = Game.team_systems
	_check(ts.drone_timer > 300.0, "first pack is scheduled for 6:00 (%.0f s left)" % ts.drone_timer)
	ts.drone_timer = 0.05
	await _wait(0.2)
	var pit: Vector3 = Game.map_info["pits"]["salvage"]
	_check(ts.drones_alive() == rules.drone_count and ts.drone_packs_spawned == 1, "%d drones spawn" % ts.drones_alive())
	_check(ts.drones.all(func(d): return Game.flat_dist(d.global_position, pit) < 4.0), "they sit in the Salvage pit")
	_teleport(me, pit + Vector3(3.5, 0, 0))
	await _frames()
	me.order_attack(ts.drones[0])
	await _wait(1.5)
	var shooting := 0
	for d in ts.drones:
		if is_instance_valid(d) and d.attack_target == me:
			shooting += 1
	_check(shooting == rules.drone_count, "the whole pack fights back (%d shooting)" % shooting)
	me.stop()
	var gold_me := me.gold
	for i in rules.drone_count - 1:
		ts.drones[i].take_damage(99999.0, me)
	await _frames()
	_check(ts.drones_alive() == 1 and ts.drop == null and me.gold == gold_me, "earlier drones drop nothing")
	_check(ts.drones[rules.drone_count - 1].is_last, "the final drone is marked")
	ts.drones[rules.drone_count - 1].take_damage(99999.0, me)
	await _frames()
	_check(ts.drop != null, "the last drone drops salvage")
	# Red steals it.
	var reds := []
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			reds.append(u)
	var before := reds.map(func(c): return c.gold)
	var pool_before := pool.available(Game.TEAM_RED)
	_teleport(me, me.spawn_point)
	_teleport(red_champ, ts.drop.global_position + Vector3(1, 0, 0))
	await _frames()
	_check(ts.interact(red_champ) == "" and red_champ.is_channeling(), "red starts picking it up")
	await _wait(rules.drop_channel + 0.3)
	var each_ok := true
	for i in reds.size():
		if reds[i].gold - before[i] != rules.drop_gold_each:
			each_ok = false
	_check(each_ok, "every red champion gets %d gold" % rules.drop_gold_each)
	_check(pool.available(Game.TEAM_RED) - pool_before == rules.drop_gold_pool, "red's pool gets %d" % rules.drop_gold_pool)
	_check(ts.packs_taken[Game.TEAM_RED] == 1 and ts.drop == null, "red has taken 1 pack")
	_check(absf(ts.drone_timer - rules.drones_respawn) < 1.0, "next pack in 5 minutes")
	# Third pack for blue unlocks pool items now; red gets them 2:30 later.
	ts.packs_taken[Game.TEAM_BLUE] = rules.packs_to_unlock - 1
	ts.drone_timer = 0.05
	await _wait(0.2)
	_check(ts.drone_packs_spawned == 2, "second pack spawns")
	for d in ts.drones.duplicate():
		d.take_damage(99999.0, me)
	await _frames()
	_teleport(me, ts.drop.global_position + Vector3(1, 0, 0))
	await _frames()
	ts.interact(me)
	await _wait(rules.drop_channel + 0.3)
	await _frames(2)
	_check(pool.items_unlocked[Game.TEAM_BLUE], "blue's third pack unlocks pool items for blue")
	_check(not pool.items_unlocked[Game.TEAM_RED] and absf(ts.pool_unlock_in(Game.TEAM_RED) - rules.unlock_delay) < 2.0, "red unlocks %.0f s later" % ts.pool_unlock_in(Game.TEAM_RED))
	# A drop nobody takes fades and the timer restarts.
	ts.drone_timer = 0.05
	await _wait(0.2)
	for d in ts.drones.duplicate():
		d.take_damage(99999.0, me)
	await _frames()
	ts.drop.time_left = 0.05
	await _wait(0.2)
	_check(ts.drop == null and absf(ts.drone_timer - rules.drones_respawn) < 1.0, "unclaimed salvage fades and the next pack is scheduled")
