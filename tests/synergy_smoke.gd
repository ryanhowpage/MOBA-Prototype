extends Node
## Headless test for pair synergies. Run from the project folder:
##   godot --headless --path . res://tests/synergy_smoke.tscn
## Plays 3v3 (Beepis, Lumen, Cordon vs Flashpoint, Regolith, Lumen) and checks
## the bonds that form, a passive bond's stats, a proximity bond switching on
## and off, and a combo bond firing once per cooldown only on the partner's
## stun. Prints PASS/FAIL lines; exits 1 on any failure.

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


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var lumen: ChampionData = load("res://data/lumen.tres")
	var cordon: ChampionData = load("res://data/cordon.tres")
	var flash: ChampionData = load("res://data/flashpoint.tres")
	var rego: ChampionData = load("res://data/regolith.tres")
	print("\n== Pick screen")
	var names := Synergies.bonds_for([beepis, lumen, cordon]).map(func(s): return s.display_name)
	names.sort()
	_check(names == ["Sanctuary", "Tailwind"], "Beepis, Lumen and Cordon are bonded: %s" % str(names))
	_check(Synergies.bonds_for([beepis, flash]).is_empty(), "unbonded champions show no bonds")

	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [beepis, lumen, cordon]
	# Each champion plays once per match, so red gets a third champion that
	# would be bonded with blue's Beepis only through Lumen.
	var third: ChampionData = load("res://data/kite.tres")
	setup.red_team = [flash, rego, third]
	Game.picked_champion = beepis
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()

	print("\n== Bonds in the match")
	var syn = Game.synergies
	_check(syn != null and syn.bonds.size() == 3, "three bonds form (%d)" % (syn.bonds.size() if syn != null else -1))
	var c_beepis = _champ(Game.TEAM_BLUE, "beepis.tres")
	var c_lumen = _champ(Game.TEAM_BLUE, "lumen.tres")
	var c_cordon = _champ(Game.TEAM_BLUE, "cordon.tres")
	var c_flash = _champ(Game.TEAM_RED, "flashpoint.tres")
	var c_rego = _champ(Game.TEAM_RED, "regolith.tres")
	_check(absf(c_beepis.move_speed - (beepis.move_speed + 0.15)) < 0.001 and absf(c_lumen.move_speed - (lumen.move_speed + 0.15)) < 0.001, "Tailwind (passive): Beepis and Lumen move faster all match")
	var red_tailwind := false
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_RED and u.synergy_stats.has("Tailwind"):
			red_tailwind = true
	_check(not red_tailwind, "blue's Tailwind doesn't reach red's champions")

	# Sanctuary: proximity.
	c_cordon.global_position = Vector3(0, 0, 8)
	c_lumen.global_position = Vector3(20, 0, 8)
	await _frames(3)
	var armor_far: float = c_cordon.armor
	c_lumen.global_position = Vector3(3, 0, 8)
	await _frames(3)
	_check(absf(c_cordon.armor - armor_far - 10.0) < 0.01 and c_lumen.synergy_stats.has("Sanctuary"), "Sanctuary (proximity): +10 armor while within 6 m")
	c_lumen.global_position = Vector3(20, 0, 8)
	await _frames(3)
	_check(absf(c_cordon.armor - armor_far) < 0.01, "and it switches off when they split up")

	print("\n== Aftershock (combo)")
	var q: AbilityData = c_flash.abilities["Q"]
	c_beepis.global_position = Vector3(10, 0, -5)
	c_beepis.hp = c_beepis.max_hp
	var fired := []
	syn.combo_fired.connect(func(b, w, t, d): fired.append(d))
	# Not set up: plain hit.
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.is_empty(), "no combo without Regolith's stun")
	# Slowed (not stunned) by Regolith: no combo for a stun-only bond.
	c_beepis.mark_cc(c_rego, 2.0, false)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.is_empty(), "a slow doesn't count for Aftershock")
	c_beepis.mark_cc(c_rego, 1.5, true)
	var hp0: float = c_beepis.hp
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1 and hp0 - c_beepis.hp > 40.0, "Flashpoint's hit on a target Regolith stunned erupts again (%.0f extra)" % (fired[0] if fired.size() > 0 else 0.0))
	c_beepis.mark_cc(c_rego, 1.5, true)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1, "then it waits for its cooldown")
	# Stunned by someone else: no combo.
	syn.bonds.filter(func(b): return b.data.trigger == "combo")[0].ready_at = 0.0
	c_beepis.mark_cc(c_flash, 1.5, true)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1, "only the partner's stun sets it up")
