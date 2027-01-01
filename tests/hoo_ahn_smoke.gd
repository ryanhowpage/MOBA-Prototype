extends Node3D
## Hoo-Ahn (abilities/kits/hoo_ahn_kit.gd): both forms' stats and attacks, the
## swap, every ability and talent, a stun and a death in the middle of each
## one, what bots do and what clients are sent.
##   godot --headless --path . res://tests/hoo_ahn_smoke.tscn

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var foes: Array[Champion] = []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 1.0) -> bool:
	return absf(a - b) <= by


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 60)
	u.global_position = at
	u.max_hp = 5000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.set_process(false)
	return u


func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		c._simulate(STEP)
		for f in foes:
			f._simulate(STEP)
		for n in get_children():
			if (n is Projectile or n is Skillshot or n is KitZone or n is ConeEffect) and not n.is_queued_for_deletion():
				n._process(STEP)
		t += STEP


## Everyone back in place and healthy, folded or unfolded, nothing on cooldown.
func reset(spots: Array, cannon := false) -> void:
	for n in get_children():
		if n is Projectile or n is Skillshot or n is KitZone or n is ConeEffect:
			n.free()
	c.cleanse(0.0)
	c.stun_time = 0.0
	c.cc_immune_time = 0.0
	c.knocked = false
	c.kit.died(null)
	c._recast_until.clear()
	c.kit.respawned()
	c.kit.set_form(cannon)
	c.global_position = Vector3.ZERO
	c._last_pos = Vector3.ZERO
	c.rotation.y = 0.0
	c.hp = c.max_hp
	c.mana = 1000.0
	c.shield = 0.0
	c._hastes.clear()
	c.haste_time = 0.0
	c.stop()
	c.cancel_attack()
	c._attack_cooldown = 0.0
	for k in c.ability_order:
		c.cooldowns[k] = 0.0
		if c.inactive_cooldowns.has(k):
			c.inactive_cooldowns[k] = 0.0
	for i in foes.size():
		var f := foes[i]
		f.cleanse(0.0)
		f.stun_time = 0.0
		f.max_hp = 5000.0
		f.hp = f.max_hp
		f.hp_regen = 0.0
		f.shield = 0.0
		f.armor = 0.0
		f.targetable = true
		f.stop()
		f.global_position = spots[i] if i < spots.size() else Vector3(80 + 5 * i, 0, 80)
		f._last_pos = f.global_position


func lost(i: int) -> float:
	return foes[i].max_hp - foes[i].hp


func pick(level: int, option: int) -> void:
	c.talent_picks.clear()
	if level > 0:
		c.talent_picks[level] = option
	for k in c.ability_order:
		c._refresh_ability(k)
	c.recalculate_stats()


func test_barrel_aim() -> void:
	for delay in [1, 3, 5]:
		var model := preload("res://entities/models/hoo_ahn.gd").new()
		add_child(model)
		model.setup(Color.WHITE, Color.BLUE)
		model.cast_key = "E"
		model.on_cast("keep_walking")
		model.fire_at(Vector3.LEFT)
		for i in 6:
			model.update_state(STEP, 0.0, 5.0, false, false)
		model.cast_key = "Q"
		model.on_cast("scattershot")
		for i in delay:
			model.update_state(STEP, 0.0, 5.0, false, false)
		var barrel := model._tube_b.global_basis.z
		barrel.y = 0.0
		check(barrel.angle_to(Vector3.BACK) < deg_to_rad(2.0), "Scattershot aims ahead after a sideways shot at frame %d" % delay)
		model.fire_at(Vector3.RIGHT)
		model.update_state(STEP, 0.0, 5.0, false, false)
		barrel = model._tube_b.global_basis.z
		barrel.y = 0.0
		check(barrel.angle_to(Vector3.RIGHT) < deg_to_rad(2.0), "Keep Walking aims through a cut at frame %d" % delay)
		model.free()


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("hoo_ahn", Game.TEAM_BLUE, Vector3.ZERO)
	test_data()
	c.level = 18
	for k in ["Q", "E", "R"]:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.recalculate_stats()
	for i in 3:
		foes.append(voyager("glass", Game.TEAM_RED, Vector3(80, 0, 80 + 5 * i)))
	test_forms()
	test_items()
	test_swap()
	test_cooldowns()
	test_shells()
	test_scattershot()
	test_keep_walking()
	test_barrel_aim()
	test_groundbreaker()
	test_last_call()
	test_execute()
	test_sights_up()
	test_no_retreat()
	test_stops()
	test_ally_help()
	test_talents()
	test_bots()
	test_online()
	print("Hoo-Ahn smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_data() -> void:
	check(c.kit is HooAhnKit and c.data.champion_class == "Tank" and c.data.talents.size() == 4, "kit, class and talents")
	for a in c.data.abilities:
		for form in [a, a.form_variant]:
			if form != null:
				var text := VoyagerKit.text_of(form, 1)
				check(not "{" in text and text.length() > 40, "%s's tooltip is filled in: %s" % [form.display_name, text])
	check("55 / 80 / 105 / 130 / 155 / 180" in VoyagerKit.text_of(c.data.abilities[0]), "six ranks are listed")
	var p := AbilityText.passive_text(c.data.passive, c)
	check(not "{" in p and "3 shells" in p, "the passive's tooltip is filled in: " + p)
	check(c.ranks.W == 1 and c.can_cast("W") and c.next_rank_level("W") == -1 and not c.can_level_ability("W"), "Unfold is there from the start and takes no points")
	var points := 0
	for lv in range(1, Champion.max_level() + 1):
		c.level = lv
		c.skill_points = 1
		for k in ["R", "Q", "E"]:
			if c.can_level_ability(k):
				c.order_level_ability(k)
				points += 1
				break
	check(points == 15 and c.ranks.Q == 6 and c.ranks.E == 6 and c.ranks.R == 3, "15 points fill Q, E and R (%d: %s)" % [points, c.ranks])
	c.skill_points = 0


func test_forms() -> void:
	reset([])
	var base := 48.0 + 3.0 * 17.0
	var resists := c.armor + c.energy_resist
	check(near(c.armor, 28 + 4.2 * 17 + 25, 0.1) and near(c.energy_resist, 28 + 1.4 * 17 + 25, 0.1), "Tank form adds 25 of both resists at level 18 (%.1f, %.1f)" % [c.armor, c.energy_resist])
	check(near(c.attack_damage, base + 0.008 * c.max_hp + 0.1 * resists, 0.1) and near(c.attack_speed, 0.6 * (1.0 + 0.00004 * c.max_hp + 0.0008 * resists), 0.001), "attacks grow with health and resists (%.1f at %.2f)" % [c.attack_damage, c.attack_speed])
	check(is_equal_approx(c.attack_range, 1.6) and c.projectile_speed == 0.0, "melee")
	var speed := c.move_speed
	c.kit.set_form(true)
	check(near(c.attack_damage, base + 10 + 1.5 * 17, 0.1) and is_equal_approx(c.current_attack_speed(), 0.8), "Cannon form: %.1f KIN at 0.8" % c.attack_damage)
	check(near(c.move_speed - speed, 0.2, 0.001) and near(c.armor, 28 + 4.2 * 17, 0.1), "0.2 faster, without the resists")
	check(is_equal_approx(c.attack_range, 5.5) and c.projectile_speed > 0.0, "and ranged")


func test_items() -> void:
	reset([])
	var plain := c.attack_damage
	c.add_timed_stats("t", {"attack_damage": 100.0, "attack_speed_pct": 0.5, "crit_chance": 0.5}, 99.0)
	check(is_equal_approx(c.attack_damage, plain) and c.crit_chance == 0.0, "KIN and crit do nothing in Tank form")
	c.kit.set_form(true)
	check(near(c.attack_damage, 99 + 35.5 + 100 + 20, 0.1) and c.crit_chance == 0.5 and is_equal_approx(c.current_attack_speed(), 0.8), "in Cannon form 50%% attack speed is 20 KIN (%.1f)" % c.attack_damage)
	check(near(c.kit.reload_time(), 2.0 / 1.3, 0.001), "and a %.2f s reload" % c.kit.reload_time())
	c.add_timed_stats("t", {"armor": 100.0, "energy_resist": 60.0, "attack_speed_pct": 5.0}, 99.0)
	check(near(c.attack_damage, 99 + 35.5 + 40 + 200, 0.1) and is_equal_approx(c.kit.reload_time(), 1.0), "a quarter of bonus resists is KIN, and the reload stops at 1 s (%.1f)" % c.attack_damage)
	c.timed_stats.clear()
	c.recalculate_stats()
	c.apply_haste(0.0, 0.5, 5.0)
	run(0.05)
	check(is_equal_approx(c.current_attack_speed(), 0.8) and near(c.kit.reload_time(), 2.0 / 1.3, 0.001), "an ally's attack speed works the same way")
	c.relic = load("res://data/relics/singularity_lens.tres")
	c.relic_tier = 1
	for key in ["Q", "R"]:
		reset([Vector3(0, 0, 2)])
		c.cast(key, Vector3(0, 0, 2))
		run(0.9)
		check(foes[0].is_slowed(), "Singularity Lens slows who %s hits" % c.abilities[key].display_name)
	c.relic = null
	c.relic_tier = 0


func test_swap() -> void:
	reset([Vector3(0, 0, 2)])
	c.order_attack(foes[0])
	check(c.cast("W", Vector3.ZERO) and c.kit.swapping() and not c.kit.unfolded, "Unfold starts")
	check(not c.can_cast("Q") and not c.can_cast("W") and not c.kit.can_attack(foes[0]), "nothing else works meanwhile")
	run(0.7)
	check(lost(0) == 0.0 and not c.kit.unfolded, "no attack either")
	c.apply_stun(0.5)
	run(0.1)
	check(c.kit.unfolded and c.kit.shells == 3 and c.abilities.Q.display_name == "Last Call", "a stun doesn't stop it, and three shells are loaded")
	check(near(c.cooldowns.W, 5.2, 0.05), "6 s from the press")
	reset([])
	c.order_move(Vector3(0, 0, 9))
	c.cast("W", Vector3.ZERO)
	c.order_move(Vector3(0, 0, 9))
	run(0.5)
	check(c.global_position.z > 1.4, "it can walk while it swaps (%.2f)" % c.global_position.z)


func test_cooldowns() -> void:
	reset([])
	c.cast("Q", Vector3(0, 0, 4))
	check(near(c.cooldowns.Q, 8.0, 0.01), "Scattershot 8 s")
	c.kit.set_form(true)
	check(c.cooldowns.Q == 0.0 and near(c.inactive_cooldowns.Q, 8.0, 0.01), "Last Call has its own")
	check(not c.inactive_cooldowns.has("R") and not c.inactive_cooldowns.has("W"), "the ultimates share one")
	c.cast("R", Vector3.ZERO)
	c.kit.recast(c.abilities.R, Vector3.ZERO)
	c.kit.set_form(false)
	check(near(c.cooldowns.R, 110.0, 0.01) and c.abilities.R.display_name == "Groundbreaker" and not c.can_cast("R"), "No Retreat puts Groundbreaker on cooldown")
	run(1.0)
	check(near(c.cooldowns.Q, 7.0, 0.05), "a hidden cooldown keeps running")


func test_shells() -> void:
	reset([Vector3(0, 0, 5)], true)
	c.order_attack(foes[0])
	run(3.0)
	check(c.kit.shells == 0 and near(lost(0), 3 * c.attack_damage, 2.0), "three shells in 2.5 s (%d left, %.0f)" % [c.kit.shells, lost(0)])
	check(c.kit.reload_left > 1.0 and c.kit.plate_text() == "Reloading" and not c.kit.can_attack(foes[0]), "then it reloads")
	c.order_move(Vector3(0, 0, -5))
	run(1.0)
	check(c.global_position.z < -2.5 and c.kit.reload_left > 0.0, "and can walk meanwhile")
	run(1.0)
	check(c.kit.shells == 3 and c.kit.reload_left == 0.0, "full again after 2 s")
	c.kit.shells = 2
	c.kit._idle = 0.0
	run(2.9)
	check(c.kit.reload_left == 0.0, "a half-empty rack waits")
	run(2.2)
	check(c.kit.shells == 3, "for 3 s, then it reloads too")
	reset([Vector3(0, 0, 1.5)])
	c.order_attack(foes[0])
	run(7.0)
	check(near(lost(0) / c.attack_damage, 5.0, 1.01) and c.kit.shells == 3, "Tank form spends none (%.1f attacks in 7 s)" % (lost(0) / c.attack_damage))


func test_scattershot() -> void:
	reset([Vector3(0, 0, 4), Vector3(1.2, 0, 4), Vector3(4, 0, 0.5)])
	c.cast("Q", Vector3(0, 0, 4))
	run(0.05)
	var want := 55 + 0.03 * c.max_hp
	check(near(lost(0), want) and near(lost(1), want) and lost(2) == 0.0, "a 45 degree cone (%.0f of %.0f)" % [lost(0), want])
	check(c.kit.marks.size() == 2 and c.kit.marks.has(foes[0]), "marks who it hits")
	run(4.1)
	check(c.kit.marks.is_empty(), "for 4 s")


func test_keep_walking() -> void:
	reset([Vector3(3, 0, 6), Vector3(-3, 0, 6)])
	c.kit.marks[foes[1]] = Game.match_time + 99.0
	var speed := c.current_move_speed()
	c.cast("E", Vector3.ZERO)
	check(near(c.shield, 60 + 0.05 * c.max_hp, 1.0) and near(c.current_move_speed() / speed, 1.2, 0.001), "a shield of %.0f and 20%% speed" % c.shield)
	run(1.0)
	check(c.kit.walk_shots == 5, "it doesn't fire while it stands")
	for i in 6:
		c.order_move(Vector3(0, 0, 6 if i % 2 == 0 else 1))
		run(0.5)
	run(0.3)
	check(c.kit.walk_shots == 1 and lost(0) == 0.0 and near(lost(1), 4 * 0.5 * c.attack_damage, 1.0), "it shoots who is marked while it walks (%d left, %.0f)" % [c.kit.walk_shots, lost(1)])
	reset([Vector3(3, 0, 3)])
	c.cast("E", Vector3.ZERO)
	c.order_move(Vector3(0, 0, 40))
	run(1.1)
	check(near(lost(0), 0.5 * c.attack_damage, 1.0), "or anyone near it")
	var shield := c.shield
	var one := lost(0)
	c.kit.set_form(true)
	run(1.0)
	check(is_equal_approx(lost(0), one) and c.shield == shield and c.kit.walk_left == 0.0, "Unfold ends the shots and keeps the shield")


func test_groundbreaker() -> void:
	reset([Vector3(0, 0, 2), Vector3(0, 0, 4), Vector3(0, 0, 5.9)])
	c.cast("R", Vector3.ZERO)
	run(0.3)
	check(c.kit.move_locked(), "it jumps")
	check(not c.apply_stun(1.0) and not c.apply_knockup(1.0) and lost(0) == 0.0, "nothing stops it in the air")
	c.take_damage(10.0, foes[0], Unit.DMG_TRUE)
	check(c.hp < c.max_hp, "but it can be hit")
	run(0.32)
	var want := 150 + 0.05 * c.max_hp
	check(near(lost(0), want) and near(lost(1), 0.75 * want) and near(lost(2), 0.5 * want), "three rings (%.0f, %.0f, %.0f of %.0f)" % [lost(0), lost(1), lost(2), want])
	check(near(foes[0].stun_time, 1.25, 0.06) and near(foes[1].stun_time, 0.9, 0.06) and near(foes[2].stun_time, 0.5, 0.06), "knocked up longer the closer (%.2f, %.2f, %.2f)" % [foes[0].stun_time, foes[1].stun_time, foes[2].stun_time])


func test_last_call() -> void:
	reset([Vector3(0, 0, 4), Vector3(0, 0, 8), Vector3(0, 0, 11)], true)
	foes[2].hp = 2500.0
	c.cast("Q", Vector3(0, 0, 9))
	check(c.kit.aiming() and c.kit.move_locked() and not c.can_cast("E"), "it stands and aims")
	run(0.4)
	check(lost(0) == 0.0, "for half a second")
	run(0.5)
	var want := 55 + 0.6 * c.attack_damage
	check(near(lost(0), want) and near(lost(1), 0.8 * want, 1.5) and near(lost(2) - 2500, 0.8 * want * 1.2, 1.5), "through everyone, more on the hurt (%.0f, %.0f, %.0f of %.0f)" % [lost(0), lost(1), lost(2) - 2500, want])
	check(c.kit.shells == 3 and near(c.cooldowns.Q, 9.0 - 0.9, 0.05), "no shell spent")
	reset([Vector3(0, 0, 14)], true)
	c.cast("Q", Vector3(0, 0, 9))
	run(1.0)
	check(lost(0) == 0.0, "12 m and no farther")


func test_execute() -> void:
	reset([Vector3(0, 0, 5)], true)
	var want := 1.4 * (55 + 0.6 * c.attack_damage)
	foes[0].hp = want + 5000 * 0.03 + 30.0
	c.cast("Q", Vector3(0, 0, 5))
	run(0.8)
	check(foes[0].alive, "above 3% they live")
	reset([Vector3(0, 0, 5)], true)
	foes[0].hp = want + 100.0
	foes[0].shield = 400.0
	foes[0].shield_time = 9.0
	c.cast("Q", Vector3(0, 0, 5))
	run(0.8)
	check(foes[0].alive and foes[0].shield > 0.0, "a shield holds it off")
	reset([Vector3(0, 0, 5)], true)
	foes[0].hp = want + 100.0
	c.cast("Q", Vector3(0, 0, 5))
	run(0.8)
	check(not foes[0].alive and foes[0].last_recap.get("executed", false), "below 3%% it is an execute (alive %s, %.0f health)" % [foes[0].alive, foes[0].hp])
	foes[0]._respawn()
	foes[0].set_process(false)
	var tower := Tower.new()
	check(not HooAhnKit.can_execute(tower) and HooAhnKit.can_execute(foes[1]), "Voyagers but no towers")
	tower.free()
	var beast := RelayBeast.new()
	beast.alive = true
	check(not HooAhnKit.can_execute(beast), "nor the Leviathan")
	beast.free()


func test_sights_up() -> void:
	reset([Vector3(0, 0, 8)], true)
	foes[0].armor = 100.0
	c.cast("E", Vector3.ZERO)
	check(is_equal_approx(c.attack_range, 7.5) and near(c.armor_pen, 0.1, 0.001) and near(c.energy_pen, 0.1, 0.001), "7.5 m, and 10% of both resists ignored")
	c.order_attack(foes[0])
	run(0.8)
	check(near(lost(0), c.attack_damage * 100 / 190.0), "attacks go through resists (%.1f)" % lost(0))
	run(4.3)
	check(is_equal_approx(c.attack_range, 5.5) and c.armor_pen == 0.0, "for 5 s")
	c.cooldowns.E = 0.0
	c.cast("E", Vector3.ZERO)
	c.kit.set_form(false)
	check(c.kit.sights_left == 0.0 and is_equal_approx(c.attack_range, 1.6) and c.armor_pen == 0.0, "Unfold ends it")


func test_no_retreat() -> void:
	reset([Vector3(0, 0, 20)], true)
	c.cooldowns.Q = 6.0
	c.cast("R", Vector3.ZERO)
	check(c.cooldowns.Q == 0.0 and c.kit.rounds == 3 and is_equal_approx(c.abilities.Q.cast_range, 24.0), "three Last Calls at 24 m, even on cooldown")
	check(not c.can_cast("W") and c.is_rooted(), "no Unfold and no walking")
	c.order_move(Vector3(9, 0, 0))
	run(0.2)
	check(c.global_position.length() < 0.01, "it stays put")
	var want := 1.5 * (55 + 0.6 * c.attack_damage)
	var at := []
	# Barely any mana: Last Call is free while planted.
	c.mana = 5.0
	for i in 230:
		if c.can_cast("Q") and c.cast("Q", Vector3(0, 0, 9)):
			at.append(i * STEP)
		run(STEP)
	check(at.size() == 3 and near(at[1] - at[0], 1.0, 0.05) and near(lost(0), 3 * want, 25.0), "one a second (%s), 1.5x damage (%.0f of %.0f)" % [at, lost(0), 3 * want])
	check(c.kit.planted() and not c.can_cast("Q"), "and no fourth")
	check(c.mana >= 5.0 and c.abilities.Q.mana_cost == 0.0, "none of them cost mana (%.1f left)" % c.mana)
	c.mana = c.max_mana
	c.cast("E", Vector3.ZERO)
	check(is_equal_approx(c.attack_range, 9.5), "Sights Up reaches 9.5 m")
	c.order_attack(foes[0])
	run(4.3)
	check(not c.kit.planted() and near(c.cooldowns.Q, 9.0, 0.4) and is_equal_approx(c.abilities.Q.cast_range, 12.0) and is_equal_approx(c.attack_range, 7.5), "after 8 s all is back to normal (Q %.1f)" % c.cooldowns.Q)
	check(c.abilities.Q.mana_cost == 45.0, "and Last Call costs mana again")
	reset([Vector3(0, 0, 5)], true)
	c.cast("R", Vector3.ZERO)
	c.order_attack(foes[0])
	run(0.6)
	check(lost(0) > 0.0, "it can attack while planted")
	var spent := 0
	var held: int = c.kit.shells
	var reloads := 0
	var before: float = c.kit.reload_left
	for i in int(6.8 / STEP):
		run(STEP)
		spent += maxi(0, held - c.kit.shells)
		held = c.kit.shells
		reloads += int(c.kit.reload_left > before)
		before = c.kit.reload_left
	check(c.kit.planted() and spent >= 3 and reloads >= 1, "all three shells, a reload and on again (%d more shells, %d reloads)" % [spent, reloads])
	check(c.cast("R", Vector3.ZERO) and not c.kit.planted() and c.cooldowns.R > 100.0, "a second press stops it")
	c.order_move(Vector3(0, 0, -9))
	run(0.5)
	check(c.global_position.z < -1.0, "and it walks again")


func test_stops() -> void:
	reset([Vector3(0, 0, 5)], true)
	c.cast("R", Vector3.ZERO)
	c.apply_root(1.0)
	check(c.kit.planted(), "a root doesn't end No Retreat")
	c.apply_stun(0.5)
	check(not c.kit.planted() and c.cooldowns.Q > 8.0, "a stun does")
	reset([Vector3(0, 0, 5)], true)
	c.cast("Q", Vector3(0, 0, 5))
	run(0.2)
	c.apply_knockup(0.3)
	run(1.0)
	check(lost(0) == 0.0 and not c.kit.aiming(), "a knock-up stops Last Call")
	for key in ["Q", "E", "R"]:
		reset([Vector3(0, 0, 5)], true)
		c.cast(key, Vector3(0, 0, 5))
		run(0.1)
		c.die(null)
		check(not c.kit.planted() and not c.kit.aiming() and c.kit.sights_left == 0.0, "dying in the middle of Cannon %s ends it" % key)
		c._respawn()
		c.set_process(false)
		check(not c.kit.unfolded and c.kit.shells == 3 and is_equal_approx(c.attack_range, 1.6), "it comes back folded")
	reset([Vector3(0, 0, 2)])
	c.cast("R", Vector3.ZERO)
	run(0.2)
	c.die(null)
	run(1.0)
	check(lost(0) == 0.0, "dying in the air means no landing")
	c._respawn()
	c.set_process(false)
	reset([])
	c.cast("W", Vector3.ZERO)
	c.die(null)
	c._respawn()
	c.set_process(false)
	run(1.0)
	check(not c.kit.unfolded, "dying in a swap ends the swap")


## An ally's cleanse and Matriarch's Ride Along leave its own stances alone.
func test_ally_help() -> void:
	var cleansed := []
	var note := func(kind: String, u, _p, _i): if kind == "root_cleansed": cleansed.append(u)
	Game.fx.connect(note)
	reset([], true)
	c.cast("R", Vector3.ZERO)
	check(c.is_rooted() and not c.root_held(), "planted is not a root")
	c.cleanse(0.0)
	check(cleansed.is_empty() and c.kit.planted(), "a cleanse finds nothing to remove")
	c.apply_root(1.0)
	c.cleanse(0.0)
	check(cleansed == [c] and c.kit.planted(), "but removes a real root")
	Game.fx.disconnect(note)
	for how in ["planted", "aiming", "in the air", "free"]:
		reset([], how in ["planted", "aiming"])
		var m := voyager("matriarch", 0, Vector3(-4, 0, 0))
		m.ranks.E = 1
		foes.append(m)
		if how != "free":
			c.cast("Q" if how == "aiming" else "R", Vector3(0, 0, 9))
		check(m.cast("E", Vector3(12, 0, 0)), "Matriarch rides past while it is " + how)
		var lifted := false
		for i in 24:
			run(STEP)
			lifted = lifted or c.carry != null
			if how == "aiming" and not c.kit.aiming() or how == "in the air" and c.kit.jump_left <= 0.0:
				break
		check(lifted == (how == "free"), "and %s it" % ("lifts" if how == "free" else "doesn't move"))
		if c.carry != null:
			c.carry.finish("host")
		foes.erase(m)
		m.free()


func test_talents() -> void:
	reset([])
	pick(10, 0)
	check(is_equal_approx(c.abilities.Q.cone_angle, 60.0), "Wide Spread")
	pick(10, 1)
	c.kit.set_form(true)
	check(is_equal_approx(c.attack_range, 6.0), "Rifled Barrel")
	pick(15, 1)
	check(is_equal_approx(c.kit.reload_time(), 1.6), "Fast Crew")
	pick(20, 1)
	check(is_equal_approx(c.abilities.E.duration, 7.0), "Steady Sights")
	pick(25, 1)
	c.cooldowns.R = 0.0
	c.cast("R", Vector3.ZERO)
	check(c.kit.rounds == 4, "Spare Shell")
	reset([])
	pick(15, 0)
	c.cast("E", Vector3.ZERO)
	check(near(c.shield, 60 + 0.09 * c.max_hp, 1.0), "Side Skirts")
	reset([Vector3(0, 0, 3.4), Vector3(0, 0, 5.1)])
	pick(25, 0)
	c.cast("R", Vector3.ZERO)
	run(0.65)
	var want := 150 + 0.05 * c.max_hp
	check(near(lost(0), want) and near(lost(1), 0.75 * want), "Big Drop (%.0f, %.0f)" % [lost(0), lost(1)])
	reset([Vector3(0, 0, 3)])
	pick(20, 0)
	c.cast("R", Vector3.ZERO)
	run(0.65)
	check(foes[0].is_slowed() and is_equal_approx(foes[0].slow_pct, 0.4), "Aftershock")
	pick(0, 0)


func test_bots() -> void:
	var ai := BotAI.new()
	ai.champ = c
	reset([Vector3(0, 0, 4)])
	ai.enemy = foes[0]
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "it opens with Scattershot")
	reset([Vector3(0, 0, 1.5), Vector3(1, 0, 2)])
	check(c.kit.bot(ai, 1.0) and c.kit.jump_left > 0.0, "Groundbreaker for two")
	reset([Vector3(0, 0, 7)])
	c.cooldowns.E = 5.0
	foes[0].hp = 900.0
	check(c.kit.bot(ai, 1.0) and c.kit.swapping(), "it unfolds to finish someone who runs")
	reset([Vector3(0, 0, 9)], true)
	foes[0].hp = 150.0
	c.cooldowns.R = 5.0
	check(c.kit.bot(ai, 1.0) and c.kit.aiming(), "and fires Last Call to kill")
	reset([Vector3(0, 0, 12)], true)
	foes[0].hp = 2000.0
	check(c.kit.bot(ai, 1.0) and c.kit.planted(), "it plants when nobody is near")
	check(c.kit.bot(ai, 1.0) and c.kit.aiming(), "and shoots")
	c.kit._stop_aim()
	c.kit.rounds = 0
	foes[0].global_position = Vector3(0, 0, 5)
	check(not c.kit.bot(ai, 1.0) and c.kit.planted(), "it stays while someone is in reach of its shells")
	foes[0].global_position = Vector3(0, 0, 2)
	check(c.kit.bot(ai, 1.0) and not c.kit.planted(), "and pulls up when someone is on top of it")
	reset([Vector3(0, 0, 2)], true)
	for k in ["Q", "E", "R"]:
		c.cooldowns[k] = 5.0
	check(c.kit.bot(ai, 1.0) and c.kit.swapping(), "it folds when someone is on top of it")
	reset([], true)
	ai.enemy = null
	check(c.kit.bot(ai, 1.0) and c.kit.swapping(), "and when the fight is over")
	ai.free()


func test_online() -> void:
	reset([Vector3(0, 0, 9)], true)
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, foes[0]]:
		u.set_meta("net_id", id)
		var copy := voyager("hoo_ahn" if u == c else "glass", u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	units[1].level = 18
	for k in ["Q", "E", "R"]:
		units[1].ranks[k] = 1
		units[1]._refresh_ability(k)
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	Game.register(c)
	Game.register(foes[0])
	var seen: HooAhnKit = units[1].kit
	var sync := func(team := -1): client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(team))))
	c.kit.shells = 0
	c.kit._start_reload()
	run(1.0)
	sync.call()
	check(seen.unfolded and seen.shells == 0 and near(seen.reload_share(), 0.5, 0.05) and not seen.can_attack(null), "a client sees the form and the reload")
	check(units[1].abilities.Q.display_name == "Last Call" and is_equal_approx(units[1].attack_range, 5.5), "with that form's abilities and range")
	c.kit._load()
	c.cast("E", Vector3.ZERO)
	c.cast("R", Vector3.ZERO)
	sync.call()
	check(seen.planted() and seen.rounds == 3 and is_equal_approx(units[1].attack_range, 9.5) and is_equal_approx(units[1].abilities.Q.cast_range, 24.0) and units[1].abilities.Q.mana_cost == 0.0, "No Retreat and Sights Up")
	check(not seen.can_use("W", null) and seen.can_use("Q", null), "the bar knows what works")
	c.cast("Q", Vector3(0, 0, 9))
	sync.call(foes[0].team)
	var zones := KitZone.active.filter(func(z): return z.visual_only)
	check(seen.aiming() and zones.size() == 1 and zones[0] is HooAhnKit.LastCall and is_equal_approx(zones[0].info.l, 24.0), "enemies see the line")
	c.kit._stop_aim()
	c.kit._pull_up()
	c.kit.set_form(false)
	c.kit.marks[foes[0]] = Game.match_time + 4.0
	c.cooldowns.R = 0.0
	c.cast("R", Vector3.ZERO)
	sync.call()
	check(not seen.planted() and not seen.unfolded and seen.jump_left > 0.5 and seen.marks.has(units[2]) and zones[0].is_queued_for_deletion(), "and everything clears or follows")
	check(is_equal_approx(units[1].attack_range, 1.6) and units[1].abilities.R.display_name == "Groundbreaker", "folded again")
	client.free()
	server.free()
