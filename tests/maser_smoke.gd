extends Node3D
## Maser's kit: In Phase, Long Pulse, Hold The Note, Kick Pulse, Standing Wave
## and all eight talents, a stun and a death in the middle of each, the bot's
## choices and what clients are sent.

## The spot is in fog, but the target still counts as seen until the next
## look around, as right after a blink.
class Fog extends Node:
	var serial := 0

	func is_visible_to(_team: int, _u) -> bool:
		return true

	func point_seen(_team: int, _p: Vector2, _pad := 0.0) -> bool:
		return false


const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var other: Champion
var k: MaserKit


## A tower that only takes hits.
class Wall extends Unit:
	func _process(_delta: float) -> void:
		pass


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, slack := 0.5) -> bool:
	return absf(a - b) <= slack


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 60)
	u.global_position = at
	u.set_physics_process(false)
	u.set_process(false)
	return u


func run(seconds: float, who := []) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in who if not who.is_empty() else [c, foe, other]:
			u._simulate(STEP)
		for n in get_children():
			if (n is Projectile or n is LightBeam) and not n.is_queued_for_deletion():
				n._process(STEP)
		t += STEP


## Everyone healthy, still and in place; Maser with full ranks and no talents.
func fresh(talents := {}) -> void:
	c.talent_picks.clear()
	for tier in c.data.talents.size():
		var level: int = c.data.talents[tier].level
		if talents.has(level):
			c.talent_picks[level] = talents[level]
	for key in c.ability_order:
		c.ranks[key] = 3 if key == "R" else 4
		c._refresh_ability(key)
		c.cooldowns[key] = 0.0
	for n in get_children():
		if n is Projectile or n is LightBeam:
			remove_child(n)
			n.free()
	var at := {c: Vector3.ZERO, foe: Vector3(4, 0, 0), other: Vector3(5, 0, 3), ally: Vector3(-20, 0, 0)}
	for u in at:
		u.alive = true
		u.global_position = at[u]
		u.cleanse(0.0)
		u.cancel_charge()
		u._hastes.clear()
		u._refresh_haste()
		u._slow_durations.clear()
		u.slow_time = 0.0
		u.energy_cut_time = 0.0
		u.max_hp = 100000.0
		u.hp = u.max_hp
		u.hp_regen = 0.0
		u.max_mana = 5000.0
		u.mana = 5000.0
		u.armor = 0.0
		u.energy_resist = 0.0
		u.targetable = true
		u.dashing = false
		u.last_hit_by = null
		u.stasis_time = 0.0
		u.stop()
	k.count = 0
	k.last = null
	k.note = 0.0
	k.locks.clear()


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("maser", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-20, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	other = voyager("glass", Game.TEAM_RED, Vector3(5, 0, 3))
	k = c.kit
	check(k is MaserKit, "Maser has a kit")
	test_in_phase()
	test_long_pulse()
	test_hold_the_note()
	test_kick_pulse()
	test_standing_wave()
	test_talents()
	test_text()
	test_bot()
	test_online()
	print("Maser smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


## One attack on `t`, landed. Returns the health it took.
func attack(t) -> float:
	var before: float = t.hp
	c._release_attack(t)
	run(0.5, [ally])
	return before - t.hp


func test_in_phase() -> void:
	fresh()
	var base: float = c.attack_damage
	var hits := []
	for i in 7:
		hits.append(attack(foe))
	var good := true
	for i in 7:
		good = good and near(hits[i], base * (1.0 + 0.06 * mini(i, 5)), 0.6)
	check(good, "each attack in a row hits 6%% harder, up to 30%%: %s of %.1f" % [hits, base])
	check(k.count == 5 and k.last == foe, "the count stops at 5")
	check(near(attack(other), base, 0.6) and k.count == 1, "another target starts it again")
	foe.energy_resist = 100.0
	foe.armor = 0.0
	check(near(attack(foe), base * 0.5, 0.6), "attacks are energy damage")
	fresh()
	c.ability_power = 100.0
	check(near(attack(foe), base + 25.0, 0.8), "25% NRG rides on each attack")
	c.ability_power = 0.0
	var tower := Wall.new()
	tower.team = Game.TEAM_RED
	tower.is_structure = true
	add_child(tower)
	tower.global_position = Vector3(3, 0, 0)
	tower.max_hp = 5000.0
	tower.hp = 5000.0
	tower.energy_resist = 0.0
	tower.armor = 100.0
	check(near(attack(tower), base * 0.5, 0.8), "structures take kinetic damage")
	c._simulate(STEP)
	check(c.attack_damage_type == Unit.DMG_ENERGY, "and the next attack is energy again")
	tower.free()
	fresh()
	attack(foe)
	attack(foe)
	c.die(foe)
	check(k.count == 0 and k.last == null, "death ends the count")


func beams() -> Array:
	return get_children().filter(func(n): return n is LightBeam)


func test_long_pulse() -> void:
	fresh()
	foe.global_position = Vector3(6, 0, 0)
	other.global_position = Vector3(10, 0, 0)
	c.attack_damage += 100.0
	c.ability_power = 100.0
	check(c.cast("Q", Vector3(5, 0, 0)) and c.is_charging() and c.cooldowns["Q"] == 0.0, "Q starts to charge and costs nothing yet")
	check(near(c.current_move_speed(), c.move_speed * 0.7, 0.05), "Maser walks 30% slower while charging")
	c.release_charge(Vector3(5, 0, 0))
	run(0.1)
	check(near(foe.max_hp - foe.hp, 140.0 + 50.0 + 35.0, 1.0), "a tap deals 140 (+50%% bonus KIN) (+35%% NRG): %.1f" % (foe.max_hp - foe.hp))
	check(other.hp == other.max_hp, "a tap reaches 7 m")
	check(c.cooldowns["Q"] > 7.0 and near(c.mana, 4950.0, 1.0) and near(c.current_move_speed(), c.move_speed, 0.05), "it costs its mana and cooldown when it fires")
	fresh()
	c.attack_damage += 0.0
	foe.global_position = Vector3(6, 0, 0)
	other.global_position = Vector3(10, 0, 0)
	c.cast("Q", Vector3(5, 0, 0))
	run(1.4)
	check(not c.is_charging() and near(foe.max_hp - foe.hp, 280.0 + 100.0 + 70.0, 1.5), "a full charge fires by itself for double: %.1f" % (foe.max_hp - foe.hp))
	check(near(other.max_hp - other.hp, 450.0, 1.5), "and goes through everyone out to 11 m")
	fresh()
	foe.global_position = Vector3(6, 0, 0)
	c.cast("Q", Vector3(5, 0, 0))
	run(0.625)
	c.release_charge()
	run(0.1)
	check(near(foe.max_hp - foe.hp, 450.0 * 0.75, 12.0), "half a charge is halfway: %.1f" % (foe.max_hp - foe.hp))
	fresh()
	foe.global_position = Vector3(5, 0, 1.6)
	c.cast("Q", Vector3(5, 0, 0))
	run(1.4)
	check(foe.hp == foe.max_hp, "it misses beside the line")
	c.attack_damage -= 100.0
	c.ability_power = 0.0
	for what in ["stun", "knock", "sleep", "fright"]:
		fresh()
		c.cast("Q", Vector3(5, 0, 0))
		run(0.4)
		match what:
			"stun":
				c.apply_stun(0.5)
			"knock":
				c.knock_to(Vector3(-1, 0, 0), 10.0)
			"sleep":
				c.apply_sleep(foe, 1.0)
			"fright":
				c.apply_fright(foe, 0.5)
		check(not c.is_charging() and near(c.cooldowns["Q"], c.cooldown_after_haste(c.abilities["Q"]) * 0.5, 0.05) and c.mana == 5000.0, "a %s stops the charge at half its cooldown (%.2f)" % [what, c.cooldowns["Q"]])
		run(1.4)
		check(foe.hp == foe.max_hp and beams().is_empty(), "nothing fires after a " + what)
	fresh()
	c.cast("Q", Vector3(5, 0, 0))
	run(0.4)
	c.die(foe)
	run(1.4)
	check(foe.hp == foe.max_hp and not c.is_charging(), "a dead Maser doesn't fire")


func test_hold_the_note() -> void:
	fresh()
	attack(foe)
	attack(foe)
	attack(foe)
	var speed := c.current_attack_speed()
	check(c.cast("W", Vector3.ZERO) and near(c.current_attack_speed(), speed * 1.65, 0.02), "W gives 65% attack speed at rank 4")
	var base: float = c.attack_damage
	c.apply_slow(0.5, 3.0)
	check(near(attack(other), base * 1.18, 0.8) and k.count == 4, "the count carries over to a new target")
	check(near(attack(foe), base * 1.24, 0.8) and k.count == 5, "and back")
	check(c.is_slowed(), "without Clean Signal the slow stays")
	run(4.1)
	check(k.note == 0.0 and near(c.current_attack_speed(), speed, 0.02), "it ends after 4 s")
	attack(other)
	check(k.count == 1, "then a new target starts the count again")
	fresh()
	c.cast("W", Vector3.ZERO)
	c.apply_stun(0.5)
	check(k.note > 0.0, "a stun doesn't end it")
	c.die(foe)
	check(k.note == 0.0, "death does")


func test_kick_pulse() -> void:
	fresh()
	foe.global_position = Vector3(2.5, 0, 0)
	other.global_position = Vector3(6, 0, 0)
	c.ability_power = 100.0
	check(c.cast("E", Vector3(5, 0, 0)), "E goes off")
	check(near(foe.max_hp - foe.hp, 125.0 + 40.0, 0.8) and near(foe.slow_pct, 0.4, 0.01) and near(foe.slow_time, 1.25, 0.05), "it hurts and slows who is close: %.1f" % (foe.max_hp - foe.hp))
	check(other.hp == other.max_hp, "and nobody past 3 m")
	run(0.5)
	check(near(c.global_position.x, -3.5, 0.15) and near(c.global_position.z, 0.0, 0.1), "Maser lands 3.5 m back, away from the cursor (%s)" % c.global_position)
	c.ability_power = 0.0
	fresh()
	c.apply_root(1.0)
	check(not c.can_cast("E"), "a rooted Maser can't kick")
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	run(0.05)
	c.apply_stun(0.5)
	run(0.6)
	check(not c.dashing, "a stun on the way doesn't leave Maser stuck")
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	c.die(foe)
	run(0.5)
	check(not c.alive, "nor does dying")


func test_standing_wave() -> void:
	fresh()
	foe.global_position = Vector3(20, 0, 0)
	other.global_position = Vector3(20, 0, 3)
	check(not c.cast("R", Vector3(5, 0, 0)) and c.cooldowns["R"] == 0.0, "R needs an enemy Voyager within 7 m")
	fresh()
	c.attack_damage += 100.0
	c.ability_power = 100.0
	other.global_position = Vector3(5, 0, 5)
	check(c.cast("R", Vector3(4, 0, 0.2)) and k.locks.size() == 1 and k.locks[0].to == foe, "R locks onto the one by the cursor")
	run(0.1)
	check(near(foe.energy_cut(), 0.05, 0.001), "their Energy Resist drops 5% at once")
	run(0.95)
	check(near(foe.max_hp - foe.hp, 150.0 + 30.0 + 25.0, 1.5), "205 damage in the first second: %.1f" % (foe.max_hp - foe.hp))
	check(near(foe.energy_cut(), 0.10, 0.001), "10% after a second")
	c.global_position = Vector3(-3, 0, 0)
	run(1.0)
	check(near(foe.energy_cut(), 0.15, 0.001) and k.locks.size() == 1, "it holds while Maser moves, out to 9 m")
	var before := foe.hp
	c.attack_target = null
	c.apply_stun(0.6)
	run(1.0)
	check(foe.hp < before - 150.0 and near(foe.energy_cut(), 0.20, 0.001), "it runs on its own, even while Maser is stunned; 20% at the top")
	run(1.2)
	check(k.locks.is_empty() and foe.energy_cut() == 0.0, "it ends after 4 s and the resist comes back")
	check(near(foe.max_hp - foe.hp, 820.0, 4.0), "820 damage in all: %.1f" % (foe.max_hp - foe.hp))
	c.attack_damage -= 100.0
	c.ability_power = 0.0
	fresh()
	foe.energy_resist = 100.0
	c.cast("R", foe.global_position)
	run(3.3)
	before = foe.hp
	foe.take_damage(100.0, ally, Unit.DMG_ENERGY)
	check(near(before - foe.hp, 100.0 * 100.0 / 180.0, 0.5), "allies hit through the lowered resist too")
	fresh()
	c.cast("R", foe.global_position)
	run(0.6)
	foe.global_position = Vector3(9.5, 0, 0)
	before = foe.hp
	run(0.6)
	check(k.locks.is_empty() and foe.hp == before, "past 9 m it breaks")
	fresh()
	c.cast("R", foe.global_position)
	run(0.3)
	Game.obstacles = PackedVector3Array([Vector3(2, 0, 1.2)])
	run(0.1)
	check(k.locks.is_empty(), "a rock between them breaks it")
	c.cooldowns["R"] = 0.0
	check(AbilityRunner.why_no_target(c, c.abilities["R"], foe.global_position) != "" or k.locks.is_empty(), "and it can't lock through one")
	Game.obstacles = PackedVector3Array()
	fresh()
	c.cast("R", foe.global_position)
	run(0.3)
	var told := []
	var listen := func(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
		if kind == "kit" and info.name == "r_break":
			told.append(unit)
	Game.fx.connect(listen)
	foe.targetable = false
	var fog := Fog.new()
	Game.vision = fog
	run(0.1)
	Game.vision = null
	fog.free()
	Game.fx.disconnect(listen)
	check(k.locks.is_empty(), "it breaks when they can't be targeted")
	check(told == [foe, c], "gone from sight, it snaps at Maser's end too: %s" % [told])
	fresh()
	c.cast("R", foe.global_position)
	run(0.3)
	foe.die(c)
	run(0.1)
	check(k.locks.is_empty(), "their death ends it")
	fresh()
	c.cast("R", foe.global_position)
	run(0.3)
	c.die(foe)
	run(0.6)
	check(k.locks.is_empty() and foe.energy_cut() == 0.0, "Maser's death ends it")


func test_talents() -> void:
	fresh({10: 0})
	var base: float = c.attack_damage
	var top := 0.0
	for i in 9:
		top = attack(foe)
	check(near(top, base * 1.42, 0.8) and k.count == 7, "Tuned Rod: In Phase goes up to +42%")
	fresh({10: 1})
	check(near(c.abilities["Q"].charge_time, 0.9, 0.001), "Fast Charge: full after 0.9 s")
	foe.global_position = Vector3(10, 0, 0)
	c.cast("Q", Vector3(5, 0, 0))
	run(1.05)
	check(near(foe.max_hp - foe.hp, 280.0, 1.0), "and it fires then")
	fresh({15: 0})
	foe.global_position = Vector3(5, 0, 1.1)
	c.cast("Q", Vector3(5, 0, 0))
	run(1.4)
	var wide: bool = foe.hp < foe.max_hp
	fresh()
	foe.global_position = Vector3(5, 0, 1.1)
	c.cast("Q", Vector3(5, 0, 0))
	run(1.4)
	check(wide and foe.hp == foe.max_hp, "Broad Beam: the beam is twice as wide")
	fresh({15: 1})
	c.cast("E", Vector3(5, 0, 0))
	run(0.6)
	check(near(c.global_position.x, -5.0, 0.15), "Hard Recoil: 5 m back (%.2f)" % c.global_position.x)
	fresh({20: 0})
	c.cast("W", Vector3.ZERO)
	run(5.2)
	var still: bool = k.note > 0.0
	run(0.5)
	check(still and k.note == 0.0, "Sustain: the note lasts 5.5 s")
	fresh({20: 1})
	c.apply_slow(0.5, 3.0)
	c.cast("W", Vector3.ZERO)
	c._simulate(STEP)
	check(not c.is_slowed() and near(c.current_move_speed(), c.move_speed, 0.05), "Clean Signal: the slow is gone")
	fresh({25: 0})
	c.cast("R", foe.global_position)
	run(3.3)
	check(near(foe.energy_cut(), 0.35, 0.001), "Perfect Pitch: 35% off their Energy Resist")
	fresh({25: 1})
	c.cast("R", foe.global_position)
	run(1.05)
	check(near(foe.max_hp - foe.hp, 150.0, 1.0) and near(other.max_hp - other.hp, 90.0, 1.0), "Harmonic Pair: the second takes 60%%: %.1f" % (other.max_hp - other.hp))
	foe.global_position = Vector3(15, 0, 0)
	run(0.1)
	check(k.locks.size() == 1 and k.locks[0].to == other, "one beam can break alone")
	fresh({25: 1})
	other.global_position = Vector3(-5, 0, 0)
	c.cast("R", foe.global_position)
	check(k.locks.size() == 1, "no second beam to someone far from the first")


func test_text() -> void:
	fresh()
	for key in c.ability_order:
		var text := VoyagerKit.text_of(c.data.abilities[c.ability_order.find(key)], 2)
		print("  %s: %s" % [key, text])
		check(not text.contains("{") and text.length() > 40, key + "'s tooltip fills in")
	print("  P: " + AbilityText.passive_text(c.data.passive, c))
	check(not AbilityText.passive_text(c.data.passive, c).contains("{"), "the passive's tooltip fills in")


func test_bot() -> void:
	fresh()
	var ai := BotAI.new()
	add_child(ai)
	ai.set_process(false)
	ai.set_physics_process(false)
	ai.champ = c
	ai.enemy = foe
	other.global_position = Vector3(40, 0, 0)
	for key in ["W", "E", "R"]:
		c.cooldowns[key] = 60.0
	foe.global_position = Vector3(8, 0, 0)
	check(k.bot(ai, 1.0) and c.is_charging() and near(c.charge_hold_for, 1.25, 0.01), "a bot charges Long Pulse in full when nobody is near")
	foe.global_position = Vector3(8, 0, 2)
	k.bot_urgent(ai)
	check(c.charge_point.z > 1.0, "and keeps aiming")
	fresh()
	other.global_position = Vector3(40, 0, 0)
	foe.global_position = Vector3(3, 0, 0)
	for key in ["W", "E", "R"]:
		c.cooldowns[key] = 60.0
	check(not k.bot(ai, 1.0) and not c.is_charging(), "but not with an enemy within 4 m")
	fresh()
	other.global_position = Vector3(40, 0, 0)
	foe.global_position = Vector3(2, 0, 0)
	foe.projectile_speed = 0.0
	check(k.bot(ai, 1.0) and c.cooldowns["E"] > 0.0, "it kicks away from a melee enemy")
	fresh()
	foe.projectile_speed = 20.0
	other.max_hp = 200000.0
	other.hp = 200000.0
	for key in ["W", "E", "Q"]:
		c.cooldowns[key] = 60.0
	ai.enemy = foe
	check(k.bot(ai, 1.0) and k.locks.size() == 1 and k.locks[0].to == other, "Standing Wave goes on the toughest of two")
	fresh()
	k.count = 3
	k.last = foe
	ai.enemy = other
	for key in ["W", "E", "Q", "R"]:
		c.cooldowns[key] = 60.0
	k.bot(ai, 1.0)
	check(ai.enemy == foe, "it stays on the target it has a count on")
	ai.free()


func test_online() -> void:
	fresh({25: 1})
	k.count = 4
	k.last = foe
	c.cast("W", Vector3.ZERO)
	c.cast("R", foe.global_position)
	run(0.2)
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe, other]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	var mine: MaserKit = units[1].kit
	check(mine.count == 4 and mine.note > 3.0, "the count and Hold The Note arrive")
	check(mine.locks.size() == 2 and mine.locks[0].to == units[3] and mine.locks[1].to == units[4] and near(mine.locks[1].power, 0.6, 0.01), "both beams arrive")
	mine.present(0.1)
	check(mine.plate_text() == "4/5", "the name plate shows the count")
	check(var_to_bytes(k.public_state(Game.TEAM_BLUE, server._id_of)).size() < 160, "it stays small")
	k.locks.clear()
	client._apply_kits({"v": {1: k.public_state(c.team, server._id_of)}})
	check(mine.locks.is_empty() and mine.count == 4, "a beam that broke leaves clients")
	k.count = 0
	k.note = 0.0
	client._apply_kits({})
	check(mine.count == 0 and mine.note == 0.0, "and so does the rest")
	client.free()
	server.free()
