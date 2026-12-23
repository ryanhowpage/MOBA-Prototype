extends Node3D
## Stoker: Coal, all four abilities, all eight talents, death and stuns in the
## middle of each, what clients are sent and what bots do.

const STEP := 1.0 / 60.0

var failures := 0
var s: Champion
var foe: Champion
var ally: Champion
var kit: StokerKit


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 60)
	u.global_position = at
	u.set_physics_process(false)
	u.set_process(false)
	return u


func minion(kind: String, at: Vector3, hp := 10.0) -> Minion:
	var m := Minion.new()
	m.configure(kind, Game.TEAM_RED)
	add_child(m)
	m.global_position = at
	m.set_process(false)
	m.set_physics_process(false)
	m.max_hp = maxf(m.max_hp, hp)
	m.hp = hp
	return m


func beds() -> Array:
	return KitZone.active.filter(func(z): return not z.is_queued_for_deletion())


func run(seconds: float, who := [s]) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in who:
			u._simulate(STEP)
		for z in KitZone.active.duplicate():
			z._process(STEP)
		t += STEP


func rank_up(who: Champion, r := 2) -> void:
	who.level = 18
	for k in who.ability_order:
		who.ranks[k] = r
		who._refresh_ability(k)
	who.recalculate_stats()


## Everything ready, nobody hurt, foe one step in front of him.
func fresh(talents := {}) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for u in [s, foe, ally]:
		if not u in Game.units:
			Game.register(u)
		u.alive = true
		u.cleanse(0.0)
		u.stop()
		u.cancel_attack()
		u._attack_cooldown = 0.0
		u.max_hp = 5000.0
		u.hp = 5000.0
		u.armor = 0.0
		u.energy_resist = 0.0
		u.shield = 0.0
		u.targetable = true
		u._hastes.clear()
		u.haste_time = 0.0
		u.timed_stats.clear()
	s.global_position = Vector3.ZERO
	foe.global_position = Vector3(1.5, 0, 0)
	ally.global_position = Vector3(-6, 0, 0)
	s.talent_picks = talents
	for k in s.ability_order:
		s._refresh_ability(k)
		s.cooldowns[k] = 0.0
	s.mana = s.max_mana
	kit.died(null)
	kit.on_coals = false
	kit._scorched.clear()
	kit.coal = 0


## One attack on `t`, all the way to the hit. Returns the health it cost.
func attack(t) -> float:
	var before: float = t.hp
	s._attack_cooldown = 0.0
	s.order_attack(t)
	for i in 180:
		var was: float = s._attack_cooldown
		run(STEP)
		if not s.is_winding_up() and was > 0.0:
			break
	s.stop()
	return before - t.hp


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	s = voyager("stoker", Game.TEAM_BLUE, Vector3.ZERO)
	foe = voyager("glass", Game.TEAM_RED, Vector3(1.5, 0, 0))
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-6, 0, 0))
	kit = s.kit
	check(kit != null, "Stoker has his kit")
	rank_up(s)
	test_shovel_load()
	test_coal()
	test_coals()
	test_steam()
	test_pile()
	test_talents()
	test_interrupts()
	test_texts()
	test_online()
	test_bot()
	print("Stoker smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_shovel_load() -> void:
	fresh()
	var plain := attack(foe)
	check(is_equal_approx(plain, s.attack_damage), "a plain attack is only an attack (%.1f)" % plain)
	var beside := voyager("glass", Game.TEAM_RED, Vector3(1.0, 0, 1.4))
	var behind := voyager("glass", Game.TEAM_RED, Vector3(-1.5, 0, 0))
	for u in [beside, behind]:
		u.energy_resist = 0.0
	fresh()
	s._attack_cooldown = 3.0
	check(s.cast("Q", foe.global_position) and s._attack_cooldown == 0.0, "Shovel Load makes the attack come out at once")
	var a: AbilityData = s.abilities["Q"]
	var load_ := a.damage + a.ap_ratio * s.ability_power
	check(is_equal_approx(a.damage, 40.0), "rank 2 is 40 damage")
	var beside_hp := beside.hp
	var behind_hp := behind.hp
	var dealt := attack(foe)
	check(is_equal_approx(dealt, s.attack_damage + load_), "it adds its energy damage to the attack (%.1f)" % dealt)
	check(is_equal_approx(beside_hp - beside.hp, load_), "everyone in the arc takes it (%.1f)" % (beside_hp - beside.hp))
	check(is_equal_approx(behind_hp, behind.hp), "nobody behind him does")
	check(is_equal_approx(attack(foe), s.attack_damage), "one cast is one swing")
	fresh()
	s.cast("Q", foe.global_position)
	run(5.1)
	check(not kit.hot() and is_equal_approx(s.attack_range, 1.6), "it goes cold after 5 s")
	beside.free()
	behind.free()


func test_coal() -> void:
	fresh()
	for row in [["melee", 1], ["caster", 1], ["cannon", 3]]:
		var m := minion(row[0], Vector3(1.4, 0, 0))
		kit.coal = 0
		attack(m)
		check(not m.alive and kit.coal == 0, "a plain last hit gives no Coal (%s)" % row[0])
		m = minion(row[0], Vector3(1.4, 0, 0))
		s.cooldowns["Q"] = 0.0
		s.cast("Q", m.global_position)
		attack(m)
		check(not m.alive and kit.coal == row[1], "a %s killed by Shovel Load gives %d Coal (%d)" % [row[0], row[1], kit.coal])
	kit.coal = 0
	var a := minion("melee", Vector3(1.4, 0, 0))
	var b := minion("melee", Vector3(1.4, 0, 1.0), 20.0)
	s.cooldowns["Q"] = 0.0
	s.cast("Q", a.global_position)
	attack(a)
	check(not b.alive and kit.coal == 2, "one swing that kills two gives 2 Coal (%d)" % kit.coal)
	fresh()
	kit.coal = 50
	s.cast("Q", foe.global_position)
	check(is_equal_approx(attack(foe), s.attack_damage + 40.0 + 60.0), "50 Coal add 60 damage")
	var wall := minion("cannon", Vector3(1.4, 0, 0), 5000.0)
	wall.is_structure = true
	check(is_equal_approx(kit.load_damage(foe) - kit.load_damage(wall), 30.0), "Coal counts half against structures")
	wall.free()
	fresh()
	s.cast("Q", foe.global_position)
	foe.hp = 20.0
	attack(foe)
	check(not foe.alive and kit.coal == 4, "a Voyager killed by Shovel Load gives 4 Coal (%d)" % kit.coal)
	fresh()
	s.cast("Q", foe.global_position)
	attack(foe)
	foe.take_damage(99999.0, ally)
	check(not foe.alive and kit.coal == 4, "so does an assist right after a Shovel Load (%d)" % kit.coal)
	fresh()
	s.cast("Q", foe.global_position)
	attack(foe)
	Game.match_time += 11.0
	kit.takedown(foe)
	check(kit.coal == 0, "an old Shovel Load doesn't count")
	kit.coal = 12
	s.take_damage(99999.0, foe)
	check(not s.alive and kit.coal == 12, "Coal survives his death")


func test_coals() -> void:
	fresh()
	foe.global_position = Vector3(3.0, 0, 0)
	var armor := s.armor
	check(s.cast("W", foe.global_position), "Scatter Coals is cast")
	s.recalculate_stats()
	armor = s.armor
	run(STEP)
	check(is_equal_approx(s.armor - armor, 25.0), "he gets 25 Kinetic Resist on his coals (%.1f)" % (s.armor - armor))
	check(foe.is_slowed() and is_equal_approx(foe.slow_pct, 0.25), "they slow by 25%")
	s.stop()
	run(4.2)
	check(is_equal_approx(5000.0 - foe.hp, 4.0 * 32.0), "and burn for 4 s (%.1f)" % (5000.0 - foe.hp))
	check(beds().is_empty() and is_equal_approx(s.armor, armor), "then they go out, and his resists with them")
	fresh()
	s.cast("W", Vector3(3, 0, 0))
	run(STEP)
	s.global_position = Vector3(-4, 0, 0)
	run(STEP)
	check(not kit.on_coals, "stepping off them ends the resists")
	fresh()
	foe.global_position = Vector3(-2, 0, 0)
	s.cast("W", Vector3(3, 0, 0))
	run(1.0)
	check(is_equal_approx(foe.hp, 5000.0), "nothing burns outside the cone")


func test_steam() -> void:
	fresh()
	s.apply_slow(0.5, 3.0)
	var slowed := s.current_move_speed()
	check(s.cast("E", Vector3(1, 0, 0)), "Full Steam is cast")
	check(s.slow_time <= 0.0 and is_equal_approx(s.current_move_speed(), s.move_speed * 1.3), "it sheds slows and speeds him up by 30%% (%.2f from %.2f)" % [s.current_move_speed(), slowed])
	foe.global_position = Vector3(3.0, 0, 0)
	s.cast("Q", foe.global_position)
	run(STEP)
	check(is_equal_approx(kit.reach(), 3.0) and s.in_attack_range(foe), "the next Shovel Load reaches 3 m")
	check(attack(foe) > s.attack_damage and is_equal_approx(s.global_position.x, 0.0), "and lands from there")
	check(is_equal_approx(kit.reach(), 2.2), "only the next one")
	run(2.6)
	check(is_equal_approx(s.current_move_speed(), s.move_speed), "the speed ends after 2.5 s")


func test_pile() -> void:
	fresh()
	kit.coal = 50
	check(s.cast("R", foe.global_position), "Burn The Pile is cast")
	var want := s.attack_damage + 0.55 * (40.0 + 60.0)
	check(is_equal_approx(attack(foe), want) and is_equal_approx(attack(foe), want), "every attack is a Shovel Load at 55%")
	var before := s.hp
	s.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(is_equal_approx(before - s.hp, 85.0), "he takes 15%% less damage (%.1f)" % (before - s.hp))
	var m := minion("melee", Vector3(1.4, 0, 0))
	attack(m)
	check(kit.coal == 51, "its kills give Coal too")
	s.cooldowns["Q"] = 0.0
	s.cast("Q", foe.global_position)
	check(is_equal_approx(attack(foe), s.attack_damage + 40.0 + 51.0 * 1.2), "a real Shovel Load inside it hits in full")
	s.cooldowns["Q"] = 0.0
	run(8.0)
	check(kit.burning == 0.0 and kit.cold > 0.0 and not s.can_cast("Q"), "then the furnace is cold and Q waits")
	check(is_equal_approx(attack(foe), s.attack_damage) and kit.coal == 51, "attacks are plain again and no Coal is lost")
	run(4.1)
	check(s.can_cast("Q"), "Q is back after 4 s")


func test_talents() -> void:
	fresh({10: 0})
	check(is_equal_approx(kit.reach(), 2.7), "Big Shovel reaches 2.7 m")
	fresh({10: 1})
	var m := minion("melee", Vector3(1.4, 0, 0))
	var mana := s.mana
	s.cast("Q", m.global_position)
	attack(m)
	check(s.mana >= mana - 0.01, "Clean Grate returns the mana of a kill (%.1f of %.1f)" % [s.mana, mana])
	fresh({15: 0})
	check(is_equal_approx(s.abilities["W"].slow_pct, 0.40), "Slag slows by 40%")
	fresh({15: 1})
	s.cast("W", Vector3(3, 0, 0))
	run(5.5)
	check(not beds().is_empty(), "Deep Bed lasts 6 s")
	run(0.7)
	check(beds().is_empty(), "and no longer")
	fresh({20: 0})
	var ten := s.tenacity
	s.cast("E", Vector3(1, 0, 0))
	check(is_equal_approx(s.tenacity - ten, 0.3), "Open Valve gives 30% tenacity")
	run(2.7)
	check(is_equal_approx(s.tenacity, ten), "while it lasts")
	fresh({20: 1})
	s.hp = 1000.0
	s.hp_regen = 0.0
	s.lifesteal = 0.0
	s.cast("Q", foe.global_position)
	attack(foe)
	check(is_equal_approx(s.hp - 1000.0, 6.0), "Banked Heat heals 15%% of Shovel Load's damage (%.2f)" % (s.hp - 1000.0))
	fresh({25: 0})
	s.cast("R", Vector3(1, 0, 0))
	run(10.5)
	check(kit.burning > 0.0, "Second Reserve burns for 11 s")
	fresh({25: 1})
	s.cast("Q", foe.global_position)
	foe.hp = 20.0
	attack(foe)
	check(kit.coal == 8, "White Ash pays 8 Coal for a Voyager (%d)" % kit.coal)


func test_interrupts() -> void:
	for key in ["Q", "W", "E", "R"]:
		fresh()
		s.cast(key, foe.global_position)
		run(0.1)
		s.apply_stun(0.5)
		run(0.6)
		s.cleanse(0.0)
		run(0.1)
		check(s.alive, "a stun during %s leaves him in one piece" % key)
		fresh()
		s.cast(key, foe.global_position)
		run(0.1)
		s.take_damage(99999.0, foe)
		run(0.5)
		check(not s.alive and not kit.hot() and kit.steam == 0.0 and not kit.on_coals and is_equal_approx(s.attack_range, 1.6), "dying during %s ends it" % key)
	fresh()
	s.cast("Q", foe.global_position)
	s._attack_cooldown = 0.0
	s.order_attack(foe)
	foe.alive = false
	run(1.0)
	check(kit.coal == 0, "a target that is gone gives nothing")


func test_texts() -> void:
	fresh()
	for a in s.data.abilities:
		var text := VoyagerKit.text_of(a, 1)
		check(not "{" in text and text.length() > 40, "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(s.data.passive, s)
	check("1.2 damage" in p and "50%" in p, "Coal: " + p)


func test_online() -> void:
	fresh()
	kit.coal = 37
	s.cast("R", foe.global_position)
	s.cast("E", foe.global_position)
	s.cast("W", Vector3(3, 0, 0))
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [s, foe]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(foe.team)))
	kit.burning = 0.0
	kit.cold = 3.0
	var later: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(foe.team)))
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	var far: StokerKit = units[1].kit
	check(far.coal == 37 and far.plate_text() == "37 Coal" and far.counter_text() == "37", "enemies see his Coal")
	check(far.hot() and far.burning > 7.0 and far.steam > 2.0 and units[1].attack_range > 1.6, "and that his shovel is hot")
	var far_beds := beds().filter(func(z): return z.visual_only)
	check(far_beds.size() == 1 and far_beds[0] is StokerKit.CoalBed and far_beds[0].covers(units[1]) and far_beds[0].dir.is_equal_approx(Vector3(1, 0, 0)), "the coals lie the same way on a client")
	client._apply_kits(later)
	units[1].ranks["Q"] = 1
	check(not far.can_use("Q", null) and not far.hot(), "a client knows the furnace is cold")
	client.free()
	server.free()
	for u in units.values():
		u.free()


func test_bot() -> void:
	fresh()
	var ai := BotAI.new()
	ai.champ = s
	s.add_child(ai)
	ai.set_physics_process(false)
	ai.enemy = foe
	check(kit.bot(ai, 1.0) and kit.burning > 0.0, "a bot burns the pile with a Voyager in reach")
	kit.burning = 0.0
	var second := voyager("glass", Game.TEAM_RED, Vector3(0, 0, 2))
	check(kit.bot(ai, 1.0) and not beds().is_empty(), "throws coals under two enemies")
	second.free()
	s.cooldowns["R"] = 50.0
	s.cooldowns["W"] = 50.0
	s.attack_target = foe
	check(kit.bot(ai, 1.0) and kit.loaded > 0.0, "swings at the Voyager it is fighting")
	fresh()
	ai.enemy = null
	foe.global_position = Vector3(40, 0, 0)
	var m := minion("melee", Vector3(1.5, 0, 0), 60.0)
	check(kit.bot(ai, 1.0) and kit.loaded > 0.0 and s.attack_target == m, "and last-hits with the shovel")
	kit.loaded = 0.0
	s.cooldowns["Q"] = 0.0
	s.stop()
	m.hp = 400.0
	check(not kit.bot(ai, 1.0) and kit.loaded == 0.0, "but not at a minion it can't finish")
	m.free()
	ai.free()
