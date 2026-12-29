extends Node3D

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(id: String, x := 0.0, team := Game.TEAM_BLUE) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position.x = x
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	c.mana = c.max_mana
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	for test in [lens, cuts, blocked_shots, delayed_movement, swap, storm, planets, grounded, step_wall, bite, crew, residue, blackout, train, taunt]:
		await test.call()
		for child in get_children():
			child.queue_free()
		await get_tree().process_frame
	print("Ability regressions failed: ", failures)
	get_tree().quit(int(failures > 0))


func lens() -> void:
	var c := spawn("zerus")
	var e := spawn("glass", 2.0, Game.TEAM_RED)
	c.relic = load("res://data/relics/singularity_lens.tres")
	c.relic_tier = 3
	for kind in ["dust_bank", "veil_ring", "inversion", "crystallize", "blast_wall", "tripwire", "keystone", "cone", "wave", "storm", "full_eclipse", "cryovolcano", "area", "field", "wick", "seep", "eclipse_step", "target_shot", "kessler_syndrome"]:
		var a := AbilityData.new()
		a.kind = kind
		e.slow_time = 0.0
		Relics.on_ability_hit(c, e, a)
		var single: bool = kind in ["wick", "seep", "eclipse_step", "target_shot", "kessler_syndrome"]
		check((e.slow_time > 0.0) != single, "D10 Lens " + kind)


func cuts() -> void:
	for id in ["regolith", "flashpoint", "glass", "shear", "breach", "rivet", "vesper", "ballast", "bloom", "kite"]:
		var data: ChampionData = load("res://data/%s.tres" % id)
		var expected := 3.0
		if id in ["breach", "rivet", "vesper"]:
			expected = 4.0
		elif id in ["ballast", "bloom", "kite"]:
			expected = 1.0
		var duration := 0.0
		for tier in data.talents:
			for option in tier.options:
				for a in data.abilities:
					var mods: Dictionary = option.ability_mods.get(a.key, {})
					if mods.has("heal_cut_pct"):
						duration = a.at_rank(1, mods).heal_cut_duration
		check(duration == expected, "D15 " + id)


func blocked_shots() -> void:
	var oort := spawn("oort", 6.0, Game.TEAM_RED)
	var mage := spawn("magnetar")
	var shark := spawn("sharkbite")
	shark.shark_form = "sharkbite"
	var item: ItemData = load("res://data/items/grapnel_launcher.tres")
	mage.inventory.slots.append(item)
	for belt in [true, false]:
		var wall := Construct.new()
		wall.team = oort.team
		wall.a = Vector3(2, 0, -3)
		wall.b = Vector3(2, 0, 3)
		wall._up = not belt
		Construct.barriers.append(wall)
		var before := LineHazard.live.size()
		shark._recast_until.clear()
		mage.inventory.start_active_cooldown(item)
		var full: float = mage.inventory.active_cooldowns[item.id]
		for a in [mage.abilities.Q, shark.abilities.Q, item.active]:
			var s := Skillshot.new()
			s.setup(shark if a == shark.abilities.Q else mage, Vector3.RIGHT, 0, 10, 12, a.width, a)
			add_child(s)
			s._process(0.48)
			check(s.is_queued_for_deletion(), "projectile stopped " + a.kind)
		check(LineHazard.live.size() == before + 1, "D16 line, belt=%s" % belt)
		check(shark._recast_until.has("Q"), "D16 javelin, belt=%s" % belt)
		check(mage.inventory.active_cooldowns[item.id] == full * 0.5, "D17 grapple, belt=%s" % belt)
		Construct.barriers.erase(wall)
		wall.free()


func delayed_movement() -> void:
	var c := spawn("corvid")
	var t := spawn("glass", 5.0, Game.TEAM_RED)
	AbilityRunner.execute(c, c.abilities.R, t.position)
	c.apply_root(3.0)
	await get_tree().create_timer(c.abilities.R.delay + 0.1).timeout
	check(not c.dashing and c.position.x == 0.0, "D18 rooted Flock Strike")
	AbilityRunner.grapple_to(c, t, AbilityData.new())
	check(not c.dashing, "D18 rooted grapple")


func swap() -> void:
	var c := spawn("goobler")
	await get_tree().process_frame
	c.move_target = Vector3.LEFT
	check(AbilityRunner.recast(c, c.abilities.E, Vector3.ZERO) and c.move_target == null, "D19 clear order")
	c.pet.alive = false
	check(not AbilityRunner.recast(c, c.abilities.E, Vector3.ZERO), "D19 keep swap")


func storm() -> void:
	var c := spawn("gyre")
	var e := spawn("glass", 1.0, Game.TEAM_RED)
	e.belay_time = 1.0
	var s := AllyStorm.new()
	s._shove(e, Vector3.ZERO, 3.0, c)
	check(e.cc_by == null, "D20 no blocked shove credit")
	s.free()


func planets() -> void:
	var c := spawn("orrery")
	var p = PlanetOrbiter.grant(c, c, 1, 6.0)[0]
	p._process(1.0)
	var q = PlanetOrbiter.grant(c, c, 1, 6.0)[0]
	p._process(0.1)
	q._process(0.1)
	check(Vector2(p.position.x + q.position.x, p.position.z + q.position.z).length() < 0.001, "D21 opposite planets")


func grounded() -> void:
	var c := spawn("umbra")
	var t := spawn("glass", 5.0, Game.TEAM_RED)
	check(c.can_cast("E"), "Eclipse Step is ready")
	c.apply_root(2.0)
	check(not c.cast("E", t.position) and not c.dashing, "D26 rooted Eclipse Step")


func step_wall() -> void:
	var c := spawn("umbra")
	var t := spawn("glass", 6.0, Game.TEAM_RED)
	var wall := Construct.new()
	wall.kind = "blast"
	wall.a = Vector3(2, 0, -3)
	wall.b = Vector3(2, 0, 3)
	wall._up = true
	Construct.barriers.append(wall)
	EclipseKits._eclipse_step(c, c.abilities.E, t.position)
	check(c.dashing, "Eclipse Step starts")
	c._tick_dash(1.0)
	check(c.position.x < 2 and t.hp == t.max_hp and c.shield == 0, "D27 blocked step")
	var blink := spawn("null", 1.6)
	t.position.x = 2.4
	var open := spawn("glass", 0.4, Game.TEAM_RED)
	AbilityRunner._blink_strike(blink, blink.abilities.Q)
	check(t.hp == t.max_hp and open.hp < open.max_hp, "E116 Blink skips a nearer foe behind Blast Wall")
	Construct.barriers.erase(wall)
	wall.free()


func bite() -> void:
	var c := spawn("sharkbite")
	var t := spawn("equinox", 1.0, Game.TEAM_RED)
	t.parry_time = 5.0
	c.shark.cast(c, c.data.abilities[3].form_variant, t.position)
	check(not t.is_stunned(), "D28 parry bite hold")


func crew() -> void:
	var c := spawn("lagrange")
	var busy := spawn("parsec", 1.0)
	var ready := spawn("glass", 2.0)
	busy.jump_time = 2.0
	c.abilities.R.crew_transfer = true
	OrbitKit._launch(c, c.abilities.R)
	check(busy.jump_time == 2.0 and ready.jump_time > 0, "D30 skip airborne ally")


func residue() -> void:
	var c := spawn("zerus")
	var t := spawn("equinox", 2.0, Game.TEAM_RED)
	t.parry_time = 5.0
	c.zerus.empowered = c.abilities.W.form_variant
	c.zerus.empower_until = Game.match_time + 2.0
	c.zerus.attack_landed(c, t)
	check(t.parry_time == 0 and c.zerus.stacks(t) == 0, "D31 parried Seep")


func blackout() -> void:
	var c := spawn("drogue")
	var ward := Unit.new()
	ward.is_ward = true
	ward.team = Game.TEAM_RED
	c.drogue_blackout = true
	DrogueKit.attack_landed(c, ward)
	check(c.drogue_blackout, "D32 ward preserves Blackout")
	ward.free()


func train() -> void:
	var c := spawn("coupler")
	var t := spawn("equinox", 1.0, Game.TEAM_RED)
	t.parry_time = 5.0
	c.coupler.cast(c, c.abilities.R, t.position, Vector3.RIGHT)
	c.coupler.drag(c)
	check(not t.knocked and not c.coupler.grabbed.has(t) and t.parry_time == 0, "D29 parry grab")


func taunt() -> void:
	if Held.out("klaxon"):
		return
	var c := spawn("klaxon")
	var t := spawn("equinox", 1.0, Game.TEAM_RED)
	t.parry_time = 5.0
	check(not KlaxonKit.taunt(c, t, 1.0) and t.parry_time == 0 and not t.is_taunted(), "D34 parry taunt")
