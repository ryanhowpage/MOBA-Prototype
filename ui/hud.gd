class_name Hud
extends CanvasLayer
## On-screen info: your stats, ability cooldowns, the match clock, the
## recall bar, the end-of-match banner and a controls reminder.

var champ = null
var enemy = null

var _stats: Label
var _abilities: Label
var _clock: Label
var _banner: Label
var _recall: ProgressBar
var _help: Label


func _ready() -> void:
	_stats = _label(Vector2(16, 12), 18)

	_clock = _label(Vector2.ZERO, 22)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_clock, 0.5, 0.0, 0.5, 0.0, -120, 12, 120, 42)

	_abilities = _label(Vector2.ZERO, 20)
	_abilities.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_abilities, 0.5, 1.0, 0.5, 1.0, -500, -70, 500, -20)

	_recall = ProgressBar.new()
	_recall.max_value = Champion.RECALL_TIME
	_recall.show_percentage = false
	_recall.visible = false
	add_child(_recall)
	_anchor(_recall, 0.5, 1.0, 0.5, 1.0, -150, -110, 150, -92)

	_banner = _label(Vector2.ZERO, 64)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_banner, 0.5, 0.5, 0.5, 0.5, -400, -120, 400, 60)
	_banner.visible = false

	_help = _label(Vector2.ZERO, 14)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor(_help, 1.0, 1.0, 1.0, 1.0, -560, -192, -16, -90)
	_help.modulate = Color(1, 1, 1, 0.75)
	_help.text = "Right-click: move / attack   A + left-click: attack-move   S: stop\nQ W E: abilities at cursor   B: recall   C: attack range\nSpace: centre camera   Y: lock/unlock camera   Wheel: zoom\nH: last-hit helper (practice aid, off by default)\nP at fountain: buy next item   Shift+P: sell last   Ctrl+P: undo (temporary)"

	Game.match_ended.connect(_on_match_ended)


func _anchor(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = o_r
	c.offset_bottom = ob


func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _process(_delta: float) -> void:
	var t := int(Game.match_time)
	_clock.text = "%02d:%02d" % [floori(t / 60.0), t % 60]
	if champ == null or not is_instance_valid(champ):
		return

	var lines := PackedStringArray()
	lines.append("%s  (%s)   Level %d   XP %d / %d" % [champ.unit_name, champ.data.champion_class, champ.level, int(champ.xp), int(champ.xp_to_next())])
	lines.append("HP %d / %d     Mana %d / %d" % [int(champ.hp), int(champ.max_hp), int(champ.mana), int(champ.max_mana)])
	lines.append("AD %d   AP %d   Armor %d   Attack speed %.2f" % [int(champ.attack_damage), int(champ.ability_power), int(champ.armor), champ.attack_speed])
	lines.append("Gold %d     CS %d     K/D %d / %d" % [champ.gold, champ.cs, champ.kills, champ.deaths])
	lines.append(_items_line())  # Temporary until the ui agent's inventory display.
	if enemy != null and is_instance_valid(enemy):
		lines.append("")
		lines.append("Opponent: %s  Lv %d   CS %d   Gold %d" % [enemy.unit_name, enemy.level, enemy.cs, enemy.gold])
	if not champ.alive:
		lines.append("")
		lines.append("Respawning in %.0f" % ceilf(champ.respawn_left))
	_stats.text = "\n".join(lines)

	var parts := PackedStringArray()
	for k in champ.ability_order:
		var a: AbilityData = champ.abilities[k]
		var left: float = champ.cooldowns[k]
		var state: String
		if left > 0.0:
			state = "%.1fs" % left
		elif champ.mana < a.mana_cost:
			state = "no mana"
		else:
			state = "ready"
		parts.append("[%s] %s  %s" % [k, a.display_name, state])
	_abilities.text = "      ".join(parts)

	_recall.visible = champ.is_recalling()
	if _recall.visible:
		_recall.value = Champion.RECALL_TIME - champ.recall_left


## Temporary one-line item list until the ui agent builds the inventory display.
func _items_line() -> String:
	var inv: Inventory = champ.inventory
	var names := PackedStringArray()
	for it in inv.items():
		names.append(it.display_name)
	var line := "Items: " + (", ".join(names) if names.size() > 0 else "none")
	if inv.find_effect("utility_quest") != null:
		line += "   (quest %d / %d gold)" % [int(inv.quest_gold), int(inv.find_effect("utility_quest").param("gold_to_upgrade", 500.0))]
	return line


func _on_match_ended(winner_team: int) -> void:
	_banner.visible = true
	var won: bool = champ != null and winner_team == champ.team
	_banner.text = ("Victory" if won else "Defeat") + "\nPress R to play again"
	_banner.modulate = Color(0.6, 0.85, 1.0) if won else Color(1.0, 0.55, 0.5)
