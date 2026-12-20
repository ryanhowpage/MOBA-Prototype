extends Node3D
## godot --headless --path . res://tests/hybrid_kin_smoke.tscn

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.world = self
	var target := Unit.new()
	add_child(target)
	target.team = Game.TEAM_RED
	target.armor = 100.0
	target.energy_resist = 10.0
	for pair in [["redshift", "Q"], ["strafe", "E"], ["hush", "Q"]]:
		var champ := Champion.new()
		champ.apply_data(load("res://data/%s.tres" % pair[0]), Game.TEAM_BLUE)
		add_child(champ)
		var bot := BotAI.new()
		bot.champ = champ
		var energy: bool = pair[0] == "hush"
		var key: String = pair[1]
		var label: String = champ.data.display_name
		check(champ.adaptive_is_energy({}) == energy, label + " adaptive type")
		check(bot._forge_caster() == energy, label + " caster classification")
		check(bot._forge_kit() == (0 if energy else 1), label + " Forge column")
		check(champ.adaptive_is_energy({"ability_power": 10.0}) and not champ.adaptive_is_energy({"attack_damage": 10.0}), label + " build takes priority")
		for slot in champ.ability_order:
			champ.ranks[slot] = 1 if slot == key else 0
		champ._refresh_ability(key)
		champ.attack_damage += 40.0
		champ.ability_power += 25.0
		var a: AbilityData = champ.abilities[key]
		var kind := Unit.DMG_ENERGY if energy else Unit.DMG_KINETIC
		var crit := Crits.expected_attack_mult(champ) if a.attack_crit else Crits.expected_spell_mult(champ)
		var expected := champ.damage_after_resist(AbilityRunner.scaled_damage(champ, a), target, kind) * crit
		check(champ.can_cast(key) and expected > 0.0 and is_equal_approx(bot._burst(target, 0.0), expected),
			a.display_name + " uses the correct scaling and resistance")
		bot.free()
	var hybrid := AbilityData.new()
	hybrid.bonus_ad_ratio = 0.5
	hybrid.ap_ratio = 0.3
	check(not Champion.kit_is_energy({"Q": hybrid}), "automatic scaling counts bonus KIN")
	hybrid.damage_type = "energy"
	check(Champion.kit_is_energy({"Q": hybrid}), "explicit NRG overrides KIN ratio")
	hybrid.damage_type = "kinetic"
	hybrid.ap_ratio = 0.9
	check(not Champion.kit_is_energy({"Q": hybrid}), "explicit KIN overrides NRG ratio")
	print("Hybrid KIN failures: ", failures)
	get_tree().quit(1 if failures else 0)
