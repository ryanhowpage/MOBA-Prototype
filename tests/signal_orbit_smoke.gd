extends Node
## Headless smoke test for the shared systems behind Ansible, Cadence and Orrery:
##   godot --headless --path . res://tests/signal_orbit_smoke.tscn
## 1. Entangle (abilities/entangle.gd): a hit on either end is split with the
##    other, both are sped up, and it lets go when it ends.
## 2. ComboTracker (abilities/combo_tracker.gd): two different keys from one
##    source inside the window make a combo; the same key twice doesn't.
## 3. SignalHop (abilities/signal_hop.gd): a Carrier chain hits an enemy,
##    hops to an ally and heals it, never touching the same unit twice.
## 4. PlanetOrbiter (abilities/planet_orbiter.gd): planets circle their host,
##    at most four per owner on one host; Align fires them at the nearest
##    enemy; Spin makes them hit what they touch.
## 5. Paired and Broadcast: Linked status both ways, heal echo, broadcast reach.
## 6. Online: the server describes each node as an effect ("tangle", "hop",
##    "planet"), a client builds visual_only copies that deal nothing, and the
##    linked / harmony / broadcasting / orbit_spin statuses ride flags2.
## Prints PASS/FAIL lines and exits with code 1 on any failure.

var _failures := 0
var p = null
var ally = null
var enemy = null


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/ansible.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(8)
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	for u in Game.units:
		if u.is_champion and u != Game.player:
			if u.team == Game.player.team and ally == null:
				ally = u
			elif u.team != Game.player.team and enemy == null:
				enemy = u
	p = Game.player
	_check(p != null and ally != null and enemy != null, "a 2v2 with an ally and an enemy")
	for u in [p, ally, enemy]:
		u.set_process(false)
		u.attack_target = null
	# Keep the bots still: they would walk off mid-test.
	for b in get_tree().get_nodes_in_group("bot_ai"):
		b.set_process(false)
	await _test_entangle()
	_test_combo()
	await _test_hops()
	await _test_planets()
	await _test_paired()
	await _test_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null


func _reset() -> void:
	for u in [p, ally, enemy]:
		if not u.alive:
			u.revive_now()
		u.hp = u.max_hp
		u.shield = 0.0
		u.haste_time = 0.0
	_place(p, Vector3(-6, 0, -30))
	_place(ally, Vector3(-6, 0, -28))
	_place(enemy, Vector3(-2, 0, -30))


func _ability(champ, key: String) -> AbilityData:
	return champ.data.abilities.filter(func(a): return a.key == key)[0].at_rank(1)


# ---------------------------------------------------------------- 1

func _test_entangle() -> void:
	print("\n== Entangle")
	_reset()
	var a := _ability(p, "R")
	AbilityRunner.quantum_pair(p, ally, a)
	await _wait(0.3)
	_check(p.split_with == ally and ally.split_with == p and p.split_time > 0.0, "both ends are entangled")
	_check(p.haste_time > 0.0 and ally.haste_time > 0.0, "both get move speed")
	var hp_p: float = p.hp
	var hp_a: float = ally.hp
	ally.take_damage(200.0, enemy, Unit.DMG_TRUE)
	_check(absf((hp_p - p.hp) - (hp_a - ally.hp)) < 1.0 and hp_p - p.hp > 90.0, "a 200 hit on the ally is split evenly (%d / %d)" % [int(hp_p - p.hp), int(hp_a - ally.hp)])
	hp_p = p.hp
	hp_a = ally.hp
	p.take_damage(100.0, enemy, Unit.DMG_TRUE)
	_check(hp_a - ally.hp > 40.0, "and a hit on Ansible too (%d / %d)" % [int(hp_p - p.hp), int(hp_a - ally.hp)])
	for n in Entangle.on(p):
		n.queue_free()
	await _frames(2)
	hp_a = ally.hp
	p.take_damage(100.0, enemy, Unit.DMG_TRUE)
	_check(ally.hp == hp_a and p.split_time <= 0.0, "it lets go when it ends")


# ---------------------------------------------------------------- 2

func _test_combo() -> void:
	print("\n== ComboTracker")
	ally.remove_meta(ComboTracker.META)
	_check(not ComboTracker.note(p, ally, "Q", 4.0), "one ability is not a combo")
	_check(not ComboTracker.note(p, ally, "Q", 4.0), "the same ability twice is not a combo")
	_check(ComboTracker.note(p, ally, "W", 4.0), "a second, different ability is")
	_check(ComboTracker.pending(p, ally, 4.0).is_empty(), "a combo clears the record")
	_check(not ComboTracker.note(enemy, ally, "W", 4.0), "another source keeps its own record")


# ---------------------------------------------------------------- 3

func _test_hops() -> void:
	print("\n== SignalHop")
	_reset()
	ally.hp = ally.max_hp * 0.5
	_place(ally, enemy.global_position + Vector3(0, 0, 2.5))
	var a := AbilityData.new()
	a.key = "Q"
	a.kind = "bounce_signal"
	a.damage = 80.0
	a.damage_type = "energy"
	a.speed = 20.0
	a.bounces = 3
	a.bounce_range = 5.0
	var hp_e: float = enemy.hp
	var hp_a: float = ally.hp
	var done := []
	AbilityRunner.bounce_hop(p, p.global_position + Vector3(0, 1.2, 0), enemy, a, 80.0, a.bounces, done)
	await _wait(1.5)
	_check(enemy.hp < hp_e, "the signal hits the enemy (%d -> %d)" % [int(hp_e), int(enemy.hp)])
	_check(ally.hp > hp_a, "then hops to the ally and heals it (%d -> %d)" % [int(hp_a), int(ally.hp)])
	var seen := {}
	var dup := false
	for u in done:
		dup = dup or seen.has(u)
		seen[u] = true
	_check(not dup and not done.has(p), "no unit is touched twice, and never the caster (%d touched)" % done.size())


# ---------------------------------------------------------------- 4

func _test_planets() -> void:
	print("\n== PlanetOrbiter")
	_reset()
	for pl in PlanetOrbiter.all.duplicate():
		pl.queue_free()
	await _frames(2)
	PlanetOrbiter.grant(p, ally, 6, 4.0)
	await _frames(3)
	var mine := PlanetOrbiter.planets_on(ally, p)
	_check(mine.size() == PlanetOrbiter.MAX_PER_HOST, "at most %d of one owner's planets on a host (%d)" % [PlanetOrbiter.MAX_PER_HOST, mine.size()])
	var near := true
	for pl in mine:
		near = near and absf(Game.flat_dist(pl.global_position, ally.global_position) - PlanetOrbiter.ORBIT_R) < 0.2
	_check(near, "they circle the host at %.2f m" % PlanetOrbiter.ORBIT_R)
	var a := AbilityData.new()
	a.key = "W"
	a.kind = "planet_align"
	a.damage = 50.0
	a.damage_type = "energy"
	a.radius = 9.0
	a.speed = 20.0
	a.extra_shot_share = 0.4
	await _wait(0.3)
	var hp_e: float = enemy.hp
	var shots := PlanetOrbiter.fire_all(p, a, 50.0)
	await _wait(1.2)
	_check(shots == mine.size() and enemy.hp < hp_e, "Align fires every planet at the enemy (%d shots, %d -> %d)" % [shots, int(hp_e), int(enemy.hp)])
	var lost: float = hp_e - enemy.hp
	_check(lost < 50.0 * (1.0 + 0.4 * (shots - 1)) + 1.0, "extra planets on one target deal the reduced share (%d)" % int(lost))
	# Spin: planets on Ansible herself whirl through an enemy next to her.
	var spin := AbilityData.new()
	spin.key = "E"
	spin.kind = "planet_spin"
	spin.damage = 30.0
	spin.damage_type = "energy"
	spin.duration = 2.0
	spin.move_speed_pct = 0.2
	PlanetOrbiter.grant(p, p, 2, 3.0)
	AbilityRunner.planet_spin(p, spin)
	_place(enemy, p.global_position + Vector3(PlanetOrbiter.ORBIT_R, 0, 0))
	hp_e = enemy.hp
	await _wait(1.0)
	_check(p.orbit_spin_time > 0.0 and enemy.hp < hp_e, "spinning planets hit what they touch (%d -> %d)" % [int(hp_e), int(enemy.hp)])
	p.orbit_spin_time = 0.0
	await _wait(0.2)
	hp_e = enemy.hp
	await _wait(0.8)
	_check(enemy.hp == hp_e, "slow planets don't")


# ---------------------------------------------------------------- 5

func _test_paired() -> void:
	print("\n== Paired and Broadcast")
	_reset()
	p.link_partner = null
	CrewPassives.on_buff(p, ally, null)
	# The units' own _process is off in this test, so tick Paired by hand.
	CrewPassives.tick_paired(p)
	_check(p.link_partner == ally and p.linked_time > 0.0 and ally.linked_time > 0.0, "the buffed ally is Linked (both ends)")
	p.hp = p.max_hp * 0.5
	ally.hp = ally.max_hp * 0.5
	var hp_a: float = ally.hp
	p.heal(100.0, ally)
	_check(absf(ally.hp - hp_a - 25.0) < 2.0, "25%% of a heal Ansible gets echoes to the ally (+%d)" % int(ally.hp - hp_a))
	var s0: float = ally.shield
	p.grant_shield(80.0, 2.0, ally)
	_check(ally.shield >= s0 + 19.0, "and of a shield (+%d)" % int(ally.shield - s0))
	ally.die(enemy)
	CrewPassives.tick_paired(p)
	_check(p.link_partner == null, "the link drops when the ally dies")
	ally.revive_now()
	_reset()
	p.broadcast_time = 3.0
	p.set_meta("broadcast_radius", 10.0)
	_place(ally, p.global_position + Vector3(0, 0, 8))
	_check(CrewPassives.broadcast_allies(p, []).has(ally), "Broadcast reaches an ally 8 m away")
	_place(ally, p.global_position + Vector3(0, 0, 14))
	_check(not CrewPassives.broadcast_allies(p, []).has(ally), "but not 14 m away")
	p.broadcast_time = 0.0


# ---------------------------------------------------------------- 6

func _test_online() -> void:
	print("\n== Online")
	_reset()
	var ids := {}
	var n := 9000
	for u in [p, ally, enemy]:
		n += 1
		u.set_meta("net_id", n)
		ids[n] = u
	var server := DedicatedServer.new()
	var tangle := Entangle.new()
	tangle.caster = p
	tangle.target = ally
	tangle.team = p.team
	tangle.duration = 3.0
	Game.world.add_child(tangle)
	var hop := SignalHop.launch(p, p.global_position + Vector3(0, 1, 0), enemy, null, 6.0)
	var planets := PlanetOrbiter.grant(p, ally, 1, 3.0)
	for node in [tangle, hop, planets[0]]:
		server._new_effects.append(node)
	await _frames(1)
	var fx := server._collect_effects()
	var kinds := {}
	for e in fx:
		kinds[e.fx.get("k", "")] = e.fx
	_check(kinds.has("tangle") and kinds["tangle"].src == ids.keys()[0] and kinds["tangle"].dst == ids.keys()[1], "the server sends the pair as a \"tangle\" effect")
	_check(kinds.has("hop") and kinds["hop"].dst == ids.keys()[2], "a signal hop as a \"hop\" effect")
	_check(kinds.has("planet") and kinds["planet"].dst == ids.keys()[1] and kinds["planet"].src == ids.keys()[0], "a planet as a \"planet\" effect")
	tangle.queue_free()
	hop.queue_free()
	planets[0].queue_free()
	await _frames(2)
	# The client builds visual_only copies from those messages.
	var cw := preload("res://tests/client_world_fixture.gd").new()
	add_child(cw)
	cw._units = ids
	var list := []
	for e in fx:
		list.append(e.fx)
	cw._on_effects(list)
	var built := {}
	for c in cw.get_children():
		if c is Entangle or c is SignalHop or c is PlanetOrbiter:
			built[c.get_class() if c.get_script() == null else c.get_script().get_global_name()] = c
	_check(built.has("Entangle") and built["Entangle"].visual_only and built["Entangle"].target == ally, "the client draws the pair's beam (visual only)")
	_check(built.has("SignalHop") and built["SignalHop"].visual_only and built["SignalHop"].target == enemy, "the client flies the hop (visual only)")
	_check(built.has("PlanetOrbiter") and built["PlanetOrbiter"].visual_only and built["PlanetOrbiter"].host == ally, "the client circles the planet (visual only)")
	# Run the copies in the world: they must not change the simulation.
	var hp_e: float = enemy.hp
	var split_before: float = ally.split_time
	for c in built.values():
		c.reparent(Game.world)
	await _wait(1.0)
	_check(enemy.hp == hp_e and ally.split_time <= split_before, "the client's copies deal no damage and split nothing")
	_check(PlanetOrbiter.planets_of(p).is_empty(), "the client's planets are never fired by Align")
	for c in built.values():
		if is_instance_valid(c):
			c.queue_free()
	cw.free()
	# Statuses in flags2.
	var puppet = enemy
	for id in ["linked", "harmony", "broadcasting", "orbit_spin"]:
		var field: String = StatusFx.FLAGS2[id][1]
		ally.set(field, 2.0)
		var bits := StatusFx.extra_flags2(ally)
		ally.set(field, 0.0)
		StatusFx.apply_extra_flags2(puppet, bits)
		_check(StatusFx.active(puppet).has(id), "%s rides flags2 to a puppet" % id)
		StatusFx.apply_extra_flags2(puppet, 0)
	server.free()
