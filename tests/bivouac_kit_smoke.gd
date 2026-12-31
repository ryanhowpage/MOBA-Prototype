extends Node3D
## Mechanics use real casts and targets, with unit AI disabled for deterministic positions.
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(id: String, side: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	c.position = at
	add_child(c)
	c.set_process(false)
	return c


func check_dome_hits(bivouac: Champion, dome: ShelterDome) -> void:
	var original_position := dome.position
	dome.position = Vector3.RIGHT * 35.0
	var shooter := unit("astronaut", 1 - dome.team, dome.position + Vector3.RIGHT * 3.0)
	var pull: AbilityData = bivouac.abilities.E.duplicate()
	pull.pull_in_radius = 12.0
	shooter.position += Vector3.RIGHT * 6.0
	var hooked := []
	var record_hook := func(kind, target, _pos, _info):
		if kind == "hooked":
			hooked.append(target)
	Game.fx.connect(record_hook)
	AbilityRunner._pull_in(shooter, pull)
	Game.fx.disconnect(record_hook)
	check(not hooked.has(dome) and not dome.knocked, "pull-in skips the shell and its hooked effect")
	shooter.position -= Vector3.RIGHT * 6.0
	AbilityRunner._engage_land(shooter, bivouac.abilities.E)
	check(dome.cc_by == null and not dome.is_stunned(), "Bounce landing skips the shell's CC and assist callbacks")

	var before := dome.hp
	shooter.bonus_next_attack = 23.0
	shooter.empower_ability = shooter.abilities.Q
	shooter.attack_echoes = [[0.5, 0.1, shooter.abilities.Q]]
	shooter.crit_chance = 1.0
	shooter.spell_crit_chance = 1.0
	shooter._release_attack(dome)
	var shots := get_children().filter(func(n): return n is Projectile and n.target == dome)
	if not shots.is_empty():
		shots.back()._process(1.0)
	check(is_equal_approx(before - dome.hp, shooter.attack_damage) and shooter.passive_cooldown_left == 0.0
			and shooter.bonus_next_attack == 23.0 and shooter.empower_ability == shooter.abilities.Q
			and shooter.attack_echoes.size() == 1 and not Crits.roll_spell(shooter, dome)
			and not Crits.roll_attack(shooter, dome), "a basic shot deals plain damage and preserves charged attacks, empowerment and echoes")

	var a: AbilityData = bivouac.abilities.Q.duplicate()
	a.burn_share = 1
	a.burn_duration = 1
	a.stun_duration = 1
	var field := FieldEffect.new()
	field.setup(shooter, 10.0, a)
	field.crit = true
	add_child(field)
	field.position = dome.position
	before = dome.hp
	field._tick()
	check(is_equal_approx(before - dome.hp, 10.0 * FieldEffect.TICK) and dome.cc_by == null and dome.burn_time == 0, "a critical field deals plain damage without applying burn or control to the shell")
	field.free()

	var shot := Skillshot.new()
	var pin: AbilityData = shooter.abilities.E
	shot.setup(shooter, Vector3.LEFT, 3.0, pin.speed, pin.cast_range, pin.width, pin)
	add_child(shot)
	shot.position = dome.position
	before = dome.hp
	shot._process(0.0)
	check(is_equal_approx(before - dome.hp, 3.0) and shot._pinned == null, "a pin shot damages the shell without pinning it")
	shot.free()
	dome.mark_cc(shooter, 1.0, true)
	check(dome.cc_by == null, "direct CC attribution ignores the shell")

	var pet := Pet.new()
	pet.owner_champ = shooter
	pet.team = shooter.team
	add_child(pet)
	pet.position = shooter.position
	pet.set_process(false)
	pet._think(0.0)
	check(pet.attack_target == dome and shooter.last_attack_at == Game.match_time, "pet assists its owner's basic attack against the shell")
	var ram: AbilityData = a.duplicate()
	ram.owner_heal_share = 1.0
	ram.slow_pct = 0.5
	ram.slow_duration = 1.0
	ram.repeat_share = 0.5
	pet.frenzy_ability = ram
	pet.frenzy_time = 1.0
	shooter.hp = shooter.max_hp * 0.5
	var owner_hp := shooter.hp
	shooter.relic = load("res://data/relics/railcharge.tres")
	shooter.relic_tier = 1
	before = dome.hp
	pet.ram(dome, 4.0, ram)
	pet._on_attack_landed(dome, 4.0)
	Relics.on_attack(shooter, dome)
	check(is_equal_approx(before - dome.hp, 4.0) and pet._pending_ram.is_empty(), "pet ram damages the shell once")
	check(shooter.hp == owner_hp and shooter.relic_counter == 0 and dome.cc_by == null and dome.slow_time == 0.0, "shell hits grant no pet healing, Railcharge stacks or slow")
	var primary := unit("glass", dome.team, dome.position + Vector3.RIGHT)
	shooter.relic_counter = 4
	before = dome.hp
	Relics.on_attack(shooter, primary)
	check(shooter.relic_counter == 0 and dome.hp == before, "Railcharge fires through its primary target and skips the shell behind it")
	primary.free()
	pet.free()
	shooter.free()
	dome.position = original_position


## N68: stun, silence, knockback or stasis inside Burst Seal's 0.25 s wind-up
## cancels the shot, even a short one that ends before the wind-up does.
func check_burst_seal_interrupts(c: Champion, enemy: Champion) -> void:
	var cases := {
		"stun": func(on: bool): c.stun_time = 0.05 if on else 0.0,
		"silence": func(on: bool): c.silence_time = 0.05 if on else 0.0,
		"knockback": func(on: bool): c.knocked = on,
		"stasis": func(on: bool): c.stasis_time = 0.05 if on else 0.0,
	}
	for what in cases:
		var hp_before := enemy.hp
		AbilityRunner.execute(c, c.abilities.Q, Vector3.RIGHT * 6.0)
		await get_tree().create_timer(0.08).timeout
		cases[what].call(true)
		await get_tree().process_frame
		await get_tree().process_frame
		cases[what].call(false)
		await get_tree().create_timer(0.4).timeout
		check(enemy.hp == hp_before and get_children().all(func(n): return not n is Skillshot),
				"%s during Burst Seal's wind-up cancels the shot" % what)
	var hp_clean := enemy.hp
	AbilityRunner.execute(c, c.abilities.Q, Vector3.RIGHT * 6.0)
	await get_tree().create_timer(0.6).timeout
	check(enemy.hp < hp_clean, "an uninterrupted Burst Seal still fires after those")


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := unit("bivouac", Game.TEAM_BLUE, Vector3.ZERO)
	check(AbilityText.effect(c.data.abilities[3]).begins_with("After 0.3 s"), "Inflate describes the delay before the dome appears")
	var ally := unit("glass", c.team, Vector3.BACK * 2.0)
	var enemy := unit("glass", 1 - c.team, Vector3.RIGHT * 2.0)
	var far := unit("glass", 1 - c.team, Vector3.RIGHT * 4.8)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.hp = c.max_hp * 0.61
	check(c.passive_active and is_equal_approx(c.take_damage(10.0, enemy, Unit.DMG_TRUE), 8.5), "Pressurized reduces damage at 61%")
	c.hp = c.max_hp * 0.59
	check(not c.passive_active and is_equal_approx(c.take_damage(10.0, enemy, Unit.DMG_TRUE), 10.0), "no reduction at 59%")
	c.max_hp += 200.0
	c.ability_power = 50.0
	enemy.energy_resist = 0.0
	far.energy_resist = 0.0
	var first_hp := enemy.hp
	var far_hp := far.hp
	AbilityRunner.execute(c, c.abilities.Q, Vector3.RIGHT * 6.0)
	await get_tree().create_timer(0.12).timeout
	check(enemy.hp == first_hp and get_children().all(func(n): return not n is Skillshot), "Burst Seal waits for its wind-up")
	await get_tree().create_timer(0.6).timeout
	check(is_equal_approx(first_hp - enemy.hp, 88.0) and is_equal_approx(far_hp - far.hp, 88.0), "Burst Seal pierces both enemies with NRG and bonus-health scaling")
	check(is_equal_approx(enemy.slow_pct, 0.3) and is_equal_approx(far.slow_time, 1.5), "both enemies receive the specified slow")
	await check_burst_seal_interrupts(c, enemy)
	AbilityRunner.execute(c, c.abilities.W, ally.position)
	check(is_equal_approx(ally.shield, 105.0) and c.shield == 0.0, "Patch shields the ally nearest the cursor")
	ally.position = Vector3.BACK * 10.0
	AbilityRunner.execute(c, c.abilities.W, ally.position)
	check(is_equal_approx(c.shield, 105.0), "Patch falls back to self outside range")
	# The rest measures damage without its bubbles.
	for z in KitZone.active.duplicate():
		z.finish()
	first_hp = far.hp
	AbilityRunner.execute(c, c.abilities.E, Vector3.RIGHT * 9.0)
	c._tick_dash(0.225)
	check(is_equal_approx(c.position.x, 2.5) and c.dashing, "Bounce is halfway through a five-meter hop after 0.225 seconds")
	c._tick_dash(0.23)
	# The landing stun resolves through the landing AreaEffect (shared with Summit's Bound).
	for n in get_children():
		if n is AreaEffect:
			n._process(0.01)
	check(is_equal_approx(c.position.x, 5.0) and not c.dashing and is_equal_approx(far.stun_time, 0.5) and is_equal_approx(first_hp - far.hp, 30.0), "Bounce lands, knocks up nearby enemies and deals 30 damage")
	AbilityRunner.execute(c, c.abilities.E, c.position)
	c._tick_dash(0.2)
	check(c.dashing and is_equal_approx(c.position.x, 5.0), "a stationary hop stays airborne at its origin")
	c._tick_dash(0.26)
	c.position = Vector3.ZERO
	AbilityRunner.execute(c, c.abilities.R, c.position)
	c.position = Vector3.LEFT * 8.0
	c.max_hp += 100.0
	await get_tree().create_timer(0.35).timeout
	check(ShelterDome.active.size() == 1, "Inflate spawns a single shell")
	if ShelterDome.active.is_empty():
		get_tree().quit(1)
		return
	var dome: ShelterDome = ShelterDome.active[0]
	check(dome.position.is_zero_approx() and is_equal_approx(dome.max_hp, 650.0), "shell stays at cast location and snapshots 25% bonus health")
	ally.shield = 0.0
	check(is_equal_approx(ally.take_damage(10.0, enemy, Unit.DMG_TRUE), 10.0), "outside ally takes full damage")
	ally.position = Vector3.BACK
	check(is_equal_approx(ally.take_damage(10.0, enemy, Unit.DMG_TRUE), 7.0), "inside ally takes 30% less damage")
	AbilityRunner.hit(enemy, dome, 100.0, c.abilities.Q)
	check(is_equal_approx(dome.hp, 550.0) and not dome.is_slowed(), "enemy ability damages shell without resists or slow")
	var tip := AbilityText.effect(c.abilities.E).to_lower()
	check(tip.contains("knocks up") and not tip.contains("stuns") and tip.contains("30 energy damage"), "Bounce describes its knockup and 30 energy damage")
	var controller := PlayerController.new()
	controller.champ = enemy
	var rim := dome.position + Vector3.FORWARD * dome.radius
	check(controller._enemy_at(dome.position) != dome and controller._enemy_at(rim) == dome, "right-click picks only the rim")
	check(HoverOutline.pick([dome], enemy.team, dome.position) == null and HoverOutline.pick([dome], enemy.team, rim) == dome, "hover follows the rim")
	check(controller.attack_move_target(dome.position + Vector3.FORWARD) != dome, "attack-move inside the dome doesn't pick the shell")
	check(controller.attack_move_target(rim) == dome, "attack-move on the dome's wall attacks it")
	var enemy_at: Vector3 = enemy.position
	enemy.position = dome.position + Vector3.FORWARD * (dome.radius - 0.5)
	check(enemy.attack_move_candidate() != dome, "an attack-move walk never picks up the shell on its own")
	enemy.position = enemy_at
	controller.free()
	enemy.lifesteal = 1
	enemy.hp = enemy.max_hp * 0.5
	var hp_before := enemy.hp
	enemy._on_attack_landed(dome, 10)
	var burn: AbilityData = c.abilities.Q.duplicate()
	burn.burn_share = 1
	burn.burn_duration = 1
	AbilityRunner.hit(enemy, dome, 10, burn)
	check(enemy.hp == hp_before and dome.burn_time == 0, "dome hits cannot grant lifesteal or apply burn")
	check_dome_hits(c, dome)
	var attacker := BotAI.new()
	attacker.champ = enemy
	var old_pos := enemy.position
	enemy.position = rim + Vector3.FORWARD
	dome.hp = dome.max_hp * 0.35
	check(attacker._try_attack_dome() and enemy.attack_target == dome, "ranged bot attacks a weakened dome from outside")
	enemy.position = old_pos
	attacker.free()
	var ending := []
	dome.popped.connect(func(): ending.append("pop"))
	dome.deflated.connect(func(): ending.append("deflate"))
	var deaths := []
	Game.unit_died.connect(func(unit, _killer): deaths.append(unit))
	dome.take_damage(1000.0, enemy)
	check(not deaths.has(dome), "breaking the shell emits no unit death")
	check(ending == ["pop"] and enemy.knocked and far.knocked, "breaking the shell displaces every enemy inside")
	enemy._tick_knock(0.5)
	far._tick_knock(0.5)
	check(is_equal_approx(enemy.position.x, 3.5) and is_equal_approx(far.position.x, 4.9), "push takes one second even close to the edge")
	enemy._tick_knock(0.51)
	far._tick_knock(0.51)
	check(is_equal_approx(enemy.position.x, 5.0) and not enemy.knocked and not enemy.is_stunned(), "push ends at edge and restores control immediately")
	var natural := ShelterDome.new()
	natural.configure(c.team, 5.0, 600.0, 5.0)
	natural.ability = c.abilities.R
	natural.maker = c
	add_child(natural)
	natural.deflated.connect(func(): ending.append("deflate"))
	natural._simulate(5)
	check(ending == ["pop","deflate"] and not enemy.knocked, "expiry deflates without knockback")
	for row in [[10,0,"Q","slow_pct",0.45],[10,1,"Q","cast_range",8.0],[10,1,"Q","width",1.6],[15,0,"W","own_share",0.5],[15,1,"W","cooldown",10.0],[20,0,"E","stun_duration",0.85],[20,1,"E","cast_range",7.0],[25,0,"R","dome_hp_mult",1.5],[25,1,"R","radius",6.5],[25,1,"R","duration",6.0]]:
		c.talent_picks[row[0]] = row[1]
		c._refresh_ability(row[2])
		check(is_equal_approx(c.abilities[row[2]].num(row[3], c.abilities[row[2]].get(row[3]) if row[3] in c.abilities[row[2]] else 0.0), row[4]), "level %d option %d sets %s to %s" % [row[0],row[1]+1,row[3],row[4]])
	var bot := BotAI.new()
	bot.champ = c
	bot.enemy = enemy
	c.position = Vector3.ZERO
	c.mana = c.max_mana
	ally.hp = ally.max_hp * 0.5
	ally.shield = 0.0
	ally.position = Vector3.BACK * 2.0
	enemy.attack_target = ally
	check(c.kit.bot_support(bot) and ally.shield > 0.0, "bot Patches the focused ally")
	enemy.attack_target = null
	c.cooldowns.E = 10.0
	c.cooldowns.R = 10.0
	enemy.position = Vector3.RIGHT * 2.0
	far.position = Vector3.RIGHT * 5.0
	check(bot._try_bivouac_combat(1.0) and c.cooldowns.Q > 0.0, "bot fires Q through two enemies in a line")
	c.cooldowns.E = 0.0
	far.position = enemy.position + Vector3.BACK
	var guard := Tower.new()
	guard.configure(enemy.team)
	add_child(guard)
	guard.set_process(false)
	guard.position = enemy.position + Vector3.RIGHT * 3.0
	bot._try_bivouac_combat(1.0)
	check(not c.dashing and c.cooldowns.E == 0.0, "bot won't Bounce onto opponents under their tower")
	guard.free()
	bot._try_bivouac_combat(0.3)
	check(not c.dashing and c.cooldowns.E == 0.0, "bot won't Bounce in below half health")
	check(bot._try_bivouac_combat(1.0) and c.dashing, "bot Bounces onto grouped opponents")
	c._tick_dash(0.5)
	c.position = Vector3.ZERO
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	check(bot._try_bivouac_combat(1.0) and c.cooldowns.R > 0, "bot shelters two allies in a small match")
	unit("glass", c.team, Vector3.LEFT)
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	var third := unit("glass", enemy.team, Vector3.FORWARD)
	check(not bot._try_bivouac_combat(1.0) and c.cooldowns.R == 0.0, "bot holds R when three enemies would be inside")
	third.position = Vector3.RIGHT * 15.0
	check(bot._try_bivouac_combat(1.0) and c.cooldowns.R > 0.0, "bot shelters three allies during a fight")
	bot.free()
	print("Bivouac kit failures: ", failures)
	get_tree().quit(1 if failures else 0)
