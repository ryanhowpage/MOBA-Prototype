extends Node
## Headless test for critical hits in The Delta (three teams). Run:
##   godot --headless --path . res://tests/crit_delta_smoke.tscn
## Starts a 3v3v3 match and checks that attack and spell crits land between
## every pair of teams (blue, red, green), report a crit event with the right
## kind and are counted for the attacker; and that bots on any team count an
## ally's crits in their fight odds against one enemy team.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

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


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind == "crit":
		_crits.append(FxDirector.describe(kind, unit, pos, info))


func _champ_of(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			return u
	return null


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_mode = setup.mode
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.mode = old_mode
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for n in get_tree().root.find_children("*", "JungleAI", true, false):
		n.queue_free()
	await _frames()
	Game.fx.connect(_on_fx)
	Crits.reset(7)
	_check(Game.team_count == 3, "the match has three teams")
	var champs := {}
	for t in Game.TEAMS:
		champs[t] = _champ_of(t)
	_check(champs.values().all(func(c): return c != null), "a champion on every team")
	if not champs.values().all(func(c): return c != null):
		return
	# Put them side by side in the middle so nothing else interferes.
	var i := 0
	for t in champs:
		var c = champs[t]
		c.global_position = Vector3(i * 3.0, 0, 0)
		c.max_hp = 100000.0
		c.hp = c.max_hp
		c.armor = 0.0
		c.energy_resist = 0.0
		c.shield = 0.0
		i += 1
	await _frames()

	print("\n== Attack crits between every pair of teams")
	for a in Game.TEAMS:
		for b in Game.TEAMS:
			if a == b:
				continue
			var src = champs[a]
			var dst = champs[b]
			src.crit_chance = 1.0
			src.crit_damage = 0.0
			src.attack_damage = 100.0
			var old_speed: float = src.projectile_speed
			src.projectile_speed = 0.0
			src.bonus_next_attack = 0.0
			_crits.clear()
			var hp0: float = dst.hp
			var s0: int = src.stats.attack_crits
			src._release_attack(dst)
			src.projectile_speed = old_speed
			src.crit_chance = 0.0
			var got: float = hp0 - dst.hp
			_check(got >= 150.0 and _crits.size() == 1 and int(_crits[0].ck) == Crits.ATTACK and _crits[0].unit == dst and src.stats.attack_crits == s0 + 1,
				"%s attack crits %s (%.0f, 150%% of 100 plus passives)" % [Game.team_name(a), Game.team_name(b), got])

	print("\n== Spell crits between every pair of teams")
	CritRules.get_rules().spell_crit_cap = 1.0
	# A plain ability (no missing-health part, no on-hit extras).
	var bolt := AbilityData.new()
	bolt.damage = 100.0
	bolt.damage_type = "energy"
	for a in Game.TEAMS:
		for b in Game.TEAMS:
			if a == b:
				continue
			var src = champs[a]
			var dst = champs[b]
			src.spell_crit_chance = 1.0
			_crits.clear()
			var hp0: float = dst.hp
			AbilityRunner.hit(src, dst, 100.0, bolt)
			src.spell_crit_chance = 0.0
			# The crit itself is 130; a passive's bonus hit (Flashpoint's
			# scorch) lands separately and never crits.
			var amt: float = float(_crits[0].amt) if _crits.size() == 1 else 0.0
			_check(_near(amt, 130.0, 1.0) and hp0 - dst.hp >= 129.0 and _crits.size() == 1 and int(_crits[0].ck) == Crits.SPELL,
				"%s spell crits %s for %.0f" % [Game.team_name(a), Game.team_name(b), amt])
	CritRules.get_rules().spell_crit_cap = 0.5

	print("\n== Bots")
	for t in Game.TEAMS:
		var me = champs[t]
		var foe = champs[(t + 1) % 3]
		var b = BotAI.new()
		b.champ = me
		me.crit_chance = 0.0
		var plain: float = b._odds_at(foe.global_position, 12.0, foe.team)
		me.crit_chance = 1.0
		var with_crit: float = b._odds_at(foe.global_position, 12.0, foe.team)
		me.crit_chance = 0.0
		b.free()
		_check(with_crit > plain, "%s bot's odds against %s rise with crit (%.2f -> %.2f)" % [Game.team_name(t), Game.team_name(foe.team), plain, with_crit])


func _near(a: float, b: float, eps := 0.01) -> bool:
	return absf(a - b) < eps
