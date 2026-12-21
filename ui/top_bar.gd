class_name TopBar
extends Control
## Strip at the top center: the match clock between each team's kill count,
## with a tower pip for every tower each team still has and, between the pips,
## which team leads in gold and by how much (the Tab scoreboard's totals).
## Read-only. With three teams (3v3v3) the clock and the gold lead sit on top
## and the teams share the row below it, blue, green and red, in the order
## their bases sit on the map. When the teams carry tournament names
## (Game.team_labels), each name hangs in a small tab under its side.

const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
## Wide enough that the gold lead fits between eight tower pips a side.
const BAR_SIZE := Vector2(360, 58)
const BAR_SIZE_3 := Vector2(420, 76)

## Most towers each team has had, so destroyed ones still show as hollow pips.
var _tower_peak := [0, 0, 0]


## The bar's size for the teams in play.
static func bar_size() -> Vector2:
	return BAR_SIZE_3 if Game.team_count > 2 else BAR_SIZE


var _panel: StyleBoxFlat


func _ready() -> void:
	_panel = DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	_panel.corner_radius_top_left = 0
	_panel.corner_radius_top_right = 0
	custom_minimum_size = bar_size()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _clock_text() -> String:
	if is_instance_valid(Game.practice):
		return Game.practice.clock_text()
	var t := int(Game.match_time)
	return "%02d:%02d" % [floori(t / 60.0), t % 60]


func _draw() -> void:
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var kills := [0, 0, 0]
	var towers := [0, 0, 0]
	var gold := [0, 0, 0]
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			kills[u.team] += u.kills
			gold[u.team] += Scoreboard.net_worth(u)
		elif u is Tower and not u.is_recaptured:
			towers[u.team] += 1
	# Destroyed towers are freed, so remember the most each team has had.
	for team in Game.teams():
		_tower_peak[team] = maxi(_tower_peak[team], towers[team])
	_draw_team_names(font)
	if Game.team_count > 2:
		_draw_three(font, kills, towers, gold)
		return

	var clock := _clock_text()
	var cx := size.x / 2.0
	# Clock and kill counts in the display font (design system: glance numbers).
	var dfont := DarkRelay.display_font(true)
	_outlined(dfont, Vector2(cx - 60, 30), clock, 26, Color(1, 1, 1), 120, HORIZONTAL_ALIGNMENT_CENTER)
	_outlined(dfont, Vector2(14, 33), str(kills[0]), 30, COL_BLUE.lightened(0.2), 70, HORIZONTAL_ALIGNMENT_LEFT)
	_outlined(dfont, Vector2(size.x - 84, 33), str(kills[1]), 30, COL_RED.lightened(0.2), 70, HORIZONTAL_ALIGNMENT_RIGHT)

	# Tower pips: filled while standing, hollow once destroyed. Smaller when
	# there are many (the 5v5 map has 11 per team).
	var many: bool = _tower_peak[0] > 8 or _tower_peak[1] > 8
	var step := 9.0 if many else 14.0
	var pip := 7.0 if many else 10.0
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var col := COL_BLUE if team == Game.TEAM_BLUE else COL_RED
		for i in _tower_peak[team]:
			var x: float = 16 + i * step if team == Game.TEAM_BLUE else size.x - 16 - pip - i * step
			var r := Rect2(x, 40 + (10 - pip) * 0.5, pip, pip)
			if i < towers[team]:
				draw_rect(r, col)
			draw_rect(r, col, false, 1.0)
	_draw_gold_lead(font, cx, gold)


## "+1.2k gold" in the leading team's color, with an arrow toward their side,
## or "gold even" when the totals are close.
func _draw_gold_lead(font: Font, cx: float, gold: Array) -> void:
	var lead := int(gold[Game.TEAM_BLUE]) - int(gold[Game.TEAM_RED])
	if absi(lead) < Scoreboard.EVEN_GOLD:
		_outlined(font, Vector2(cx - 60, 51), "gold even", 12, DarkRelay.TEXT_2, 120, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var blue_leads := lead > 0
	var col := (COL_BLUE if blue_leads else COL_RED).lightened(0.3)
	var text := "+%s gold" % Scoreboard.fmt_gold(absi(lead))
	_outlined(font, Vector2(cx - 60, 51), text, 12, col, 120, HORIZONTAL_ALIGNMENT_CENTER)
	var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2.0
	var ax := cx - half - 8.0 if blue_leads else cx + half + 8.0
	var d := -1.0 if blue_leads else 1.0
	var tri := PackedVector2Array([Vector2(ax + d * 5, 47), Vector2(ax - d * 2, 42), Vector2(ax - d * 2, 52)])
	draw_colored_polygon(tri, Color(0, 0, 0))
	draw_colored_polygon(PackedVector2Array([tri[0] - Vector2(d, 0), tri[1] + Vector2(0, 1.5), tri[2] - Vector2(0, 1.5)]), col)


## 3v3v3 layout: clock and the gold lead ("Green +1.2k gold", over the
## next-richest team) on the top row, then one column per team with its kill
## count and tower pips: blue left, green middle, red right.
func _draw_three(font: Font, kills: Array, towers: Array, gold: Array) -> void:
	var clock := _clock_text()
	var cx := size.x / 2.0
	_outlined(DarkRelay.display_font(true), Vector2(cx - 60, 24), clock, 22, Color(1, 1, 1), 120, HORIZONTAL_ALIGNMENT_CENTER)
	var lead := Scoreboard.gold_leader(gold)
	if lead[0] < 0:
		_outlined(font, Vector2(14, 22), "gold even", 12, Color(0.75, 0.77, 0.82), 140, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var text := "%s +%s gold" % [Game.team_name(lead[0]), Scoreboard.fmt_gold(lead[1])]
		_outlined(font, Vector2(14, 22), text, 12, Game.team_color(lead[0]).lightened(0.3), 140, HORIZONTAL_ALIGNMENT_LEFT)
	var me = Game.player
	var col_w := size.x / 3.0
	var step := 13.0
	var pip := 9.0
	for slot in 3:
		var team: int = [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED][slot]
		var col := Game.team_color(team)
		var x0 := col_w * slot
		var mid := x0 + col_w / 2.0
		_outlined(font, Vector2(x0, 52), str(kills[team]), 22, col.lightened(0.2), col_w, HORIZONTAL_ALIGNMENT_CENTER)
		var n: int = _tower_peak[team]
		var left := mid - (n * step - (step - pip)) / 2.0
		for i in n:
			var r := Rect2(left + i * step, 60, pip, pip)
			if i < towers[team]:
				draw_rect(r, col)
			draw_rect(r, col, false, 1.0)
		if me != null and is_instance_valid(me) and me.team == team:
			draw_line(Vector2(x0 + 12, 34), Vector2(x0 + col_w - 12, 34), Color(col, 0.7), 2.0)


## Tournament team names in tabs under the bar, under each team's side (or
## column with three teams). Nothing when every team has its default name.
func _draw_team_names(font: Font) -> void:
	var named := false
	for team in Game.teams():
		if Game.team_name(team) != Game.TEAM_NAMES[team]:
			named = true
	if not named:
		return
	var three := Game.team_count > 2
	var order: Array = [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED] if three else [Game.TEAM_BLUE, Game.TEAM_RED]
	var tab_w := size.x / 3.0 - 6.0 if three else size.x / 2.0 - 10.0
	for slot in order.size():
		var team: int = order[slot]
		var col := Game.team_color(team)
		var x: float
		if three:
			x = size.x / 3.0 * slot + 3.0
		else:
			x = 0.0 if slot == 0 else size.x - tab_w
		var r := Rect2(x, size.y + 2.0, tab_w, 22.0)
		var sb := DarkRelay.panel_style(Color(col, 0.6), 1, 8)
		sb.corner_radius_top_left = 0
		sb.corner_radius_top_right = 0
		draw_style_box(sb, r)
		var align := HORIZONTAL_ALIGNMENT_CENTER if three else (HORIZONTAL_ALIGNMENT_LEFT if slot == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		var label_text := Game.team_name(team)
		var fs := 13
		while fs > 9 and font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > tab_w - 16.0:
			fs -= 1
		_outlined(font, Vector2(x + 8.0, size.y + 18.0), label_text, fs, col.lightened(0.35), tab_w - 16.0, align)


func _outlined(font: Font, pos: Vector2, s: String, fs: int, col: Color, w: float, align: HorizontalAlignment) -> void:
	draw_string_outline(font, pos, s, align, w, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, align, w, fs, col)
