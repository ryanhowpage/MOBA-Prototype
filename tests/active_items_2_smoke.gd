extends Node
## Headless test for the second wave of item actives. Run from the project folder:
##   godot --headless --path . res://tests/active_items_2_smoke.tscn
## 1. Stasis Projector, Hardlight Cocoon, Interceptor Harness, Grapnel
##    Launcher and Survey Drone load with actives and icons; the two stasis
##    items can't be carried together.
## 2. Stasis: untargetable, immune to damage and crowd control, can't act.
##    The ally version needs an ally in range and doesn't spend its cooldown
##    without one.
## 3. Heal and shield power raises heals and shields on others only.
## 4. Interceptor Harness dashes to an ally and takes a share of its damage.
## 5. Grapnel Launcher pulls you to an enemy champion; a miss refunds half.
## 6. Survey Drone reveals and blinds an enemy ward.
## 7. Relay Beacon pays a little gold after the quest.
## 8. Bots use stasis and the ally dash.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _start_match(keep_bots := false) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if not keep_bots:
		for n in get_tree().root.find_children("*", "BotAI", true, false):
			n.queue_free()
	await _frames(1)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _give(c, ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	for id in ids:
		c.inventory.add(Shop.get_item(id))
	c.inventory.active_cooldowns = {}
	c.inventory.notify_changed()


## Moves every unit but `keep` well away from `center`.
func _clear_area(center: Vector3, keep: Array) -> void:
	for u in Game.units:
		if keep.has(u) or u.is_structure or not u.alive:
			continue
		if Game.flat_dist(u.global_position, center) < 25.0:
			if u.is_ward:
				u.die(null)
			else:
				_put(u, u.global_position + Vector3(0, 0, 60))


func _run() -> void:
	print("\n== Data")
	var ids := ["stasis_projector", "hardlight_cocoon", "interceptor_harness", "grapnel_launcher", "survey_drone"]
	for id in ids:
		var it := Shop.get_item(id)
		_check(it != null and it.active != null and it.icon != null, "%s loads with an active and an icon" % id)
	_check(Shop.get_item("survey_drone").cost == 950, "Survey Drone is the cheap completion (950)")

	await _start_match()
	var me: Champion = Game.player
	var blue := Game.TEAM_BLUE
	var ally: Champion = Game.units.filter(func(u): return u.is_champion and u.team == blue and u != me)[0]
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team != blue)[0]
	var y: float = me.global_position.y
	var center := Vector3(0, y, 40)

	print("\n== Stasis items")
	_give(me, [])
	_put(me, me.spawn_point)
	me.gold = 20000
	_check(me.order_buy("stasis_projector"), "buy Stasis Projector")
	var why := Shop.why_cannot_buy(me, Shop.get_item("hardlight_cocoon"))
	_check(why != "", "Hardlight Cocoon refused alongside it (%s)" % why)

	_clear_area(center, [me, ally, foe])
	_put(me, center)
	_put(ally, center + Vector3(30, 0, 0))
	_check(not me.use_active(0, ally.global_position), "no ally in range: nothing happens")
	_check(me.inventory.active_cooldown(Shop.get_item("stasis_projector")) == 0.0, "and the cooldown isn't spent")
	_put(ally, center + Vector3(4, 0, 0))
	_check(me.use_active(0, ally.global_position), "Stasis Projector on an ally in range")
	_check(ally.in_stasis() and not ally.targetable, "ally is in stasis and untargetable")
	var hp0 := ally.hp
	ally.take_damage(500.0, foe)
	ally.apply_stun(2.0)
	ally.apply_slow(0.5, 2.0)
	_check(ally.hp == hp0 and not ally.is_stunned() and not ally.is_slowed(), "immune to damage, stun and slow")
	_check(not ally.can_cast("Q") and not ally.can_use_active(0), "can't cast in stasis")
	_check(not Game.enemies_of(Game.TEAM_RED).has(ally), "enemies can't pick it as a target")
	ally.stasis_time = 0.01
	await _frames(3)
	_check(not ally.in_stasis() and ally.targetable, "targetable again when it ends")

	_give(me, ["hardlight_cocoon"])
	_check(me.use_active(0, me.global_position) and me.in_stasis(), "Hardlight Cocoon puts you in stasis")
	_check(absf(me.stasis_time - 2.0) < 0.1, "for 2 s")
	_check(not me.can_cast("Q"), "can't cast while in it")
	me.stasis_time = 0.01
	await _frames(3)

	print("\n== Heal and shield power")
	_give(me, ["stasis_projector", "interceptor_harness"])
	_check(is_equal_approx(me.heal_shield_power, 0.16), "two items give +16%% (%.2f)" % me.heal_shield_power)
	_check(is_equal_approx(AbilityRunner.ally_amount(me, ally, 100.0), 116.0), "a heal on an ally is 16% stronger")
	_check(is_equal_approx(AbilityRunner.ally_amount(me, me, 100.0), 100.0), "a heal on yourself isn't")
	_check(Shop.get_item("stasis_projector").stat_text().contains("heal and shield power"), "the stat shows in item text")
	var spores: AbilityData = (load("res://data/bloom.tres") as ChampionData).abilities[1]
	_check(spores.key == "W" and is_equal_approx(spores.heal_shield_power_ratio, 2.0), "Bloom's Spore Cloud scales with heal and shield power (x%.1f)" % spores.heal_shield_power_ratio)
	var hsp_probe := AbilityData.new()
	hsp_probe.damage = 100.0
	hsp_probe.heal_shield_power_ratio = 2.0
	_check(is_equal_approx(AbilityRunner.scaled_damage(me, hsp_probe), 132.0), "with +16%% it deals 32%% more: 100 -> %.1f" % AbilityRunner.scaled_damage(me, hsp_probe))
	hsp_probe.heal_shield_power_ratio = 0.0
	_check(is_equal_approx(AbilityRunner.scaled_damage(me, hsp_probe), 100.0), "other damage abilities don't (%.1f)" % AbilityRunner.scaled_damage(me, hsp_probe))

	print("\n== Interceptor Harness")
	_give(me, ["interceptor_harness"])
	_put(me, center)
	_put(ally, center + Vector3(6, 0, 0))
	_check(me.use_active(0, ally.global_position), "dash to an ally")
	for i in 120:
		await _frames(1)
		if not me.dashing:
			break
	_check(Game.flat_dist(me.global_position, ally.global_position) < 2.0, "arrived next to the ally (%.1f m)" % Game.flat_dist(me.global_position, ally.global_position))
	_check(ally.is_guarded() and ally.guard_by == me, "ally is guarded by you")
	ally.hp = ally.max_hp
	me.hp = me.max_hp
	ally.shield = 0.0
	me.shield = 0.0
	ally.take_damage(200.0, foe)
	var ally_lost := ally.max_hp - ally.hp
	var me_lost := me.max_hp - me.hp
	ally.hp = ally.max_hp
	ally.guard_time = 0.0
	ally.take_damage(200.0, foe)
	var unguarded := ally.max_hp - ally.hp
	_check(me_lost > 0.0 and ally_lost < unguarded * 0.75, "30%% of the hit goes to you (ally %.0f vs %.0f, you %.0f)" % [ally_lost, unguarded, me_lost])
	# Two champions guarding each other don't bounce damage forever.
	ally.set_guard(me, 0.3, 3.0)
	me.set_guard(ally, 0.3, 3.0)
	ally.hp = ally.max_hp
	ally.take_damage(100.0, foe)
	_check(ally.hp < ally.max_hp, "mutual guards settle")
	ally.guard_time = 0.0
	me.guard_time = 0.0
	ally.hp = ally.max_hp
	me.hp = me.max_hp

	print("\n== Grapnel Launcher")
	_give(me, ["grapnel_launcher"])
	_put(me, center)
	_put(ally, center + Vector3(0, 0, -20))
	_put(foe, center + Vector3(6.5, 0, 0))
	foe.hp = foe.max_hp
	_check(me.use_active(0, foe.global_position), "fire at an enemy Voyager")
	var pulled := false
	for i in 120:
		await _frames(1)
		if not me.dashing and Game.flat_dist(me.global_position, foe.global_position) < 2.2:
			pulled = true
			break
	_check(pulled, "pulled to the enemy (%.1f m)" % Game.flat_dist(me.global_position, foe.global_position))
	var grapnel := Shop.get_item("grapnel_launcher")
	me.inventory.active_cooldowns = {}
	_put(me, center)
	_put(foe, center + Vector3(0, 0, -20))
	me.use_active(0, center + Vector3(-8, 0, 0))
	var full_cd: float = grapnel.active.cooldown if grapnel.active != null else 60.0
	for i in 120:
		await _frames(1)
		if me.inventory.active_cooldown(grapnel) < full_cd * 0.75:
			break
	var cd := me.inventory.active_cooldown(grapnel)
	_check(cd > full_cd * 0.5 - 8.0 and cd < full_cd * 0.75, "a miss refunds half (%.1f s left of %.0f)" % [cd, full_cd])

	print("\n== Survey Drone")
	_give(me, ["survey_drone"])
	_clear_area(center, [me])
	_put(me, center)
	var ward := Ward.new()
	ward.configure(Game.TEAM_RED, foe, Shop.get_item("scout_ward"))
	Game.world.add_child(ward)
	var ward_pos: Vector3 = center + Vector3(14, 0, 0)
	ward.global_position = Vector3(ward_pos.x, 0.0, ward_pos.z)
	await _frames(3)
	_check(not Game.can_see(blue, ward), "the enemy ward starts hidden")
	_check(me.use_active(0, ward.global_position), "send the probe at it")
	var probe: ScanProbe = null
	for i in 240:
		await _frames(1)
		for u in Game.units:
			if u is ScanProbe:
				probe = u
		if probe != null and probe.sight_radius > 0.0:
			break
	await _frames(2)
	_check(probe != null and probe.sight_radius > 0.0 and not probe.targetable, "the probe arms and can't be targeted")
	_check(Game.can_see(blue, ward), "the ward is revealed")
	_check(ward.blind_time > 0.0 and not ward.reveals_fog(), "and blinded")
	_check(not Game.vision.sight_sources(Game.TEAM_RED).has(ward), "a blinded ward reveals no fog")

	print("\n== Relay Beacon trickle")
	_give(me, [])
	me.inventory.ward = Shop.get_item("scouts_lantern")
	var minion := Unit.new()
	minion.team = Game.TEAM_RED
	minion.unit_name = "Test minion"
	Game.world.add_child(minion)
	minion.global_position = me.global_position + Vector3(3, 0, 0)
	var g: float = me.gold + me.gold_carry
	me.inventory.on_unit_died(minion, null)
	var got: float = me.gold + me.gold_carry - g
	var expect: float = 2.0 * (1.0 - (Game.rules.pool_skim if Game.pool != null else 0.0))
	_check(absf(got - expect) < 0.01, "2 gold (less the team pool's cut) for an enemy minion dying nearby (%.2f)" % got)

	print("\n== Bots")
	await _start_match(true)
	me = Game.player
	var bots: Array = Game.units.filter(func(u): return u.is_champion and u != me)
	var b1: Champion = bots.filter(func(u): return u.team == blue)[0]
	var b2: Champion = bots.filter(func(u): return u.team == blue)[1]
	var red: Champion = bots.filter(func(u): return u.team != blue)[0]
	_give(b1, ["hardlight_cocoon"])
	_put(b1, center)
	_put(red, center + Vector3(3, 0, 0))
	var used := false
	for i in 240:
		b1.hp = b1.max_hp * 0.15
		red.hp = red.max_hp
		await get_tree().physics_frame
		if b1.in_stasis():
			used = true
			break

	_check(used, "a nearly dead bot uses Hardlight Cocoon")
	b1.stasis_time = 0.0
	b1.targetable = true
	b1.hp = b1.max_hp

	_give(b2, ["interceptor_harness"])
	_give(b1, [])
	_put(b2, center + Vector3(-5, 0, 0))
	_put(b1, center)
	used = false
	for i in 300:
		b1.hp = b1.max_hp * 0.3
		b2.hp = b2.max_hp
		red.hp = red.max_hp
		await get_tree().physics_frame
		if b2.inventory.active_cooldown(Shop.get_item("interceptor_harness")) > 0.0:
			used = true
			break
	_check(used, "a bot dashes to guard a hurt ally")
