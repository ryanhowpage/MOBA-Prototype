extends KitBench
## Bloom: every changed ability and talent, what stops them, what clients are
## sent, and what the bot does. Run from the project folder:
##   godot --headless --path . res://tests/bloom_smoke.tscn


func subject() -> String:
	return "bloom"


func tests() -> void:
	test_graft()
	test_weave()
	test_ring()
	test_talents()
	test_bond()
	test_online()
	test_bot()


func test_graft() -> void:
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	check(c.cast("Q", ally.global_position) and zones("bud").size() == 1, "Graft sets a bud on the ally")
	run(2.9)
	check(ally.hp == 1000.0, "which heals nothing at first")
	run(0.2)
	check(near(ally.hp - 1000.0, given(140.0)) and zones("bud").is_empty(), "after 3 s it blooms for 85 + 55%% NRG (%.1f)" % (ally.hp - 1000.0))
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.cast("Q", ally.global_position)
	run(1.0)
	ally.take_damage(400.0, foe, Unit.DMG_TRUE)
	run(STEP * 2)
	check(near(ally.hp - 600.0, given(140.0 * 0.6)) and zones("bud").is_empty(), "below 35%% health it blooms at once for 60%% (%.1f)" % (ally.hp - 600.0))
	fresh()
	c.hp = 1000.0
	c.cast("Q", Vector3(3, 0, 0))
	run(3.1)
	check(near(c.hp - 1000.0, 140.0), "with nobody in reach it goes on Bloom")
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.cast("Q", ally.global_position)
	run(1.0)
	ally.apply_stun(1.0)
	c.apply_stun(1.0)
	run(2.1)
	check(ally.hp > 1000.0, "a stun doesn't stop it")
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.cast("Q", ally.global_position)
	run(1.0)
	c.die(foe)
	run(2.1)
	check(ally.hp > 1000.0, "nor does Bloom's death")
	fresh(Vector3(5, 0, 0))
	c.cast("Q", ally.global_position)
	run(1.0)
	ally.die(foe)
	run(STEP * 2)
	check(zones("bud").is_empty(), "it is gone when the ally dies")
	run(3.0)


func hedge() -> BloomKit.Hedge:
	var all := zones("hedge")
	return all[0] if not all.is_empty() else null


func test_weave() -> void:
	fresh(Vector3(2, 0, 0), Vector3(12, 0, 0))
	check(c.cast("E", Vector3(5, 0, 0)), "Bark Weave")
	var h := hedge()
	check(h != null and near(h.global_position.x, 5.0, 0.01) and near(h.ends()[0].distance_to(h.ends()[1]), 4.0, 0.01) and near(h.ends()[0].x, 5.0, 0.01), "a 4 m hedge across the aim")
	check(near(h.soak, 210.0), "it soaks 150 + 60%% NRG (%.0f)" % h.soak)
	shoot(Vector3(10, 0, 0), Vector3.LEFT, 100.0)
	run(0.7)
	check(ally.hp == ally.max_hp and near(h.soak, 110.0), "an enemy shot stops at it")
	shoot(Vector3(10, 0, 3), Vector3.LEFT, 100.0)
	run(0.7)
	check(near(h.soak, 110.0), "a shot past its end flies on")
	var mine := shoot(Vector3(1, 0, 0), Vector3.RIGHT, 50.0, c)
	run(0.4)
	check(foe.hp == foe.max_hp - 50.0 or mine.global_position.x > 6.0, "allied shots fly through")
	run(0.5)
	h.left = 3.0
	foe.projectile_speed = 20.0
	foe.attack_range = 20.0
	foe._release_attack(ally)
	run(1.0)
	check(ally.hp == ally.max_hp and h.soak < 110.0 and is_instance_valid(h), "a basic attack stops too (%.0f left)" % h.soak)
	foe.attack_range = 5.0
	foe.stop()
	shoot(Vector3(10, 0, 0), Vector3.LEFT, 300.0)
	run(0.6)
	check(ally.hp == ally.max_hp and hedge() == null, "the shot that breaks it is still stopped (%.0f, %s)" % [ally.hp, hedge()])
	shoot(Vector3(10, 0, 0), Vector3.LEFT, 100.0)
	run(0.7)
	check(ally.hp < ally.max_hp, "then shots come through again")
	fresh()
	c.cast("E", Vector3(20, 0, 0))
	check(near(hedge().global_position.x, 7.0, 0.01), "no farther than 7 m")
	run(2.9)
	check(hedge() != null, "it stands 3 s")
	run(0.2)
	check(hedge() == null, "and wilts")
	fresh(Vector3(6, 0, 1), Vector3(7, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	walk(foe, Vector3(4, 0, 0))
	check(near(foe.slow_pct, 0.25, 0.01) and foe.slow_time > 0.4 and not foe.root_held(), "an enemy who walks through is slowed by 25%")
	check(foe.global_position.x < 4.1, "and isn't held up")
	walk(ally, Vector3(4, 0, 1))
	check(ally.slow_time <= 0.0 and near(ally.current_haste_move_pct(), 0.0, 0.01), "allies walk through as they are")
	fresh(FAR, Vector3(7, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	foe.global_position = Vector3(1, 0, 0)
	run(0.1)
	check(foe.slow_time <= 0.0, "a blink goes over it")
	c.die(foe)
	run(0.5)
	check(hedge() != null, "it stands when Bloom falls")


func ring() -> BloomKit.Ring:
	var all := zones("ring")
	return all[0] if not all.is_empty() else null


func test_ring() -> void:
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.hp = 1000.0
	check(c.cast("R", Vector3.ZERO), "Verdant Ring")
	check(ring() != null and near(ring().radius, 6.0, 0.01), "a 6 m ring on the ground")
	run(0.9)
	check(ally.hp == 1000.0, "heals come every second")
	run(0.2)
	check(near(ally.hp - 1000.0, given(59.0)) and near(c.hp - 1000.0, 59.0), "45 + 14%% NRG each (%.1f)" % (ally.hp - 1000.0))
	c.global_position = Vector3(15, 0, 0)
	run(1.0)
	check(near(c.hp - 1000.0, 59.0) and ally.hp > 1000.0 + given(100.0), "it stays where it was planted")
	run(3.1)
	check(near(ally.hp - 1000.0, given(295.0), 1.5) and ring() == null, "five heals in 5 s (%.1f)" % (ally.hp - 1000.0))
	fresh(Vector3(5, 0, 0), Vector3(0.5, 0, 0))
	c.cast("R", Vector3.ZERO)
	run(1.0)
	check(ring() != null and near(ring().trampled(), 0.67, 0.05), "an enemy at its heart starts to trample it (%.2f)" % ring().trampled())
	foe.take_damage(10.0, ally)
	run(STEP * 2)
	check(ring().trampled() < 0.05, "a hit starts that over")
	run(1.6)
	check(ring() == null, "1.5 s unhurt ends the ring")
	fresh(Vector3(5, 0, 0), Vector3(4, 0, 0))
	c.cast("R", Vector3.ZERO)
	run(3.0)
	check(ring() != null and ring().trampled() == 0.0, "standing elsewhere in it does nothing")
	c.die(foe)
	ally.hp = 1000.0
	run(1.1)
	check(ally.hp > 1000.0, "it goes on when Bloom falls")


func test_talents() -> void:
	talent(10, 0)
	fresh(Vector3(5, 0, 0))
	check(c.cast("Q", ally.global_position) and c.cast("Q", c.global_position) and zones("bud").size() == 2, "Rapid Graft: two at once")
	talent(10, 1)
	fresh(Vector3(5, 0, 0))
	ally.hp = 1000.0
	c.hp = 1000.0
	c.cast("Q", ally.global_position)
	run(3.1)
	check(near(c.hp - 1000.0, 140.0) and ally.hp > 1000.0, "Shared Roots: Graft heals Bloom too (%.1f)" % (c.hp - 1000.0))
	talent(20, 0)
	fresh(FAR, Vector3(7, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	walk(foe, Vector3(4.9, 0, 0))
	check(foe.root_held(), "Thornweave: walking in roots")
	run(0.8)
	check(not foe.root_held() and foe.slow_time > 0.0, "for 0.75 s, once")
	talent(20, 1)
	fresh(Vector3(6, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	walk(ally, Vector3(4, 0, 0))
	check(near(ally.current_haste_move_pct(), 0.25, 0.01) and ally.slow_time <= 0.0, "Sapflow: 25% faster")
	run(2.6)
	check(near(ally.current_haste_move_pct(), 0.0, 0.01), "for 2.5 s")
	talent(25, 0)
	fresh(Vector3(7.5, 0, 0))
	ally.apply_stun(3.0)
	ally.apply_slow(0.5, 3.0)
	ally.apply_silence(3.0)
	c.cast("R", Vector3.ZERO)
	check(near(ring().radius, 8.0, 0.01) and not ally.is_stunned() and not ally.is_silenced() and ally.slow_time <= 0.0, "Overgrowth: 8 m wide, and it frees allies as it is planted")
	talent(25, 1)
	fresh(Vector3(5, 0, 0), Vector3(0.5, 0, 0))
	ally.hp = 1000.0
	c.cast("R", Vector3.ZERO)
	run(6.9)
	check(ring() != null, "Evergreen: it can't be trampled and stands 7 s")
	run(0.2)
	check(near(ally.hp - 1000.0, given(59.0 * 7.0), 2.0), "seven heals (%.1f)" % (ally.hp - 1000.0))
	talent(0, 0)


## Shade and Green with Mirage is told of both heals (checked for real in
## tests/lore_bonds_sweep.gd): here only that nobody else's heals change.
func test_bond() -> void:
	check(LoreBondsC.heal_cast(c, c.abilities.Q, ally, [ally], 100.0) == 100.0, "without its bond Graft heals its own amount")


func test_online() -> void:
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	c.cast("Q", ally.global_position)
	c.cast("E", Vector3(6, 0, 0))
	c.cast("R", Vector3.ZERO)
	shoot(Vector3(10, 0, 0), Vector3.LEFT, 105.0)
	run(0.4)
	foe.global_position = Vector3(0, 0, 0.3)
	run(0.5)
	var rows := send(Game.TEAM_BLUE)
	check(rows.size() == 3, "a client is sent all three")
	var bud: BloomKit.Bud = zones("bud", true)[0]
	var weave: BloomKit.Hedge = zones("hedge", true)[0]
	var bed: BloomKit.Ring = zones("ring", true)[0]
	check(bud.host == ally and near(bud.left, 2.1, 0.1), "the bud rides on the ally")
	check(near(weave.info.s, 0.5, 0.02) and near(weave.ends()[0].x, 6.0, 0.05), "the hedge stands where it does and shows what is left of it")
	check(near(bed.trampled(), 0.33, 0.06) and near(bed.radius, 6.0, 0.01) and near(bed.heart(), 1.0, 0.01), "the ring shows how far it is trampled (%.2f)" % bed.trampled())
	var hp := ally.hp
	bed._process(1.0)
	bud._process(9.0)
	check(ally.hp == hp, "copies do nothing themselves")
	var shot := shoot(Vector3(9, 0, 0), Vector3.LEFT, 500.0)
	shot.visual_only = true
	for i in 30:
		if not shot.is_queued_for_deletion():
			shot._process(STEP)
	check(shot.is_queued_for_deletion() and zones("hedge", true).size() == 1, "a client's shot stops at the drawn hedge")
	KitZone.apply_rows({}, self, unit_of)
	check(zones("bud", true).is_empty() and zones("ring", true).is_empty(), "and they go when the server's do")


func test_bot() -> void:
	ranks(1)
	var ai := bot()
	fresh(Vector3(4, 0, 0), Vector3(9, 0, 0))
	ally.hp = ally.max_hp * 0.85
	ally.take_damage(1.0, foe)
	check(ai._try_support() == false and c.kit.bot_support(ai) and zones("bud").size() == 1, "it grafts an ally in a fight at 85% health")
	c.cooldowns.Q = 0.0
	check(not c.kit._bot_graft(ai), "not a second bud on the same ally")
	fresh(Vector3(3, 0, 0), Vector3(8, 0, 0))
	foe.attack_range = 6.0
	ally.hp = ally.max_hp * 0.65
	ally.take_damage(1.0, foe)
	check(c.kit.bot_support(ai) and hedge() != null and hedge().global_position.x > 3.5 and hedge().global_position.x < 7.0, "it raises the hedge between a hurt ally and who shoots them")
	fresh(Vector3(3, 0, 0), Vector3(8, 0, 0))
	ally.hp = ally.max_hp * 0.5
	c.hp = c.max_hp * 0.5
	check(c.kit.bot_support(ai) and ring() != null, "it plants the ring for two hurt allies")
	check(KitZone.shelter_for(ally) == ring() and KitZone.shelter_for(foe) == null, "hurt allied bots know to stay in it")
	ai.enemy = foe
	c.hp = c.max_hp * 0.1
	check(ai._try_disengage(0.1) and ai.note == "shelter", "and don't run from it")
	ally.hp = ally.max_hp
	check(KitZone.shelter_for(ally) == null, "healthy ones leave")
	ai.queue_free()
