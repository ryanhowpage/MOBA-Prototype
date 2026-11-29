extends Node
## Headless test for champion talents. Run from the project folder:
##   godot --headless --path . res://tests/talents_smoke.tscn
## 1. Data: every champion has its own talents at levels 10, 15, 20 and 25,
##    two options each, every option named, described, weighted for bots and
##    changing real fields of its own abilities (so it changes how they work).
## 2. In a match: talents change abilities as written. Extra charges (cast
##    twice, then recharge), a cooldown refund on a champion hit, an empower
##    stun riding on the next attack, drain healing, burns, healing cuts, a
##    cleanse, a buff on cast, a self shield and a reset on takedown.
## 3. Tooltips and the HUD mention the talents; bots take the option with
##    the higher bot_weight; the server sends charges to the online client.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const LEVELS := [10, 15, 20, 25]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _near(a: float, b: float, eps := 0.05) -> bool:
	return absf(a - b) < eps


func _run() -> void:
	_check_data()
	await _check_match()


# ------------------------------------------------------------------ data

func _check_data() -> void:
	print("\n== Talent data")
	var probe := AbilityData.new()
	var all := ChampionSelect.find_champions()
	_check(all.size() > 0, "found %d champions" % all.size())
	for d in all:
		var problems := PackedStringArray()
		var levels := []
		var names := {}
		for t in d.talents:
			levels.append(t.level)
			if t.options.size() != 2:
				problems.append("level %d has %d options" % [t.level, t.options.size()])
			for opt in t.options:
				if not (opt is TalentOption):
					problems.append("not a TalentOption")
					continue
				if opt.display_name == "" or opt.description.length() < 15:
					problems.append("%s: no name or description" % opt.display_name)
				if names.has(opt.display_name):
					problems.append("%s: name used twice" % opt.display_name)
				names[opt.display_name] = true
				if opt.bot_weight <= 0.0:
					problems.append("%s: no bot_weight" % opt.display_name)
				if opt.ability_mods.is_empty() and not _changes_passive(d, opt):
					problems.append("%s: changes no ability" % opt.display_name)
				for key in opt.ability_mods:
					var base: AbilityData = null
					for a in d.abilities:
						if a.key == key:
							base = a
					if base == null:
						problems.append("%s: no ability %s" % [opt.display_name, key])
						continue
					for f in opt.ability_mods[key]:
						var v = opt.ability_mods[key][f]
						var cur = probe.get(f)
						if cur == null:
							problems.append("%s: AbilityData has no field %s" % [opt.display_name, f])
						elif (typeof(cur) == TYPE_BOOL) != (typeof(v) == TYPE_BOOL):
							problems.append("%s: %s has the wrong type" % [opt.display_name, f])
					# The talent must actually change the ability at max rank.
					var mods := {}
					opt.add_mods_for(key, mods)
					var plain := base.at_rank(4)
					var with := base.at_rank(4, mods)
					var changed := false
					for f in mods:
						if plain.get(f) != with.get(f):
							changed = true
					if not changed:
						problems.append("%s: does nothing to %s" % [opt.display_name, key])
		if levels != LEVELS:
			problems.append("levels %s" % str(levels))
		_check(problems.is_empty(), "%s: 8 talents that change its abilities%s" % [d.display_name, "" if problems.is_empty() else " " + str(problems)])


## True if `opt` changes a real number of the champion's passive (Field
## Samples' spawn rate), which counts as changing how the kit works.
func _changes_passive(d: ChampionData, opt: TalentOption) -> bool:
	if d.passive == null or opt.passive_mods.is_empty():
		return false
	for f in opt.passive_mods:
		var cur = d.passive.get(f)
		if cur == null or typeof(cur) == TYPE_BOOL or float(opt.passive_mods[f]) == 0.0:
			return false
	return true


# ------------------------------------------------------------------ match

func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


## Max level, one rank in every ability, then the talent options `picks`
## (one index per tier, lowest tier first).
func _level(c, picks: Array) -> void:
	for i in 40:
		c.gain_xp(c.xp_to_next())
	for k in c.ability_order:
		c.order_level_ability(k)
	for i in picks:
		c.order_pick_talent(i)


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var dart_data: ChampionData = load("res://data/dart.tres")
	setup.blue_team = [dart_data, load("res://data/bloom.tres")]
	setup.red_team = [load("res://data/ember.tres"), load("res://data/coil.tres")]
	Game.picked_champion = dart_data
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var dart = _champ(Game.TEAM_BLUE, "dart.tres")
	var bloom = _champ(Game.TEAM_BLUE, "bloom.tres")
	var ember = _champ(Game.TEAM_RED, "ember.tres")
	var coil = _champ(Game.TEAM_RED, "coil.tres")
	_check(dart != null and bloom != null and ember != null and coil != null, "champions spawned")
	if dart == null or bloom == null or ember == null or coil == null:
		return
	# Off to an empty spot in the lane, out of tower range.
	var spot := Vector3(0, 0, 30)
	for c in [dart, bloom, ember, coil]:
		c.global_position = spot
		c._last_pos = spot
		c.stop()
	ember.global_position = spot + Vector3(4, 0, 0)
	coil.global_position = spot + Vector3(1.5, 0, 0)

	# Beepis: Quick Reload, Twin Thrusters, Stun Slug, Fragile Cargo.
	_level(dart, [1, 0, 0, 1])
	_check(dart.talent_picks.size() == 4, "Beepis took four talents")
	print("\n== Charges")
	var w: AbilityData = dart.abilities["W"]
	_check(w.charges == 2 and dart.charges_ready("W") == 2, "Twin Thrusters: Thruster Burst holds 2 charges, both ready")
	_check(dart.cast("W", dart.global_position + Vector3(0, 0, 2)), "first Thruster Burst")
	dart.dashing = false
	_check(dart.charges_ready("W") == 1 and dart.can_cast("W"), "one charge left, still castable")
	_check(dart.cast("W", dart.global_position + Vector3(0, 0, -2)), "second Thruster Burst")
	dart.dashing = false
	_check(dart.charges_ready("W") == 0 and not dart.can_cast("W") and dart.cooldowns["W"] > 0.0, "out of charges, recharging")
	dart.cooldowns["W"] = 0.0
	dart._tick_charges()
	_check(dart.charges_ready("W") == 1 and dart.cooldowns["W"] > 0.0, "a charge comes back and the next starts recharging")
	dart.cooldowns["W"] = 0.0
	dart._tick_charges()
	_check(dart.charges_ready("W") == 2 and dart.cooldowns["W"] == 0.0, "both charges back")
	_check(AbilityText.effect(w).contains("Holds 2 charges"), "the ability text says it holds 2 charges")

	print("\n== Cooldown refund on hit")
	dart.mana = dart.max_mana
	_check(dart.cast("Q", ember.global_position), "Rail Spike cast")
	var q: AbilityData = dart.abilities["Q"]
	var full: float = dart.cooldowns["Q"]
	AbilityRunner.hit(dart, ember, 10.0, q)
	_check(_near(dart.cooldowns["Q"], full - dart.cooldown_after_haste(q) * 0.5), "Quick Reload: a champion hit gives back half the cooldown (%.2f of %.2f)" % [dart.cooldowns["Q"], full])
	var after: float = dart.cooldowns["Q"]
	AbilityRunner.hit(dart, ember, 10.0, q)
	_check(_near(dart.cooldowns["Q"], after), "only once per cast")

	print("\n== Empower carries the talent")
	ember.stun_time = 0.0
	ember.global_position = dart.global_position + Vector3(3, 0, 0)
	_check(dart.cast("E", ember.global_position), "Charged Slug cast")
	_check(dart.empower_ability != null and dart.empower_ability.stun_duration > 0.0, "the empowered attack carries Stun Slug's stun")
	dart._release_attack(ember)
	for i in 60:
		await get_tree().process_frame
		if ember.is_stunned():
			break
	_check(ember.is_stunned(), "Stun Slug: the empowered shot stuns when it lands")

	print("\n== Drain, burn, healing cut")
	# Coil: Siphon Fist at level 20, Polarity Flip at 25.
	_level(coil, [0, 0, 1, 1])
	_check(coil.abilities["E"].drain_pct > 0.0, "Siphon Fist gives Charged Fist drain")
	coil.hp = coil.max_hp * 0.4
	coil.wounded_time = 0.0
	var hp0: float = coil.hp
	coil.global_position = dart.global_position + Vector3(1.2, 0, 0)
	_check(coil.cast("E", dart.global_position), "Charged Fist cast")
	dart.shield = 0.0
	coil._release_attack(dart)
	await _frames(2)
	_check(coil.hp > hp0 + 20.0, "Siphon Fist heals Coil for part of the hit (%.0f -> %.0f)" % [hp0, coil.hp])
	# Flashpoint: Lingering Flame, Searing Bolt, Heat Sink.
	_level(ember, [1, 1, 0, 1])
	dart.burn_time = 0.0
	AbilityRunner.hit(ember, dart, 50.0, ember.abilities["Q"])
	_check(dart.burn_time > 0.0 and dart.burn_dps > 0.0, "Lingering Flame: Vent Flare burns")
	dart.wounded_time = 0.0
	AbilityRunner.hit(ember, dart, 50.0, ember.abilities["W"])
	_check(dart.wounded_time > 0.0 and _near(dart.wound_strength, 0.4), "Searing Bolt: Plasma Bolt cuts healing by 40%")

	print("\n== Cast buffs, cleanse, self shield, takedown reset")
	ember.mana = ember.max_mana
	ember.stun_time = 0.0
	_check(ember.cast("E", ember.global_position), "Heat Shield cast")
	_check(ember.current_haste_move_pct() > 0.3, "Heat Sink: Heat Shield gives move speed")
	# Bloom: Thornweave at level 20.
	_level(bloom, [0, 0, 0, 0])
	bloom.mana = bloom.max_mana
	bloom.global_position = dart.global_position + Vector3(0, 0, 2)
	dart.apply_stun(3.0)
	dart.apply_slow(0.5, 3.0)
	_check(dart.is_stunned(), "Beepis is stunned")
	_check(bloom.cast("E", dart.global_position), "Bark Weave cast on Beepis")
	_check(not dart.is_stunned() and not dart.is_slowed(), "Thornweave: Bark Weave removes the stun and slow")
	var shielded: AbilityData = coil.abilities["E"].duplicate()
	shielded.self_shield_hp_ratio = 0.1
	coil.shield = 0.0
	AbilityRunner._apply_cast_buffs(coil, shielded)
	_check(_near(coil.shield, coil.max_hp * 0.1, 1.0), "self_shield_hp_ratio shields for a share of max health")
	coil.cooldowns["R"] = 50.0
	coil.on_takedown(dart)
	_check(coil.cooldowns["R"] == 0.0, "Polarity Flip: a takedown resets Magnetic Collapse")
	coil.cooldowns["R"] = 50.0
	coil.refund_takedown_cooldowns()
	_check(coil.cooldowns["R"] == 0.0, "assists reset it too")

	print("\n== Tooltips, HUD and bots")
	var hud: Hud = get_tree().current_scene.find_children("*", "Hud", true, false)[0] if not get_tree().current_scene.find_children("*", "Hud", true, false).is_empty() else null
	_check(hud != null, "HUD found")
	if hud != null:
		var tip: String = hud._panel._ability_tooltip(dart.abilities["W"])
		_check(tip.contains("Twin Thrusters"), "the W tooltip lists Twin Thrusters")
		var lv: String = hud._panel._level_tooltip()
		_check(lv.contains("Quick Reload") and lv.contains("half its cooldown"), "the level tooltip lists talents with what they do")
	var bot := BotAI.new()
	bot.champ = coil
	var tier: TalentTier = coil.talent_tiers()[0]
	var want := 0 if tier.options[0].bot_weight > tier.options[1].bot_weight else 1
	_check(bot._pick_talent(tier) == want, "bots take the option with the higher bot_weight (%s)" % tier.options[want].display_name)
	bot.free()
	var picker := TalentPicker.new()
	picker.champ = coil
	add_child(picker)
	coil.talent_picks.erase(25)
	coil.skill_points = 1
	await _frames(2)
	_check(picker.visible and picker._texts[0].text == coil.talent_tiers()[3].options[0].description, "the talent picker shows what each option does")
	picker.queue_free()

	print("\n== Online")
	var server := DedicatedServer.new()
	var state: Dictionary = server._private_state(dart)
	_check(state.has("charges") and state["charges"].get("W", -1) == dart.charges_ready("W"), "the server sends charges with the private state")
	_check(DedicatedServer.PROTOCOL_VERSION >= 12, "protocol version bumped (%d)" % DedicatedServer.PROTOCOL_VERSION)
	server.free()
