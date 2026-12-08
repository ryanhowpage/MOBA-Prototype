extends Node3D
## Vela's kit (VelaKit): Trade Wind, Full Sail, Sail Shot's pierce falloff,
## Unfurl, Tack and Solar Sail. Run: godot --headless res://tests/vela_kit_smoke.tscn

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func dummy(pos: Vector3) -> Champion:
	var t := voyager("glass", Game.TEAM_RED)
	t.position = pos
	t.max_hp = 100000.0
	t.hp = 100000.0
	t.armor = 0.0
	t.energy_resist = 0.0
	return t


func shoot(c: Champion, target) -> Projectile:
	c._release_attack(target)
	var shots := get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion())
	return shots.back()


## Walks Vela `steps` ticks of 0.1 s, moving her a little each tick.
func walk(c: Champion, steps: int) -> void:
	for i in steps:
		c.position += Vector3(0, 0, 0.05)
		VelaKit.tick(c, 0.1)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("vela", Game.TEAM_BLUE)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = 10000.0
	check(VelaKit.owns(c), "Vela's passive is Trade Wind")

	# Trade Wind: +1% move speed per 10% bonus attack speed, capped at 10%.
	var base_ms := c.current_move_speed()
	c.add_timed_stats("test_as", {"attack_speed_pct": 0.5}, 60.0)
	check(is_equal_approx(VelaKit.move_bonus(c), 0.05) and is_equal_approx(c.current_move_speed(), base_ms * 1.05), "50% bonus attack speed gives 5% move speed")
	c.add_timed_stats("test_as", {"attack_speed_pct": 2.0}, 60.0)
	check(is_equal_approx(VelaKit.move_bonus(c), 0.10), "Trade Wind caps at 10%")
	c.timed_stats.erase("test_as")
	c.recalculate_stats()

	# Full Sail: 3 s of moving readies it; standing still doesn't.
	c.vela_last_pos = c.position
	for i in 40:
		VelaKit.tick(c, 0.1)
	check(not c.vela_sail_ready and c.vela_move_time == 0.0, "standing still doesn't charge Full Sail")
	walk(c, 25)
	check(not c.vela_sail_ready and c.vela_move_time > 2.0, "2.5 s of moving is not enough")
	var t := dummy(c.position + Vector3.RIGHT * 2.0)
	c.cooldowns.Q = 0.0
	check(c.cast("Q", t.position), "Sail Shot casts")
	check(c.vela_move_time > 2.0, "casting doesn't reset the Full Sail timer")
	walk(c, 6)
	check(c.vela_sail_ready and is_equal_approx(VelaKit.reach_bonus(c), 1.0), "3 s of moving readies Full Sail with +1 m reach")
	t.position = c.position + Vector3.RIGHT * 2.0
	var shot := shoot(c, t)
	var expected := c.attack_damage + 30.0 + 0.2 * c.attack_damage
	check(is_equal_approx(shot.damage, expected), "Full Sail attack deals +30 (+20%% KIN) (%.1f vs %.1f)" % [shot.damage, expected])
	check(not c.vela_sail_ready and c.vela_move_time == 0.0 and VelaKit.reach_bonus(c) == 0.0, "the attack spends Full Sail and resets the timer")
	shot._process(1.0)
	var plain := shoot(c, t)
	check(is_equal_approx(plain.damage, c.attack_damage), "the next attack is a plain one")
	plain._process(1.0)

	# Unfurl: fading haste, readies Full Sail at once.
	check(c.cast("W", c.position), "Unfurl casts")
	check(c.vela_sail_ready, "Unfurl readies Full Sail")
	check(c.haste_time > 0.0 and is_equal_approx(c.haste_fade_total, 2.0), "Unfurl's haste fades over 2 s")
	c.vela_sail_ready = false

	# Tack: dash, and Sail Shot's cooldown drops by 2 s.
	c.cooldowns.Q = 5.0
	var before := c.position
	check(c.cast("E", c.position + Vector3.LEFT * 3.0), "Tack casts")
	check(is_equal_approx(c.cooldowns.Q, 3.0), "Tack cuts Sail Shot's cooldown by 2 s")
	check(c.dashing or Game.flat_dist(before, c.position) > 0.0, "Tack dashes")
	for i in 30:
		c._simulate(0.05)

	t.queue_free()
	t.position = Vector3(0, 0, -50)
	# Sail Shot: pierces, each enemy after the first takes 15% less, floor 55%.
	var q: AbilityData = c.abilities.Q
	var line: Array = []
	for i in 5:
		line.append(dummy(c.position + Vector3.RIGHT * (2.0 + 1.5 * i)))
	var s := Skillshot.new()
	s.setup(c, Vector3.RIGHT, 100.0, q.speed, q.cast_range, q.width, q)
	add_child(s)
	s.global_position = c.global_position
	for i in 40:
		if is_instance_valid(s):
			s._process(0.05)
	var lost: Array = line.map(func(u): return 100000.0 - u.hp)
	var shares: Array = lost.map(func(x): return snappedf(x / maxf(lost[0], 0.001), 0.01))
	var want := [1.0, 0.85, 0.7, 0.55, 0.55]
	var same: bool = float(lost[0]) > 0.0
	for i in 5:
		same = same and absf(float(shares[i]) - want[i]) < 0.011
	check(same, "pierce falloff 100/85/70/55/55%% (got %s)" % [shares])
	for u in line:
		u.queue_free()

	# Same frame, any list order: enemies are taken nearest first along the shot.
	var lane2 := c.position + Vector3(0, 0, 20)
	var pair: Array = [dummy(lane2 + Vector3.RIGHT * 3.5), dummy(lane2 + Vector3.RIGHT * 3.0)]
	var s2 := Skillshot.new()
	s2.setup(c, Vector3.RIGHT, 100.0, q.speed, q.cast_range, q.width, q)
	add_child(s2)
	s2.global_position = lane2 + Vector3.RIGHT * 2.0
	s2._process(1.25 / q.speed)
	var near_lost: float = 100000.0 - pair[1].hp
	var far_lost: float = 100000.0 - pair[0].hp
	check(near_lost > 0.0 and absf(far_lost / near_lost - 0.85) < 0.011, "same-frame hits: nearer enemy takes full damage, farther 85%% (%.2f)" % [far_lost / maxf(near_lost, 0.001)])
	if is_instance_valid(s2):
		s2.queue_free()
	for u in pair:
		u.queue_free()

	# Solar Sail: +1.5 m reach, on-hit energy damage, stacks from Voyagers and
	# monsters only, up to 5, gone when it ends.
	check(c.cast("R", c.position), "Solar Sail casts")
	check(is_equal_approx(VelaKit.reach_bonus(c), 1.5), "Solar Sail adds 1.5 m of reach")
	var foe := dummy(c.position + Vector3.RIGHT * 2.0)
	var hp0 := foe.hp
	foe.parry_time = 1.0
	shoot(c, foe)._process(1.0)
	check(foe.parry_time == 0.0 and foe.hp == hp0 and c.vela_solar_stacks == 0, "parry blocks Solar Sail damage and stack")
	VelaKit.attack_landed(c, foe)
	var on_hit := 20.0 + 0.15 * c.attack_damage
	check(is_equal_approx(hp0 - foe.hp, on_hit) and c.vela_solar_stacks == 1, "a Voyager hit deals %.1f energy and gives a stack (%.1f)" % [on_hit, hp0 - foe.hp])
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	var mhp: float = m.hp
	VelaKit.attack_landed(c, m)
	check(m.hp < mhp and c.vela_solar_stacks == 1, "a minion hit takes the damage but gives no stack")
	var pd := PetData.new()
	pd.max_hp = 1000.0
	var pet := Pet.new()
	pet.setup(foe, pd)
	add_child(pet)
	pet.process_mode = Node.PROCESS_MODE_DISABLED
	var php: float = pet.hp
	VelaKit.attack_landed(c, pet)
	check(pet.hp < php and c.vela_solar_stacks == 1, "a pet hit takes the damage but gives no stack")
	pet.queue_free()
	for i in 8:
		VelaKit.attack_landed(c, foe)
	check(c.vela_solar_stacks == 5 and is_equal_approx(VelaKit.move_bonus(c), 0.25), "stacks cap at 5 for +25% move speed")
	c.timed_stats[VelaKit.SOLAR_KEY]["until"] = Game.match_time - 1.0
	c._simulate(0.05)
	c._simulate(0.05)
	check(not VelaKit.solar_on(c) and c.vela_solar_stacks == 0 and VelaKit.reach_bonus(c) == 0.0, "stacks and reach end with Solar Sail")

	# Death clears it all.
	c.vela_sail_ready = true
	c.vela_solar_stacks = 3
	c._on_death(null)
	check(not c.vela_sail_ready and c.vela_solar_stacks == 0, "death resets Full Sail and Solar Sail")

	print("Vela kit failures: ", failures)
	get_tree().quit(1 if failures > 0 else 0)
