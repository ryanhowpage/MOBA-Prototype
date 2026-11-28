class_name TopBar
extends Control
## Strip at the top centre: the match clock between each team's kill count,
## with a tower pip for every tower each team still has. Read-only.

const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const BAR_SIZE := Vector2(300, 58)

## Most towers each team has had, so destroyed ones still show as hollow pips.
var _tower_peak := [0, 0]


func _ready() -> void:
	custom_minimum_size = BAR_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.07, 0.1, 0.85)
	box.border_color = Color(0.4, 0.42, 0.5, 0.6)
	box.set_border_width_all(1)
	box.corner_radius_bottom_left = 10
	box.corner_radius_bottom_right = 10
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var kills := [0, 0]
	var towers := [0, 0]
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			kills[u.team] += u.kills
		elif u is Tower:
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

	# Tower pips: filled while standing, hollow once destroyed.
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var col := COL_BLUE if team == Game.TEAM_BLUE else COL_RED
		for i in _tower_peak[team]:
			var x: float = 16 + i * 14 if team == Game.TEAM_BLUE else size.x - 26 - i * 14
			var r := Rect2(x, 40, 10, 10)
			if i < towers[team]:
				draw_rect(r, col)
			draw_rect(r, col, false, 1.0)
	_outlined(font, Vector2(cx - 60, 50), "towers", 11, Color(0.7, 0.72, 0.78), 120, HORIZONTAL_ALIGNMENT_CENTER)


func _outlined(font: Font, pos: Vector2, s: String, fs: int, col: Color, w: float, align: HorizontalAlignment) -> void:
	draw_string_outline(font, pos, s, align, w, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, align, w, fs, col)
