extends KitTestRig
## Whatever items, spells, abilities, passives and Reactor Modules do to an
## enemy Voyager they also do to Holdout's bosses. Each effect runs twice from
## the same start, on a Voyager and on a boss, and has to show on both.
## Run from the project folder:
##   godot --headless --path . res://tests/holdout_boss_effects_smoke.tscn

var boss: HoldoutBeast
var beast: HoldoutLeviathan
var takedowns := 0


func _ready() -> void:
	begin("rivet")
	Game.holdout = self
	Game.rules = load("res://data/team_rules.tres")
	var road := Lane.new("road", PackedVector3Array([Vector3(-60, 0, 0), Vector3(60, 0, 0)]), 9.0)
	boss = HoldoutBeast.make("sentinel")
	beast = HoldoutLeviathan.make()
	for b in [boss, beast]:
		b.lane = road
		add_child(b)
		b.set_process(false)
	check(Game.voyager_likes().size() == 5 and Game.voyagers.size() == 3, "bosses are listed beside the Voyagers, not among them")
	test_items()
	test_struck_by()
	test_near()
	test_modules()
	test_kits()
	test_moves()
	Game.unregister(boss)
	check(Game.voyager_likes().size() == 4, "and leave the list with the match")
	Game.holdout = null
	done()


## Plays as Voyager `id` from here on.
func me(id: String) -> void:
	Game.unregister(c)
	c.free()
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	c.ability_power = 100.0
	c.attack_damage = 100.0
	ranks(1)


func sit(b: Unit, at: Vector3) -> void:
	b.global_position = at
	b.max_hp = 2000.0
	b.hp = 2000.0
	b.armor = 0.0
	b.energy_resist = 0.0
	b.move_speed = 0.01
	b.knocked = false
	b.cleanse(0.0)
	b.stun_time = 0.0
	b.slow_time = 0.0
	b.silence_time = 0.0
	b.cc_immune_time = 0.0
	b.sight_cap_time = 0.0
	b.revealed_until = -INF
	b.attack_target = null
	b.cancel_attack()
	b._debuffs = HoldoutDebuffs.new()


## Only `who` stands at `at`; every other enemy is out of the way.
func only(who: Unit, at: Vector3) -> void:
	fresh(FAR, at if who == foe else -FAR)
	sit(boss, at if who == boss else Vector3(0, 0, -60))
	sit(beast, at if who == beast else Vector3(0, 0, -90))
	if c.inventory != null:
		c.inventory.slots.fill(null)


## `effect` is called with the enemy, who stands at `at`, and says whether it
## showed.
func both(what: String, at: Vector3, effect: Callable) -> void:
	for who in [foe, boss, beast]:
		only(who, at)
		check(effect.call(who), "%s: %s" % [what, "a Voyager" if who == foe else who.foe])


func hold(id: String) -> ItemData:
	var it: ItemData = load("res://data/items/%s.tres" % id)
	c.inventory.slots[0] = it
	return it


# -------------------------------------------------------------------- items

func test_items() -> void:
	both("an item burn hurts over time", Vector3(6, 0, 0), func(who) -> bool:
		hold("thermite_codex")
		c.inventory._apply_burns(who)
		var full: float = who.hp
		run(0.6)
		var some: float = full - who.hp
		run(6.0)
		var all: float = full - who.hp
		run(1.0)
		return some > 0.0 and all > some * 2.0 and near(full - who.hp, all, 0.01) and who.item_burn_time <= 0.0)
	both("Razorwire Plating hurts whoever attacks", Vector3(1.5, 0, 0), func(who) -> bool:
		hold("razorwire_plating")
		who._on_attack_landed(c, 50.0)
		return who.hp < who.max_hp)
	both("and wounds whoever is stunned", Vector3(3, 0, 0), func(who) -> bool:
		hold("razorwire_plating")
		var seen := [0]
		var note := func(kind, unit, _pos, info) -> void:
			if kind == "ability_hit" and unit == who and info.get("fx_key") == "item:razorwire_plating":
				seen[0] += 1
		Game.fx.connect(note)
		who.apply_stun(1.0)
		who.mark_cc(c, 1.0, true)
		Game.fx.disconnect(note)
		return seen[0] == 1)
	both("Scatter Field answers an enemy's ability", Vector3(3, 0, 0), func(who) -> bool:
		var it: ItemData = null
		for other in Shop.all_items():
			if other.effect == "scatter_field":
				it = other
		c.inventory.slots[0] = it
		c.inventory.passives_c.primed.clear()
		c.inventory.passives_c.ready.clear()
		if who == foe:
			AbilityRunner.hit(foe, c, 50.0, foe.abilities["Q"])
		elif who == boss:
			boss._pulse_left = STEP
			boss._pulse_at = c.global_position
			boss._tick_pulse(STEP * 2)
		else:
			beast._slam_at = c.global_position
			beast._land_slam()
		return c.hp < c.max_hp and c.inventory.passives_c.primed.has("scatter_field"))


# ---------------------------------------------------- what being hit sets off

func test_struck_by() -> void:
	both("a parry stops the hit and stuns", Vector3(1.5, 0, 0), func(who) -> bool:
		c.parry_time = 1.0
		c.parry_stun = 1.0
		c.take_damage(100.0, who)
		return c.hp == c.max_hp and who.is_stunned())
	both("the last enemy to hit is remembered", Vector3(3, 0, 0), func(who) -> bool:
		c.take_damage(10.0, who)
		return c.last_hit_by == who)
	c.take_damage(10.0, boss)
	check(c.kill_credit_for(null) == null, "but a boss never takes the credit for another's kill")
	both("Phase Drive counts the hit as combat", Vector3(3, 0, 0), func(who) -> bool:
		c.set_meta("phase_combat_at", -INF)
		Relics.on_damaged(c, 10.0, who)
		return c.get_meta("phase_combat_at") == Game.match_time)
	me("torque")
	both("Torque gains spin from the hit", Vector3(3, 0, 0), func(who) -> bool:
		c.spin = 0.0
		c.take_damage(100.0, who)
		return c.spin > 0.0)
	me("chorus")
	both("a harsh Patch Note echoes at the attacker", Vector3(3, 0, 0), func(who) -> bool:
		c.passive_alternate = true
		c.cast("W", c.global_position)
		run(0.3)
		who.hp = who.max_hp
		c.take_damage(10.0, who)
		run(0.1)
		return who.hp < who.max_hp)
	me("salvor")
	both("Salvor bolts on a plate for crowd control", Vector3(3, 0, 0), func(who) -> bool:
		c.passive_stacks = 0
		who.apply_slow(0.3, 1.0)
		who.mark_cc(c, 1.0, false)
		return c.passive_stacks == 1)


# ------------------------------------------------------- an enemy standing near

func test_near() -> void:
	me("lagrange")
	both("Lagrange takes less damage near an enemy", Vector3(2, 0, 0), func(_who) -> bool:
		return OrbitKit.held_fast(c) > 0.0)
	me("ferrite")
	both("Ferrite's skin hardens near an enemy", Vector3(2, 0, 0), func(_who) -> bool:
		c._ferrous_left = 0.0
		c._tick_ferrous(0.1)
		return c.ferrous_resist > 0.0)
	both("Scatter sees an enemy close by", Vector3(2, 0, 0), func(_who) -> bool:
		return c._enemy_within(4.0))
	me("meridian")
	both("Meridian's route tolls an enemy", Vector3(2, 0, 0), func(who) -> bool:
		c.remove_meta("toll_due")
		c.data.passive.toll_damage = maxf(c.data.passive.toll_damage, 10.0)
		RouteToll.try_toll(c, who)
		return who.hp < who.max_hp)
	both("Slingshot Corridor carries an enemy", Vector3(1, 0, 0), func(who) -> bool:
		var lane := CorridorEffect.new()
		lane.ability = c.abilities["R"].duplicate()
		lane.ability.allies_only = false
		var can := lane.can_ride(who)
		lane.riders[who] = true
		var twice := lane.can_ride(who)
		lane.free()
		return can and not twice)


func test_modules() -> void:
	me("rivet")
	both("Lone Signal counts company near the target", Vector3(3, 0, 0), func(who) -> bool:
		c.reactor_page = {"module": "lone_signal", "nodes": {}, "strain": ""}
		var alone := ReactorPage.damage_dealt_mult(c, who, 100.0, Unit.DMG_KINETIC, false)
		var friend: Unit = boss if who != boss else beast
		friend.global_position = Vector3(4, 0, 0)
		return alone > 1.0 and ReactorPage.damage_dealt_mult(c, who, 100.0, Unit.DMG_KINETIC, false) == 1.0)
	both("Closing Speed runs at an enemy", Vector3(5, 0, 0), func(_who) -> bool:
		c.reactor_page = {"module": "closing_speed", "nodes": {}, "strain": ""}
		c.velocity = Vector3(3, 0, 0)
		return ReactorPageModulesB._closing(c))
	both("Perimeter marks an enemy for the team", Vector3(3, 0, 0), func(who) -> bool:
		c.reactor_page = {"module": "perimeter", "nodes": {}, "strain": ""}
		ally.reactor_page = {"module": "grinder", "nodes": {}, "strain": ""}
		ReactorPageModulesC.tick(c, 0.25)
		return who.is_revealed_to(Game.TEAM_BLUE) and ReactorPage.damage_dealt_mult(ally, who, 100.0, Unit.DMG_KINETIC, false) > 1.0)
	both("Decoy Beacon weakens an attacker's hits on others", Vector3(1.5, 0, 0), func(who) -> bool:
		c.reactor_page = {"module": "decoy_beacon", "nodes": {}, "strain": ""}
		if who == foe:
			foe.reactor_page = {"module": "kite_jets", "nodes": {}, "strain": ""}
		who._on_attack_landed(c, 50.0)
		return ReactorPage.damage_dealt_mult(who, ally, 100.0, Unit.DMG_KINETIC, false) < 1.0 \
			and ReactorPage.damage_dealt_mult(who, c, 100.0, Unit.DMG_KINETIC, false) == 1.0)
	c.reactor_page = {}
	ally.reactor_page = {}
	foe.reactor_page = {}


# --------------------------------------------------------------------- kits

func test_kits() -> void:
	me("breach")
	both("Hull Breach takes the first enemy along", Vector3(4, 0, 0), func(who) -> bool:
		c.cast("R", Vector3(12, 0, 0))
		run(2.5)
		return who.global_position.x > 7.0 and who.global_position.x > c.global_position.x and not who.knocked)
	me("cordon")
	both("Bastion Protocol stuns an enemy crossing its edge", Vector3(1, 0, 0), func(who) -> bool:
		c.cast("R", Vector3.ZERO)
		run(1.0)
		var ring = zones("ring")[0]
		who.global_position = ring.global_position + Vector3(ring.radius + 1.5, 0, 0)
		run(STEP * 2)
		return who.is_stunned())
	me("bloom")
	both("an enemy tramples Verdant Ring", Vector3.ZERO, func(who) -> bool:
		who.attack_damage = 0.0
		c.cast("R", Vector3.ZERO)
		run(0.8)
		if zones("ring").is_empty():
			return false
		c.global_position = Vector3(0, 0, 25)
		for i in 40:
			who.global_position = zones("ring")[0].global_position if not zones("ring").is_empty() else Vector3.ZERO
			run(0.1)
		return zones("ring").is_empty())
	me("lumen")
	both("an enemy stands in the way of Nanite Mend", Vector3(3, 0, 0), func(who) -> bool:
		ally.global_position = Vector3(6, 0, 0)
		return c.kit.cut_by(ally, 0.5) == who)
	me("rover")
	both("Dust Cloud shortens an enemy's sight", Vector3(3, 0, 0), func(who) -> bool:
		c.cast("W", who.global_position)
		run(0.6)
		return who.sight_cap_time > 0.0)
	me("oort")
	both("Oort's Belt stops an enemy's shot", Vector3(8, 0, 0), func(who) -> bool:
		return OrbitBelt._is_voyager(who))


# -------------------------------------------------------------- their own moves

func test_moves() -> void:
	me("rivet")
	# Alone, without a minion to see for them, they still find who stands there.
	var vision := Vision.new()
	add_child(vision)
	vision.set_process(false)
	Game.vision = vision
	for who in [boss, beast]:
		only(who, Vector3(1.0, 0, 0))
		who.attack_damage = 50.0
		beast._slam_left = 99.0
		beast._gust_left = 99.0
		vision.rebuild()
		run(3.0)
		check(c.hp < c.max_hp, "%s fights a Voyager next to it" % who.foe)
	me("rover")
	for who in [boss, beast]:
		only(who, Vector3(6.0, 0, 0))
		beast._slam_left = 99.0
		beast._gust_left = 99.0
		c.cast("W", Vector3(-3, 0, 0))
		run(0.6)
		c.cloud_exposed_until = 0.0
		vision.rebuild()
		beast._gust_left = 0.0
		who._retarget = 0.0
		run(0.5)
		check(HoldoutMarch.hidden(c) and who.attack_target == null and beast.telegraph().is_empty(), "%s doesn't go for a Voyager hidden in Dust Cloud" % who.foe)
		for z in zones("dust"):
			z.finish()
		run(STEP * 2)
		vision.rebuild()
		who._retarget = 0.0
		run(0.5)
		check(who.attack_target == c or not beast.telegraph().is_empty(), "and does when the dust is gone")
		beast._move = ""
	me("rivet")
	Game.vision = null
	only(beast, Vector3(3, 0, 0))
	beast._slam_left = 0.0
	beast._gust_left = 0.0
	beast.apply_silence(1.5)
	run(1.0)
	check(beast.telegraph().is_empty(), "a silenced Leviathan starts no move")
	run(2.0)
	check(not beast.telegraph().is_empty() or beast._slam_left > 0.0 or beast._gust_left > 0.0, "and does once it can speak again")
	beast._move = ""
	beast._slam_windup_left = -1.0
	only(beast, Vector3(3, 0, 0))
	beast.hp = beast.max_hp * 0.2
	beast._dived = false
	beast._slam_left = 99.0
	beast._gust_left = 99.0
	beast.apply_grounded(1.0)
	run(0.5)
	check(not beast._dived, "a grounded one doesn't dive")
	run(1.5)
	check(beast._dived, "and does afterwards")
	var big := HoldoutLeviathan.make()
	big.scale_moves(1.5)
	check(near(big.rules.beast_slam_damage, Game.rules.beast_slam_damage * 1.5, 0.01) and near(big.rules.beast_dive_damage, Game.rules.beast_dive_damage * 1.5, 0.01) \
		and big.rules.beast_gust_range == Game.rules.beast_gust_range, "its moves grow with the difficulty, without touching the other modes' Leviathan")
	big.free()
	only(boss, Vector3(5, 0, 0))
	boss.apply_sight_cap(2.0, 1.0)
	boss._retarget = 0.0
	run(STEP * 2)
	check(boss.attack_target == null, "a capped sight keeps a boss from noticing a Voyager 5 m off")
	run(1.6)
	check(boss.attack_target == c, "until it wears off")
