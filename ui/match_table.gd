class_name MatchTable
extends Control
## One finished match's scoreboard for Match History: every player by team
## with their build, and the best number in each column in gold. SCORES has the
## builds and the damage split, STATS every other number, ALL both in one
## wide table. Hover an item or a row for more.

const SCORES := [["Player", 166.0, ""], ["Lvl", 34.0, "level"], ["K / D / A", 88.0, ""], ["CS", 40.0, "farm"], ["Gold", 60.0, "gold_earned"],
	["Damage To Voyagers", 166.0, "damage"], ["Build", 208.0, ""], ["Score", 46.0, "score"]]
const STATS := [["Player", 196.0, ""], ["KDA", 46.0, "kda"], ["Structures", 72.0, "damage_to_structures"], ["Taken", 64.0, "taken"], ["Mitigated", 70.0, "damage_mitigated"],
	["Healing", 62.0, "healing"], ["Shielding", 68.0, "shielding"], ["CC", 46.0, "cc_seconds"], ["Towers", 54.0, "towers"], ["Obj.", 42.0, "objectives"], ["Wards", 48.0, "wards"], ["Time Dead", 70.0, "time_dead"]]
const ALL := [["Player", 190.0, ""], ["Lvl", 30.0, "level"], ["K / D / A", 84.0, ""], ["CS", 38.0, "farm"], ["Gold", 56.0, "gold_earned"],
	["Damage To Voyagers", 150.0, "damage"], ["Build", 208.0, ""], ["Taken", 58.0, "taken"], ["Mitigated", 66.0, "damage_mitigated"], ["Healing", 58.0, "healing"],
	["Shielding", 64.0, "shielding"], ["CC", 42.0, "cc_seconds"], ["Towers", 48.0, "towers"], ["Wards", 44.0, "wards"], ["Score", 42.0, "score"]]
const HEAD_H := 26.0
const TEAM_H := 28.0
const ROW_H := 36.0
## Rows grow up to this in a tall window.
const ROW_MAX := 50.0
const EDGE := 12.0
## Space before the damage number, which follows a right-aligned one.
const PAD := 12.0

var details := {}
var columns: Array = SCORES
## The room the scoreboard may fill, set by its owner.
var room := 0.0
var _row_h := ROW_H
var _best := {}
var _tips := []


func show_match(m: Dictionary, cols: Array = SCORES) -> void:
	details = m
	columns = cols
	_best = {}
	var rows := all_rows()
	for col: Array in columns:
		if col[2] != "":
			_best[col[2]] = rows.map(func(r: Dictionary) -> float: return PostGameScreen.column_value(r, col[2])).max() if not rows.is_empty() else 0.0
	fit()


## Makes the rows as tall as the room allows.
func fit() -> void:
	var rest: float = HEAD_H + details.get("teams", []).size() * TEAM_H
	var count := all_rows().size()
	_row_h = clampf(floorf((room - rest) / maxf(1.0, count)), ROW_H, ROW_MAX)
	custom_minimum_size.y = rest + count * _row_h
	queue_redraw()


func all_rows() -> Array:
	var out := []
	for t: Dictionary in details.get("teams", []):
		out.append_array(t.players)
	return out


## The columns stretched over the width: the name, damage and gaps grow.
func _edges() -> PackedFloat32Array:
	var want := PAD if columns != STATS else 0.0
	for col: Array in columns:
		want += col[1]
	var gap := maxf(0.0, (size.x - EDGE * 2.0 - want) / (columns.size() - 1))
	var out := PackedFloat32Array()
	var x := EDGE
	for col: Array in columns:
		if col[2] == "damage":
			x += PAD
		out.append(x)
		x += col[1] + gap
	return out


func _draw() -> void:
	_tips = []
	if details.is_empty():
		return
	var xs := _edges()
	var caps := DarkRelay.ui_font(700)
	for i in columns.size():
		draw_string(caps, Vector2(xs[i], 17), columns[i][0], _align(i), columns[i][1], DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
	var y := HEAD_H
	for t: Dictionary in details.teams:
		_draw_team(t, y)
		var top := y
		y += TEAM_H
		for i in t.players.size():
			_draw_row(t.players[i], xs, y, i)
			y += _row_h
		draw_rect(Rect2(0, top + 4, 3, y - top - 6), Game.team_color(int(t.team)))


func _align(i: int) -> HorizontalAlignment:
	if columns[i][0] in ["Player", "Damage To Voyagers", "Build"]:
		return HORIZONTAL_ALIGNMENT_LEFT
	return HORIZONTAL_ALIGNMENT_CENTER if columns[i][0] == "K / D / A" else HORIZONTAL_ALIGNMENT_RIGHT


func _draw_team(t: Dictionary, y: float) -> void:
	var bold := DarkRelay.ui_font(700)
	var title := PostGameScreen.team_name(int(t.team))
	draw_string(bold, Vector2(EDGE, y + 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY, Game.team_color(int(t.team)).lightened(0.3))
	var kills := 0
	var gold := 0.0
	var towers := 0
	for r: Dictionary in t.players:
		kills += int(r.kills)
		gold += r.gold_earned
		towers += int(r.towers)
	var x := EDGE + bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY).x + 14.0
	var won := "Winner   ·   " if int(t.team) == int(details.winner) else ""
	draw_string(DarkRelay.ui_font(), Vector2(x, y + 20), won + _team_totals(kills, gold, towers), HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)


func _team_totals(kills: int, gold: float, towers: int) -> String:
	return "%d %s   ·   %s gold   ·   %d %s" % [kills, "kill" if kills == 1 else "kills",
		PostGameScreen.fmt(gold), towers, "tower takedown" if towers == 1 else "tower takedowns"]


func _draw_row(r: Dictionary, xs: PackedFloat32Array, y: float, i: int) -> void:
	var rect := Rect2(5, y, size.x - 5, _row_h)
	if i % 2 == 0:
		draw_rect(rect, Color(DarkRelay.INSET, 0.75))
	if r.get("you", false):
		draw_rect(rect, Color(1, 1, 1, 0.09))
	var base := y + _row_h * 0.5 + 5.0
	var font := DarkRelay.ui_font()
	for c in columns.size():
		var col: Array = columns[c]
		match col[0]:
			"Player":
				_draw_player(r, xs[c], y, col[1])
			"Build":
				_tips.append_array(MatchHistory.draw_items(self, r.get("items", []), Vector2(xs[c], y + _row_h * 0.5 - 12.5), 25.0))
			"Damage To Voyagers":
				_draw_damage(r, xs[c], y, col[1])
			_:
				draw_string(font, Vector2(xs[c], base), _value(r, col), _align(c), col[1], 14, _tint(r, col[2]))
	_tips.append([rect, r])


func _value(r: Dictionary, col: Array) -> String:
	var v := PostGameScreen.column_value(r, col[2])
	match col[0]:
		"K / D / A":
			return "%d / %d / %d" % [r.kills, r.deaths, r.assists]
		"KDA", "Score":
			return "%.1f" % v
		"CC":
			return "%.0f s" % v
		"Time Dead":
			return PostGameScreen.clock(v)
	return PostGameScreen.fmt(v)


func _tint(r: Dictionary, key: String) -> Color:
	var v := PostGameScreen.column_value(r, key)
	if key == "":
		return DarkRelay.SIGNAL
	if is_zero_approx(v):
		return DarkRelay.TEXT_3
	return DarkRelay.GOLD if key != "time_dead" and is_equal_approx(v, _best.get(key, 0.0)) else DarkRelay.SIGNAL


## Portrait, the player's name and, under it, their Voyager.
func _draw_player(r: Dictionary, x: float, y: float, w: float) -> void:
	y += (_row_h - ROW_H) * 0.5
	var face := Rect2(x, y + 3, ROW_H - 6, ROW_H - 6)
	draw_rect(face, DarkRelay.HULL)
	var d := MatchHistory.voyager(r.get("champion", ""))
	if d != null:
		draw_texture_rect(AbilityIcons.portrait(d), face, false)
	draw_rect(face, DarkRelay.HULL_EDGE, false, 1.0)
	var who: String = r.get("player", "")
	var badge := "MVP" if r.get("mvp", false) else ("ACE" if r.get("ace", false) else "")
	var room := w - 40.0 - (30.0 if badge != "" else 0.0)
	var bold := DarkRelay.ui_font(600)
	var text := who if who != "" else ("Bot" if r.get("bot", false) else "Guest")
	draw_string(bold, Vector2(x + 38, y + 16), text, HORIZONTAL_ALIGNMENT_LEFT, room, 14, Color.WHITE)
	var nw := minf(room, bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	draw_string(DarkRelay.ui_font(700), Vector2(x + 44 + nw, y + 16), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO, PostGameScreen.COL_GOLD if badge == "MVP" else PostGameScreen.COL_ACE)
	draw_string(DarkRelay.ui_font(), Vector2(x + 38, y + 30), str(r.name), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 12, DarkRelay.TEXT_2)


func _draw_damage(r: Dictionary, x: float, y: float, w: float) -> void:
	y += (_row_h - ROW_H) * 0.5
	var total := PostGameScreen.column_value(r, "damage")
	draw_string(DarkRelay.ui_font(), Vector2(x, y + 23), PostGameScreen.fmt(total), HORIZONTAL_ALIGNMENT_LEFT, 50, 14, _tint(r, "damage"))
	var bar := Rect2(x + 56, y + 14, w - 66, 8)
	draw_rect(bar, Color(DarkRelay.HULL_EDGE, 0.6))
	var best: float = _best.get("damage", 0.0)
	var at := bar.position.x
	for k in 3:
		var part := bar.size.x * float(r.damage_to_champions[k]) / maxf(1.0, best)
		draw_rect(Rect2(at, bar.position.y, part, 8), PostGameScreen.DMG_COLORS[k])
		at += part


func _tip_at(at: Vector2):
	for tip: Array in _tips:
		if (tip[0] as Rect2).has_point(at):
			return tip[1]
	return null


func _get_tooltip(at: Vector2) -> String:
	var tip = _tip_at(at)
	if tip is ItemData:
		return NewContent.tag_item(TooltipFormat.item_text(tip), tip)
	return PostGameScreen.breakdown(tip) if tip is Dictionary else ""


func _make_custom_tooltip(for_text: String) -> Object:
	var tip = _tip_at(get_local_mouse_position())
	return DarkRelay.tooltip(for_text, (tip as ItemData).icon if tip is ItemData else null)
