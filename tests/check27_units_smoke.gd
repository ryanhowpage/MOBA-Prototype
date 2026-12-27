extends Node3D
## Run res://tests/check27_units_smoke.tscn headless. No match or bot loop.

class LaneProbe extends JungleAI:
	func _think_lane(_hp_ratio: float) -> void:
		pass

var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func champ(id: String, team := 0, x := 0.0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	c.position.x = x
	add_child(c)
	return c


func run() -> void:
	for test in [orders, jumps, camp, recasts, reboot, spells, rush, parry, lance, crew, lanes, walker]:
		for child in get_children():
			child.free()
		Game.reset()
		Game.world = self
		Game.presentation = false
		Game.match_time = 100.0
		test.call()
	print("Unit failures: ", failures)
	get_tree().quit(1 if failures else 0)


func orders() -> void:
	var c := champ("glass")
	var foe := champ("glass", 1, 25)
	for kind in ["move", "attack", "attack_move"]:
		c.dashing = true
		c.order_move(Vector3.RIGHT * 10)
		c.cancel_dash()
		c.stun_time = 1
		var dest := Vector3.LEFT * 15
		c.call("order_" + kind, foe if kind == "attack" else dest)
		c.stun_time = 0
		c._tick_attack_move()
		check(c.attack_target == foe if kind == "attack" else c.move_target == dest, "D1 " + kind)


func jumps() -> void:
	for id in ["lagrange", "drogue", "parsec", "geyser"]:
		var c := champ(id)
		c.apply_slow(0.3, 1.5)
		c.apply_haste(0.2, 0.0, 1.5)
		c.silence_time = 1.5
		c.mark_time = 1
		c.shred_time = 1
		c.shred_stacks = 2
		c.burn_time = 1.5
		if id == "drogue":
			c.drogue_drop_ability = c.abilities.R
		if id == "geyser":
			c.geyser.landing = c.abilities.R
		c.start_long_jump(Vector3.RIGHT * 5, 1.25, c.abilities.R)
		for i in 5:
			c._simulate(0.25)
		check(c.slow_time == 0.25 and c.silence_time == 0.25 and c.haste_time == 0.25
				and c.mark_time == 0 and c.shred_stacks == 0 and c.burn_time == 0.25, "D2 timers " + id)
		check(c.jump_time == 0 and c.targetable and c.stasis_time == 0 and c.position.x == 5
				and c.drogue_drop_ability == null and (c.geyser == null or c.geyser.landing == null)
				and (id != "lagrange" or c.damage_cut_time > 0), "D2 landing " + id)


func camp() -> void:
	var a := champ("glass")
	var b := champ("glass", 0, 2)
	var m := Monster.new()
	m.team = Game.TEAM_NEUTRAL
	add_child(m)
	m.take_aggro(a)
	m.take_aggro(b)
	var distant := champ("glass", 0, 18)
	m.take_aggro(distant)
	a.targetable = false
	m._think(0.1)
	check(m.attack_target == b and not m.is_resetting(), "D3 recent attacker")
	a.targetable = true
	Game.match_time += 3.1
	b.alive = false
	m._think(0.1)
	check(m.is_resetting(), "D3 expired attacker")
	var solo := Monster.new()
	solo.team = Game.TEAM_NEUTRAL
	add_child(solo)
	solo.take_aggro(a)
	a.targetable = false
	solo._think(0.1)
	check(solo.is_resetting(), "D3 solo reset")


func recasts() -> void:
	var c := champ("drydock")
	c.ranks.E = 1
	c._dash_origin = Vector3.RIGHT * 4
	c._recast_until.E = Game.match_time + 1
	c.recall_left = 5
	check(c.cast("E", Vector3.ZERO) and c.dashing and not c.is_recalling(), "D6 Tow Back")
	var h := champ("hawser")
	h.ranks.W = 1
	h.hawser.snag_left = 1
	h.hawser.snagged = champ("glass", 1, 3)
	h.recall_left = 5
	check(h.cast("W", Vector3.ZERO) and not h.is_recalling(), "D6 Hawser")


func reboot() -> void:
	var c := champ("goobler")
	c._spawn_pet()
	var p: Pet = c.pet
	p.burn_time = 4
	p.silence_time = 3
	p.shred_time = 3
	p.shred_stacks = 3
	p.power_down()
	p.rebuild(1.0)
	check(p.burn_time == 0 and p.silence_time == 0 and p.shred_stacks == 0, "D7 reboot")


func spells() -> void:
	var c := champ("glass")
	for id in ["thermite_tag", "jammer", "salvage_claw"]:
		c.set_spells([load("res://data/spells/%s.tres" % id)])
		c.recall_left = 5
		check(not c.use_spell(0, Vector3.ZERO) and c.is_recalling() and c.spell_cooldown(0) == 0, "D8 " + id)
	c.set_spells([load("res://data/spells/sprint_jets.tres")])
	c.recall_left = 5
	check(c.use_spell(0, Vector3.ZERO) and not c.is_recalling(), "D8 successful spell")


func rush() -> void:
	var c := champ("astronaut")
	c.sample_rush_left = 4
	c.sample_rush_stacks = 3
	c.die(null)
	check(c.sample_rush_left == 0 and c.sample_rush_stacks == 0, "D9 death")


func parry() -> void:
	var c := champ("equinox")
	var tank := champ("albedo", 1, 3)
	tank.inventory.add(Shop.get_item("razorwire_plating"))
	c.parry_time = 1
	c.parry_stun = 0.5
	var hp := c.hp
	Unit.pending_source = "attack"
	tank.inventory.on_attacked_by(c)
	check(c.hp < hp and c.parry_time == 1 and not tank.is_stunned(), "D11 thorns")
	hp = c.hp
	c.parry_time = 1
	tank._after_hit(100, c, Unit.DMG_ENERGY)
	check(c.hp < hp and c.parry_time == 1 and not tank.is_stunned(), "D11 reflection")
	c.take_damage(10, tank)
	check(c.parry_time == 0 and tank.is_stunned(), "D11 direct attack")
	Unit.pending_source = null


func lance() -> void:
	var c := champ("glass")
	c.reactor_page = ReactorPage.empty_page()
	c.reactor_page.module = "overload"
	c.inventory.add(Shop.get_item("ion_lance"))
	c.inventory.add(Shop.get_item("arc_driver"))
	c.inventory.add(Shop.get_item("fracture_emitter"))
	var foe := champ("glass", 1, 4)
	for i in 2:
		c.inventory.active_cooldowns.clear()
		var fired := c.use_active(0, Vector3.RIGHT * 5)
		check(fired and not c.use_active(0, Vector3.RIGHT * 5)
				and c.cast_counts.get("item", 0) == i + 1
				and ReactorPage.state(c).get("module_casts", {}).get("item", 0) == i + 1, "D12 cast %d" % i)
		Unit.pending_source = Shop.get_item("ion_lance").active
		var hp := foe.hp
		for hit in 2:
			c.inventory.passives_b.on_hit(c.inventory, foe, 100, Unit.DMG_ENERGY)
		Unit.pending_source = null
		check(foe.hp < hp and c.inventory.passives_b.fault_hits(foe.get_instance_id()).size() == i + 1,
				"D12 Arc Driver and Fracture once per cast %d" % i)
		Game.match_time += 2.5


func crew() -> void:
	var a := champ("astronaut")
	var b := champ("capcom")
	var c := champ("summit")
	var syn := Synergies.new()
	add_child(syn)
	var bond := syn.find_bond(a, "wayfinder_crew")
	var formed: int = bond.fires
	b.hp = 1
	c.hp = 1
	var total := 0.0
	for i in 240:
		total += LoreBondsA.crew_support(a, b, 1)
		Game.match_time += 1.0 / 60
	check(is_equal_approx(total, 288) and bond.fires - formed == 1, "D13 one cue, full bonus")
	LoreBondsA.crew_support(a, c, 1)
	check(bond.fires - formed == 2, "D13 separate recipient")


func lanes() -> void:
	var bot := LaneProbe.new()
	bot.champ = champ("glass")
	var own := Lane.new("own", PackedVector3Array([Vector3.RIGHT * 5, Vector3.RIGHT * 10]))
	var other := Lane.new("other", PackedVector3Array([Vector3.ZERO, Vector3.FORWARD * 5]))
	other.team_a = 1
	other.team_b = 2
	Game.lanes = [other, own]
	bot._think_lane_nearby(1.0, false)
	check(bot.lane == own, "D36 nearest friendly lane")
	bot.free()


func walker() -> void:
	var c := champ("drone_druid")
	var siege := SiegeWalker.new()
	var cannon := Minion.new()
	for u in [siege, cannon]:
		u.team = c.team
		add_child(u)
		u.set_process(false)
	var nearby := DroneDruidKit.nearby(c)
	check(nearby.has(cannon) and not nearby.has(siege), "D5 exclude Walker")
