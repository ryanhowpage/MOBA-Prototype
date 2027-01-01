class_name BanRow
extends Control
## The bans in the middle of Voyager select: a gray, crossed-out headshot for
## each, edged in the team's color. A ban still to come is an empty box, and one
## you may not see yet is a question mark.

const CUT := Vector4(5, 5, 5, 5)

var small := false
var _teams: Array = []
var _boxes: Array[Box] = []
var _word := DarkRelay.label("Bans", 15, DarkRelay.TEXT_2)


class Box extends Control:
	var art := CardArt.new()
	var color := Color.WHITE
	var used := false
	var secret := false

	func _init() -> void:
		art.corners = BanRow.CUT
		art.look = CardArt.BANNED
		art.focus = Vector2(0.5, 0.2)
		art.show_behind_parent = true
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(art)

	func _draw() -> void:
		if not used:
			draw_colored_polygon(CardArt.outline(Rect2(Vector2.ZERO, size), BanRow.CUT), Color("0C1220"))
		if used and not secret:
			draw_line(Vector2(2, size.y - 2.0), Vector2(size.x - 2.0, 2), color, 3.0, true)
		if secret:
			draw_string(DarkRelay.display_font(true), Vector2(0, size.y * 0.5 + 8.0), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, DarkRelay.TEXT_3)
		var points := CardArt.outline(Rect2(Vector2.ONE, size - Vector2(2, 2)), BanRow.CUT)
		points.append(points[0])
		draw_polyline(points, color, 2.0, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_word)


## `teams` is one row for each team, left to right: {"team": int, "bans":
## Array of ChampionData, "?" (hidden) or null (not used), "now": bool}.
func show_bans(teams: Array) -> void:
	if teams == _teams:
		return
	_teams = teams.duplicate(true)
	for box in _boxes:
		remove_child(box)
		box.queue_free()
	_boxes.clear()
	for row: Dictionary in teams:
		for ban in row.bans:
			var box := Box.new()
			box.color = VoyagerSelectLayout.team_color(row.team)
			box.used = ban != null
			box.secret = ban is String
			box.art.visible = ban is ChampionData
			var side := Game.team_name(row.team)
			if ban is ChampionData:
				box.art.picture = AbilityIcons.broadcast_portrait(ban)
				box.tooltip_text = "%s banned %s" % [side, ban.display_name]
			else:
				box.tooltip_text = "%s: hidden until the bans end" % side if box.secret else "%s: ban not used yet" % side
			add_child(box)
			_boxes.append(box)
	arrange()


## How many boxes are shown, for tests.
func count() -> int:
	return _boxes.size()


func arrange() -> void:
	var most := 0
	for row: Dictionary in _teams:
		most = maxi(most, row.bans.size())
	var many := most > 3
	var side := (31.0 if small else 39.0) if many else (38.0 if small else 46.0)
	var gap := (3.0 if small else 4.0) if many else 5.0
	var apart := (8.0 if small else 12.0) if many else 16.0
	_word.visible = _teams.size() == 2 and not many and most > 0
	_word.add_theme_font_size_override("font_size", 14 if small else 15)
	_word.add_theme_font_override("font", DarkRelay.ui_font(600))
	var x := 0.0
	var at := 0
	for t in _teams.size():
		if t == 1 and _word.visible:
			_word.size = _word.get_combined_minimum_size()
			_word.position = Vector2(x, (side - _word.size.y) * 0.5)
			x += _word.size.x + apart
		for i in _teams[t].bans.size():
			_boxes[at].position = Vector2(x, 0)
			_boxes[at].size = Vector2(side, side)
			_boxes[at].queue_redraw()
			at += 1
			x += side + gap
		x += apart - gap
	custom_minimum_size = Vector2(maxf(0.0, x - apart), side)
	size = custom_minimum_size
