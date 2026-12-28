extends Node3D
## Stowaway's kit (abilities/stowaway_kit.gd): Free Ride, Gut Hook, Stow (ride,
## hop, leave, pop-out stun, minion collision), Jump Ship and Breakout.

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


func minion(kind: String, team: int, at: Vector3) -> Minion:
	var m := Minion.new()
	m.configure(kind, team)
	m.acquire_range = 0.0
	add_child(m)
	m.global_position = at
	m.set_process(false)
	return m


func ready_all(c: Champion) -> void:
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	c.mana = c.max_mana


class NoEnemyVision:
	func is_visible_to(_team, _unit) -> bool:
		return false


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("stowaway", Game.TEAM_BLUE)
	var t := voyager("glass", Game.TEAM_RED)
	t.max_hp = 100000.0
	t.hp = 100000.0
	t.armor = 0.0
	t.set_process(false)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	check(c.data.faction == "Drifter" and c.data.champion_class == "Assassin" and c.abilities.W.display_name == "Stow", "Stowaway is a Drifter Assassin with Stow")
	check(StowawayKit.owns(c), "Free Ride passive is wired")

	var unseen := minion("melee", t.team, Vector3.RIGHT * 2)
	t.position = Vector3.RIGHT * 4
	Game.vision = NoEnemyVision.new()
	check(StowawayKit.carrier_near(c, c.position, unseen.position, 6.0) == null, "Stow skips unseen enemy minions")
	check(StowawayKit.burst_minion(c, c.abilities.R, t) == null, "Breakout skips unseen enemy minions")
	check(StowawayKit.bot_carrier(c, c.abilities.W, t) == null, "bots skip unseen enemy minions")
	Game.vision = null
	check(StowawayKit.carrier_near(c, c.position, unseen.position, 6.0) == unseen, "an enemy minion in sight can carry Stowaway")
	unseen.free()

	# Gut Hook: two stabs; the second deals +50% to a slowed target.
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 1.5
	var hp0 := t.hp
	check(c.cast("Q", t.position), "Gut Hook casts on an enemy in reach")
	var stab := hp0 - t.hp
	await get_tree().create_timer(0.35).timeout
	check(stab > 0.0 and absf((hp0 - t.hp) - stab * 2.0) < 2.0, "two equal stabs on an unslowed target (%.1f vs %.1f)" % [hp0 - t.hp, stab * 2.0])
	ready_all(c)
	t.apply_slow(0.3, 5.0)
	hp0 = t.hp
	c.cast("Q", t.position)
	stab = hp0 - t.hp
	await get_tree().create_timer(0.35).timeout
	check(absf((hp0 - t.hp) - stab * 2.5) < 2.0, "the second stab deals +50%% to a slowed target (%.1f vs %.1f)" % [hp0 - t.hp, stab * 2.5])
	t.slow_time = 0.0
	t.slow_pct = 0.0
	t._slow_durations.clear()

	var barbed: AbilityData = c.abilities.Q.duplicate()
	barbed.slow_pct = 0.25
	barbed.slow_duration = 1.0
	t.parry_time = 1.0
	hp0 = t.hp
	StowawayKit.gut_hook(c, barbed, t)
	check(t.hp == hp0 and t.parry_time == 0.0 and not t.is_slowed(), "a parried Barbed Hook stab deals no damage or slow")
	await get_tree().create_timer(0.3).timeout
	check(t.hp < hp0 and t.is_slowed(), "the unblocked second stab still applies Barbed Hook")
	c.stun_time = 0.0
	t._slow_durations.clear()
	t.slow_time = 0.0
	t.slow_pct = 0.0

	# A Voyager near the cursor must not take a cast aimed at a minion.
	var aimed := minion("melee", Game.TEAM_RED, Vector3(1.5, 0, 0))
	t.position = aimed.position + Vector3(0, 0, 1.1)
	var minion_hp := aimed.hp
	ready_all(c)
	check(c.cast("Q", aimed.position) and aimed.hp < minion_hp, "Gut Hook stabs the minion under the cursor")
	await get_tree().create_timer(0.3).timeout
	minion_hp = aimed.hp
	check(c.cast("E", aimed.position), "Jump Ship can aim at the same minion")
	await get_tree().create_timer(0.4).timeout
	check(aimed.hp < minion_hp, "Jump Ship lands on the minion under the cursor")
	aimed.free()
	c.position = Vector3.ZERO

	# Stow: needs a melee or caster minion in range; never a cannon or super.
	ready_all(c)
	var cannon := minion("cannon", Game.TEAM_RED, Vector3(2, 0, 0))
	check(not c.cast("W", cannon.global_position), "Stow can't ride a cannon minion")
	var sup := minion("melee", Game.TEAM_RED, Vector3(2, 0, 2))
	sup.make_super(2.0, 1.5)
	check(not c.cast("W", sup.global_position), "Stow can't ride a super minion")
	cannon.queue_free()
	sup.queue_free()
	await get_tree().process_frame
	var m1 := minion("melee", Game.TEAM_RED, Vector3(3, 0, 0))   # an enemy minion: either team works
	var m2 := minion("caster", Game.TEAM_BLUE, Vector3(5, 0, 0))
	var far := minion("melee", Game.TEAM_BLUE, Vector3(12, 0, 0))
	t.position = Vector3(20, 0, 0)
	c.hp = c.max_hp * 0.5
	check(c.cast("W", m1.global_position), "Stow dives into an enemy melee minion within 4 m")
	check(StowawayKit.stowed(c) and c.stow_carrier == m1 and not c.targetable, "she rides it, untargetable")
	check(c.hidden_in_peak_drop() and not Minion.collides_with_minions(c), "hidden from enemies and out of minion collision while riding")
	m1.global_position = Vector3(3.5, 0, 0.5)
	var hp_before := c.hp
	await get_tree().create_timer(0.5).timeout
	check(Game.flat_dist(c.global_position, m1.global_position) < 0.05, "she moves with the minion")
	check(c.hp > hp_before + c.max_hp * 0.005, "Free Ride heals her while she rides (%.1f -> %.1f)" % [hp_before, c.hp])
	check(m1.stow_carry_left > 0.0 and StatusFx.extra_flags2(m1) & (1 << int(StatusFx.FLAGS2["stow_carrying"][0])) != 0, "the carrier carries the shimmer flag")
	check(not c.can_cast("Q"), "no Gut Hook from inside a minion")
	c.order_move(Vector3(-5, 0, 0))
	await get_tree().process_frame
	check(Game.flat_dist(c.global_position, m1.global_position) < 0.05, "move orders don't pull her out")
	c.start_recall()
	check(not c.is_recalling() and not c.can_start_interaction(), "no Recall or channels from inside a minion")
	check(c.why_cannot_spell(0) != "", "no utility spells from inside a minion")
	# Grounded, a recast can't hop (it would leave instead), so check the rule directly.
	c.apply_grounded(0.5)
	check(c.is_grounded() and c.can_cast("W") and not c.abilities.W.recast_moves_caster() and c.abilities.R.recast_moves_caster(), "grounded keeps Stow's recast (to leave) and blocks Breakout's burst")
	c.grounded_time = 0.0

	# Hop to another minion within 3 m (once), then a recast leaves.
	check(c.cast("W", m2.global_position) and c.stow_carrier == m2 and c.stow_hops_left == 0, "a recast hops to another minion within 3 m")
	check(m1.stow_rider == null and m2.stow_rider == c, "the old carrier lets go")
	check(m1.stow_carry_left == 0.0 and m2.stow_carry_left > 0.0, "only the new carrier shimmers")
	check(c.cast("W", far.global_position) and not StowawayKit.stowed(c), "with no hop left, a recast leaves")
	check(c.targetable and Game.flat_dist(c.global_position, m2.global_position) >= m2.radius + c.radius - 0.05, "she pops out beside the minion, targetable again")
	check(c.stow_crit_until > Game.match_time, "Free Ride's crit is ready after leaving")

	# Free Ride crit: the first attack after leaving crits for +60%, once.
	t.position = c.global_position + Vector3.RIGHT * 1.2
	var base := c._attack_damage_against(t)
	hp0 = t.hp
	c._release_attack(t)
	var crit_hit := hp0 - t.hp
	hp0 = t.hp
	c._release_attack(t)
	var plain := hp0 - t.hp
	check(absf(crit_hit - plain * 1.6) < 2.0 and plain > 0.0, "the first attack after leaving crits for +60%% (%.1f vs %.1f; base %.1f)" % [crit_hit, plain, base])

	# The minion dies under her: she pops out stunned.
	ready_all(c)
	c.position = Vector3(1, 0, 0)
	check(c.cast("W", m2.global_position), "Stow again")
	m2.take_damage(100000.0, null)
	check(c.targetable and c.is_stunned() and c.stow_left == 0.0, "carrier death ejects her before the minion is freed")
	await get_tree().process_frame
	await get_tree().process_frame
	check(not StowawayKit.stowed(c) and c.is_stunned() and c.targetable, "if the minion dies she pops out stunned")
	c.stun_time = 0.0

	# The ride ends by itself after 6 s.
	ready_all(c)
	var m3 := minion("caster", Game.TEAM_RED, c.global_position + Vector3(1, 0, 0))
	c.cast("W", m3.global_position)
	Game.match_time += 6.1
	await get_tree().process_frame
	check(not StowawayKit.stowed(c) and not c.is_stunned(), "the ride ends after 6 s without a stun")

	ready_all(c)
	var removed := minion("caster", Game.TEAM_RED, c.position)
	StowawayKit.enter(c, c.abilities.W, removed)
	removed.free()
	StowawayKit.tick(c, 0.016)
	check(c.targetable and c.stow_left == 0.0 and c.is_stunned(), "a removed carrier cannot leave its rider hidden")
	c.stun_time = 0.0

	# Jump Ship: 2.5 m on foot, 5 m from inside a minion; silences.
	ready_all(c)
	c.position = Vector3.ZERO
	t.position = Vector3(4.5, 0, 0)
	check(not c.cast("E", t.position), "on foot Jump Ship reaches only 2.5 m")
	var m4 := minion("melee", Game.TEAM_BLUE, Vector3(0.5, 0, 0))
	c.cast("W", m4.global_position)
	check(StowawayKit.leap_range(c, c.abilities.E) == 5.0, "from a minion it reaches 5 m")
	hp0 = t.hp
	check(c.cast("E", t.position), "Jump Ship casts from inside a minion")
	check(not StowawayKit.stowed(c) and c.dashing, "she bursts out and leaps")
	for i in 30:
		if not c.dashing:
			break
		await get_tree().process_frame
	check(hp0 - t.hp > 50.0 and t.is_silenced(), "Jump Ship lands for damage and silences")
	t.silence_time = 0.0

	# Breakout: mark, then burst from a minion within 8 m of the target.
	for u in [m1, m3, m4, far]:
		if is_instance_valid(u):
			u.queue_free()
	await get_tree().process_frame
	ready_all(c)
	c.position = Vector3.ZERO
	t.position = Vector3(0, 0, 10)
	check(c.cast("R", t.position), "Breakout marks an enemy Voyager within 12 m")
	check(StowawayKit.mark_target(c) == t and c.stow_bursts_left == 1, "the target is marked")
	check(not c.cast("R", t.position), "no burst with no minion near the target")
	var m5 := minion("caster", Game.TEAM_RED, Vector3(0, 0, 6))
	hp0 = t.hp
	check(c.cast("R", t.position), "the recast bursts from a minion near the target")
	for i in 30:
		if not c.dashing:
			break
		await get_tree().process_frame
	check(hp0 - t.hp > 120.0 and Game.flat_dist(c.global_position, t.global_position) < 2.0, "Breakout lands on the target (%.1f dmg, %.1f m off, dashing %s)" % [hp0 - t.hp, Game.flat_dist(c.global_position, t.global_position), c.dashing])
	check(c.stow_bursts_left == 0 and not c.can_cast("R"), "one burst per mark")
	# A takedown on the marked target refunds half the cooldown.
	ready_all(c)
	c.cast("R", t.position)
	var cd: float = c.cooldowns.R
	c.on_takedown(t)
	check(absf(c.cooldowns.R - cd * 0.5) < 0.5, "a takedown on the target refunds half of Breakout's cooldown (%.1f -> %.1f)" % [cd, c.cooldowns.R])
	m5.queue_free()

	# Online: the stowed flag hides her and the private state carries recasts.
	ready_all(c)
	c.position = Vector3(-10, 0, -10)
	var m6 := minion("melee", Game.TEAM_BLUE, c.global_position + Vector3(1, 0, 0))
	check(c.cast("W", m6.global_position), "Stow once more (%s)" % AbilityRunner.why_no_target(c, c.abilities.W, m6.global_position))
	check(StatusFx.extra_flags2(c) & (1 << int(StatusFx.FLAGS2["stowed"][0])) != 0, "the stowed flag is set while riding")
	c.die(null)
	await get_tree().process_frame
	check(m6.stow_rider == null and c.stow_carrier == null, "dying while stowed frees the minion")

	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
