extends Node
## Headless test for critical hits (core/crits.gd). Run from the project folder:
##   godot --headless --path . res://tests/crit_smoke.tscn
## 1. Data: every roster champion starts with no crit; the crit rules file
##    loads; the six crit items exist, are buyable, have icons, real recipes
##    and their stats; class builds use them; item text names the stats.
## 2. Rolls: 0% never crits, 100% always does, a seeded 25% lands near 25%,
##    caps hold, multipliers add crit damage to the base.
## 3. In a match: items raise a champion's crit stats; melee and projectile
##    attacks crit for the multiplier (a projectile keeps its roll); spell
##    hits crit per target, zones roll once; spells don't crit structures;
##    crits report a "crit" event that survives the network encoding, draw a
##    number, and are counted in post-game stats; bots value crit.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const ITEMS := {
	"targeting_lens": {"crit_chance": 0.12},
	"overload_coil": {"spell_crit_chance": 0.1},
	"overclock_rail": {"attack_damage": 40.0, "crit_chance": 0.25, "crit_damage": 0.35},
	"hairtrigger_carbine": {"attack_speed_pct": 0.3, "crit_chance": 0.25},
	"nova_lattice": {"ability_power": 60.0, "spell_crit_chance": 0.2, "spell_crit_damage": 0.3},
	"zenith_orb": {"ability_power": 40.0, "ability_haste": 15.0, "spell_crit_chance": 0.2},
}

var _failures := 0
var _crits: Array = []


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


func _near(a: float, b: float, eps := 0.01) -> bool:
	return absf(a - b) < eps


func _run() -> void:
	_check_data()
	await _check_match()


# ------------------------------------------------------------------ data

func _check_data() -> void:
	print("== Data")
	var zero := true
	var n := 0
	for f in DirAccess.get_files_at("res://data/"):
		var path := "res://data/" + f.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var c = load(path)
		if not (c is ChampionData):
			continue
		n += 1
		if c.crit_chance != 0.0 or c.crit_damage != 0.0 or c.spell_crit_chance != 0.0 or c.spell_crit_damage != 0.0:
			zero = false
			print("      %s starts with crit" % c.display_name)
	_check(n >= 20 and zero, "all %d roster Voyagers start with 0%% crit and spell crit" % n)
	var r := CritRules.get_rules()
	_check(ResourceLoader.exists(CritRules.PATH) and _near(r.attack_crit_base, 1.5) and _near(r.spell_crit_base, 1.3), "crit rules load: attack crits 150%, spell crits 130%")
	_check(_near(r.attack_crit_cap, 1.0) and _near(r.spell_crit_cap, 0.5), "caps: attack crit 100%, spell crit 50%")
	for f in ["crit_chance", "crit_damage", "spell_crit_chance", "spell_crit_damage"]:
		_check(f in ItemData.STAT_FIELDS and f in ChampionData.new(), "%s is an item stat and a Voyager field" % f)
	for id in ITEMS:
		var it := Shop.get_item(id)
		_check(it != null, "%s exists" % id)
		if it == null:
			continue
		_check(it.purchasable and it.icon != null and it.cost > 0, "%s (%s) is buyable for %d and has an icon" % [id, it.display_name, it.cost])
		var stats_ok := true
		for f in ITEMS[id]:
			stats_ok = stats_ok and _near(it.stat(f), ITEMS[id][f])
		_check(stats_ok, "%s gives %s" % [id, it.stat_text()])
		var recipe_ok := true
		var parts := 0
		for p in it.recipe:
			var c := Shop.get_item(p)
			recipe_ok = recipe_ok and c != null
			parts += c.cost if c != null else 0
		_check(recipe_ok and parts < it.cost or it.recipe.is_empty(), "%s recipe is real and cheaper than the item" % id)
	_check(Shop.get_item("targeting_lens").stat_text().contains("crit chance") and Shop.get_item("nova_lattice").stat_text().contains("spell crit damage"), "item text names crit stats")
	var builds: Dictionary = Shop.rules().recommended_builds
	_check(builds["Marksman"].has("overclock_rail") and builds["Marksman"].has("hairtrigger_carbine"), "Marksman build has attack crit items")
	_check(builds["Assassin"].has("overclock_rail") and builds["Fighter"].has("hairtrigger_carbine"), "Assassin and Fighter builds have attack crit items")
	_check(builds["Mage"].has("nova_lattice") and builds["Mage"].has("zenith_orb"), "Mage build has spell crit items")
	var all_real := true
	for cls in builds:
		for id in builds[cls]:
			all_real = all_real and Shop.get_item(id) != null
	_check(all_real, "every class build item exists")
	_check(ResourceLoader.exists("res://audio/sfx/crit_attack.wav") and ResourceLoader.exists("res://audio/sfx/crit_spell.wav"), "crit sounds exist")
	_check(DedicatedServer.PROTOCOL_VERSION >= 21, "protocol bumped for crit events")


# ----------------------------------------------------------------- match

func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind == "crit":
		_crits.append(FxDirector.describe(kind, unit, pos, info))


func _minion(kind: String, team: int, pos: Vector3) -> Minion:
	var m := Minion.new()
	m.configure(kind, team)
	Game.world.add_child(m)
	m.global_position = pos
	return m


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var flashpoint: ChampionData = load("res://data/flashpoint.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [beepis]
	setup.red_team = [flashpoint]
	Game.picked_champion = beepis
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.queue_free()
	await _frames()
	_strip_items()
	Game.fx.connect(_on_fx)
	Crits.reset(1234)

	print("\n== Voyager stats")
	var mark = _champ(Game.TEAM_BLUE, "beepis.tres")
	var mage = _champ(Game.TEAM_RED, "flashpoint.tres")
	_check(mark != null and mage != null, "Voyagers spawned")
	if mark == null or mage == null:
		return
	_check(mark.crit_chance == 0.0 and mark.spell_crit_chance == 0.0 and Crits.expected_attack_mult(mark) == 1.0, "a Voyager starts with no crit")
	mark.inventory.add(Shop.get_item("overclock_rail"))
	mark.inventory.add(Shop.get_item("hairtrigger_carbine"))
	mark.recalculate_stats()
	_check(_near(mark.crit_chance, 0.5) and _near(mark.crit_damage, 0.35), "Overclock Rail + Hairtrigger Carbine: 50%% crit, +35%% crit damage (%.2f, %.2f)" % [mark.crit_chance, mark.crit_damage])
	_check(_near(Crits.attack_mult(mark), 1.85) and _near(Crits.expected_attack_mult(mark), 1.425), "crits deal 185%%; average multiplier %.3f" % Crits.expected_attack_mult(mark))
	mage.inventory.add(Shop.get_item("nova_lattice"))
	mage.inventory.add(Shop.get_item("zenith_orb"))
	mage.inventory.add(Shop.get_item("overload_coil"))
	mage.recalculate_stats()
	_check(_near(mage.spell_crit_chance, 0.5) and _near(Crits.spell_mult(mage), 1.6), "spell crit items: 50%% spell crit, crits deal 160%% (%.2f)" % Crits.spell_mult(mage))
	mage.inventory.add(Shop.get_item("targeting_lens"))
	mage.recalculate_stats()
	mage.spell_crit_chance = 0.9
	_check(_near(Crits.spell_chance(mage), 0.5), "spell crit chance caps at 50%")
	mark.crit_chance = 1.7
	_check(_near(Crits.attack_chance(mark), 1.0), "attack crit chance caps at 100%")

	print("\n== Rolls")
	var hits := 0
	for i in 2000:
		if Crits._roll(0.25):
			hits += 1
	_check(absf(hits / 2000.0 - 0.25) < 0.03, "a seeded 25%% chance crits %.1f%% of the time" % (hits / 20.0))
	var none := true
	for i in 200:
		none = none and not Crits._roll(0.0)
	_check(none, "0% never crits")
	Crits.reset(99)
	var a1 := []
	for i in 10:
		a1.append(Crits._roll(0.5))
	Crits.reset(99)
	var a2 := []
	for i in 10:
		a2.append(Crits._roll(0.5))
	_check(a1 == a2, "the same seed gives the same rolls")

	print("\n== Attacks")
	var target := _minion("melee", Game.TEAM_RED, Vector3(0, 0, 30))
	var hitter := _minion("melee", Game.TEAM_BLUE, Vector3(1, 0, 30))
	await _frames()
	target.armor = 0.0
	target.max_hp = 100000.0
	target.hp = target.max_hp
	hitter.attack_damage = 100.0
	hitter.crit_chance = 0.0
	var hp0 := target.hp
	for i in 20:
		hitter._release_attack(target)
	_check(_near(hp0 - target.hp, 2000.0) and _crits.is_empty(), "0%% crit: 20 attacks deal exactly 2000 (%.0f)" % (hp0 - target.hp))
	hitter.crit_chance = 1.0
	hitter.crit_damage = 0.5
	hp0 = target.hp
	hitter._release_attack(target)
	_check(_near(hp0 - target.hp, 200.0), "100%% crit with +50%% crit damage: a 100 attack hits for 200 (%.1f)" % (hp0 - target.hp))
	_check(_crits.size() == 1 and int(_crits[0].ck) == Crits.ATTACK and _near(float(_crits[0].amt), 200.0), "the hit reports an attack crit event with its damage")
	_check(Unit.pending_crit == Crits.NONE, "the crit flag is cleared after the hit")
	# A ranged attack: the projectile carries its roll.
	var shooter := _minion("caster", Game.TEAM_BLUE, Vector3(-4, 0, 30))
	await _frames()
	shooter.attack_damage = 100.0
	shooter.attack_damage_type = Unit.DMG_KINETIC
	shooter.crit_chance = 1.0
	_crits.clear()
	hp0 = target.hp
	shooter._release_attack(target)
	var shot: Projectile = null
	for c in Game.world.get_children():
		if c is Projectile and c.source == shooter:
			shot = c
	_check(shot != null and shot.crit and _near(shot.damage, 150.0), "a ranged crit's projectile carries the roll and 150% damage")
	shooter.crit_chance = 0.0
	for i in 60:
		await get_tree().process_frame
		if shot == null or not is_instance_valid(shot):
			break
	_check(_near(hp0 - target.hp, 150.0) and _crits.size() == 1, "it lands as a crit even after crit chance drops (%.1f)" % (hp0 - target.hp))

	print("\n== Crit guard (Hullplate Armor)")
	var plain_mult: float = Crits.spell_mult(mage)
	_check(_near(Crits.taken_mult(mark), 1.0), "a Voyager without Hullplate Armor takes full crits")
	var plate_slot: int = mark.inventory.add(Shop.get_item("bulwark_plate"))
	_check(plate_slot >= 0 and _near(Crits.taken_mult(mark), 0.7), "Hullplate Armor cuts crit damage taken by 30%% (%.2f)" % Crits.taken_mult(mark))
	_check(_near(Crits.spell_mult_on(mage, mark), maxf(1.0, plain_mult * 0.7)), "a crit on the holder deals %.3fx instead of %.3fx" % [Crits.spell_mult_on(mage, mark), plain_mult])
	_check(_near(Crits.spell_mult_on(mage, target), plain_mult), "a crit on a minion is unchanged")
	if plate_slot >= 0:
		mark.inventory.clear_slot(plate_slot)
	mark.recalculate_stats()
	_check(_near(Crits.taken_mult(mark), 1.0), "selling it removes the cut")

	print("\n== Spells")
	target.armor = 0.0
	mark.crit_chance = 1.0
	mark.spell_crit_chance = 0.0
	for key in ["Q", "R"]:
		_crits.clear()
		hp0 = target.hp
		AbilityRunner.hit(mark, target, 100.0, mark.abilities[key])
		_check(_near(hp0 - target.hp, 100.0 * Crits.attack_mult(mark)) and _crits.size() == 1 and _crits[0].ck == Crits.ATTACK, "Beepis %s uses kinetic crit" % key)
	# The first round snapshots its own crit. Re-arming in flight must survive both impacts.
	mark.crit_chance = 0.0
	mark._passive_event("ability_cast", null)
	mark._release_attack(target)
	_check(mark.double_shot_time == 0.0, "the first attack spends the charge on release")
	mark.crit_chance = 1.0
	mark._passive_event("ability_cast", null)
	await get_tree().create_timer(mark.data.passive.second_shot_delay + 0.05).timeout
	var second: Projectile = null
	for node in Game.world.get_children():
		if node is Projectile and node.source == mark and node.follow_up:
			second = node
			break
	_check(second != null and second.crit and _near(second.damage, 0.5 * mark._attack_damage_against(target) * Crits.attack_mult(mark)), "the delayed second round rolls its own kinetic crit at half strength")
	if second != null:
		second._process(3.0)
	_check(mark.double_shot_time > 0.0, "a follow-up landing preserves the next cast's charge")
	var cues: Array[String] = []
	Game.fx.connect(func(kind, unit, _pos, info):
		if kind == "passive" and unit == mark: cues.append(str(info.get("effect", ""))))
	mark._release_attack(target)
	target.targetable = false
	await get_tree().create_timer(0.25).timeout
	_check(cues.has("double_shot_spent") and not cues.has("double_shot_fire"), "the charge clears silently if the follow-up loses its target")
	target.targetable = true
	# Use an ordinary kinetic-damage spell to exercise the spell-crit rules.
	var q := AbilityData.new()
	q.damage_type = "kinetic"
	target.armor = 0.0
	target.energy_resist = 0.0
	mark.recalculate_stats()
	mark.spell_crit_chance = 0.0
	mark.spell_crit_damage = 0.0
	_crits.clear()
	hp0 = target.hp
	AbilityRunner.hit(mark, target, 100.0, q)
	var plain := hp0 - target.hp
	_check(_near(plain, 100.0) and _crits.is_empty(), "no spell crit: a 100 ability hit deals 100 (%.1f)" % plain)
	var rules := CritRules.get_rules()
	var old_cap := rules.spell_crit_cap
	rules.spell_crit_cap = 1.0
	mark.spell_crit_chance = 1.0
	hp0 = target.hp
	AbilityRunner.hit(mark, target, 100.0, q)
	_check(_near(hp0 - target.hp, 130.0), "a spell crit deals 130%% (%.1f)" % (hp0 - target.hp))
	_check(_crits.size() == 1 and int(_crits[0].ck) == Crits.SPELL, "it reports a spell crit event")
	mark.spell_crit_damage = 0.3
	hp0 = target.hp
	AbilityRunner.hit(mark, target, 100.0, q)
	_check(_near(hp0 - target.hp, 160.0), "+30%% spell crit damage: 160%% (%.1f)" % (hp0 - target.hp))
	# Two targets roll separately: with 50% over 40 pairs, some differ.
	rules.spell_crit_cap = 0.5
	mark.spell_crit_chance = 0.5
	var other := _minion("melee", Game.TEAM_RED, Vector3(0, 0, 32))
	await _frames()
	other.max_hp = 100000.0
	other.hp = other.max_hp
	other.armor = 0.0
	var differ := 0
	for i in 40:
		_crits.clear()
		AbilityRunner.hit(mark, target, 10.0, q)
		AbilityRunner.hit(mark, other, 10.0, q)
		if _crits.size() == 1:
			differ += 1
	_check(differ > 0, "each target rolls its own spell crit (%d of 40 pairs differed)" % differ)
	# Zones roll once.
	mark.spell_crit_chance = 1.0
	rules.spell_crit_cap = 1.0
	var zone_ability := AbilityData.new()
	zone_ability.radius = 3.0
	zone_ability.duration = 2.0
	var f := FieldEffect.new()
	f.setup(mark, 50.0, zone_ability)
	_check(f.crit, "a damage zone rolls its spell crit when cast")
	f.free()
	mark.spell_crit_chance = 0.0
	f = FieldEffect.new()
	f.setup(mark, 50.0, zone_ability)
	_check(not f.crit, "with no spell crit, a zone doesn't crit")
	f.free()
	# Structures don't take spell crits (crit_rules.tres).
	mark.spell_crit_chance = 1.0
	var tower: Tower = null
	for u in Game.units:
		if u is Tower and is_instance_valid(u) and u.team == Game.TEAM_RED:
			tower = u
			break
	if tower != null:
		_crits.clear()
		AbilityRunner.hit(mark, tower, 10.0, q)
		_check(_crits.is_empty(), "spells don't crit towers")
	rules.spell_crit_cap = old_cap
	mark.spell_crit_chance = 0.0
	# Heals never crit.
	_crits.clear()
	mark.hp = mark.max_hp * 0.5
	mark.heal(50.0, mark)
	_check(_crits.is_empty(), "heals don't crit")

	print("\n== Network, feedback, stats")
	hitter.crit_chance = 1.0
	_crits.clear()
	hitter._release_attack(target)
	var ev: Dictionary = _crits[0] if not _crits.is_empty() else {}
	var packed := FxDirector.encode(ev, func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0)
	var back := FxDirector.decode(packed, func(id): return instance_from_id(id) if id != 0 else null)
	_check(back.get("e") == "crit" and int(back.get("ck", 0)) == Crits.ATTACK and back.get("unit") == target and _near(float(back.get("amt", 0)), 200.0), "a crit event survives the network encoding")
	_check("crit" in FxDirector.KINDS, "crit events are sent to clients")
	AbilityFx.force = true
	# With combat text's damage numbers off, CritFx numbers every crit itself
	# (on, CombatText numbers your own: tests/combat_text_smoke.gd).
	var had_numbers: bool = Display.damage_numbers
	Display.damage_numbers = false
	CritFx.pop(back)
	Display.damage_numbers = had_numbers
	await _frames()
	var label: Label3D = null
	for n in get_tree().get_nodes_in_group("crit_fx"):
		for c in n.get_children():
			if c is Label3D:
				label = c
	_check(label != null and label.text == "200!", "with damage numbers off, a crit draws a floating number (%s)" % (label.text if label != null else "none"))
	AbilityFx.force = false
	var s0: int = mark.stats.attack_crits
	mark.crit_chance = 1.0
	mark.global_position = Vector3(-3, 0, 30)
	mark._release_attack(target)
	for i in 120:
		await get_tree().process_frame
	_check(mark.stats.attack_crits > s0, "post-game stats count attack crits (%d)" % mark.stats.attack_crits)
	var rows := MatchStats.summary_rows(Game.TEAM_BLUE)
	_check(not rows.is_empty() and rows[0].has("attack_crits") and rows[0].has("spell_crits"), "post-game rows carry crit counts")
	mark.crit_chance = 0.0
	var no_crit_burst: float = (func():
		var b = BotAI.new()
		b.champ = mark
		var v: float = b._burst(mage, 3.0)
		b.free()
		return v).call()
	mark.crit_chance = 1.0
	var crit_burst: float = (func():
		var b = BotAI.new()
		b.champ = mark
		var v: float = b._burst(mage, 3.0)
		b.free()
		return v).call()
	_check(crit_burst > no_crit_burst, "bots expect more damage from a Voyager with crit (%.0f vs %.0f)" % [crit_burst, no_crit_burst])


## Empties every Voyager's item slots: bots buy items with The Spire's
## starting gold in the first frames, before the test frees them.
func _strip_items() -> void:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			for i in u.inventory.slots.size():
				u.inventory.clear_slot(i)
			u.recalculate_stats()
