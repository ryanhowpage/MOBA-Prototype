class_name FirstMatchResults
extends HBoxContainer
## The results screen's body after matches 1 to 3 of a new player's plan
## (core/first_matches.gd): three numbers to beat next time, and what the next
## match adds. PostGameScreen puts it where its table goes; "Show The Full
## Table" swaps the two.

signal table_pressed

const SIDE := 26.0


## `row` is the player's MatchStats row and `next` the match that comes up.
static func make(row: Dictionary, next: int) -> FirstMatchResults:
	var out := FirstMatchResults.new()
	out.name = "FirstMatchResults"
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_constant_override("separation", 40)
	var left := _column("How You Did", "Three numbers to beat next time.")
	out.add_child(left)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", DarkRelay.SP_3)
	left.add_child(stats)
	for s: Array in [["Last Hits", int(row.get("cs", 0)) + int(row.get("monsters", 0)), "Each one is gold"],
			["Takedowns", int(row.get("kills", 0)) + int(row.get("assists", 0)), "Kills and assists"],
			["Deaths", int(row.get("deaths", 0)), "Fewer is better"]]:
		stats.add_child(_stat(s[0], s[1], s[2]))
	var table := Button.new()
	table.name = "FullTable"
	table.text = "Show The Full Table"
	table.focus_mode = Control.FOCUS_NONE
	table.custom_minimum_size = Vector2(190, DarkRelay.H_MD)
	table.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	table.pressed.connect(func() -> void: out.table_pressed.emit())
	left.add_child(table)
	var right := _column("New In Your Next Match", "Match %d Of %d. You can turn this off any time in Settings." % [next, FirstMatches.LAST])
	out.add_child(right)
	for item: Array in FirstMatches.NEWS[next]:
		right.add_child(_news(item[0] % ChampionSelect.find_champions().size() if "%d" in item[0] else item[0], item[1]))
	return out


static func _column(title: String, line: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.0
	v.add_theme_constant_override("separation", DarkRelay.SP_3)
	v.add_child(DarkRelay.title_label(title, DarkRelay.FS_TITLE))
	v.add_child(DarkRelay.label(line, 14, DarkRelay.TEXT_2))
	return v


static func _box(edge: Color, pad: float) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := DarkRelay.panel_style(edge, 1, DarkRelay.R_PANEL)
	style.bg_color = DarkRelay.INSET
	style.set_content_margin_all(pad)
	box.add_theme_stylebox_override("panel", style)
	return box


static func _stat(title: String, value: int, note: String) -> PanelContainer:
	var box := _box(DarkRelay.HULL_EDGE, 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	v.add_child(DarkRelay.label(title, DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	v.add_child(DarkRelay.title_label(str(value), 40))
	v.add_child(DarkRelay.label(note, DarkRelay.FS_MICRO, DarkRelay.TEXT_3))
	return box


static func _news(title: String, text: String) -> PanelContainer:
	var box := _box(Color(DarkRelay.UI_LINE, 0.45), DarkRelay.SP_3)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	v.add_child(DarkRelay.title_label(title, DarkRelay.FS_SUB - 1))
	var body := DarkRelay.label(text, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(body)
	return box
