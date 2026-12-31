extends KitBench
## Chorus: Patch Note on both chords and its talents, what stops it, what clients
## are sent, and what the bot does. Run from the project folder:
##   godot --headless --path . res://tests/chorus_smoke.tscn


func subject() -> String:
	return "chorus"


func notes() -> Array:
	return zones("note")


## Casts Patch Note at the ally on the chord asked for.
func patch(harsh: bool, at := Vector3.INF) -> bool:
	c.passive_alternate = harsh
	c.passive_cooldown_left = 99.0
	return c.cast("W", at if at.is_finite() else ally.global_position)


## The enemy hits `u` once; the echo sounds on the next frame.
func strike(u: Champion, amount := 50.0) -> void:
	u.take_damage(amount, foe, Unit.DMG_TRUE)
	run(STEP * 2)


func tests() -> void:
	test_resonance()
	test_dissonance()
	test_stops()
	test_talents()
	test_bond()
	test_online()
	test_bot()


func test_resonance() -> void:
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	check(patch(false) and near(ally.hp - 1000.0, given(145.0)) and notes().is_empty(), "On Resonance it heals 105 + 40%% NRG (%.1f)" % (ally.hp - 1000.0))
	check(c.kit.icon_now("W") == "", "with its usual icon")
	fresh()
	c.hp = 1000.0
	patch(false, Vector3(3, 0, 0))
	check(near(c.hp - 1000.0, 145.0), "Chorus when nobody is in reach")
	fresh(Vector3(5, 0, 0))
	c.passive_alternate = false
	c.passive_cooldown_left = 0.0
	c.cast("W", ally.global_position)
	check(c.passive_alternate and c.kit.icon_now("W") == "chorus_w_harsh" and ResourceLoader.exists("res://art/abilities/chorus_w_harsh.png"), "the cast turns the chord, and the icon with it")


func test_dissonance() -> void:
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	ally.hp = 1000.0
	check(patch(true) and notes().size() == 1 and ally.hp == 1000.0, "On Dissonance it leaves a harsh note and heals nothing yet")
	strike(ally)
	check(near(foe.max_hp - foe.hp, 50.0), "a hit deals 30 + 20%% NRG back (%.1f)" % (foe.max_hp - foe.hp))
	check(near(ally.hp - 950.0, given(25.0)), "and the ally heals half of that (%.1f)" % (ally.hp - 950.0))
	run(0.2)
	strike(ally)
	run(0.2)
	strike(ally)
	check(near(foe.max_hp - foe.hp, 150.0) and notes().is_empty(), "three times, then it is spent")
	run(0.2)
	strike(ally)
	check(near(foe.max_hp - foe.hp, 150.0), "a fourth hit is free")
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	patch(true)
	Unit.pending_source = "dot"
	strike(ally)
	Unit.pending_source = null
	check(foe.hp == foe.max_hp, "damage over time doesn't set it off")
	run(4.1)
	check(notes().is_empty(), "it fades after 4 s")
	strike(ally)
	check(foe.hp == foe.max_hp, "and then does nothing")
	fresh(FAR, Vector3(4, 0, 0))
	patch(true, Vector3(1, 0, 0))
	strike(c)
	check(near(foe.max_hp - foe.hp, 50.0), "it works on Chorus too")
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	patch(true)
	ally.shield = 500.0
	ally.shield_time = 5.0
	strike(ally)
	check(near(foe.max_hp - foe.hp, 50.0), "and through a shield")
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	foe.hp = 30.0
	patch(true)
	strike(ally)
	check(not foe.alive, "it can knock the attacker out")


func test_stops() -> void:
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	patch(true)
	c.apply_stun(1.0)
	ally.apply_stun(1.0)
	strike(ally)
	check(near(foe.max_hp - foe.hp, 50.0), "a stun doesn't stop it")
	c.die(foe)
	run(STEP * 2)
	check(notes().is_empty(), "Chorus's death does")
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	patch(true)
	ally.take_damage(9999.0, foe, Unit.DMG_TRUE)
	run(STEP * 2)
	check(not ally.alive and notes().is_empty(), "a hit that knocks the ally out ends it")


func test_talents() -> void:
	talent(15, 0)
	for harsh in [false, true]:
		fresh(Vector3(5, 0, 0))
		ally.apply_stun(3.0)
		patch(harsh)
		check(not ally.is_stunned(), "Clean Patch frees the ally on %s" % ("Dissonance" if harsh else "Resonance"))
	talent(15, 1)
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	check(patch(false) and patch(true) and near(ally.hp - 1000.0, given(145.0)) and notes().size() == 1, "Hotfix holds two, one for each chord")
	talent(0, 0)


func test_bond() -> void:
	var ion := voyager("ion", Game.TEAM_BLUE, FAR)
	Game.synergies = Synergies.new()
	add_child(Game.synergies)
	Game.synergies.rebuild()
	check(not LoreBondsC.bond(c, "forgiven_again").is_empty(), "Chorus and Ion are bonded")
	fresh()
	put(ion, Vector3(4, 0, 0))
	ion.hp = 1000.0
	Game.synergies.arm(c, "Patch Note", "forgiven_again", INF)
	var bonus: float = 1.0 + LoreBondsC.bond(c, "forgiven_again").data.params.heal_bonus_pct / 100.0
	patch(false, ion.global_position)
	check(near(ion.hp - 1000.0, AbilityRunner.ally_amount(c, ion, 145.0 * bonus)), "Forgiven Again still raises the heal (%.1f)" % (ion.hp - 1000.0))
	Game.synergies.free()
	Game.synergies = null
	ion.free()


func test_online() -> void:
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	patch(true)
	strike(ally)
	send(Game.TEAM_RED)
	var copy := zones("note", true)
	check(copy.size() == 1 and copy[0] is ChorusKit.Harsh and copy[0].host == ally and int(copy[0].info.n) == 2, "clients see the note on the ally and how many hits are left")


func test_bot() -> void:
	var ai := bot()
	fresh(Vector3(5, 0, 0), Vector3(9, 0, 0))
	c.passive_alternate = false
	check(not c.kit.bot_support(ai), "the bot holds Resonance while everyone is healthy")
	ally.hp = ally.max_hp * 0.7
	check(c.kit.bot_support(ai) and ally.hp > ally.max_hp * 0.7, "heals an ally below 75%")
	fresh(Vector3(5, 0, 0), Vector3(9, 0, 0))
	c.passive_alternate = true
	check(not c.kit.bot_support(ai), "holds Dissonance while nobody is attacked")
	foe.attack_target = ally
	check(c.kit.bot_support(ai) and notes().size() == 1 and notes()[0].host == ally, "and puts it on the ally being attacked")
	ai.free()
