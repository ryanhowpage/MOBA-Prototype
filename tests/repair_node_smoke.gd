extends Node
## Headless test for Relay Prime's Repair Nodes (entities/repair_node.gd) and
## the loops round them: four nodes mirrored, each reachable through a path
## from the river and from mid, dark until 3:00, a pickup heals 15% of max
## health and mana and relights 90 s later, full-health Voyagers don't use it
## up, and the river brush strips hide the mid crossing's river mouths.
##   godot --headless --path . res://tests/repair_node_smoke.tscn

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var nodes: Array = Game.map_info.get("repair_nodes", [])
	check(nodes.size() == 6, "six Repair Nodes")
	var spots := {}
	for n in nodes:
		var p := Vector2(n.global_position.x, n.global_position.z)
		spots[Vector2(snappedf(absf(p.x), 0.1), snappedf(absf(p.y), 0.1))] = true
		check(Game.walls.block_at(p) == -1, "node at %s is on open floor" % p)
	# The loop in blue's west quadrant (the layout's own copy): walk the ring
	# from the node to each entrance, then out through it.
	var c := Vector2(-20.5, 1.75)
	var src := Vector2(-19.44, 6.02)
	var exits := {"mid lane": Vector2(-13.6, 8.4), "river": Vector2(-13.0, -7.0),
		"west jungle": Vector2(-31.2, 1.0), "south jungle": Vector2(-24.9, 10.8)}
	for name in exits:
		var out: Vector2 = exits[name]
		var gate := c + (out - c).normalized() * 4.4
		var a0 := (src - c).angle()
		var a1 := (gate - c).angle()
		var da := wrapf(a1 - a0, -PI, PI)
		var prev := src
		var ok := true
		for k in range(1, 9):
			var q := c + Vector2.from_angle(a0 + da * k / 8.0) * 4.4
			ok = ok and not Game.walls.crosses(prev, q, 0.6)
			prev = q
		ok = ok and not Game.walls.crosses(prev, out, 0.6)
		check(ok, "walk from the Repair Node out to the " + name)
	check(spots.size() == 3, "nodes are mirror images")
	for p in [Vector3(29.5, 0, 48.5), Vector3(-29.5, 0, -48.5)]:
		check(nodes.any(func(n: RepairNode) -> bool: return Game.flat_dist(n.global_position, p) < 0.1), "a node in the pocket at %s" % p)
	var n: RepairNode = nodes[0]
	var me: Champion = Game.player
	Game.match_time = 10.0
	check(not n.is_ready(), "dark before 3:00")
	me.global_position = n.global_position
	me.hp = me.max_hp * 0.5
	var hp_before := me.hp
	n._process(0.1)
	check(is_equal_approx(me.hp, hp_before), "no heal while dark")
	Game.match_time = 180.0
	check(n.is_ready(), "lit at 3:00")
	me.hp = me.max_hp
	me.mana = me.max_mana
	n._process(0.1)
	check(n.is_ready(), "full health and mana does not use it up")
	var shark := Champion.new()
	shark.apply_data(load("res://data/sharkbite.tres"), me.team)
	Game.world.add_child(shark)
	shark.global_position = n.global_position
	shark.hp = shark.max_hp
	n._process(0.1)
	check(n.is_ready() and shark.mana == 0.0, "a full-health Sharkbite with an empty Shark Bar leaves the node ready")
	shark.free()
	me.hp = me.max_hp * 0.5
	me.mana = me.max_mana * 0.5
	n._process(0.1)
	check(is_equal_approx(me.hp, me.max_hp * 0.65), "heals 15% max health")
	check(me.max_mana <= 0.0 or is_equal_approx(me.mana, me.max_mana * 0.65), "restores 15% max mana")
	check(not n.is_ready() and is_equal_approx(n.ready_at, 270.0), "relights 90 s later")
	# Brush strips across the river at the mid crossing, both sides.
	var sb := SightBlockers.current()
	for p in [Vector2(-5.74, -2.74), Vector2(-2.74, -5.74), Vector2(5.74, 2.74), Vector2(2.74, 5.74)]:
		check(sb.cloud_at(p) != -1, "river brush at %s" % p)
	# Each strip is one cloud across the whole river, so two Voyagers in it see
	# each other even on opposite sides of the river line.
	check(sb.cloud_at(Vector2(-5.74, -2.74)) == sb.cloud_at(Vector2(-2.74, -5.74)), "top-left strip is one cloud")
	check(sb.cloud_at(Vector2(5.74, 2.74)) == sb.cloud_at(Vector2(2.74, 5.74)), "bottom-right strip is one cloud")
	check(sb.cloud_at(Vector2(-5.74, -2.74)) != sb.cloud_at(Vector2(5.74, 2.74)), "the two strips are separate clouds")
	# Untargetable or in stasis (long jumps): no pickup.
	Game.match_time = 400.0
	me.hp = me.max_hp * 0.5
	me.targetable = false
	n._process(0.1)
	check(n.is_ready() and is_equal_approx(me.hp, me.max_hp * 0.5), "untargetable Voyager can't take it")
	me.targetable = true
	# Fog-honest: a team only learns the relight time while it sees the node.
	var foe_team := 1 - me.team
	Game.vision.rebuild()
	var seen_before: float = n.known_for(foe_team)
	n.take(me)
	var sees: bool = Game.vision.point_seen(foe_team, Vector2(n.global_position.x, n.global_position.z))
	check(sees or is_equal_approx(n.known_for(foe_team), seen_before), "an unseen pickup doesn't tell the other team (sees=%s)" % sees)
	check(is_equal_approx(n.known_for(me.team), n.ready_at), "the taker's team knows the relight time")
	check(is_equal_approx(n.known_for(-1), n.ready_at), "spectators see the true time")
	var server := DedicatedServer.new()
	var watcher := server._props_for_watcher({}, server._props_state())
	var client := ClientWorld.new()
	var idx := nodes.find(n)
	var sides: Array = watcher.repair_by_team
	check(sides[foe_team][idx] == n.known_for(foe_team), "watcher receives the opposing team's observed time")
	client._sync_repair_nodes(watcher.repair, sides)
	check(n.known_for(foe_team) == sides[foe_team][idx] and n.known_for(-1) == n.ready_at, "team view and omniscient view select separate clocks")
	client._sync_repair_nodes(watcher.repair)
	check(n.watcher_ready_at.is_empty(), "older replays keep their original single clock")
	client.free()
	server.free()
	print("ALL PASSED" if failures == 0 else "FAILED: %d" % failures)
	get_tree().quit(1 if failures else 0)
