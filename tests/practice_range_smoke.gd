extends Node
## Headless test for the Practice Range. Run from the project folder:
##   godot --headless --path . res://tests/practice_range_smoke.tscn
## 1. The range opens with no Voyager picked: you, five dummies (one of each
##    kind), no towers, minions or cores, the panel, Game.practice set.
## 2. Dummies never die (a lethal hit refills them), the shielded one puts a
##    shield back up, the healing one heals, the moving one moves, and the
##    fighter hits you when you stand next to it.
## 3. The meter splits damage by source: an ability hit lands in its "Q:"
##    row, a basic attack in Basic attacks, a heal and a shield cast inside
##    an ability in that ability's row; DPS reads above 0; Reset zeroes it.
## 4. Real casts of all four abilities with No cooldowns and Infinite mana:
##    cooldowns stay at 0, mana stays full, and the meter shows ability rows.
## 5. Free items: the shop opens away from the fountain, gold stays topped
##    up, and turning it off puts back the gold slider's amount.
## 6. Level up applies at once; a level down keeps the range and items.
## 7. Bots: an ally and an enemy bot join with the bot AI and fight for a
##    few seconds; swapping Voyager reloads with the new one and keeps the
##    bots and items; Remove bots clears them.
## 7b. Passives that need an enemy Voyager work on the dummies: Training
##    Bolts knock Accretor's debris loose, a lethal hit counts as a takedown
##    (Null's refund), Flashpoint's fire burns a dummy, Albedo reflects a bolt.
## 8. The main menu has a Practice Range button, the panel has its key (F4),
##    and the BETA patch notes mention the range. Settings (Esc) shows
##    Leave Match in the range.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## The meter's session row for `label`, empty when there is none.
func _row(m: PracticeLog, label: String) -> Dictionary:
	for row in m.view_rows("session"):
		if row[0] == label:
			return row[1]
	return {}


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _range() -> PracticeRange:
	return get_tree().current_scene as PracticeRange


func _open() -> PracticeRange:
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(6)
	return _range()


func _swap_named(r: PracticeRange, name: String) -> PracticeRange:
	for d in ChampionSelect.find_champions():
		if d.display_name == name:
			r.swap_to(d)
			await _frames(8)
			return _range()
	_check(false, "found Voyager %s" % name)
	return r


func _dummy(r: PracticeRange, k: int) -> TrainingDummy:
	for d in r.dummies:
		if d.kind == k:
			return d
	return null


func _run() -> void:
	# Fresh statics.
	PracticeRange.no_cooldowns = false
	PracticeRange.infinite_mana = false
	PracticeRange.free_items = false
	PracticeRange.level = 1
	PracticeRange.gold = 0
	PracticeRange.carried_items = []
	PracticeRange.carried_bots = []
	Game.picked_champion = null

	# 1. Opens.
	Game.picked_reactor_page = ReactorPage.empty_page()
	Game.picked_reactor_page.nodes["power_coil"] = 1
	var r := await _open()
	_check(r != null and r.player != null and r.player.is_player, "range opens with a player Voyager")
	var original_file := SavedBuilds.file_path
	SavedBuilds.file_path = "user://practice_builds_%d.cfg" % OS.get_process_id()
	var cfg := ConfigFile.new()
	cfg.set_value(SavedBuilds.SECTION, SavedBuilds.champion_id(r.player.data), [{"name": "Other"}, {"core": []}])
	_check(cfg.save(SavedBuilds.file_path) == OK, "write a build missing its name")
	SavedBuilds.reload_builds()
	_check(r.saved_build_names() == PackedStringArray(["Untitled Build", "Other"]), "Practice lists a build missing its name")
	_check(r.load_build("Untitled Build") and r.load_build("Other"), "Practice loads both unnamed and named builds")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SavedBuilds.file_path))
	SavedBuilds.file_path = original_file
	SavedBuilds.reload_builds()
	_check(r.player.reactor_page == ReactorPage.recommended(r.player.data.champion_class), "Practice ignores the previous match reactor page")
	_check(Game.practice == r, "Game.practice is the range")
	_check(r.dummies.size() == TrainingDummy.NAMES.size(), "five dummies")
	var kinds := {}
	for d in r.dummies:
		kinds[d.kind] = true
	_check(kinds.size() == TrainingDummy.NAMES.size(), "one dummy of each kind")
	var structures := 0
	var minions := 0
	for u in Game.units:
		if is_instance_valid(u):
			structures += 1 if u.is_structure else 0
			minions += 1 if u is Minion else 0
	_check(structures == 0 and minions == 0, "no towers, cores or minions (%d, %d)" % [structures, minions])
	await _seconds(6.0)
	minions = 0
	for u in Game.units:
		minions += 1 if is_instance_valid(u) and u is Minion else 0
	_check(minions == 0, "no minion waves after 6 s")
	_check(r.panel != null and r.panel.is_inside_tree(), "practice panel is up")
	r.panel.show_panel()
	_check(r.panel._me_card.name.text == r.player.data.display_name and r.panel._me_card.portrait.texture != null, "Practice Voyager card shows your Voyager and portrait")
	_check(r.panel._me_card.button.focus_mode == Control.FOCUS_NONE, "Practice Change button leaves gameplay keys available")
	_check(r.panel._bot_card.name.text == PracticePanel.RANDOM and r.panel._bot_card.unknown.visible, "Bot card starts on Random")
	r.panel.open_voyager_picker()
	var picker = r.panel._picker
	_check(picker != null and picker._cards.size() == r.panel._voyagers.size(), "Change opens the portrait picker with every Voyager")
	_check(r.panel.mouse_over(), "an open picker keeps clicks off the deck")
	var search: LineEdit = picker._filter.search
	for tab in picker._filter.find_children("*", "Button", true, false):
		_check(tab.focus_mode == Control.FOCUS_NONE, "%s filter tab leaves gameplay keys available" % tab.text)
	search.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	get_viewport().push_input(enter, true)
	_check(not search.has_focus(), "Enter releases Practice search focus")
	search.text = "sHeAr"
	picker._filter._choose("Melee")
	var shown: Array = picker._cards.filter(func(c): return c.visible)
	_check(shown.size() == 1 and r.panel._voyagers[picker._cards.find(shown[0])].display_name == "Shear", "Practice filters its swap picker")
	picker._filter._choose("Ranged")
	_check(picker._filter.empty.visible, "Practice shows the empty result")
	picker._cancel()
	await _frames(2)
	_check(r.panel._picker == null, "Cancel closes the picker")
	r.panel.open_bot_picker()
	r.panel._picker.pick(3)
	await _frames(2)
	_check(r.panel._picker == null and r.panel._bot_choice == 3 and r.panel._bot_card.name.text == r.panel._voyagers[3].display_name, "the bot picker sets the next bot's Voyager")
	r.panel.open_bot_picker()
	r.panel._picker._auto.pressed.emit()
	await _frames(2)
	_check(r.panel._bot_choice == -1 and r.panel._bot_card.name.text == PracticePanel.RANDOM, "Auto puts the bot back on Random")

	# 2. Dummies.
	var still := _dummy(r, TrainingDummy.Kind.STATIONARY)
	still.take_damage(999999.0, r.player, Unit.DMG_TRUE)
	_check(still.alive and still.hp == still.max_hp and still.kills_taken == 1, "a lethal hit refills the dummy instead of killing it")
	var shielded := _dummy(r, TrainingDummy.Kind.SHIELDED)
	await _seconds(2.5)
	_check(shielded.shield > 0.0, "shielded dummy puts its shield up")
	shielded.take_damage(5000.0, null, Unit.DMG_TRUE)
	_check(shielded.shield <= 0.0, "the shield can be broken")
	var healer := _dummy(r, TrainingDummy.Kind.HEALING)
	healer.take_damage(1000.0, r.player, Unit.DMG_TRUE)
	var low := healer.hp
	await _seconds(1.0)
	_check(healer.hp > low + 30.0, "healing dummy heals (%d -> %d)" % [low, healer.hp])
	await _seconds(1.5)
	_check(shielded.shield > 0.0, "shield comes back after it broke")
	var mover := _dummy(r, TrainingDummy.Kind.MOVING)
	_check(Game.flat_dist(mover.global_position, mover.home) > 0.5, "moving dummy moves")
	var fighter := _dummy(r, TrainingDummy.Kind.FIGHTER)
	var hp_before := r.player.hp
	r.player.global_position = fighter.home + Vector3(-1.5, 0, 0)
	r.player._last_pos = r.player.global_position
	r.player.move_target = null
	await _seconds(3.0)
	_check(fighter.attack_target == r.player and r.player.hp < hp_before, "the fighter dummy hits back")
	r.player.global_position = PracticeRange.PLAYER_HOME
	r.player._last_pos = r.player.global_position
	await _seconds(0.5)

	# 3. Meter attribution.
	var m := r.meter
	m.reset()
	var p := r.player
	var q_key: String = p.ability_order[0]
	p.ranks[q_key] = 1
	p._refresh_ability(q_key)
	var qa: AbilityData = p.abilities[q_key]
	AbilityRunner.hit(p, still, 200.0, qa)
	var q_label := "%s: %s" % [q_key, qa.display_name]
	_check(_row(m, q_label).get("damage", 0.0) > 0.0, "ability hit lands in its row (%s)" % q_label)
	var melee_was := p.projectile_speed
	p.projectile_speed = 0.0
	p._release_attack(still)
	p.projectile_speed = melee_was
	_check(_row(m, PracticeLog.ATTACKS).get("damage", 0.0) > 0.0, "basic attack lands in Basic attacks")
	Unit.pending_source = qa
	p.take_damage(300.0, null, Unit.DMG_TRUE)
	p.heal(100.0, p)
	p.grant_shield(80.0, 3.0, p)
	Unit.pending_source = null
	_check(_row(m, q_label)["heal"] > 0.0 and _row(m, q_label)["shield"] > 0.0, "heal and shield inside an ability land in its row")
	still.take_damage(50.0, r.player, Unit.DMG_TRUE)
	_check(not _row(m, PracticeLog.OTHER).is_empty(), "damage outside abilities and attacks lands in the other row")
	_check(m.view_dps("session") > 0.0 and m.view_total("session") > 0.0, "DPS reads above 0 (%d)" % m.view_dps("session"))
	var before := m.view_total("session")
	r.dummies[0].take_damage(100.0, null, Unit.DMG_TRUE)
	_check(m.view_total("session") == before, "damage from others is not counted")
	m.reset()
	_check(m.view_rows("session").is_empty() and m.view_total("session") == 0.0 and m.view_dps("session") == 0.0, "Reset meter zeroes it")

	# 4. Real casts with cheats.
	PracticeRange.no_cooldowns = true
	PracticeRange.infinite_mana = true
	PracticeRange.level = 1
	r.set_level(11)
	for k in p.ability_order:
		p.ranks[k] = maxi(1, p.ranks.get(k, 0))
		p._refresh_ability(k)
	p.global_position = still.home + Vector3(-4.0, 0, 0)
	p._last_pos = p.global_position
	var cast_count := 0
	for pass_i in 3:
		for k in p.ability_order:
			await _frames(2)
			if p.dashing or p.is_charging():
				await _seconds(0.8)
			if p.cast(k, still.global_position):
				cast_count += 1
			await _frames(2)
			if pass_i == 0:
				_check(p.cooldowns[k] == 0.0, "no cooldowns keeps %s ready" % k)
		await _seconds(1.0)
	await _seconds(2.0)
	_check(cast_count >= 4, "cast abilities on the dummies (%d casts)" % cast_count)
	_check(is_equal_approx(p.mana, p.max_mana), "infinite mana keeps mana full")
	var labels := m.view_rows("session").map(func(row): return row[0])
	var ability_rows := 0
	for label in labels:
		for k in p.ability_order:
			if label.begins_with(k + ":"):
				ability_rows += 1
	_check(ability_rows >= 1, "meter shows ability rows after real casts (%s)" % ", ".join(labels))
	var iconed := 0
	for label in labels:
		if String(label).substr(1, 2) == ": " and r.panel.meter_view._icon(label) != null:
			iconed += 1
	_check(iconed >= 1, "meter ability rows show their ability icons")
	PracticeRange.no_cooldowns = false
	PracticeRange.infinite_mana = false

	# 5. Free items. Isolate exact shop amounts from passive income.
	var passive_gold := Shop.rules().passive_gold
	Shop.rules().passive_gold = 0.0
	p.global_position = Vector3(0, 0, 12)
	p._last_pos = p.global_position
	_check(not p.can_shop(), "no shop away from the fountain normally")
	r.set_free_items(true)
	await _frames(2)
	_check(p.can_shop() and p.gold == PracticeRange.FREE_GOLD, "free items: shop anywhere, gold topped up")
	_check(p.order_buy("long_sword") or p.order_buy(Shop.all_items()[0].id), "can buy an item away from the fountain")
	await _frames(2)
	_check(p.gold == PracticeRange.FREE_GOLD, "gold refills after buying")
	r.set_gold(1234)
	r.set_free_items(false)
	await _frames(2)
	_check(p.gold == 1234 and not p.can_shop(), "free items off: gold slider amount, shop at the fountain only")
	Shop.rules().passive_gold = passive_gold
	var held := p.inventory.slots.filter(func(x): return x != null).size()
	_check(held >= 1, "holding an item before level down")

	# 6. Level.
	r.set_level(14)
	_check(p.level == 14, "level up applies at once (%d)" % p.level)
	var old_range := r
	r.set_level(5)
	await _frames(8)
	r = _range()
	_check(r == old_range and r.player == p and p.level == 5, "level down keeps the live Voyager")
	_check(p.inventory.slots.filter(func(x): return x != null).size() == held, "items kept through level down")
	_check(p.gold == 1234, "gold slider amount kept through level down")

	# 7. Bots and swap.
	var all := ChampionSelect.find_champions()
	_check(all.size() >= 50, "every Voyager is offered (%d)" % all.size())
	var ally := r.add_bot(Game.TEAM_BLUE, all[1])
	var enemy := r.add_bot(Game.TEAM_RED, all[2])
	await _frames(2)
	_check(ally.team == Game.TEAM_BLUE and enemy.team == Game.TEAM_RED, "ally and enemy bots on their teams")
	_check(get_tree().root.find_children("*", "BotAI", true, false).size() == 2, "both bots run the bot AI")
	_check(ally.level == r.player.level, "bots join at your level")
	var scout: BotAI = get_tree().root.find_children("*", "BotAI", true, false)[0]
	var start: Vector3 = scout.champ.position
	scout.champ.position = Vector3.ZERO
	scout.enemy = null
	scout.champ.inventory.add(Shop.get_item("survey_drone"))
	_check(Game.vision == null and not scout.champ.at_fountain(), "practice scout is outside its fountain without fog")
	# A script error inside the bot (the old crash: Game.vision is null on the
	# range) doesn't stop the call, so count the errors it logs.
	var errors := ScriptErrorCounter.new()
	OS.add_logger(errors)
	var scanned: bool = scout._try_item_actives(1.0)
	OS.remove_logger(errors)
	_check(errors.count == 0, "Survey Drone scan logs no script error without fog (%d: %s)" % [errors.count, errors.first])
	_check(not scanned, "Survey Drone skips its scan when the range has no fog")
	scout.champ.position = start
	await _seconds(4.0)
	_check(is_instance_valid(ally) and is_instance_valid(enemy), "bots still fine after 4 s")
	var other: ChampionData = all[all.size() - 1]
	r.swap_to(other)
	await _frames(8)
	r = _range()
	_check(r.player.data.resource_path == other.resource_path, "swap reloads with the new Voyager (%s)" % other.display_name)
	_check(r.bots.size() == 2 and r.player.level == 5, "swap keeps bots and level")
	_check(r.player.inventory.slots.filter(func(x): return x != null).size() == held, "swap keeps items")
	r.clear_bots()
	await _frames(3)
	_check(get_tree().root.find_children("*", "BotAI", true, false).is_empty(), "Remove bots clears them")
	# 7a. Pair bonds form with ally bots, come back after a reload, and go
	# when the bots are removed.
	var pair: SynergyData = null
	for sd in Synergies.load_all():
		# Lore bonds have no always-on stats; any same-team pair bond works.
		if sd.trigger not in ["rival", "squad"] and sd.champion_a != null and sd.champion_b != null:
			pair = sd
			break
	_check(pair != null, "found a pair bond to test")
	if pair != null:
		r.swap_to(pair.champion_a)
		await _frames(8)
		r = _range()
		_check(r.synergies.bonds.is_empty(), "no bond with no bots")
		var partner := r.add_bot(Game.TEAM_BLUE, pair.champion_b)
		await _frames(2)
		_check(r.synergies.bonds.size() == 1 and r.synergies.bonds[0].data == pair,
				"adding a bonded ally forms %s" % pair.display_name)
		_check(r.synergies.bonds.size() == 1 and [r.synergies.bonds[0].a, r.synergies.bonds[0].b].has(r.player) \
				and [r.synergies.bonds[0].a, r.synergies.bonds[0].b].has(partner),
				"%s links the player and the bot" % pair.display_name)
		r.restart()
		await _frames(8)
		r = _range()
		_check(r.synergies.bonds.size() == 1 and r.synergies.bonds[0].data == pair,
				"bond forms again with the carried bot after a reload")
		r.clear_bots()
		await _frames(3)
		_check(r.synergies.bonds.is_empty(), "Remove bots clears the bond")
	r.set_dummy_toughness(100.0, 2.0)
	_check(is_equal_approx(r.dummies[0].armor, 100.0) and is_equal_approx(r.dummies[0].energy_resist, 100.0) \
		and is_equal_approx(r.dummies[0].max_hp, TrainingDummy.BASE_HP * 2.0), "dummy resist and health sliders apply")
	r.set_dummy_toughness(0.0, 1.0)
	# Esc opens Settings with the Match row (Leave Match), so you can get out.
	var settings = load("res://ui/audio_settings.gd").new()
	add_child(settings)
	await _frames(1)
	settings.set_open(true)
	_check(settings._match_row.visible and settings._match_scene() == r, "Settings shows Leave Match in the range")
	settings.set_open(false)
	settings.queue_free()

	# 7b. Passives that need an enemy Voyager work on the dummies.
	r = await _swap_named(r, "Accretor")
	_check(r.player.reactor_page == ReactorPage.recommended(r.player.data.champion_class), "Swapping Voyager uses the new class recommendation")
	_check(r.player.data.display_name == "Accretor", "swapped to Accretor")
	PracticeRange.dummies_cast = true
	var hit_dummy: TrainingDummy = _dummy(r, TrainingDummy.Kind.STATIONARY)
	r.player.global_position = hit_dummy.home + Vector3(-6.0, 0, 0)
	r.player._last_pos = r.player.global_position
	r.player.move_target = null
	var got_debris := false
	for i in 40:
		await _seconds(0.25)
		if not Pickup.owned_by(r.player, ["debris"]).is_empty() or r.player.passive_stacks > 0:
			got_debris = true
			break
	_check(got_debris, "dummies' Training Bolts knock Accretor's debris loose")
	PracticeRange.dummies_cast = false
	r.player.global_position = PracticeRange.PLAYER_HOME
	r.player._last_pos = r.player.global_position
	await _seconds(0.5)

	r = await _swap_named(r, "Null")
	var nk: String = r.player.ability_order[0]
	r.player.ranks[nk] = 1
	r.player._refresh_ability(nk)
	r.player.cooldowns[nk] = 20.0
	var victim: TrainingDummy = _dummy(r, TrainingDummy.Kind.STATIONARY)
	victim.take_damage(999999.0, r.player, Unit.DMG_TRUE)
	_check(victim.alive and r.player.cooldowns[nk] < 20.0, "a lethal hit on a dummy counts as a takedown (Null's refund: %.1f)" % r.player.cooldowns[nk])

	r = await _swap_named(r, "Flashpoint")
	victim = _dummy(r, TrainingDummy.Kind.STATIONARY)
	r.player.global_position = victim.global_position + Vector3(-5, 0, 0)
	for fk in ["Q", "W"]:
		r.player.ranks[fk] = 1
		r.player._refresh_ability(fk)
	r.player.cast("Q", victim.global_position)
	await get_tree().create_timer(1.0).timeout
	r.player.cast("W", victim.global_position)
	await get_tree().create_timer(0.5).timeout
	r.meter.reset()
	await get_tree().create_timer(1.0).timeout
	_check(_row(r.meter, PracticeLog.OTHER).get("damage", 0.0) > 0.0,
		"Flashpoint's burning scorch mark burns a dummy (%s)" % ", ".join(r.meter.view_rows("session").map(func(row): return row[0])))

	r = await _swap_named(r, "Albedo")
	var shooter: TrainingDummy = _dummy(r, TrainingDummy.Kind.FIGHTER)
	shooter.take_damage(10.0, null, Unit.DMG_TRUE)
	var full: float = shooter.max_hp
	shooter.hp = full
	AbilityRunner.hit(shooter, r.player, 200.0, shooter.abilities[TrainingDummy.BOLT.key])
	await _frames(3)
	_check(shooter.hp < full, "Albedo reflects a dummy's Training Bolt (%d -> %d)" % [full, shooter.hp])

	# 8. Menu, key, patch notes.
	_check(InputMap.has_action("practice_panel"), "practice panel key registered")
	r.leave_match()
	var deadline := Time.get_ticks_msec() + 5000
	while not get_tree().current_scene is MainMenu and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var menu := get_tree().current_scene as MainMenu
	_check(menu != null and Game.units.is_empty(), "Leaving practice returns to the menu and unregisters its units")
	if menu == null:
		return
	var found := false
	for b in menu.find_children("*", "Button", true, false):
		if b.text == "Practice Range":
			found = true
	_check(found, "main menu has a Practice Range button")
	var notes := FileAccess.get_file_as_string("res://data/patch_notes_beta.json")
	_check(notes.contains("Practice Range"), "BETA patch notes mention the Practice Range")



## Counts script errors logged while it is installed (OS.add_logger).
class ScriptErrorCounter extends Logger:
	var count := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1
			if first == "":
				first = "%s (%s:%d %s)" % [rationale if rationale != "" else code, file, line, function]
