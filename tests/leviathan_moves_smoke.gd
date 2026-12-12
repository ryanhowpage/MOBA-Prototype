extends "res://tests/team_systems_smoke.gd"
## Headless test for the Relay Leviathan's moveset and the Salvage Haulers'
## telegraphed slam:
##   godot --headless --path . res://tests/leviathan_moves_smoke.tscn
## Checks Wing Gust (cone wind-up, damage and knockback only inside the cone),
## Abyssal Dive (once below half health, can't be hit while under, bursts up
## under the farthest fighter with damage and a knockup), Enrage (faster
## attacks in the fight's last seconds), that every move sends "npc_move"
## and "npc_impact" events online, and that both models carry their
## animators (LeviathanAnim, HaulerAnim) and a captured Hauler's slam sends
## its impact event.


func _run() -> void:
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	var rules: TeamRules = Game.rules
	var me: Champion = Game.player
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team != me.team)
	var foe: Champion = foes[0]
	var other: Champion = foes[1]
	_check("npc_move" in FxDirector.KINDS and "npc_impact" in FxDirector.KINDS, "move events are drawn offline and sent online")

	# Models and animators.
	var lev := NpcModels.relay_beast()
	_check(lev.get_node_or_null("MonsterAnim") is LeviathanAnim and lev.parts.has("wing_l") and lev.parts.has("tail0"), "the Leviathan model carries its LeviathanAnim and posable wings and tail")
	lev.free()
	var puppet := NpcModels.jungle("relay_beast")
	_check(puppet.get_node_or_null("MonsterAnim") is LeviathanAnim, "the online Leviathan puppet animates too")
	puppet.free()
	var drone := NpcModels.jungle("salvage_hauler")
	_check(drone.get_node_or_null("MonsterAnim") is HaulerAnim and drone.parts.has("arm_l"), "the Hauler war drone carries its HaulerAnim and clamp arms")
	drone.free()

	# Open the fight.
	ts.drone_packs_spawned = 2
	Game.match_time = 1080
	ts._tick_relay_gate()
	var beast: RelayBeast = ts.beast
	beast.set_process(false)
	_teleport(me, beast.home + Vector3(2, 0, 0))
	beast.take_damage(1.0, me)
	_check(ts.gate_state == "fight", "the fight starts")
	var seen := []
	var grab := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind.begins_with("npc_") and unit == beast:
			seen.append(FxDirector.describe(kind, unit, pos, info))
	Game.fx.connect(grab)

	# Wing Gust: one Voyager in front, one behind.
	beast.global_position = beast.home
	_teleport(me, beast.home + Vector3(0, 0, 3))
	_teleport(foe, beast.home + Vector3(0, 0, -3))
	_teleport(other, beast.home + Vector3(30, 0, 30))
	var hp_me := me.hp
	var hp_foe := foe.hp
	beast._start_gust(me.global_position)
	_check(beast._move == "gust" and seen.size() > 0 and seen[-1].get("mv") == "gust" and is_equal_approx(float(seen[-1].get("len", 0.0)), rules.beast_gust_range), "Wing Gust winds up with its cone (%s)" % [seen.back() if seen.size() > 0 else {}])
	beast.apply_stun(rules.beast_gust_windup)
	beast._simulate(rules.beast_gust_windup * 0.5)
	_check(me.hp == hp_me, "nothing lands during the wind-up")
	beast._simulate(rules.beast_gust_windup * 0.5)
	_check(beast.telegraph().is_empty(), "stun does not delay impact beyond the cone warning")
	_check(me.hp < hp_me and me.knocked and foe.hp == hp_foe, "the gust hits and knocks back only inside the cone")
	_check(seen[-1].get("e") == "npc_impact" and seen[-1].get("mv") == "gust", "the gust sends its impact")
	_teleport(foe, beast.home + Vector3(0, 0, -2.0))
	_check(not beast.in_gust(foe), "a Voyager right behind the Leviathan is outside the gust cone")
	_teleport(me, beast.home + Vector3(0, 0, 3))
	me.knocked = false

	# Abyssal Dive below half health.
	_teleport(foe, beast.home + Vector3(6, 0, 0))
	beast.take_damage(1.0, foe)
	var shot := Projectile.new()
	shot.setup(me, beast, 100.0, 20.0, Color.WHITE)
	Game.world.add_child(shot)
	shot.global_position = beast.global_position + Vector3(1, 1, 0)
	beast.hp = beast.max_hp * rules.beast_dive_at - 1.0
	beast._slam_left = 99.0
	beast._gust_left = 99.0
	beast._think(0.01)
	_check(beast._move == "dive_sink" and not beast.targetable, "below half health it dives and can't be hit")
	var submerged_hp := beast.hp
	shot._process(0.1)
	_check(beast.hp == submerged_hp and shot.is_queued_for_deletion(), "a basic fired before Dive misses while submerged")
	beast._think(rules.beast_dive_hidden - rules.beast_dive_windup + 0.01)
	_check(beast._move == "dive" and seen[-1].get("mv") == "dive" and is_equal_approx(float(seen[-1].get("x", 0.0)), foe.global_position.x), "the warning ring shows under the farthest fighter")
	var hp_far := foe.hp
	var parity := beast.teleport_parity
	beast._think(rules.beast_dive_windup + 0.01)
	_check(beast.teleport_parity != parity, "it teleports up (online puppets snap to the ring)")
	_check(beast.targetable and foe.hp < hp_far and foe.is_stunned() and Game.flat_dist(beast.global_position, foe.global_position) < 0.5, "it bursts up there with damage and a knockup")
	beast._think(0.01)
	_check(beast._move != "dive_sink", "the dive happens only once")

	# Enrage for the last seconds.
	ts.gate_fight_ends_at = Game.match_time + rules.beast_enrage_last - 1.0
	beast._slam_left = 99.0
	beast._gust_left = 99.0
	beast._start_gust(me.global_position)
	beast._simulate(0.01)
	_check(beast.enraged and is_equal_approx(beast.attack_speed, rules.beast_attack_speed * (1.0 + rules.beast_enrage_attack_speed)), "it enrages for the fight's last %d s" % int(rules.beast_enrage_last))
	Game.fx.disconnect(grab)

	# A captured Hauler's slam sends its impact (its strike plays from it online).
	var ship := AlliedHauler.new()
	ship.configure_ship(me.team, 4000.0)
	ship.set_lane(Game.lanes[0])
	Game.world.add_child(ship)
	var impacts := []
	var grab2 := func(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
		if kind == "npc_impact" and unit == ship:
			impacts.append(info.get("mv"))
	Game.fx.connect(grab2)
	ship._release_attack(foe)
	Game.fx.disconnect(grab2)
	_check(impacts == ["hauler_slam"], "a captured Hauler's slam sends its impact event")
	_check(ship.get_child(ship.get_child_count() - 1).get_node_or_null("MonsterAnim") is HaulerAnim or MonsterAnim.of(ship) is HaulerAnim, "a captured Hauler animates its slam")
	Game.presentation = true
	var world_children := Game.world.get_child_count()
	ship.show_death()
	_check(Game.world.get_child_count() > world_children, "a captured Hauler's death plays its burst and drone collapse")
	ship.queue_free()
