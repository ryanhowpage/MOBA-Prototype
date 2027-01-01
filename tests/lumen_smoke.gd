extends KitBench
## Lumen: every changed ability and talent, what stops them, what clients are
## sent, and what the bot does. Run from the project folder:
##   godot --headless --path . res://tests/lumen_smoke.tscn


func subject() -> String:
	return "lumen"


func tests() -> void:
	# Triage Protocol heals with every cast; it isn't what is measured here.
	c.data.passive.amount = 0.0
	c.data.passive.amount_per_level = 0.0
	c.data.passive.ap_ratio = 0.0
	test_glint()
	test_bounce()
	test_mend()
	test_mend_breaks()
	test_reboot()
	test_talents()
	test_bond()
	test_online()
	test_bot()


func test_glint() -> void:
	fresh(Vector3(3, 0, 0), Vector3(6, 0, 0))
	ally.hp = 1000.0
	check(c.cast("Q", Vector3(9, 0, 0)), "Glint")
	run(0.6)
	check(near(foe.max_hp - foe.hp, 110.0), "the first enemy takes 60 + 50%% NRG (%.1f)" % (foe.max_hp - foe.hp))
	check(near(foe.slow_pct, 0.35, 0.01) or foe.slow_time > 0.0, "and is slowed")
	check(near(ally.hp - 1000.0, given(55.0)), "the ally it passes heals for 35 + 20%% NRG (%.1f)" % (ally.hp - 1000.0))
	var after := voyager("rivet", Game.TEAM_RED, Vector3(8, 0, 0))
	fresh(FAR, Vector3(6, 0, 0))
	put(after, Vector3(8, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.7)
	check(after.hp == after.max_hp, "it stops at the first enemy")
	after.free()


## The deck's edge is a wall: Lumen stands 4 m from it.
func test_bounce() -> void:
	var edge: float = Game.map_half.y
	fresh()
	c.global_position = Vector3(0, 0, edge - 4.0)
	put(ally, Vector3(0, 0, edge - 2.0))
	put(foe, Vector3(3, 0, edge - 2.0))
	ally.hp = 1000.0
	# Up at 45 degrees and back down again.
	put(ally, Vector3(2, 0, edge - 2.0))
	put(foe, Vector3(6, 0, edge - 2.2))
	ally.hp = 1000.0
	c.cast("Q", Vector3(3, 0, edge - 1.0))
	run(0.9)
	check(foe.hp < foe.max_hp, "it bounces off the wall and hits an enemy on the way back")
	check(near(ally.hp - 1000.0, given(55.0)), "an ally is healed once (%.1f)" % (ally.hp - 1000.0))
	fresh()
	c.global_position = Vector3(0, 0, edge - 4.0)
	put(ally, Vector3(0.0, 0, edge - 10.6))
	c.cast("Q", Vector3(0, 0, edge))
	run(0.3)
	ally.hp = 1000.0
	run(1.0)
	check(ally.hp == 1000.0, "it flies 6 m after the bounce and no farther")
	fresh()
	c.global_position = Vector3(0, 0, edge - 4.0)
	put(ally, Vector3(0.0, 0, edge - 6.0))
	ally.hp = 1000.0
	c.cast("Q", Vector3(0, 0, edge))
	run(0.1)
	c.die(foe)
	run(1.0)
	check(ally.hp > 1000.0, "it still bounces and heals when Lumen dies")


func beams() -> Array:
	return zones("beam")


func test_mend() -> void:
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	check(c.cast("W", ally.global_position) and beams().size() == 1, "Nanite Mend holds a beam")
	check(not c.kit.can_attack(foe) and near(c.kit.move_mult(), 0.8, 0.001), "Lumen walks at 80% speed and can't attack")
	run(1.01)
	check(near(ally.hp - 1000.0, given(65.0)), "45 + 20%% NRG in a second (%.1f)" % (ally.hp - 1000.0))
	run(1.6)
	check(near(ally.hp - 1000.0, given(65.0) * 2.5) and beams().is_empty(), "2.5 s of it (%.1f)" % (ally.hp - 1000.0))
	check(c.kit.can_attack(foe) and c.kit.move_mult() == 1.0, "then it can attack again")
	fresh()
	c.hp = 1000.0
	c.cast("W", Vector3(3, 0, 0))
	run(2.6)
	check(near(c.hp - 1000.0, 65.0 * 2.5 * 0.5), "half as much on Lumen (%.1f)" % (c.hp - 1000.0))
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	run(0.6)
	check(c.cooldowns.W > 5.0 and c.can_cast("W") and c.cast("W", ally.global_position) and beams().is_empty(), "a second press stops it")
	check(not c.can_cast("W"), "and the cooldown runs")


func test_mend_breaks() -> void:
	fresh(Vector3(5, 0, 0), Vector3(2.5, 0, 3))
	c.cast("W", ally.global_position)
	run(0.2)
	check(beams().size() == 1, "an enemy beside the beam doesn't stop it")
	put(foe, Vector3(2.5, 0, 0.4))
	run(STEP * 2)
	check(beams().is_empty() and c.kit.can_attack(foe), "one standing in it does")
	fresh(Vector3(5, 0, 0), Vector3(2.5, 0, 0))
	check(not c.cast("W", ally.global_position), "it won't start through an enemy")
	fresh(Vector3(5, 0, 0), Vector3(6.0, 0, 0))
	check(c.cast("W", ally.global_position), "an enemy behind the ally is no trouble")
	fresh(Vector3(6, 0, 0))
	c.cast("W", ally.global_position)
	ally.global_position = Vector3(8.0, 0, 0)
	run(0.1)
	check(beams().size() == 1, "8 m is still in reach")
	ally.global_position = Vector3(9.0, 0, 0)
	run(0.1)
	check(beams().is_empty(), "farther breaks it")
	for what in ["stun", "death", "ally"]:
		fresh(Vector3(5, 0, 0))
		c.cast("W", ally.global_position)
		run(0.2)
		match what:
			"stun": c.apply_stun(1.0)
			"death": c.die(foe)
			"ally": ally.die(foe)
		run(STEP * 2)
		check(beams().is_empty(), "%s ends it" % what)
	fresh(Vector3(5, 0, 0))
	c.cast("W", ally.global_position)
	c.apply_root(1.0)
	run(0.2)
	check(beams().size() == 1, "a root doesn't")


func test_reboot() -> void:
	fresh(Vector3(5, 0, 0))
	check(c.cast("R", Vector3.ZERO) and zones("clock").is_empty(), "Mass Reboot starts up first")
	run(0.55)
	check(zones("clock").size() == 2, "then covers Lumen and the ally")
	ally.take_damage(9999.0, foe, Unit.DMG_TRUE)
	check(ally.alive and ally.in_stasis() and not ally.targetable, "whoever would be knocked out collapses")
	var low := ally.hp
	ally.take_damage(500.0, foe, Unit.DMG_TRUE)
	check(ally.hp == low and not ally.can_cast("Q"), "and can't be hit or act")
	c.hp = 1000.0
	run(2.3)
	check(ally.in_stasis(), "until it ends")
	run(0.3)
	check(ally.alive and not ally.in_stasis() and ally.targetable and near(ally.hp, ally.max_hp * 0.25, 2.0), "then gets up with 25%% health (%.0f)" % ally.hp)
	check(near(c.hp - 1000.0, 160.0) and zones("clock").is_empty(), "everyone standing heals 120 + 40%% NRG (%.1f)" % (c.hp - 1000.0))
	ally.take_damage(9999.0, foe, Unit.DMG_TRUE)
	check(not ally.alive, "after that they can be knocked out again")
	fresh(Vector3(14, 0, 0))
	c.cast("R", Vector3.ZERO)
	run(0.6)
	check(zones("clock").size() == 1, "an ally past 12 m isn't covered")
	run(3.0)
	fresh(Vector3(5, 0, 0))
	c.cast("R", Vector3.ZERO)
	run(0.2)
	c.die(foe)
	run(0.6)
	check(zones("clock").is_empty(), "Lumen's death while it starts up stops it")
	fresh(Vector3(5, 0, 0))
	c.cast("R", Vector3.ZERO)
	run(0.2)
	c.apply_stun(2.0)
	run(0.6)
	check(zones("clock").size() == 2, "a stun doesn't")
	c.take_damage(9999.0, foe, Unit.DMG_TRUE)
	check(c.alive and c.in_stasis(), "Lumen is covered too")
	ally.hp = 1000.0
	run(2.6)
	check(c.alive and not c.in_stasis() and ally.hp > 1000.0, "and it still ends as it should")


func test_talents() -> void:
	var second := voyager("ironclad" if ResourceLoader.exists("res://data/ironclad.tres") else "cordon", Game.TEAM_BLUE, FAR)
	talent(10, 0)
	fresh(FAR, Vector3(4, 0, 0))
	var behind := voyager("rivet", Game.TEAM_RED, Vector3(7, 0, 0))
	put(behind, Vector3(7, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.7)
	check(foe.hp < foe.max_hp and behind.hp < behind.max_hp, "Prism Glint goes through every enemy")
	behind.free()
	talent(10, 1)
	fresh(FAR, Vector3(4, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.4)
	check(foe.is_silenced(), "Blinding Glint silences")
	talent(15, 0)
	fresh(Vector3(5, 0, 0))
	put(second, Vector3(5, 0, 3))
	ally.hp = 1000.0
	second.hp = 1000.0
	c.cast("W", ally.global_position)
	run(1.01)
	check(near(second.hp, ally.hp) and second.hp > 1000.0, "Mend Overflow heals an ally beside them as much")
	talent(15, 1)
	fresh(Vector3(5, 0, 0))
	put(second, Vector3(5, 0, 3))
	second.hp = 1000.0
	c.cast("W", ally.global_position)
	run(0.3)
	c.cast("W", second.global_position)
	run(1.01)
	check(beams().size() == 1 and beams()[0].host == second and second.hp > 1000.0, "Rapid Mend jumps to a second ally")
	c.cast("W", ally.global_position)
	check(beams().is_empty(), "once: the next press stops it")
	put(second, FAR)
	talent(25, 0)
	fresh(Vector3(5, 0, 0))
	ally.apply_stun(5.0)
	c.cast("R", Vector3.ZERO)
	run(0.6)
	check(not ally.is_stunned(), "Hard Reboot frees everyone it covers")
	run(3.0)
	var plain: float = c.abilities.R.cooldown
	talent(25, 1)
	check(near(c.abilities.R.cooldown, plain - 30.0, 0.01), "Overclocked Reboot is 30 s shorter")
	talent(0, 0)
	second.free()


func test_bond() -> void:
	var chorus := voyager("chorus", Game.TEAM_BLUE, FAR)
	Game.synergies = Synergies.new()
	add_child(Game.synergies)
	fresh(Vector3(5, 0, 0))
	put(chorus, Vector3(4, 0, 2))
	Game.synergies.rebuild()
	var b: Dictionary = LoreBondsC.bond(c, "hum_along")
	check(not b.is_empty(), "Lumen and Chorus are bonded")
	if not b.is_empty():
		LoreBondsC.heal_cast(chorus, chorus.abilities.R, chorus, [chorus], 50.0)
		run(3.0)
		ally.hp = 1000.0
		c.cast("R", Vector3.ZERO)
		run(3.1)
		check(near(ally.hp - 1000.0, given(160.0 * 1.2)), "Broadcast up to 4 s before Mass Reboot raises its heal (%.1f)" % (ally.hp - 1000.0))
	Game.synergies.free()
	Game.synergies = null
	chorus.free()


func test_online() -> void:
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 5))
	c.cast("W", ally.global_position)
	run(0.1)
	send(Game.TEAM_RED)
	var copy = zones("beam", true)
	check(copy.size() == 1 and copy[0] is LumenKit.Beam and copy[0].host == ally and copy[0].caster == c, "clients get the beam and both its ends")
	c.cast("R", Vector3.ZERO)
	run(0.6)
	ally.take_damage(9999.0, foe, Unit.DMG_TRUE)
	send(Game.TEAM_RED)
	copy = zones("clock", true).filter(func(z): return z.host == ally)
	check(copy.size() == 1 and copy[0].info.get("d", 0) == 1 and near(copy[0].left, 2.5, 0.3), "and a clock that says who collapsed and how long is left")
	run(3.0)
	send(Game.TEAM_RED)
	check(zones("beam", true).is_empty() and zones("clock", true).is_empty(), "they go when it is over")


func test_bot() -> void:
	var ai := bot()
	fresh(Vector3(5, 0, 0), Vector3(9, 0, 0))
	ally.hp = 900.0
	foe.attack_target = ally
	check(c.kit.bot_support(ai) and beams().size() == 1 and beams()[0].host == ally, "the bot beams a hurt ally")
	put(foe, Vector3(2.5, 0, 1.2))
	check(c.kit.bot_urgent(ai) and c.move_target != null and c.move_target.z < -0.5, "steps aside from an enemy about to cut it")
	fresh(Vector3(5, 0, 0), Vector3(9, 0, 0))
	ally.hp = ally.max_hp * 0.15
	check(c.kit.bot_support(ai) and c.cooldowns.R > 0.0, "saves a nearly dead ally with Mass Reboot")
	run(3.2)
	fresh(FAR, Vector3(6, 0, 0))
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "fires Glint at an enemy")
	fresh(Vector3(4, 0, 2), Vector3(9, 0, 9))
	c.cooldowns.W = 5.0
	ally.hp = 500.0
	ai.enemy = null
	check(c.kit.bot_support(ai) and c.cooldowns.Q > 0.0, "and through a hurt ally")
	ai.free()
