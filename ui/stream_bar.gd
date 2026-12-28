class_name StreamBar
extends Control
## The broadcast stream bar at the top of a spectator's screen during a match
## (Delta Cup "Game" scene), drawn from the approved mockup: each team's name
## in its color with a square per game it needs to win the series (filled for
## games won), and the series score and "GAME 2 · BO3" in the middle. Three
## teams (The Delta) get one block each around a center block with the match
## name (or the map) and the format.
##
## ui/spectator_hud.gd builds it on its own canvas layer so it stays on screen
## when the spectator HUD is hidden (U, the clean broadcast view) and switches
## it with the spectate_broadcast key (B). It starts on when the lobby has
## tournament team names or a series (`wanted`). Read-only: `comp` is the
## lobby's competition state (net/competition.gd state()), `teams` the teams in
## play and `match_label` the match name.

const BG := DarkRelay.INSET
const MID_BG := DarkRelay.VOID
const TXT := DarkRelay.TRUE_TEXT
const MUT := Color(0.604, 0.651, 0.737)
const GOLD := Color(0.961, 0.722, 0.29)
const SIZE_2 := Vector2(810, 64)
const SIZE_3 := Vector2(1070, 58)
## Longest team name the bar is laid out for ("Nebula Drift Esports").
const NAME_MAX := 20

var comp: Dictionary = {}
var teams: Array = [0, 1]
var match_label := ""
var _bold: FontVariation = null
var _drawn := []


## The bar's size for `n` teams.
static func bar_size(n: int) -> Vector2:
	return SIZE_3 if n > 2 else SIZE_2


## True when the lobby looks like an event match: custom team names or a
## series longer than one game.
static func wanted(c: Dictionary) -> bool:
	if int(c.get("series", 1)) > 1:
		return true
	for n in c.get("team_names", []):
		if str(n) != "":
			return true
	return false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		var now := _shown()
		if now != _drawn:
			_drawn = now
			queue_redraw()


## Everything the bar draws, so it only draws again when some of it changed.
func _shown() -> Array:
	var out := [comp.get("series", 1), center_lines()]
	for t in teams:
		out.append([team_name(t), wins(t), Game.team_color(t)])
	return out


## Team `t`'s name: the tournament name, else Game.team_name, cut to NAME_MAX.
func team_name(t: int) -> String:
	var names: Array = comp.get("team_names", [])
	var n := str(names[t]) if t < names.size() else ""
	if n == "":
		n = Game.team_name(t)
	return n.substr(0, NAME_MAX)


## Games team `t` has won in this series.
func wins(t: int) -> int:
	var w: Array = comp.get("series_wins", [])
	return int(w[t]) if t < w.size() else 0


## The center's lines: ["1 – 1", "GAME 3 · BO3"], or ["VS", "BO1"].
func center_lines() -> Array:
	var series := int(comp.get("series", 1))
	var game := int(comp.get("games", 0)) + 1
	if teams.size() > 2:
		var top := match_label if match_label != "" and match_label != "Match" else Game.map_name()
		return [top.to_upper(), ("GAME %d · BO%d" % [game, series]) if series > 1 else "BO1"]
	if series <= 1:
		return ["VS", "BO1"]
	return ["%d – %d" % [wins(teams[0]), wins(teams[1])], "GAME %d · BO%d" % [mini(game, series), series]]


func _heavy() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = get_theme_default_font()
		_bold.variation_embolden = 0.9
	return _bold


func _text(at: Vector2, s: String, fs: int, col: Color, w: float, al: HorizontalAlignment, heavy := true) -> void:
	var f := _heavy() if heavy else get_theme_default_font()
	draw_string(f, at, s, al, w, fs, col)


## Name font size that fits `s` in `w` pixels (from `fs` down to 16).
func _fit(s: String, fs: int, w: float) -> int:
	var f := _heavy()
	while fs > 16 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	return fs


func _draw() -> void:
	if teams.size() > 2:
		_draw_three()
	else:
		_draw_two()


func _draw_two() -> void:
	var side := (size.x - 150.0) / 2.0
	var mid := Rect2(side, 0, 150, size.y)
	var need := int(comp.get("series", 1)) / 2 + 1
	var series := int(comp.get("series", 1))
	for i in 2:
		var t: int = teams[i]
		var col := Game.team_color(t)
		var r := Rect2(0 if i == 0 else side + 150, 0, side, size.y)
		draw_rect(r, BG)
		draw_rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 4), col)
		var dots_w := (need * 14 + (need - 1) * 5) if series > 1 else 0
		var room := side - 36 - (dots_w + 14 if dots_w > 0 else 0)
		var n := team_name(t)
		var fs := _fit(n, 30, room)
		var y := r.size.y / 2.0 + fs * 0.36 - 2
		if i == 0:
			_text(Vector2(r.position.x + 18, y), n, fs, TXT, room, HORIZONTAL_ALIGNMENT_RIGHT)
			_dots(Vector2(r.end.x - 18 - dots_w, size.y / 2.0 - 9), need, wins(t), col, series)
		else:
			_dots(Vector2(r.position.x + 18, size.y / 2.0 - 9), need, wins(t), col, series)
			_text(Vector2(r.position.x + 18 + (dots_w + 14 if dots_w > 0 else 0), y), n, fs, TXT, room, HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(mid, MID_BG)
	draw_rect(Rect2(mid.position.x, mid.end.y - 4, mid.size.x, 4), GOLD)
	var lines := center_lines()
	_text(Vector2(mid.position.x, 36), lines[0], 32, TXT, mid.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(mid.position.x, 53), lines[1], 11, MUT, mid.size.x, HORIZONTAL_ALIGNMENT_CENTER, false)


func _dots(at: Vector2, need: int, won: int, col: Color, series: int) -> void:
	if series <= 1:
		return
	for k in need:
		var r := Rect2(at.x + k * 19, at.y, 14, 14)
		if k < won:
			draw_rect(r, col)
		draw_rect(r.grow(-1), col, false, 2.0)


## Three teams: blue and red left of the center block, green right of it
## (the mockup's order: A, center, B, C).
func _draw_three() -> void:
	var block := (size.x - 170.0) / 3.0
	var x := 0.0
	var order: Array = [teams[0], -1, teams[1], teams[2]]
	for t in order:
		var w := 170.0 if t < 0 else block
		var r := Rect2(x, 0, w, size.y)
		if t < 0:
			draw_rect(r, MID_BG)
			draw_rect(Rect2(r.position.x, r.end.y - 4, w, 4), GOLD)
			var lines := center_lines()
			var top: String = lines[0]
			_text(Vector2(r.position.x + 4, 30), top, _fit(top, 22, w - 8), TXT, w - 8, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(r.position.x, 47), lines[1], 11, MUT, w, HORIZONTAL_ALIGNMENT_CENTER, false)
		else:
			draw_rect(r, BG)
			draw_rect(Rect2(r.position.x, r.end.y - 4, w, 4), Game.team_color(t))
			var n := team_name(t)
			var fs := _fit(n, 26, w - 32)
			_text(Vector2(r.position.x + 16, size.y / 2.0 + fs * 0.36 - 2), n, fs, TXT, w - 32, HORIZONTAL_ALIGNMENT_LEFT)
		x += w
