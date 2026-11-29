class_name TopBar
extends Control
## Strip at the top center: the match clock between each team's kill count,
## with a tower pip for every tower each team still has and, between the pips,
## which team leads in gold and by how much (the Tab scoreboard's totals).
## Read-only.

const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
## Wide enough that the gold lead fits between eight tower pips a side.
const BAR_SIZE := Vector2(360, 58)

## Most towers each team has had, so destroyed ones still show as hollow pips.
var _tower_peak := [0, 0]


func _ready() -> void:
	custom_minimum_size = BAR_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var box := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.55), 1, 12)
	box.corner_radius_top_left = 0
	box.corner_radius_top_right = 0
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var kills := [0, 0]
	var towers := [0, 0]
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			kills[u.team] += u.kills
		elif u is Tower and not u.is_recaptured:
			towers[u.team] += 1
	# Destroyed towers are freed, so remember the most each team has had.
	for team in [0, 1]:
		_tower_peak[team] = maxi(_tower_peak[team], towers[team])

	var t := int(Game.match_time)
	var clock := "%02d:%02d" % [floori(t / 60.0), t % 60]
	var cx := size.x / 2.0
	_outlined(font, Vector2(cx - 60, 30), clock, 24, Color(1, 1, 1), 120, HORIZONTAL_ALIGNMENT_CENTER)
	_outlined(font, Vector2(14, 32), str(kills[0]), 28, COL_BLUE.lightened(0.2), 70, HORIZONTAL_ALIGNMENT_LEFT)
	_outlined(font, Vector2(size.x - 84, 32), str(kills[1]), 28, COL_RED.lightened(0.2), 70, HORIZONTAL_ALIGNMENT_RIGHT)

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
	_draw_gold_lead(font, cx)
	# Your team's pool (the enemy's stays hidden) lives on the team buffs panel.
	# Online the client has no team systems and no buffs panel, so show it just
	# under the bar instead.
	var me = Game.player
	if Game.pool != null and Game.team_systems == null and me != null and is_instance_valid(me):
		var pool_text := "team pool %s g" % Scoreboard.fmt_gold(Game.pool.available(me.team))
		_outlined(font, Vector2(cx - 80, size.y + 16), pool_text, 12, Scoreboard.COL_GOLD, 160, HORIZONTAL_ALIGNMENT_CENTER)


## "+1.2k gold" in the leading team's color, with an arrow toward their side,
## or "gold even" when the totals are close.
func _draw_gold_lead(font: Font, cx: float) -> void:
	var lead := Scoreboard.team_gold(Game.TEAM_BLUE) - Scoreboard.team_gold(Game.TEAM_RED)
	if absi(lead) < Scoreboard.EVEN_GOLD:
		_outlined(font, Vector2(cx - 60, 51), "gold even", 12, Color(0.75, 0.77, 0.82), 120, HORIZONTAL_ALIGNMENT_CENTER)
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


func _outlined(font: Font, pos: Vector2, s: String, fs: int, col: Color, w: float, align: HorizontalAlignment) -> void:
	draw_string_outline(font, pos, s, align, w, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, align, w, fs, col)
