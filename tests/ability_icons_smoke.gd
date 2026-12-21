extends Node
## Headless check that every ability and utility spell has an icon and the UI
## shows it. Run from the project folder:
##   godot --headless --path . res://tests/ability_icons_smoke.tscn
## 1. Every champion's passive, Q, W, E and R, and every utility spell, has a
##    square icon (AbilityIcons).
## 2. The Champions browser shows the icon of the ability on show, on its key
##    buttons and on each overview line; the champion select hover card shows
##    one icon per ability.
## 3. In a match, the HUD's ability bar and spell boxes have icons, and an
##    ability's tooltip shows its icon.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _square(t: Texture2D) -> bool:
	return t != null and t.get_width() == t.get_height() and t.get_width() >= 64


func _run() -> void:
	# 1. Data.
	var champs: Array = ChampionSelect.find_champions()
	_check(champs.size() >= 23, "found %d Voyagers" % champs.size())
	var missing := PackedStringArray()
	var count := 0
	for d: ChampionData in champs:
		var entries: Array = d.abilities.duplicate()
		if d.passive != null:
			entries.push_front(d.passive)
		for e in entries:
			count += 1
			if not _square(AbilityIcons.champion(d, e)):
				missing.append("%s %s" % [d.display_name, e.display_name])
	_check(missing.is_empty(), "all %d Voyager abilities have square icons%s" % [count, "" if missing.is_empty() else " (missing: %s)" % ", ".join(missing)])
	var spells: Array = Spells.all()
	var no_spell := PackedStringArray()
	for s: SpellData in spells:
		if not _square(AbilityIcons.spell(s)):
			no_spell.append(s.display_name)
	_check(spells.size() >= 10 and no_spell.is_empty(), "all %d utility spells have square icons%s" % [spells.size(), "" if no_spell.is_empty() else " (missing: %s)" % ", ".join(no_spell)])

	# 2. Champions browser and hover card.
	var br := ChampionBrowser.new()
	add_child(br)
	await _frames(2)
	br.select(0)
	await _frames(2)
	var d0: ChampionData = br.champion()
	var shown = br.shown_entry()
	_check(br._ability_icon.visible and br._ability_icon.texture == AbilityIcons.champion(d0, shown), "browser shows %s's %s icon" % [d0.display_name, shown.display_name])
	var with_icon := 0
	for b in br._keys.get_children():
		if b is Button and b.icon != null:
			with_icon += 1
	_check(with_icon == br._keys.get_child_count() and with_icon >= 5, "browser key buttons show icons (%d)" % with_icon)
	var lines_ok := 0
	for line in br._overview.get_children():
		if line.find_children("*", "TextureRect", false, false).size() == 1:
			lines_ok += 1
	_check(lines_ok == br._overview.get_child_count() and lines_ok >= 5, "browser overview lines show icons (%d)" % lines_ok)
	br.queue_free()

	var card := ChampionHoverCard.new()
	add_child(card)
	card.show_for(champs[1], Rect2(10, 10, 50, 50))
	await _frames(2)
	_check(card._keys.find_children("*", "TextureRect", true, false).size() == card._entries().size(), "hover card shows one icon per ability for %s" % champs[1].display_name)
	card.queue_free()

	# 3. HUD.
	Game.picked_champion = champs[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	# main.tscn loads the match asynchronously: wait for the player, then a few draws.
	for i in 600:
		if Game.player != null:
			break
		await _frames(1)
	await _frames(5)
	var p = Game.player
	var panel: ChampionPanel = null
	for n in get_tree().root.find_children("*", "ChampionPanel", true, false):
		panel = n
	_check(panel != null and panel.champ == p, "HUD Voyager panel follows the player")
	if panel != null:
		for key in p.ability_order:
			_check(AbilityIcons.champion(p.data, p.abilities[key]) != null, "ability bar has an icon for %s" % key)
		for s in p.spells:
			_check(AbilityIcons.spell(s) != null, "spell box has an icon for %s" % (s.display_name if s != null else "?"))
		var tip := panel._get_tooltip(panel._ability_rect(0).get_center())
		_check(tip != "" and panel._tip_icon == AbilityIcons.champion(p.data, p.abilities[p.ability_order[0]]), "Q tooltip picks Q's icon")
		var custom = panel._make_custom_tooltip(tip)
		_check(custom is Control and (custom as Control).find_children("*", "TextureRect", true, false).size() == 1, "Q tooltip shows the icon beside the text")
		if custom is Node:
			custom.free()
		panel._get_tooltip(Vector2(52, 52))
		_check(panel._tip_icon == null and panel._make_custom_tooltip("x") == null, "level badge keeps the plain tooltip")
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
