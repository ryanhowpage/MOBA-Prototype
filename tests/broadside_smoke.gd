extends Node3D
## Broadside (abilities/kits/broadside_kit.gd): the rack and its bursts, every
## ability and talent, a stun and a death in the middle of the barrage, what
## bots do and what clients are sent.
##   godot --headless --path . res://tests/broadside_smoke.tscn

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var foes: Array[Champion] = []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


## Close enough: the foes heal a little while a check runs.
func near(a: float, b: float, by := 3.0) -> bool:
	return absf(a - b) <= by


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 60)
	u.global_position = at
	u.max_hp = 5000.0
	u.hp = u.max_hp
	u.mana = u.max_mana
	u.set_process(false)
	return u


## Runs the match for `seconds`: her, the foes, shots and zones.
func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		c._simulate(STEP)
		for f in foes:
			f._simulate(STEP)
		for n in get_children():
			if (n is Projectile or n is Skillshot or n is KitZone) and not n.is_queued_for_deletion():
				n._process(STEP)
		t += STEP


## Everyone back in place and healthy, the rack full, nothing on cooldown.
func reset(spots: Array) -> void:
	for n in get_children():
		if n is Projectile or n is Skillshot or n is KitZone:
			n.free()
	c.kit.stop_barrage()
	c.cleanse(0.0)
	c.dashing = false
	c.knocked = false
	c.dash_step = Callable()
	c.global_position = Vector3.ZERO
	c._last_pos = Vector3.ZERO
	c.rotation.y = 0.0
	c.hp = c.max_hp
	c.mana = 1000.0
	c.stop()
	c.cancel_attack()
	c._recast_until.clear()
	c.kit.respawned()
	for k in c.ability_order:
		c.cooldowns[k] = 0.0
		if c.charges.has(k):
			c.charges[k] = c.abilities[k].charges
	for i in foes.size():
		var f := foes[i]
		f.cleanse(0.0)
		f.hp = f.max_hp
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


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("broadside", Game.TEAM_BLUE, Vector3.ZERO)
	c.level = 18
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.recalculate_stats()
	c.crit_chance = 0.0
	for i in 3:
		foes.append(voyager("glass", Game.TEAM_RED, Vector3(80, 0, 80 + 5 * i)))
	test_data()
	test_rack()
	test_burst()
	test_both_sides()
	test_fresh_rack()
	test_hard_to_port()
	test_barrage()
	test_barrage_stops()
	test_talents()
	test_bots()
	test_online()
	print("Broadside smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_data() -> void:
	check(c.kit is BroadsideKit, "she has her kit")
	check(c.data.champion_class == "Marksman" and c.data.talents.size() == 4, "class and talents")
	for a in c.data.abilities:
		var text := VoyagerKit.text_of(a, 1)
		check(not "{" in text and text.length() > 40, "%s's tooltip is filled in: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(not "{" in p and "5 shells" in p and "50% KIN" in p, "the passive's tooltip is filled in: " + p)
	check(c.abilities["Q"].deals_damage() and c.abilities["R"].deals_damage() and not c.abilities["W"].deals_damage(), "only Both Sides and Rolling Barrage deal damage")
	check(c.abilities["E"].is_mobility() and not c.abilities["R"].is_mobility(), "only Hard To Port is stopped by Grounded")


func test_rack() -> void:
	reset([Vector3(0, 0, 4)])
	var k: BroadsideKit = c.kit
	check(k.shells == 5 and k.plate_text() == "5/5", "she starts with five shells")
	c.order_attack(foes[0])
	var shots := 0
	var had := 5
	var t := 0.0
	while k.shells > 0 and t < 20.0:
		run(STEP)
		t += STEP
		if k.shells < had:
			shots += had - k.shells
			had = k.shells
	check(shots == 5 and k.reload_left > 0.0 and k.plate_text() == "Reloading", "five attacks empty the rack and start the reload")
	check(is_equal_approx(k.reload_left, 1.5), "the reload takes 1.5 s (%.2f)" % k.reload_left)
	c.attack_speed = 2.5
	run(1.4)
	check(k.shells == 0 and c.attack_target == foes[0], "she holds fire while she reloads, on the same target, at any attack speed")
	run(0.12)
	check(k.shells == 5, "then the rack is full")
	run(0.7)
	check(k.shells < 5, "and she fires again by herself")
	c.stop()
	c.cancel_attack()
	k.shells = 3
	k._idle = 0.0
	run(2.4)
	check(k.shells == 3 and k.reload_left == 0.0, "no reload in the first 2.5 s without attacking")
	run(0.2)
	check(k.reload_left > 0.0 and k.can_attack(foes[0]), "then she reloads, and may still fire what is left")
	k.attack_released(foes[0])
	check(k.shells == 2 and k.reload_left == 0.0, "firing puts the reload off")
	run(4.2)
	check(k.shells == 5, "left alone she fills the rack")
	k.shells = 0
	k.start_reload()
	c.die(foes[0])
	run(0.2)
	c._respawn()
	check(k.shells == 5 and k.reload_left == 0.0, "she comes back with a full rack")
	c.recalculate_stats()


func fire_one(shells: int) -> void:
	c.kit.shells = shells
	c._release_attack(foes[0])
	run(0.5)
	c.stop()


func test_burst() -> void:
	# 1.25 m from the edge of a Voyager: one inside, one outside of it.
	var r: float = foes[1].radius
	reset([Vector3(0, 0, 4), Vector3(1.2 + r, 0, 4), Vector3(-(1.6 + r), 0, 4)])
	c.crit_chance = 1.0
	c.attack_damage = 200.0
	fire_one(5)
	check(lost(0) > 250.0, "the shell itself can crit (%.0f)" % lost(0))
	check(near(lost(1), 100.0, 2.0), "the burst deals 50%% KIN and never crits (%.1f)" % lost(1))
	check(lost(2) == 0.0, "nobody past 1.25 m is hit")
	c.crit_chance = 0.0
	reset([Vector3(0, 0, 4), Vector3(1.2 + r, 0, 4), Vector3(-(1.6 + r), 0, 4)])
	c.attack_damage = 200.0
	fire_one(1)
	check(near(lost(0), 200.0, 2.0) and near(lost(1), 200.0, 2.0) and near(lost(2), 200.0, 2.0), "the last shell deals 100%% KIN to everyone within 2 m (%.0f %.0f %.0f)" % [lost(0), lost(1), lost(2)])
	check(not foes[1].is_slowed(), "without Heavy Shells it slows nobody")
	var tower := Tower.new()
	tower.configure(Game.TEAM_RED)
	add_child(tower)
	tower.set_process(false)
	tower.global_position = Vector3(1.0, 0, 4)
	reset([Vector3(0, 0, 4)])
	c.attack_damage = 200.0
	tower.armor = 0.0
	tower.max_hp = 5000.0
	tower.hp = 5000.0
	tower.targetable = true
	var full := tower.hp
	c.kit._burst(foes[0], true)
	var on_tower := full - tower.hp
	tower.hp = full
	tower.take_damage(200.0, c, Unit.DMG_KINETIC)
	var whole := full - tower.hp
	check(whole > 0.0 and near(on_tower, whole * 0.5, 1.5), "structures take half of the burst (%.1f of %.1f)" % [on_tower, whole])
	tower.free()
	c.recalculate_stats()


func test_both_sides() -> void:
	reset([Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 3)])
	check(c.cast("Q", Vector3(0, 0, 5)), "Both Sides casts")
	run(0.6)
	var want := AbilityRunner.scaled_damage(c, c.abilities["Q"])
	check(near(lost(0), want) and near(lost(1), want), "it hits left and right for %.0f (%.0f, %.0f)" % [want, lost(0), lost(1)])
	check(lost(2) == 0.0, "nothing goes forward")
	check(foes[0].is_slowed() and foes[1].is_slowed(), "both are slowed")
	reset([Vector3(0.4, 0, 0), Vector3(8.6, 0, 0)])
	c.cast("Q", Vector3(0, 0, 5))
	run(0.6)
	check(near(lost(0), want), "an enemy standing against her is hit once (%.0f)" % lost(0))
	check(lost(1) == 0.0, "it reaches 7 m")
	check(is_equal_approx(want, 65.0 + 0.8 * c.bonus_attack_damage()), "65 + 80% bonus KIN at rank 1")


func test_fresh_rack() -> void:
	reset([Vector3(0, 0, 4)])
	var k: BroadsideKit = c.kit
	k.shells = 0
	k.start_reload()
	var slow := c.attack_speed
	check(c.cast("W", Vector3.ZERO) and k.shells == 5 and k.reload_left == 0.0, "Fresh Rack reloads at once")
	check(c.attack_speed > slow * 1.05, "and she fires faster (%.2f from %.2f)" % [c.attack_speed, slow])
	for i in 5:
		check(k.quick == 5 - i, "%d fast shells left" % (5 - i))
		k.attack_released(foes[0])
	check(k.quick == 0 and is_equal_approx(c.attack_speed, slow), "the fifth shell ends it")


func test_hard_to_port() -> void:
	reset([Vector3(0, 0, 4)])
	var k: BroadsideKit = c.kit
	k.shells = 1
	c.attack_target = foes[0]
	check(c.cast("E", Vector3(3, 0, 30)) and k.shells == 3, "Hard To Port loads 2 shells")
	run(0.4)
	check(near(c.global_position.x, 3.5, 0.1) and near(c.global_position.z, 0.0, 0.1), "she slides 3.5 m sideways, never forward (%v)" % c.global_position)
	check(absf(c.rotation.y) < 0.9 and c.attack_target == foes[0], "still facing her target")
	reset([Vector3(0, 0, 4)])
	k.shells = 5
	c.attack_target = foes[0]
	c.cast("E", Vector3(-1, 0, -30))
	run(0.4)
	check(near(c.global_position.x, -3.5, 0.1) and k.shells == 5, "the cursor's side decides, and the rack holds no more than 5")
	reset([])
	k.shells = 0
	k.start_reload()
	c.cast("E", Vector3(2, 0, 0))
	check(k.shells == 2 and k.can_attack(foes[0]), "it cuts a reload short with 2 shells")
	run(0.4)
	reset([])
	run(STEP)
	c.cast("E", Vector3(6, 0, 6))
	run(0.4)
	check(near(c.global_position.x, 3.5, 0.1) and near(c.global_position.z, 0.0, 0.1), "with no target it still goes to the side of how she stood, not of the cursor (%v)" % c.global_position)
	reset([])
	c.apply_grounded(1.0)
	check(not c.can_cast("E"), "Grounded stops it")
	c.cleanse(0.0)


func test_barrage() -> void:
	# In the middle of a row, off to the side of the lane, and past its end.
	reset([Vector3(0, 0, 8), Vector3(4.5, 0, 8), Vector3(0, 0, 18.5)])
	var want := AbilityRunner.scaled_damage(c, c.abilities["R"])
	check(c.cast("R", Vector3(0, 0, 9)), "Rolling Barrage casts")
	check(c.kit.calling() and c.kit.move_locked() and not c.can_cast("Q") and c.can_cast("R") and not c.kit.can_attack(foes[0]), "she is planted: no attacks, no other abilities, only the recast")
	c.order_move(Vector3(-9, 0, 0))
	run(0.3)
	check(lost(0) == 0.0 and foes[0].hp == foes[0].max_hp, "nothing lands right away")
	run(1.75)
	check(near(c.global_position.length(), 0.0, 0.05), "she stayed where she was")
	var rows := roundi(lost(0) / want)
	check(rows >= 1 and rows <= 3 and near(lost(0), rows * want, 6.0), "an enemy standing still is hit by %d rows of %.0f" % [rows, want])
	check(lost(1) == 0.0 and lost(2) == 0.0, "beside the lane and past it is safe")
	check(not c.kit.calling() and not c.can_cast("R"), "it ends by itself and the recast closes")
	# Walking along with the blasts: never more than three.
	reset([Vector3(0, 0, 2.5)])
	c.cast("R", Vector3(0, 0, 9))
	var t := 0.0
	var slowed := false
	while t < 2.1:
		foes[0].global_position = Vector3(0, 0, 3.0 + 12.0 * clampf((t - 0.33) / 1.67, 0.0, 1.0))
		run(STEP)
		t += STEP
		slowed = slowed or foes[0].is_slowed()
	check(near(lost(0), 3.0 * want, 6.0), "no enemy takes more than 3 rows (%.0f of %.0f)" % [lost(0), want])
	check(slowed, "rows slow")


func barrage_ends_by(what: String, how: Callable) -> void:
	reset([Vector3(0, 0, 14)])
	c.cast("R", Vector3(0, 0, 9))
	run(0.8)
	how.call()
	run(STEP * 2)
	check(not c.kit.calling(), what + " ends the barrage")
	run(1.6)
	check(lost(0) == 0.0, "and the far rows never land")


func test_barrage_stops() -> void:
	barrage_ends_by("the recast", func(): c.cast("R", Vector3.ZERO))
	barrage_ends_by("a stun", func(): c.apply_stun(0.2))
	barrage_ends_by("a silence", func(): c.apply_silence(0.2))
	barrage_ends_by("fright", func(): c.apply_fright(foes[1], 0.2))
	barrage_ends_by("sleep", func(): c.apply_sleep(foes[1], 0.2))
	barrage_ends_by("her death", func(): c.die(foes[1]))
	c._respawn()
	reset([Vector3(0, 0, 14)])
	c.cast("R", Vector3(0, 0, 9))
	c.apply_root(0.5)
	run(0.5)
	check(c.kit.calling(), "a root doesn't: she is standing still anyway")
	run(2.0)


func test_talents() -> void:
	pick(10, 0)
	check(is_equal_approx(c.abilities["Q"].cast_range, 9.0), "Long Guns: 9 m")
	reset([Vector3(8.6, 0, 0)])
	c.cast("Q", Vector3(0, 0, 5))
	run(0.6)
	check(lost(0) > 0.0, "and it hits out there")
	pick(10, 1)
	reset([])
	c.kit.shells = 0
	c.kit.start_reload()
	check(is_equal_approx(c.kit.reload_left, 1.1), "Quick Hands: 1.1 s")
	pick(15, 0)
	var r: float = foes[1].radius
	reset([Vector3(0, 0, 4), Vector3(1.55 + r, 0, 4)])
	fire_one(5)
	check(lost(1) > 0.0, "Grapeshot: 1.6 m")
	pick(15, 1)
	reset([])
	check(c.abilities["E"].charges == 2 and c.charges_ready("E") == 2, "Extra Slide: 2 charges")
	c.cast("E", Vector3(3, 0, 0))
	run(0.4)
	check(c.can_cast("E") and c.cast("E", Vector3(-9, 0, 0)), "one after the other")
	run(0.4)
	pick(20, 0)
	reset([])
	run(STEP)
	check(c.kit.shells == 6 and c.kit.plate_text() == "6/6", "Sixth Shell: 6 shells")
	pick(20, 1)
	reset([Vector3(0, 0, 4), Vector3(1.5, 0, 4)])
	fire_one(4)
	check(not foes[0].is_slowed(), "Heavy Shells: not before the last one")
	fire_one(1)
	check(foes[0].is_slowed() and foes[1].is_slowed() and near(foes[1].slow_pct, 0.3, 0.01), "the last one slows everyone it hits")
	pick(25, 0)
	reset([Vector3(0, 0, 18.5)])
	c.cast("R", Vector3(0, 0, 9))
	check(c.kit._barrage.rows_in_all() == 8, "Full Fleet: 8 rows")
	run(2.1)
	check(lost(0) > 0.0 and not c.kit.calling(), "reaching 19 m, still within 2 s")
	pick(25, 1)
	reset([])
	var speed := c.current_move_speed()
	c.cast("R", Vector3(0, 0, 9))
	check(not c.kit.move_locked() and near(c.current_move_speed(), speed * 0.5, 0.01) and not c.can_cast("Q"), "Walking Fire: half speed, still no other abilities")
	c.order_move(Vector3(-9, 0, 0))
	run(1.0)
	check(c.global_position.x < -1.0 and c.kit.calling(), "she walks while it lands")
	run(1.2)
	check(near(c.current_move_speed(), speed, 0.01), "and gets her pace back")
	pick(0, 0)


func test_bots() -> void:
	var ai := BotAI.new()
	ai.champ = c
	reset([Vector3(0, 0, 4)])
	ai.enemy = foes[0]
	check(c.kit.bot(ai, 1.0) and c.cooldowns["Q"] > 0.0, "a bot turns side-on to hit a lone enemy with Both Sides")
	run(0.5)
	check(lost(0) > 0.0, "and hits")
	reset([Vector3(0, 0, 6), Vector3(0.5, 0, 9)])
	check(c.kit.bot(ai, 1.0) and c.kit.calling(), "it calls the barrage on two in a line")
	run(2.2)
	reset([Vector3(0, 0, 5)])
	c.cooldowns["Q"] = 5.0
	c.kit.shells = 1
	check(c.kit.bot(ai, 1.0) and c.kit.shells == 5, "it loads a fresh rack when one shell is left")
	reset([Vector3(0, 0, 5), Vector3(4, 0, 2), Vector3(4.8, 0, 2)])
	for k in ["Q", "W", "R"]:
		c.cooldowns[k] = 5.0
	c.kit.shells = 1
	c.attack_target = foes[0]
	check(c.kit.bot(ai, 1.0) and c.attack_target in [foes[1], foes[2]], "the last shell goes to the group")
	reset([Vector3(1.0, 0, 1.0)])
	c.rotation.y = 0.0
	run(STEP)
	foes[0].attack_range = 1.6
	for k in ["Q", "W", "R"]:
		c.cooldowns[k] = 5.0
	check(c.kit.bot(ai, 1.0) and c.dashing, "it slides away from someone in its face")
	run(0.4)
	check(Game.flat_dist(c.global_position, foes[0].global_position) > 3.0, "to the far side (%v)" % c.global_position)
	foes[0].attack_range = foes[0].data.attack_range
	ai.free()


func test_online() -> void:
	reset([Vector3(0, 0, 9)])
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, foes[0]]:
		u.set_meta("net_id", id)
		var copy := voyager("broadside" if u == c else "glass", u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	# A client starts with an empty world.
	Game.register(c)
	Game.register(foes[0])
	var seen: BroadsideKit = units[1].kit
	c.kit.shells = 0
	c.kit.start_reload()
	run(0.75)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(-1))))
	check(seen.shells == 0 and seen.plate_text() == "Reloading" and near(seen.reload_share(), 0.5, 0.05) and not seen.can_attack(foes[0]), "an enemy sees her reload")
	c.kit.load_shells(5)
	var told := []
	var listen := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind == "kit":
			told.append(FxDirector.encode(FxDirector.describe(kind, unit, pos, info), server._id_of))
	Game.fx.connect(listen)
	c.cast("R", Vector3(0, 0, 9))
	run(0.5)
	Game.fx.disconnect(listen)
	check(told.size() == 1 and told[0].st == "broadside:R" and told[0].pe == "row" and is_equal_approx(told[0].z, 3.0), "each row is told as it lands: %s" % [told])
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(-1))))
	check(seen.calling() and seen.move_locked() and not seen.can_use("Q", null) and seen.can_use("R", null), "a client knows she is planted")
	var zones := KitZone.active.filter(func(z): return z.visual_only)
	check(zones.size() == 1 and zones[0] is BroadsideKit.Barrage and zones[0].rows_in_all() == 6 and zones[0].row_at(5).is_equal_approx(Vector3(0, 0, 15)), "the lane is drawn where it is")
	c.kit.stop_barrage()
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(-1))))
	check(not seen.calling() and zones[0].is_queued_for_deletion() and seen.shells == 5, "and goes when she stops")
	client.free()
	server.free()
