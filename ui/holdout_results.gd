class_name HoldoutResults
extends Control
## The end of a Holdout match, over the map it was played on: how many waves
## were held, which one broke through, what the team did, and the map or the
## difficulty this match opened.

## The HoldoutMatch.
var match_scene = null
var won := false


static func short(n: float) -> String:
	return "%.1fk" % (n / 1000.0) if n >= 1000.0 and n < 10000.0 else "%dk" % roundi(n / 1000.0) if n >= 10000.0 else str(roundi(n))


func _ready() -> void:
	name = "HoldoutResults"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = DarkRelay.ui_theme()
	var shade := ColorRect.new()
	shade.color = Color(DarkRelay.VOID, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var d: HoldoutDirector = match_scene.director
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wide := get_viewport_rect().size.x
	for side in ["left", "right"]:
		col.set("offset_" + side, (1.0 if side == "left" else -1.0) * roundf(wide * 0.035))
	col.offset_top = 32
	col.offset_bottom = -28
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 30)
	col.add_child(top)
	top.add_child(_head(d))
	if not match_scene.opened.is_empty():
		top.add_child(_opened())
	col.add_child(_waves(d))
	col.add_child(_numbers(d))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(_team(d))
	col.add_child(_buttons())


func _head(d: HoldoutDirector) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.add_child(DarkRelay.label("Holdout, %s, %s, %s" % [d.map.display_name, "Hard" if d.hard else "Normal", HoldoutHud.clock(floorf(Game.match_time))], 16, DarkRelay.TEXT_2))
	box.add_child(DarkRelay.title_label("Held All %d Waves" % d.wave_count() if won else "Held %d Wave%s" % [d.cleared, "" if d.cleared == 1 else "s"], 64))
	var before: int = match_scene.best_before
	var line := "Your Best: Wave %d" % before
	if d.cleared > before:
		line = "New Best, %d More Than Before" % (d.cleared - before) if before > 0 else "Your First Best On This Map"
	box.add_child(DarkRelay.title_label(line, 20, DarkRelay.GOLD if d.cleared > before else DarkRelay.TEXT_2))
	return box


func _opened() -> Control:
	var box := PanelContainer.new()
	box.name = "Opened"
	box.add_theme_stylebox_override("panel", DarkRelay.window_style())
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	box.add_child(pad)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	pad.add_child(line)
	var m: HoldoutMapData = match_scene.opened.get("map")
	if m != null:
		var pic := TextureRect.new()
		pic.texture = m.picture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(180, 120)
		line.add_child(pic)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 250
	words.add_theme_constant_override("separation", 4)
	line.add_child(words)
	if m != null:
		words.add_child(DarkRelay.label("New Map Unlocked", 15, DarkRelay.GOLD))
		words.add_child(DarkRelay.title_label(m.display_name, 28))
		var text := DarkRelay.label(m.gimmick_text if m.built() else "This map isn't in the game yet. It will be open for you when it arrives.", 14, DarkRelay.TEXT_2)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(text)
	if match_scene.opened.get("hard", false):
		words.add_child(DarkRelay.title_label("Hard Unlocked", 22, DarkRelay.GOLD))
		words.add_child(DarkRelay.label("On %s" % match_scene.director.map.display_name, 14, DarkRelay.TEXT_2))
	return box


## One block per wave: held, the one that broke through, and the rest. Boss
## waves stand taller.
func _waves(d: HoldoutDirector) -> Control:
	var row := HBoxContainer.new()
	row.name = "Waves"
	row.add_theme_constant_override("separation", 7)
	for w in range(1, d.wave_count() + 1):
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(0, 52)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_END
		row.add_child(col)
		var block := ColorRect.new()
		block.custom_minimum_size.y = 32.0 if d.rules.boss(w) != "" else 19.0
		block.color = Game.team_color(Game.TEAM_BLUE) if w <= d.cleared else DarkRelay.BAD if w == d.wave and not won else Color(DarkRelay.STEEL, 0.5)
		col.add_child(block)
		var n := DarkRelay.label(str(w), 12, DarkRelay.TEXT_2)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(n)
	return row


func _numbers(d: HoldoutDirector) -> Control:
	var grid := HBoxContainer.new()
	grid.name = "Numbers"
	grid.add_theme_constant_override("separation", 12)
	var mine := 0.0
	if is_instance_valid(Game.player) and Game.player.stats != null:
		mine = Game.player.stats.damage_total
	for pair in [["Enemies Destroyed", str(d.destroyed)], ["Bosses Beaten", "%d Of %d" % [d.boss_kills, d.rules.bosses.size()]],
			["Reactor Captures", "%d Of %d" % [d.captures, d.rules.reactor_waves.size()]], ["Your Damage", short(mine)]]:
		var box := PanelContainer.new()
		var well := DarkRelay.inset_style()
		well.content_margin_left = 18
		box.add_theme_stylebox_override("panel", well)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
		var col := VBoxContainer.new()
		box.add_child(col)
		col.add_child(DarkRelay.label(pair[0], 15, DarkRelay.TEXT_2))
		col.add_child(DarkRelay.title_label(pair[1], 30, DarkRelay.GOLD))
	return grid


func _team(d: HoldoutDirector) -> Control:
	var row := HBoxContainer.new()
	row.name = "Team"
	row.add_theme_constant_override("separation", 12)
	for c in d.team():
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", DarkRelay.card_style(DarkRelay.UI_LINE if c == Game.player else DarkRelay.LAMP, 12))
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		box.add_child(line)
		var pic := TextureRect.new()
		pic.texture = AbilityIcons.portrait(c.data)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(56, 56)
		line.add_child(pic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		line.add_child(col)
		col.add_child(DarkRelay.title_label(c.data.display_name, 18))
		var revives: int = d.revived_by.get(c, 0)
		col.add_child(DarkRelay.label("%s Damage" % short(c.stats.damage_total if c.stats != null else 0.0), 13, DarkRelay.TEXT_2))
		col.add_child(DarkRelay.label("%d Revive%s" % [revives, "" if revives == 1 else "s"], 13, DarkRelay.TEXT_2))
	return row


func _buttons() -> Control:
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	var next: HoldoutMapData = match_scene.opened.get("map")
	if next != null and next.built():
		_button(row, "Play %s" % next.display_name, func() -> void:
			HoldoutMatch.open(match_scene, next.id, false, Game.picked_team_size, func(_why: String) -> void: pass))
	DarkRelay.make_primary(_button(row, "Play Again" if won else "Try Again", match_scene.play_again))
	_button(row, "Change Voyager", match_scene.change_voyager)
	_button(row, "Main Menu", match_scene.leave_match)
	return row


func _button(row: Container, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(210, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	row.add_child(b)
	return b
