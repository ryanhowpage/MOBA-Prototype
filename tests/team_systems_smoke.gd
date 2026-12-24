extends Node
## Headless test for the 5v5 team systems. Run from the project folder:
##   godot --headless --path . res://tests/team_systems_smoke.tscn
## Checks the team gold pool (players keep all their gold, the pool gains 10% on top, pool-funded items after unlock, undo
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
	# The base teleport's arrival marker is an effect: build effects headless.
	AbilityFx.force = true
	# Measure only team-system payments while channels and objectives resolve.
	var passive_gold := Shop.rules().passive_gold
	Shop.rules().passive_gold = 0.0
	await _run()
	Shop.rules().passive_gold = passive_gold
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
	for u in Game.units:
		if u.is_champion:
			# Bots can buy income items before their controllers are removed.
			for slot in Inventory.ITEM_SLOTS:
				u.inventory.clear_slot(slot)
			u.inventory.clear_slot(Inventory.WARD_SLOT)
			u.inventory.notify_changed()
			u._passive_gold_carry = 0.0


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
	var clear := true
	for u in Game.units:
		if u.is_champion and Game.map_info.has(u.team):
			clear = clear and Game.flat_dist(u.spawn_point, Game.map_info[u.team]["fountain"]) >= FountainTurret.SPAWN_CLEAR - 0.01
	_check(clear, "nobody spawns inside the fountain turret")
	var fair := true
	for f in [Vector3(-60, 0, 0), Vector3(72.36, 0, 41.8), Vector3(0.02, 0, -83.57), Vector3(55, 0, -95)]:
		for along in [-4.0, 0.0, 4.0]:
			var o := FountainTurret.spawn_offset(f, along)
			var toward: Vector3 = -f.normalized()
			fair = fair and is_equal_approx(o.dot(toward), FountainTurret.SPAWN_CLEAR) and is_equal_approx(o.length(), Vector2(FountainTurret.SPAWN_CLEAR, along).length())
	_check(fair, "every team's spawn line stands the same way toward mid")
	var pad: Vector3 = Game.map_info[me.team]["fountain"]
	var was: Vector3 = me.global_position
	var on_pad := true
	for i in 8:
		me.global_position = pad + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * (Champion.FOUNTAIN_RADIUS - 0.1)
		on_pad = on_pad and me.at_fountain()
	me.global_position = was
	_check(on_pad, "the whole fountain pad heals and opens the shop")
	var g0 := me.gold
	var p0: float = pool.gold[Game.TEAM_BLUE]
	Game.award_gold(me, 1000.0)
	_check(is_equal_approx(rules.pool_bonus, 0.1), "the pool bonus is 10%% (%.2f)" % rules.pool_bonus)
	_check(me.gold - g0 == 1000 and is_equal_approx(pool.gold[Game.TEAM_BLUE] - p0, 100.0), "1000 gold earned: all 1000 to the player, 100 extra to the pool (%d, %.1f)" % [me.gold - g0, pool.gold[Game.TEAM_BLUE] - p0])
	var g1 := me.gold
	var p1: float = pool.gold[Game.TEAM_BLUE]
	for i in 10:
		Game.award_gold(me, 2.1)
	_check(me.gold - g1 == 21 and is_equal_approx(pool.gold[Game.TEAM_BLUE] - p1, 2.1), "small gains aren't rounded away (10 x 2.1 -> %d, pool +%.2f)" % [me.gold - g1, pool.gold[Game.TEAM_BLUE] - p1])
	var g2 := me.gold
	var p2: float = pool.gold[Game.TEAM_BLUE]
	Game.award_gold(me, 150.0, false)
	_check(me.gold - g2 == 150 and is_equal_approx(pool.gold[Game.TEAM_BLUE], p2), "objective rewards pay in full and add no pool bonus")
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
	var tr := TowerRules.get_rules()
	var inner_t: Tower = top.structures[Game.TEAM_BLUE][1]
	var core_t: Tower = Game.map_info[Game.TEAM_BLUE]["core_towers"][0]
	_check(outer.tier == TowerRules.OUTER and inner_t.tier == TowerRules.INNER and core_t.tier == TowerRules.CORE, "towers know their tier (outer, inner, core)")
	_check(is_equal_approx(inner_t.attack_damage, tr.tower_damage[1]) and is_equal_approx(inner_t.attack_range, tr.tower_range[1]) and is_equal_approx(core_t.max_hp, tr.tower_hp[2]), "inner and core towers use their tier's numbers (%.1f dmg, %.1f m; core %.0f hp)" % [inner_t.attack_damage, inner_t.attack_range, core_t.max_hp])
	_check(inner_t.attack_damage > outer.attack_damage and core_t.attack_range > inner_t.attack_range, "deeper towers hit harder and reach further")
	var spot := outer.global_position
	outer.take_damage(99999.0, red_champ)
	await _frames()
	var ruin: TowerRuin = Game.team_systems.nearest_ruin(spot, 0.5)
	_check(ruin != null, "a destroyed tower leaves a ruin")
	_check(ruin != null and ruin.origin_tier == TowerRules.OUTER, "the ruin remembers it held an outer tower")
	_check(ruin.next_cost() == 300 and is_equal_approx(ruin.next_strength(), 0.4), "first flip: 300 gold at 40%")
	pool.gold[Game.TEAM_BLUE] = 200.0
	me.gold = 50
	_teleport(me, spot + Vector3(1.5, 0, 0))
	await _frames()
	_check(Game.team_systems.interact(me) != "", "can't recapture with 250 gold (pool + own)")
	me.gold = 500
	_check(Game.team_systems.interact(me) == "" and me.is_channeling() and is_equal_approx(me.channel_time, 4.0), "G starts the recapture channel")
	await _wait(1.0)
	me.take_damage(10.0, red_champ)
	_check(not me.is_channeling() and not ruin.has_tower(), "damage cancels the channel, nothing paid (%d own, %d pool)" % [me.gold, pool.available(Game.TEAM_BLUE)])
	_teleport(me, spot)
	var check_footprint := func(kind, _unit, _pos, _info):
		if kind == "ruin_recapture":
			var clearance := Game.flat_dist(me.global_position, spot)
			_check(clearance >= ruin.tower.radius + me.radius - 0.01, "the rebuilt tower clears its occupied footprint immediately")
	Game.fx.connect(check_footprint)
	Game.team_systems.interact(me)
	await _wait(rules.recapture_channel + 0.3)
	Game.fx.disconnect(check_footprint)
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
	var soon := []
	ts.objective_soon.connect(func(kind): soon.append(kind))
	_check(ts.drone_timer > 300.0, "first pack is scheduled for 6:00 (%.0f s left)" % ts.drone_timer)
	ts.drone_timer = 0.05
	await _wait(0.2)
	var pit: Vector3 = Game.map_info["pits"]["salvage"]
	_check(ts.drones_alive() == rules.drone_count and ts.drone_packs_spawned == 1, "%d drones spawn" % ts.drones_alive())
	_check(rules.objective_warning_seconds <= 0.0 or soon == ["drones"], "every team is warned before the pack spawns (%s)" % str(soon))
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
	_check(ts.packs_killed[me.team] == 1 and not ts.hauler_unlocked, "one final blow counts one pack toward the Hauler")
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
	_check(each_ok, "every red Voyager gets %d gold" % rules.drop_gold_each)
	_check(pool.available(Game.TEAM_RED) - pool_before == rules.drop_gold_pool, "red's pool gets %d" % rules.drop_gold_pool)
	_check(ts.packs_taken[Game.TEAM_RED] == 1 and ts.drop == null, "red has taken 1 pack")
	_check(absf(ts.drone_timer - rules.drones_respawn) < 1.0, "next pack in 5 minutes")
	# Blue's second pack taken unlocks pool items now; red gets them 2:30 later.
	ts.packs_taken[Game.TEAM_BLUE] = rules.packs_to_unlock - 1
	ts.drone_timer = 0.05
	await _wait(0.2)
	_check(ts.drone_packs_spawned == 2, "second pack spawns")
	var r2: Array = ts.drop_reward()
	_check(r2[0] == rules.drop_gold_each + rules.drop_gold_each_step and r2[1] == rules.drop_gold_pool + rules.drop_gold_pool_step, "the second pack pays more (%d each, %d pool)" % [r2[0], r2[1]])
	var r_far: Array = ts.drop_reward(99)
	_check(r_far[0] == rules.drop_gold_each + rules.drop_gold_each_step * rules.drop_growth_packs, "pack growth stops after %d steps" % rules.drop_growth_packs)
	for d in ts.drones.duplicate():
		d.take_damage(99999.0, me)
	await _frames()
	_teleport(me, ts.drop.global_position + Vector3(1, 0, 0))
	await _frames()
	ts.interact(me)
	await _wait(rules.drop_channel + 0.3)
	await _frames(2)
	_check(pool.items_unlocked[Game.TEAM_BLUE], "blue's second pack taken unlocks pool items for blue")
	_check(not pool.items_unlocked[Game.TEAM_RED] and absf(ts.pool_unlock_in(Game.TEAM_RED) - rules.unlock_delay) < 2.0, "red unlocks %.0f s later" % ts.pool_unlock_in(Game.TEAM_RED))
	# Blue has finished two packs, so the Salvage Hauler is unlocked.
	_check(ts.hauler_unlocked, "a team's second finished pack unlocks the Salvage Hauler")
	# A drop nobody takes fades and the timer restarts (drones only for this
	# check; the Hauler slot is checked right after).
	ts.hauler_unlocked = false
	ts.drone_timer = 0.05
	await _wait(0.2)
	for d in ts.drones.duplicate():
		d.take_damage(99999.0, me)
	await _frames()
	ts.drop.time_left = 0.05
	await _wait(0.2)
	_check(ts.drop == null and absf(ts.drone_timer - rules.drones_respawn) < 1.0, "unclaimed salvage fades and the next pack is scheduled")
	ts.hauler_unlocked = true
	var taken_before: int = ts.packs_taken[Game.TEAM_BLUE]
	ts.drone_timer = 0.05
	await _wait(0.2)
	_check(is_instance_valid(ts.hauler) and ts.drones_alive() == 0 and ts.hauler.global_position == ts.drone_pit(), "once unlocked, the Hauler spawns at the drone pit in place of the pack")
	ts.hauler.take_damage(1e7, me)
	await _frames()
	_check(ts.packs_taken[Game.TEAM_BLUE] == taken_before, "defeating the Hauler does not count as a pack taken")
	_check(absf(ts.drone_timer - rules.drones_respawn) < 1.0, "the next Hauler takes the next drone slot")
	if is_instance_valid(ts.allied_hauler):
		ts.allied_hauler.queue_free()
	ts.allied_hauler = null
	ts.allied_expires = INF

	print("\n== Base teleport")
	Game.match_time = 30.0
	ts.drone_packs_spawned = 0
	_check(ts.teleport_available(), "open at the start of the match")
	Game.match_time = rules.teleport_opening_window + 10.0
	ts.drone_packs_spawned = 1
	_check(not ts.teleport_available(), "closed after the opening until the second drone pack")
	ts.drone_packs_spawned = 2
	_check(ts.teleport_available(), "open for good once the second pack has spawned")
	_check(ts.teleport_destinations(Game.TEAM_BLUE).is_empty(), "by default towers aren't destinations: no beacon, no teleport")
	var at_home: Vector3 = me.global_position
	_teleport(me, me.spawn_point)
	await _frames()
	_check(ts.why_cannot_teleport(me).contains("beacon"), "the fountain says to plant a beacon (%s)" % ts.why_cannot_teleport(me))
	_teleport(me, at_home)
	await _frames()
	# The channel itself is the same for every destination: test it on towers.
	rules.teleport_to_towers = true
	rules.teleport_to_ruins = true
	var dests: Array = ts.teleport_destinations(Game.TEAM_BLUE)
	_check(dests.size() >= 3, "with towers on: a destination per lane (%d destinations)" % dests.size())
	_teleport(me, me.spawn_point + Vector3(8, 0, -8))
	await _frames()
	_check(ts.start_teleport(me, dests[1]["pos"]) != "", "can't teleport from outside the fountain")
	_teleport(me, me.spawn_point)
	await _frames()
	var mid_dest: Vector3 = ts.nearest_destination(Game.TEAM_BLUE, Game.lanes[1].point_at(Game.lanes[1].length() * 0.5))["pos"]
	_check(ts.start_teleport(me, mid_dest) == "" and me.is_channeling(), "teleport channel starts from the fountain")
	await _frames()
	var markers := get_tree().root.find_children("*", "TeleportMarker", true, false)
	_check(markers.size() == 1 and Game.flat_dist(markers[0].global_position, mid_dest) < 0.1, "an arrival marker shows where you'll land")
	me.take_damage(5.0, red_champ)
	await _wait(0.6)
	_check(not me.is_channeling() and get_tree().root.find_children("*", "TeleportMarker", true, false).is_empty() and me.at_fountain(), "damage cancels the teleport and the marker fades out")
	ts.start_teleport(me, mid_dest)
	await _wait(rules.teleport_channel + 0.3)
	_check(Game.flat_dist(me.global_position, mid_dest) < 0.5, "you arrive behind your middle tower after the channel")
	# Held ruins are destinations too.
	var blue_ruin = null
	for r in ts.ruins:
		if r.holder == Game.TEAM_BLUE:
			blue_ruin = r
	if blue_ruin == null:
		var r0: TowerRuin = ts.ruins[0]
		if r0.has_tower():
			r0.tower.take_damage(99999.0, me)
			await _frames()
		_teleport(me, r0.global_position + Vector3(1.5, 0, 0))
		me.gold = 5000
		await _frames()
		ts.interact(me)
		await _wait(rules.recapture_channel + 0.3)
		blue_ruin = r0
	var has_ruin: bool = ts.teleport_destinations(Game.TEAM_BLUE).any(func(d): return d["label"] == "Ruin" and Game.flat_dist(d["pos"], blue_ruin.global_position) < 4.0)
	_check(has_ruin, "a ruin your team holds is a teleport destination")
	rules.teleport_to_ruins = false
	_check(not ts.teleport_destinations(Game.TEAM_BLUE).any(func(d): return d["label"] == "Ruin"), "with ruins off, held ruins aren't destinations")
	rules.teleport_to_towers = false

	print("\n== Relay cells")
	var camps: Array = Game.map_info["camps"]
	var power_camp: JungleCamp = null
	var signal_camp: JungleCamp = null
	for c in camps:
		if c.is_major and c.global_position.x - c.global_position.z < 0:
			if c.cell_kind == "power":
				power_camp = c
			elif c.cell_kind == "signal":
				signal_camp = c
	_check(power_camp != null and signal_camp != null, "blue's side has a Power Cell camp and a Signal Cell camp")
	var red_kinds := []
	for c in camps:
		if c.is_major and c.global_position.x - c.global_position.z > 0:
			red_kinds.append(c.cell_kind)
	red_kinds.sort()
	_check(red_kinds == ["power", "signal"], "red's side has one of each too %s" % str(red_kinds))
	_check(is_equal_approx(power_camp.data.respawn_seconds, 180.0), "major camps respawn every 3 minutes")
	if not power_camp.is_alive():
		power_camp._timer = 0.05
		await _wait(0.2)
	for m in power_camp.monsters:
		if is_instance_valid(m) and m.alive:
			m.take_damage(99999.0, me)
	await _frames()
	var blue := Game.TEAM_BLUE
	_check(TeamCells.stored(blue, "power") == 1 and TeamCells.stored(Game.TEAM_RED, "power") == 0, "clearing the camp stores a Power Cell for your team only")
	_check(pool.earned_cell(me, "power"), "you count as the one who earned it")
	var server := DedicatedServer.new()
	var peer := {}
	var props := server._props_state()
	_check(props.ruins[0].size() == 5 and pool.cell_counts(blue) == [1, 0], "objective props carry ruin holder state, and the counts are ready to send")
	_check(server._props_changed(peer, props) and not server._props_changed(peer, server._props_state()), "unchanged objective state is sent once")
	_check(server._props_changed(peer, {"ruins": [], "drop": []}), "last objective removal reaches the client")
	server.free()
	var speed_before := me.current_move_speed()
	_teleport(me, power_camp.global_position)
	await _frames()
	_check(is_equal_approx(me.current_move_speed(), speed_before), "a stored cell doesn't slow you")
	me.start_recall()
	_check(me.is_recalling(), "you can recall with a cell stored")
	me.cancel_recall()
	_check(TeamCells.action_at(me).is_empty() and ts.interact(me) != "" and TeamCells.stored(blue, "power") == 1, "G away from anything a Power Cell works on spends nothing")
	# The store holds two; a third is lost.
	var spoke := []
	var on_stored := func(_t, kind, count, kept): spoke.append([kind, count, kept])
	ts.cell_stored.connect(on_stored)
	ts.store_cell("power", me, me.global_position)
	ts.store_cell("power", me, me.global_position)
	_check(spoke == [["power", 2, true], ["power", 2, false]] and TeamCells.stored(blue, "power") == rules.cell_store_max, "a team stores %d Power Cells and loses the next %s" % [rules.cell_store_max, str(spoke)])
	ts.store_cell("power", null, me.global_position)
	ts.cell_stored.disconnect(on_stored)
	_check(TeamCells.stored(blue, "power") == 2, "a camp nobody cleared gives nobody a cell")
	pool.set_cell_counts(blue, [0, 0])
	# Dying costs nothing, and any teammate can spend it.
	ts.store_cell("power", red_champ, red_champ.global_position)
	var red_mate: Champion = null
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_RED and u != red_champ and u.alive:
			red_mate = u
	red_champ.take_damage(99999.0, me)
	await _frames(3)
	_check(TeamCells.stored(Game.TEAM_RED, "power") == 1, "the cell stays stored when the Voyager who earned it dies")
	var spender: Champion = red_mate if red_mate != null else red_champ
	if not spender.alive:
		spender._respawn()
	_teleport(spender, spender.spawn_point)
	await _frames()
	var red_pool0 := pool.available(Game.TEAM_RED)
	spender.cancel_recall()
	_check(ts.interact(spender) == "" and pool.available(Game.TEAM_RED) - red_pool0 == rules.cell_cash_pool, "a teammate cashes it in at the fountain for %d pool gold" % rules.cell_cash_pool)
	_check(TeamCells.stored(Game.TEAM_RED, "power") == 0, "the cell is used up")
	if not red_champ.alive:
		red_champ._respawn()
	await _frames()
	# Power Cell on an empty ruin: free recapture, flip count goes up.
	var empty_ruin: TowerRuin = null
	for r in ts.ruins:
		if not r.has_tower():
			empty_ruin = r
	if empty_ruin == null:
		var rr: TowerRuin = ts.ruins[0]
		rr.tower.take_damage(99999.0, red_champ)
		await _frames()
		empty_ruin = rr
	ts.store_cell("power", me, me.global_position)
	_teleport(me, empty_ruin.global_position + Vector3.RIGHT * (me.radius + (rules.recapture_range + rules.cell_use_range) * 0.5))
	me.beam_channel_left = 1.0
	_check(ts.interact(me) != "" and not me.is_channeling() and TeamCells.stored(blue, "power") == 1, "a beam channel blocks Power Cell recapture")
	me.beam_channel_left = 0.0
	var flips0 := empty_ruin.flips
	var strength := empty_ruin.next_strength()
	var gold0 := me.gold
	var pool0 := pool.available(Game.TEAM_BLUE)
	var regular_data := me.data
	me.data = load("res://data/truss.tres")
	_check(ts.interact(me) == "" and is_equal_approx(me.channel_time, 4.0), "a Power Cell gives Truss the usual free four-second recapture")
	me.data = regular_data
	me.cancel_recall()
	_check(TeamCells.stored(blue, "power") == 1, "a cancelled rebuild keeps the cell")
	ts.interact(me)
	await _wait(rules.recapture_channel + 0.3)
	_check(TeamCells.stored(blue, "power") == 0, "the finished rebuild spends it")
	_check(empty_ruin.holder == Game.TEAM_BLUE and empty_ruin.flips == flips0 + 1 and me.gold == gold0 and pool.available(Game.TEAM_BLUE) == pool0, "free recapture at the current tier, flip count up, no gold spent")
	_check(is_equal_approx(empty_ruin.tower.max_hp, 2500.0 * strength), "at that flip's strength (%.0f%%)" % (strength * 100.0))
	# Power Cell on an allied tower: overload.
	var mid_outer: Tower = Game.lanes[1].structures[Game.TEAM_BLUE][0]
	ts.store_cell("power", me, me.global_position)
	ts.store_cell("power", me, me.global_position)
	_teleport(me, mid_outer.global_position + Vector3(2, 0, 0))
	await _frames()
	var dmg0 := mid_outer.attack_damage
	var rng0 := mid_outer.attack_range
	_check(ts.interact(me) == "" and mid_outer.overload_time > 0.0 and TeamCells.stored(blue, "power") == 1, "G next to an allied tower overloads it")
	ts.store_cell("signal", me, me.global_position)
	_check(ts.interact(me) == "" and not me.is_channeling() and pool.cell_counts(blue) == [1, 1], "a double press spends one cell, not the Signal Cell too")
	await _wait(rules.cell_use_pause + 0.1)
	_check(ts.interact(me) == "" and me.is_channeling(), "after the pause G plants the Signal Cell")
	me.cancel_recall()
	pool.set_cell_counts(blue, [2, 0])
	_teleport(me, me.spawn_point)
	await _frames()
	me.cancel_recall()
	ts.interact(me)
	ts.interact(me)
	_check(TeamCells.stored(blue, "power") == 1, "a double press in the fountain cashes one Power Cell")
	pool.set_cell_counts(blue, [0, 0])
	# A bot's channel never spends a cell a teammate earned.
	var missed := []
	var on_missed := func(who, kind): missed.append([who, kind])
	ts.cell_missed.connect(on_missed)
	ts.store_cell("signal", spender, me.global_position)
	ts._finish_plant(me, true)
	_check(TeamCells.stored(blue, "signal") == 0 and TeamCells.stored(Game.TEAM_RED, "signal") == 1 and missed == [[me, "signal"]], "a plant with no cell left tells its player")
	pool.set_cell_counts(Game.TEAM_RED, [0, 0])
	pool.cells[blue]["signal"] = [spender]
	pool.cells[blue]["power"] = [spender]
	ts._finish_plant(me, true)
	_check(pool.cell_counts(blue) == [1, 1] and ts.team_beacons(blue).is_empty() and not pool.spend_cell(me, "power", true), "a bot's use leaves cells a teammate earned")
	_check(pool.spend_cell(me, "power"), "a player may spend them")
	ts.cell_missed.disconnect(on_missed)
	pool.set_cell_counts(blue, [0, 0])
	await _wait(rules.cell_use_pause + 0.1)
	_check(is_equal_approx(mid_outer.attack_damage, dmg0 * 1.5) and is_equal_approx(mid_outer.attack_range, rng0 * 1.5) and mid_outer.overload_time > rules.overload_seconds - 10.0, "the tower is overloaded: +50%% damage and range for %d s" % int(rules.overload_seconds))
	_check((DedicatedServer._flags_of(mid_outer) & DedicatedServer.FLAG_UNIT_MODE) != 0, "the online snapshot marks an overloaded tower")
	mid_outer.overload_time = 0.05
	await _wait(0.2)
	_check(is_equal_approx(mid_outer.attack_damage, dmg0) and is_equal_approx(mid_outer.attack_range, rng0), "the overload wears off")
	# Signal Cell: plant a beacon, which is a teleport destination.
	var plant_at := Vector3(-10, 0, 10)
	ts.store_cell("signal", me, plant_at)
	_teleport(me, plant_at + Vector3(1, 0, 0))
	await _frames()
	_check(ts.interact(me) == "" and me.is_channeling(), "G with a Signal Cell starts planting it")
	await _wait(rules.plant_channel + 0.3)
	var beacons: Array = ts.team_beacons(Game.TEAM_BLUE)
	_check(beacons.size() == 1 and beacons[0].sight_radius >= 15.0, "a beacon stands and reveals a wide area")
	_check(ts.teleport_destinations(Game.TEAM_BLUE).any(func(d): return d["label"] == "Beacon"), "the beacon is a base-teleport destination")
	_check(beacons[0] in Game.enemies_of(Game.TEAM_RED), "enemies can attack the beacon")
	_teleport(me, me.spawn_point)
	var beacon_dest: Dictionary = ts.teleport_destinations(me.team).filter(func(d): return d.label == "Beacon")[0]
	_check(ts.start_teleport(me, beacon_dest.pos) == "", "teleport starts while its beacon is alive")
	beacons[0].life = 0.05
	await _wait(0.2)
	_check(ts.beacons.is_empty() and not me.is_channeling() and me.at_fountain(), "expiring beacon leaves the registry and cancels its teleport immediately")
	# Two teammates can't both spend the last cell.
	ts.store_cell("signal", me, plant_at)
	_teleport(me, plant_at)
	await _frames()
	_check(ts.interact(me) == "" and me.is_channeling(), "planting starts with one cell left")
	pool.set_cell_counts(blue, [0, 0])
	await _wait(rules.plant_channel + 0.3)
	_check(ts.beacons.is_empty(), "no beacon if a teammate spent the cell first")
