extends "res://tests/team_systems_smoke.gd"


func _total_xp(champ) -> float:
	var total: float = champ.xp
	for lvl in range(1, champ.level):
		total += LevelingRules.get_rules().xp_for_level(lvl)
	return total


## Every propeller of `unit`'s model turns its blades while it flies, winds up
## and slams: `count` rotors, each carrying a drawn mesh.
func _propellers(unit: Node, count: int, what: String) -> void:
	var rig: NpcModels.Rig = null
	for ch in unit.get_children():
		if ch is NpcModels.Rig:
			rig = ch
	_check(rig != null and rig.is_processing(), "%s has a running model" % what)
	if rig == null:
		return
	var rotors := rig._anims.filter(func(a): return a[1] == "spin").map(func(a): return a[0])
	_check(rotors.size() == count, "%s has %d propellers (%d)" % [what, count, rotors.size()])
	var pose := MonsterAnim.of(unit)
	for move in ["flying", "winding up", "slamming"]:
		if move != "flying" and pose == null:
			continue
		var turning := 0
		for rotor in rotors:
			var blades: Array = rotor.get_children().filter(func(n): return n is MeshInstance3D and n.mesh != null)
			if blades.is_empty():
				continue
			var body: Node3D = rotor.get_parent()
			var before: Vector3 = body.global_basis.inverse() * blades[0].global_basis.x
			rig._process(0.05)
			if pose != null:
				pose._pose(1.0 if move == "slamming" else 0.0, 1.0 if move == "winding up" else 0.0, 0.0)
			var after: Vector3 = body.global_basis.inverse() * blades[0].global_basis.x
			if before.angle_to(after) > 0.1:
				turning += 1
		_check(turning == count, "%s: every propeller spins while %s (%d of %d)" % [what, move, turning, count])


func _run() -> void:
	# The pits are out of the camera's view here, where models rest.
	Offstage.enabled = false
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	var me: Champion = Game.player
	_check(Game.map_info.pits.hauler == true and ts.hauler_unlocked == false, "the river map has a Salvage Hauler, locked at the start")
	var markers := Minimap.pit_markers(Game.map_info.pits)
	_check(markers.size() == 2 and markers.get(Game.map_info.pits.salvage) == Game.map_info.layout.pit_radius and markers.get(Game.map_info.pits.relay) == Game.map_info.layout.pit_radius, "minimap marks only the drone and Leviathan pits (no separate Hauler pit)")
	var foe = ts._team_champions(1 - me.team)[0]
	Game.match_time = 780.0
	var brood := Minion.new()
	brood.configure("melee", me.team)
	brood.druid_spawn_owner = me
	Game.world.add_child(brood)
	var initial_objectives := me.stats.objectives
	for pack in 2:
		ts._spawn_drones()
		for drone in ts.drones:
			var was_final: bool = drone.is_last
			_propellers(drone, 1, "the last drone" if was_final else "a drone")
			var monsters_before := me.stats.monsters
			drone.take_damage(1e7, brood if was_final else me)
			_check(me.stats.monsters == monsters_before + 1, "drone finisher receives monster credit")
		_check(me.stats.objectives == initial_objectives + pack + 1, "only the final drone grants its finisher objective credit")
		if pack == 0:
			_check(not ts.hauler_unlocked, "first pack cannot unlock the Hauler")
		ts.drop.queue_free()
		ts.drop = null
	_check(ts.hauler_unlocked and ts.hauler == null, "second final blow unlocks the Hauler without spawning it yet")
	ts.drone_timer = 0.05
	var packs_before := ts.drone_packs_spawned
	Game.match_time = 840
	ts._process(0.1)
	var ship := ts.hauler
	_check(is_instance_valid(ship) and ts.drones_alive() == 0 and ts.drone_packs_spawned == packs_before, "the next drone slot spawns the Hauler instead of a drone pack")
	_propellers(ship, 4, "the Hauler")
	_check(ship.home == Game.map_info.pits.salvage and ship.global_position == Game.map_info.pits.salvage, "the Hauler docks at the drone pack's pit")
	_check(ts.drone_timer < 0.0 and ObjectiveTimers.known(me.team).filter(func(e): return e["kind"] in ["drones", "hauler"]).is_empty(), "no drone or Hauler timer while the Hauler is up")
	_check(ship.max_hp == 6300 and ship.armor == 40 and ship.energy_resist == 40, "spawn scales by full minutes after 12:00")
	_teleport(me, ship.home + Vector3(2, 0, 0))
	_teleport(foe, ship.home + Vector3(-4, 0, 0))
	Game.vision.rebuild()
	var hidden: Vector3 = foe.spawn_point
	_check(Game.can_see(me.team, ship) and not Game.vision.point_seen(me.team, Vector2(hidden.x, hidden.z)), "visible Hauler with hidden slam target")
	var server := DedicatedServer.new()
	for kind in ["npc_move", "npc_impact"]:
		server._new_fx_events.append(FxDirector.describe(kind, ship, hidden, {"mv": "hauler_slam", "dur": SalvageHauler.WINDUP, "r": SalvageHauler.SLAM_RADIUS}))
		var events := server._collect_effects()
		_check(server._effects_for(1, me.team, events).is_empty() and server._effects_for(2, -1, events).size() == 1, "hidden slam %s reaches spectators only" % kind)
	server.free()
	ship.take_damage(100, me)
	ship.take_damage(10, foe)
	var before := me.hp
	var foe_hp: float = foe.hp
	Game.match_time += 4
	ship._think(0)
	_check(ship.slam_at != null and ship.is_winding_up() and me.hp == before, "the slam winds up on the highest contributor before it lands")
	Game.match_time += SalvageHauler.WINDUP
	ship._think(0)
	_check(me.hp < before and foe.hp == foe_hp and ship.slam_at == null, "slam hits the highest contributor within the three-meter area")
	Game.match_time += 10
	ship._think(0)
	_check(ship.hp == ship.max_hp and ship.hits.is_empty(), "ten seconds without damage resets the Hauler")
	var allies := ts._team_champions(me.team)
	var gold := allies.map(func(c): return c.gold)
	var xp := allies.map(_total_xp)
	brood.druid_spawn_owner = null
	brood.druid_claim_owner = me
	var previous_monsters := me.stats.monsters
	ship.take_damage(1e7, brood)
	_check(me.stats.objectives == initial_objectives + 3 and me.stats.monsters == previous_monsters + 1, "Commandeered minion credits its owner for the Hauler")
	brood.queue_free()
	for i in allies.size():
		_check(allies[i].gold == gold[i] + 150, "each allied Voyager receives 150 gold")
		_check(_total_xp(allies[i]) == xp[i] + 300, "each allied Voyager receives 300 XP")
	var escort := ts.allied_hauler
	_propellers(escort, 4, "a captured Hauler")
	_check(escort.lane.name == "Middle" and escort.global_position == Game.map_info[me.team].fountain, "lane tie sends the Hauler mid from fountain")
	_check(escort.max_hp == 4725 and escort.armor == 30 and escort.energy_resist == 30 and escort.attack_damage == 67.5, "allied ship has 75 percent stats")
	var top = Game.lanes[0]
	for lane in Game.lanes:
		if lane != top:
			lane.structures[foe.team][0].alive = false
	_check(ts.hauler_lane(me.team) == top, "a side lane with more enemy towers takes priority")
	for lane in Game.lanes:
		for structure in lane.structures[foe.team]:
			if structure is Tower:
				structure.alive = structure == lane.structures[foe.team][1]
	_check(ts.hauler_lane(me.team).name == "Middle", "one original enemy tower per lane breaks the tie toward Middle")
	var blue_outer: Tower = top.structures[me.team][0]
	blue_outer.take_damage(1e7, foe)
	var ruin: TowerRuin = ts.ruins.back()
	foe.gold += ruin.next_cost()
	var original_towers: int = SpectatorScoreboard._totals()[2][foe.team]
	foe.global_position = ruin.global_position
	ruin._finish_recapture(foe)
	_check(SpectatorScoreboard._totals()[2][foe.team] == original_towers, "spectator tower total excludes recaptured ruins")
	_check(ts.hauler_lane(me.team) == top, "a rebuilt Red tower on a Blue ruin plus one original Red tower sends the Hauler Top")
	var plan := BotTeamPlan.new()
	plan.team = foe.team
	var middle_outer: Tower = escort.lane.structures[foe.team][0]
	middle_outer.alive = true
	Game.vision.rebuild()
	plan._pick_objective(BotTuning.get_rules())
	_check(not Game.can_see(foe.team, escort) and plan.objective == "hauler_defend" and plan.pos == middle_outer.global_position, "defenders rally to their outer tower while the Hauler is hidden")
	escort.global_position = middle_outer.global_position + Vector3.RIGHT
	Game.vision.rebuild()
	plan._pick_objective(BotTuning.get_rules())
	_check(Game.can_see(foe.team, escort) and plan.pos == escort.global_position, "defenders track the Hauler when it enters sight")
	var dummy := Unit.new()
	dummy.team = foe.team
	dummy.max_hp = 1000
	dummy.armor = 0
	Game.world.add_child(dummy)
	dummy.global_position = Vector3.ZERO
	dummy.hp = 1000
	escort._release_attack(dummy)
	var normal := 1000 - dummy.hp
	dummy.hp = 1000
	dummy.is_structure = true
	escort._release_attack(dummy)
	_check(is_equal_approx(1000 - dummy.hp, normal * 2) and normal > 0, "structure slams deal double damage")
	dummy.queue_free()
	var enemies := ts._team_champions(foe.team)
	var coins := enemies.map(func(c): return c.gold)
	escort.take_damage(1e7, foe)
	var paid := 0
	for i in enemies.size():
		paid += enemies[i].gold - coins[i]
	_check(paid == 100, "enemy team splits exactly 100 gold")
	_check(absf(ts.drone_timer - ts.rules.drones_respawn) < 0.01, "the next Hauler takes the next drone slot on the drone respawn timer")
	var timers := ObjectiveTimers.known(me.team)
	_check(timers.any(func(e): return e["kind"] == "hauler") and not timers.any(func(e): return e["kind"] == "drones"), "the objective timer shows the Hauler, not drones")
	_check(TeamSystems.soon_notice("hauler", 30, 2).begins_with("The Salvage Hauler docks"), "the warning names the Hauler")
	ts.drone_timer = 0.05
	ts._process(0.1)
	_check(is_instance_valid(ts.hauler) and ts.drones_alive() == 0 and ts.hauler_spawns == 2, "the Hauler keeps replacing drone packs")
	ts.hauler.take_damage(1e7, me)
	Game.match_time += 120
	ts._tick_hauler()
	_check(ts.allied_hauler == null, "allied ship expires after two minutes")
