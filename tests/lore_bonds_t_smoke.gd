extends Node
## The bonds of the eighteen Voyagers on Voyager Test, each on a freshly
## formed team: what fires them, what doesn't, and what they do.
const IDS := ["thawed_out", "both_doors", "scrap_for_supper", "the_broken_chain", "thirty_nine_rings", "the_other_half",
	"constance_calling", "painted_target", "orders_refused", "look_dont_listen", "home_on_fumes", "nine_seconds",
	"three_was_enough", "vault_two_eleven", "the_hibern_light", "the_tenth_sun", "the_empty_wing", "stolen_reels",
	"the_landing_field", "fourth_and_fifth", "the_hole_in_the_wall"]
const STEP := 1.0 / 60.0

var failures := 0
var events := []
var syn: Synergies
var a: Champion
var b: Champion
var enemy: Champion
var other: Champion
var pair: Dictionary
var p: Dictionary


func _ready() -> void:
	if get_tree().current_scene == self or get_parent() == get_tree().root:
		run.call_deferred()


func run() -> void:
	for id in IDS:
		run_case(id)
	print("Lane T failures: ", failures)
	get_tree().quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(data: ChampionData, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(data, team)
	Game.world.add_child(u)
	u.set_process(false)
	u.set_physics_process(false)
	u.spawn_point = Vector3(0, 0, 60)
	put(u, at)
	u.max_hp = 4000.0
	u.hp = 4000.0
	u.armor = 0.0
	u.energy_resist = 0.0
	u.hp_regen = 0.0
	u.crit_chance = 0.0
	u.max_mana = 5000.0
	u.mana = 5000.0
	for k in u.ability_order:
		u.ranks[k] = 1
		u._refresh_ability(k)
		u.cooldowns[k] = 0.0
	return u


func put(u: Champion, at: Vector3) -> void:
	u.global_position = at
	u._last_pos = at


func capture(kind, _u, _pos, info) -> void:
	if kind == "bond":
		events.append([info.bond, info.template])


## Runs the match for `seconds`: every Voyager, shot and zone.
func pass_time(seconds: float) -> void:
	var t := 0.0
	while t < seconds - STEP * 0.5:
		Game.match_time += STEP
		for u in [a, b, enemy, other]:
			u._simulate(STEP)
		for n in Game.world.get_children():
			if not n.is_queued_for_deletion() and (n is Skillshot or n is Projectile or n is KitZone or n is AreaEffect or n is FieldEffect or n is LightBeam or n is ConeEffect):
				n._process(STEP)
		t += STEP


## Everything off cooldown, everyone whole, and the bond's own cooldown over.
func again() -> void:
	Game.match_time = maxf(Game.match_time + 20.0, float(pair.ready_at))
	for u in [a, b, enemy, other]:
		u.cleanse(0.0)
		u.knocked = false
		u.cancel_dash()
		u.stop()
		u.hp = u.max_hp
		u.shield = 0.0
		for k in u.ability_order:
			u.cooldowns[k] = 0.0
		if u.has_meta("bond_marks"):
			u.remove_meta("bond_marks")


func lost(u: Champion, act: Callable) -> float:
	var before := u.hp
	act.call()
	return before - u.hp


func run_case(id: String) -> bool:
	if id not in IDS:
		return false
	var before := failures
	Game.reset()
	Game.presentation = false
	Game.team_count = 3
	Game.match_time = 100.0
	Game.world = Node3D.new()
	add_child(Game.world)
	Game.fx.connect(capture)
	events.clear()
	var data: SynergyData = load("res://data/synergies/" + id + ".tres")
	a = unit(data.champion_a, 0, Vector3.ZERO)
	b = unit(data.champion_b, 1 if data.trigger == "rival" else 0, Vector3.RIGHT * 2)
	enemy = unit(load("res://data/rivet.tres"), 1, Vector3.RIGHT * 5)
	other = unit(load("res://data/rivet.tres"), 1, Vector3.RIGHT * 40)
	syn = Synergies.new()
	Game.world.add_child(syn)
	pair = syn.find_bond(a, id)
	p = data.params
	check(not pair.is_empty(), id + " forms")
	if data.trigger == "rival":
		rival(id)
	else:
		call(id)
	check(events.has([id, data.trigger]), id + " emits feedback")
	b.team = 0 if data.trigger == "rival" else 1
	syn.rebuild()
	check(syn.find_bond(a, id).is_empty(), id + " requires intended teams")
	Game.fx.disconnect(capture)
	Game.world.free()
	Game.reset()
	return failures == before


func rival(id: String) -> void:
	for side in [[a, b], [b, a]]:
		var gold: int = side[0].gold
		syn.on_takedown(side[1], side[0], [])
		check(side[0].gold == gold + p.bonus_gold and not side[0].timed_stats.is_empty(), "%s pays %s" % [id, side[0].data.display_name])


func thawed_out() -> void:
	b.global_position = Vector3.RIGHT * 3
	b.passive_cooldown_left = 0.0
	a.cooldowns.W = 9.0
	b.take_damage(b.hp + 500.0, enemy, Unit.DMG_TRUE)
	check(b.alive and b.kit.husk > 0.0 and a.cooldowns.W == 0.0 and pair.fires == 1, "Dry Spell readies Patch")
	check(syn.try_rescue(a), "a bot Bivouac patches the ball")
	pass_time(b.kit.pnum("seconds") + 0.05)
	check(b.alive and is_equal_approx(b.hp, b.max_hp * (b.kit.pnum("wake") + p.extra_wake_pct / 100.0)), "the patched ball uncurls with 40%% (%.0f)" % (100.0 * b.hp / b.max_hp))
	# Without the patch he wakes as always, and the last ball's patch is gone.
	again()
	b.passive_cooldown_left = 0.0
	b.take_damage(b.hp + 500.0, enemy, Unit.DMG_TRUE)
	pass_time(b.kit.pnum("seconds") + 0.05)
	check(is_equal_approx(b.hp, b.max_hp * b.kit.pnum("wake")), "an unpatched ball uncurls with the usual 25%")
	again()
	AbilityRunner.execute(a, a.abilities.W, b.global_position)
	check(b.kit.husk <= 0.0 and is_equal_approx(b.max_hp, b.hp), "Patch on a Tardigrade who isn't a ball is only Patch")
	again()
	put(a, Vector3.LEFT * (p.range_m + 1.0))
	a.cooldowns.W = 9.0
	b.passive_cooldown_left = 0.0
	b.take_damage(b.hp + 500.0, enemy, Unit.DMG_TRUE)
	check(b.kit.husk > 0.0 and a.cooldowns.W == 9.0 and pair.fires == 2, "nothing happens out of range")


func cut_target() -> float:
	return LoreBondsV.pressure_cut_bonus(b, enemy)


func both_doors() -> void:
	for name in ["Snap Shut", "Full Load"]:
		var spell: AbilityData = a.abilities.values().filter(func(x): return x.display_name == name)[0]
		check(cut_target() == 0.0, "no bonus before " + name)
		AbilityRunner.hit(a, enemy, 10.0, spell)
		check(pair.ready_at <= Game.match_time and syn.combo_ready_on(b, enemy), name + " leaves the mark, and the cooldown waits")
		check(is_equal_approx(cut_target(), p.bonus_damage_pct / 100.0) and cut_target() == 0.0, "one cut spends it")
		AbilityRunner.hit(a, enemy, 10.0, spell)
		check(cut_target() == 0.0, "no mark during the cooldown")
		again()
	AbilityRunner.hit(a, enemy, 10.0, a.abilities.Q)
	check(cut_target() == 0.0, "Scrap Cube leaves no mark")
	var snap: AbilityData = a.abilities.values().filter(func(x): return x.display_name == "Snap Shut")[0]
	AbilityRunner.hit(a, enemy, 10.0, snap)
	Game.match_time += p.window_s
	check(cut_target() == 0.0, "the mark runs out")
	# The real cut, with an ally beside the target so nothing else cuts them off.
	put(other, enemy.position + Vector3.FORWARD)
	var cut: AbilityData = b.abilities.values().filter(func(x): return x.display_name == "Pressure Cut")[0]
	put(b, enemy.position + Vector3.LEFT * 2)
	var plain := lost(enemy, func() -> void: AbilityRunner.execute(b, cut, enemy.position); pass_time(0.6))
	again()
	put(b, enemy.position + Vector3.LEFT * 2)
	AbilityRunner.hit(a, enemy, 0.0, snap)
	var paid := lost(enemy, func() -> void: AbilityRunner.execute(b, cut, enemy.position); pass_time(0.6))
	check(plain > 0.0 and paid > plain * (1.0 + p.bonus_damage_pct / 100.0) - 0.5, "Pressure Cut: %.0f, after the doors %.0f" % [plain, paid])


func scrap_for_supper() -> void:
	var charge: AbilityData = a.abilities.values().filter(func(x): return x.display_name == "Shaped Charge")[0]
	AbilityRunner.hit(a, enemy, 10.0, charge.duplicate())
	check(pair.fires == 0, "the charges his hammer sticks on people knock nothing loose")
	AbilityRunner.hit(a, enemy, 10.0, charge)
	var cubes: Array = b.kit.cubes()
	check(cubes.size() == 1 and Game.flat_dist(cubes[0].global_position, enemy.position) < 0.6, "a cube drops where they stand")
	AbilityRunner.hit(a, enemy, 10.0, charge)
	check(b.kit.cubes().size() == 1, "one cube per cooldown")
	b.cooldowns.Q = 5.0
	b.kit.eat_cube(cubes[0])
	check(b.shield > 0.0 and b.cooldowns.Q < 5.0, "Compactor eats it like its own")
	cubes[0].free()
	again()
	put(b, Vector3.LEFT * (p.range_m + 1.0))
	AbilityRunner.hit(a, enemy, 10.0, charge)
	check(b.kit.cubes().is_empty() and pair.fires == 1, "none when Compactor is far away")


func echo(ability: AbilityData, key: String, out: Vector3) -> void:
	b.cooldowns[key] = 9.0
	check(a.cast(ability.key, enemy.position), ability.display_name + " is cast")
	check(b.cooldowns[key] == 0.0, "%s readies %s" % [ability.display_name, b.abilities[key].display_name])
	again()
	put(b, out)
	b.cooldowns[key] = 9.0
	check(a.cast(ability.key, enemy.position), ability.display_name + " is cast again")
	check(b.cooldowns[key] == 9.0, "not from too far away")


func thirty_nine_rings() -> void:
	echo(a.abilities.R, syn.ability_key(b, "Trumpet"), Vector3.LEFT * (p.range_m + 1.0))


func nine_seconds() -> void:
	echo(a.abilities.R, syn.ability_key(b, "Take It Back"), Vector3.LEFT * (p.range_m + 1.0))


func the_other_half() -> void:
	b.kit.set("inside", false)
	var well: AbilityData = a.abilities.values().filter(func(x): return x.display_name == "Grav Well")[0]
	check(LoreBondsT.disc_mult(b, enemy) == 1.0, "no bonus before Grav Well")
	put(other, enemy.position + Vector3.FORWARD)
	AbilityRunner.hit(a, enemy, 10.0, well)
	AbilityRunner.hit(a, other, 10.0, well)
	check(pair.fires == 0, "the well alone fires nothing")
	var want: float = 1.0 + p.bonus_damage_pct / 100.0
	check(is_equal_approx(LoreBondsT.disc_mult(b, enemy), want) and is_equal_approx(LoreBondsT.disc_mult(b, other), want) \
			and is_equal_approx(LoreBondsT.disc_mult(b, enemy), want) and pair.fires == 1, "the disc burns everyone it hit, and the bond fires once")
	Game.match_time += p.duration_s
	check(LoreBondsT.disc_mult(b, enemy) == 1.0, "the mark runs out")
	AbilityRunner.hit(a, enemy, 10.0, well)
	check(LoreBondsT.disc_mult(b, enemy) == 1.0, "no mark during the cooldown")
	# The real disc.
	again()
	put(b, enemy.position + Vector3.RIGHT * 2)
	put(other, Vector3.RIGHT * 40)
	pass_time(1.0)
	var plain := lost(enemy, func() -> void: pass_time(1.0))
	AbilityRunner.hit(a, enemy, 0.0, well)
	var paid := lost(enemy, func() -> void: pass_time(1.0))
	check(plain > 0.0 and absf(paid / plain - want) < 0.06, "Hot Disc: %.1f a second, %.1f after the well" % [plain, paid])


func constance_calling() -> void:
	a.cast("R", enemy.position)
	check(b.kit.recordings.size() == 1 and b.kit.owner_of(b.kit.recordings[0]) == "infall", "Wiretap has her ultimate on tape")
	var had: Array = b.kit.recordings.duplicate()
	again()
	a.cast("R", enemy.position)
	check(b.kit.recordings == had and pair.fires == 1, "a full tape stays as it is")
	b.kit.recordings.clear()
	put(b, Vector3.LEFT * (p.range_m + 1.0))
	a.cast("R", enemy.position)
	check(b.kit.recordings.is_empty(), "nothing is recorded from too far away")


func painted_target() -> void:
	var paint: AbilityData = a.abilities.values().filter(func(x): return x.display_name == "Paint")[0]
	var sides: AbilityData = b.abilities.values().filter(func(x): return x.display_name == "Both Sides")[0]
	b.kit.shells = 0
	var plain := lost(enemy, func() -> void: AbilityRunner.hit(b, enemy, 100.0, sides))
	check(b.kit.shells == 0 and pair.fires == 0, "Both Sides alone loads nothing")
	AbilityRunner.hit(a, enemy, 10.0, paint)
	check(syn.combo_ready_on(b, enemy), "Paint marks them for Broadside")
	var paid := lost(enemy, func() -> void: AbilityRunner.hit(b, enemy, 100.0, sides))
	check(is_equal_approx(paid, plain * (1.0 + p.bonus_damage_pct / 100.0)) and b.kit.shells == int(p.shells), "25%% more and 2 shells (%.0f, %.0f)" % [plain, paid])
	AbilityRunner.hit(a, enemy, 10.0, paint)
	check(is_equal_approx(lost(enemy, func() -> void: AbilityRunner.hit(b, enemy, 100.0, sides)), plain), "not during the cooldown")
	again()
	AbilityRunner.hit(a, enemy, 10.0, paint)
	enemy.stasis_time = 1.0
	AbilityRunner.hit(b, enemy, 100.0, sides)
	enemy.stasis_time = 0.0
	check(pair.fires == 1 and syn.combo_ready_on(b, enemy), "a hit that does nothing keeps the mark")


func look_dont_listen() -> void:
	var full: AbilityData = b.abilities.Q
	var quick := full.charged(0.0)
	put(enemy, b.position + Vector3.RIGHT * 3)
	var plain := lost(enemy, func() -> void: AbilityRunner.execute(b, quick, enemy.position); pass_time(0.5))
	again()
	var most := lost(enemy, func() -> void: AbilityRunner.execute(b, full.charged(full.charge_time), enemy.position); pass_time(0.5))
	check(plain > 0.0 and most > plain and pair.fires == 0, "no mirror, no bond (%.0f, full %.0f)" % [plain, most])
	again()
	var mirror: AbilityData = a.abilities.values().filter(func(x): return x.kind == "mirror" or "irror" in x.display_name)[0]
	put(a, b.position + Vector3.LEFT)
	AbilityRunner.execute(a, mirror, b.position + Vector3.RIGHT * 1.5)
	pass_time(0.5)
	check(not Mirror.of(a).is_empty(), "Photon's mirror stands (%s)" % mirror.display_name)
	enemy.hp = enemy.max_hp
	var paid := lost(enemy, func() -> void: AbilityRunner.execute(b, quick, enemy.position); pass_time(0.5))
	check(paid >= most - 0.5 and pair.fires == 1, "past a mirror the quick pulse hits for %.0f" % paid)
	enemy.hp = enemy.max_hp
	b.cooldowns.Q = 0.0
	check(lost(enemy, func() -> void: AbilityRunner.execute(b, quick, enemy.position); pass_time(0.5)) < most - 0.5, "not during the cooldown")
	again()
	AbilityRunner.execute(b, full.charged(full.charge_time), enemy.position)
	check(pair.fires == 1, "a full charge doesn't spend it")


func home_on_fumes() -> void:
	for name in ["Close Pass", "Escape Velocity"]:
		var spell: AbilityData = a.abilities.values().filter(func(x): return x.display_name == name)[0]
		b.kit.last = null
		b.kit.count = 0
		var plain: float = b.kit.attack_damage(enemy, 100.0)
		AbilityRunner.hit(a, enemy, 10.0, spell)
		var paid: float = b.kit.attack_damage(enemy, 100.0)
		check(is_equal_approx(paid, plain * (1.0 + b.kit.pnum("step") * p.steps)) and b.kit.count == int(p.steps), "%s: first attack %.0f, not %.0f" % [name, paid, plain])
		again()
	b.kit.last = enemy
	b.kit.count = 4
	AbilityRunner.hit(a, enemy, 10.0, a.abilities.values().filter(func(x): return x.display_name == "Close Pass")[0])
	b.kit.attack_damage(enemy, 100.0)
	check(b.kit.count == 4 and pair.fires == 2, "nothing is spent when In Phase is already higher")
	b.kit.attack_damage(other, 100.0)
	check(b.kit.count == 0 and pair.fires == 2, "another target starts from nothing")


func three_was_enough() -> void:
	var back: AbilityData = a.abilities.W
	var key := "W"
	var old := b.global_position
	pass_time(1.0)
	# Three seconds ago they stood here; now they are 6 m away and in trouble.
	for i in 180:
		put(b, b.global_position + Vector3.RIGHT * 2.0 / 60.0)
		pass_time(STEP)
	var there: Vector3 = a.kit.was_at(b, back.num("seconds"))
	check(Game.flat_dist(there, old) < 0.3 and Game.flat_dist(b.global_position, old) > 5.0, "Retrograde keeps Gemini's steps")
	a.cooldowns[key] = 9.0
	b.take_damage(b.max_hp * 0.75, enemy, Unit.DMG_TRUE)
	check(a.cooldowns[key] == 0.0 and pair.fires == 1, "low Gemini readies Take It Back")
	check(syn.try_rescue(a), "a bot Retrograde uses it")
	check(Game.flat_dist(b.global_position, there) < 0.1 and is_equal_approx(b.shield, p.shield + p.shield_per_level * (a.level - 1)), "Gemini is back where they stood, with a shield (%.0f)" % b.shield)
	check(a.kit.paths().keys().all(func(u): return u.team != a.team), "Gemini's steps are not shown as an enemy's")
	# Only once, and never without the rescue.
	var now := b.global_position
	b.shield = 0.0
	put(b, now + Vector3.RIGHT * 3)
	AbilityRunner.execute(a, back, a.global_position)
	check(Game.flat_dist(b.global_position, now) > 2.9 and b.shield == 0.0, "the next Take It Back is his alone")
	# He is the one hurt: nothing.
	again()
	a.take_damage(a.max_hp * 0.75, enemy, Unit.DMG_TRUE)
	check(pair.fires == 1, "Retrograde's own trouble fires nothing")
	again()
	syn.on_health_changed(b)
	b.take_damage(b.max_hp * 0.75, enemy, Unit.DMG_TRUE)
	check(pair.fires == 2, "ready again after the cooldown")
	b.stasis_time = 1.0
	now = b.global_position
	put(b, now + Vector3.RIGHT * 0.5)
	AbilityRunner.execute(a, back, a.global_position)
	check(Game.flat_dist(b.global_position, now) > 0.4, "Gemini in stasis stays put")


func vault_two_eleven() -> void:
	var beat := func() -> void:
		b.cooldowns.Q = 0.0
		check(b.cast("Q", enemy.position), "Wingbeat is cast")
		pass_time(0.6)
	var field: AbilityData = a.abilities.values().filter(func(x): return x.display_name == "Cryo Field")[0]
	put(other, enemy.position + Vector3.FORWARD)
	beat.call()
	check(int(b.kit.dust[enemy].n) == 1 and pair.fires == 0, "one dust outside the field")
	again()
	b.kit.dust.clear()
	AbilityRunner.execute(a, field, enemy.position)
	pass_time(1.0)
	check(LoreBondsB.zone_at(a, "Cryo Field", enemy.position) != null, "they stand in the field")
	beat.call()
	check(int(b.kit.dust[enemy].n) == int(p.dusts) and int(b.kit.dust[other].n) == int(p.dusts) and pair.fires == 1, "two on each of them, one bond")
	b.kit.dust.clear()
	b.kit.attack_landed(enemy, 10.0)
	check(int(b.kit.dust[enemy].n) == 1, "a plain attack leaves one")
	b.kit.dust.clear()
	beat.call()
	check(int(b.kit.dust[enemy].n) == 1, "one during the cooldown")
	# Already one dust: the second Wingbeat's two put them to sleep.
	again()
	b.kit.dust.clear()
	b.kit.rested.clear()
	AbilityRunner.execute(a, field, enemy.position)
	pass_time(1.0)
	b.kit.add_dust(enemy)
	beat.call()
	# Out of the field, whose damage would wake them again.
	put(enemy, enemy.position + Vector3.BACK * 6)
	pass_time(b.kit.pnum("slow_time") - 0.4)
	check(enemy.is_asleep(), "one dust and Wingbeat's two put them to sleep")
	put(enemy, enemy.position + Vector3.FORWARD * 6)
	pair.ready_at = 0.0
	beat.call()
	check(not b.kit.dust.has(enemy) and b.kit.rested.has(enemy), "the 12 s rest still holds")


func the_tenth_sun() -> void:
	var flare: AbilityData = a.abilities.W
	var coals: AbilityData = b.abilities.W
	AbilityRunner.execute(a, flare, a.position)
	check(is_equal_approx(a.flare_ability.radius, flare.radius) and pair.fires == 0, "the usual ring without coals")
	again()
	put(a, Vector3.RIGHT * 4)
	put(enemy, Vector3.RIGHT * 40)
	AbilityRunner.execute(b, coals, a.position)
	pass_time(0.6)
	var beds := KitZone.active.filter(func(z): return z is StokerKit.CoalBed)
	check(beds.size() == 1 and beds[0].covers(a), "she stands on the coals")
	var left: float = beds[0].left
	AbilityRunner.execute(a, flare, a.position)
	check(is_equal_approx(a.flare_ability.radius, flare.radius * (1.0 + p.size_bonus_pct / 100.0)) and is_equal_approx(beds[0].left, left + p.extra_coal_s), "20% wider, and the coals last 2 s more")
	check(is_equal_approx(a.abilities.W.radius, flare.radius), "the ability itself keeps its size")
	# A viewer online only has the bond's event to tell the size from.
	var seen: AbilityData = a.flare_ability
	a.flare_ability = null
	check(LoreBondsT.flare_size(a) == 1.0, "a viewer draws the usual ring")
	LoreBondsT.draw({"bond": "the_tenth_sun", "unit": a})
	check(is_equal_approx(LoreBondsT.flare_size(a), 1.2), "and the wider one once the bond is seen")
	a.flare_ability = seen
	put(enemy, a.position + Vector3.RIGHT * (flare.radius * 1.1 + enemy.radius))
	var hit := lost(enemy, func() -> void: DuelKits._flare_pulse(a))
	check(hit > 0.0, "the wider ring burns")
	pass_time(left + 0.1)
	put(enemy, a.position)
	a.flare_time = 0.0
	hit = lost(enemy, func() -> void: pass_time(1.0))
	check(hit > 0.0, "the coals still burn past their old end (%.0f)" % hit)
	pass_time(2.0)
	check(KitZone.active.filter(func(z): return z is StokerKit.CoalBed and not z.is_queued_for_deletion()).is_empty(), "then they go out")


func the_empty_wing() -> void:
	put(enemy, Vector3.RIGHT * 5)
	var second := func() -> void:
		var shot := Projectile.new()
		shot.source = a
		shot.target = enemy
		shot.damage = 10.0
		shot.follow_up = true
		shot.speed = 60.0
		Game.world.add_child(shot)
		shot.global_position = enemy.global_position + Vector3.UP
		shot._advance_shot(STEP)
	second.call()
	check(pair.fires == 0, "nothing while Wingman walks")
	AbilityRunner.execute(b, b.abilities.E, a.position)
	pass_time(1.0)
	check(b.kit.on_wing(), "he is on Beepis's wing")
	second.call()
	check(pair.fires == 1 and b.kit._shots.size() == 1, "the second round brings Cover Fire down")
	second.call()
	check(pair.fires == 1, "not again within Cover Fire's limit")
	var hit := lost(enemy, func() -> void: pass_time(0.6))
	check(hit > 0.0, "and it lands (%.0f)" % hit)
	pass_time(b.kit.pnum("every"))
	second.call()
	check(pair.fires == 2, "again after %.1f s" % b.kit.pnum("every"))
	pass_time(b.kit.pnum("every") + 0.5)
	b.stun_time = 1.0
	second.call()
	check(pair.fires == 2, "a stunned Wingman doesn't shoot")


func the_landing_field() -> void:
	check(b.data.display_name == "Cordon" and b.abilities.W.display_name == "Hard-Light Barrier", "Cordon's barrier is on W")
	for form in ["Groundbreaker", "No Retreat"]:
		if form == "No Retreat":
			a.cooldowns.W = 0.0
			check(a.cast("W", a.global_position), "Hoo-Ahn unfolds")
			pass_time(1.0)
		check(a.abilities.R.display_name == form, form + " is the ultimate of this form")
		put(b, Vector3.RIGHT * (p.range_m + 1.5))
		b.cooldowns.W = 9.0
		var fires: int = pair.fires
		check(a.cast("R", enemy.position), form + " is cast")
		check(b.cooldowns.W == 9.0 and pair.fires == fires, form + " too far away does nothing")
		if form == "No Retreat":
			a.cast("R", a.global_position)
		pass_time(1.5)
		again()
		put(b, Vector3.RIGHT * (p.range_m - 1.0))
		b.cooldowns.W = 9.0
		check(a.cast("R", enemy.position), form + " is cast again")
		check(b.cooldowns.W == 0.0 and pair.fires == fires + 1, form + " readies Hard-Light Barrier")
		if form == "No Retreat":
			b.cooldowns.W = 9.0
			pass_time(0.5)
			a.cast("R", a.global_position)
			check(b.cooldowns.W > 8.0 and pair.fires == fires + 1, "ending No Retreat early doesn't")
		pass_time(1.5)
		again()
		b.cooldowns.W = 9.0
		check(a.cast("Q", enemy.position), "Q is cast")
		check(b.cooldowns.W == 9.0, "another ability doesn't")
		pass_time(1.5)
		again()


func fourth_and_fifth() -> void:
	a.cooldowns.W = 0.0
	a.cast("W", a.global_position)
	pass_time(1.0)
	var call_: AbilityData = a.abilities.Q
	var pulse: AbilityData = b.abilities.values().filter(func(x): return x.display_name == "Long Pulse")[0]
	check(call_.display_name == "Last Call", "Last Call is the Cannon form's Q")
	again()
	AbilityRunner.hit(a, enemy, 10.0, call_)
	AbilityRunner.hit(a, enemy, 10.0, call_)
	AbilityRunner.hit(b, other, 10.0, pulse)
	check(pair.fires == 0, "one partner, or two enemies, fires nothing")
	Game.match_time += p.window_s + 0.01
	AbilityRunner.hit(b, enemy, 10.0, pulse)
	check(pair.fires == 0, "too late after the window")
	var plain := lost(enemy, func() -> void: enemy.take_damage(100.0, a, Unit.DMG_TRUE))
	AbilityRunner.hit(a, enemy, 10.0, call_)
	check(pair.fires == 1, "Long Pulse, then Last Call")
	var more := lost(enemy, func() -> void: enemy.take_damage(100.0, a, Unit.DMG_TRUE))
	check(is_equal_approx(more, plain * (1.0 + p.damage_taken_pct / 100.0)), "it takes 8%% more damage (%.1f, not %.1f)" % [more, plain])
	Game.match_time += p.duration_s + 0.01
	check(is_equal_approx(lost(enemy, func() -> void: enemy.take_damage(100.0, a, Unit.DMG_TRUE)), plain), "for 3 s")
	AbilityRunner.hit(b, enemy, 10.0, pulse)
	AbilityRunner.hit(a, enemy, 10.0, call_)
	check(pair.fires == 1, "not during the cooldown")
	again()
	AbilityRunner.hit(a, enemy, 10.0, call_)
	AbilityRunner.hit(b, enemy, 10.0, pulse)
	check(pair.fires == 2, "Last Call, then Long Pulse")
	again()
	AbilityRunner.hit(b, enemy, 10.0, b.abilities.E)
	AbilityRunner.hit(a, enemy, 10.0, call_)
	check(pair.fires == 2, "Maser's other abilities don't count")
	again()
	# The real casts, both in a line through the same enemy.
	check(a.cast("Q", enemy.position), "Last Call is cast")
	pass_time(0.7)
	AbilityRunner.execute(b, pulse, enemy.position)
	pass_time(0.3)
	check(pair.fires == 3, "cast one after the other they fire it")
