class_name TopBar
extends Control
## The scoreboard strip at the top center. The match clock and the gold lead
## (the Tab scoreboard's totals) sit on a plate in the middle, with a wing for
## each team beside it: its kills, a portrait per Voyager (gray with the
## respawn countdown while dead, outlined in white for you) and a pip for every
## tower the team has had, dark once destroyed. Read-only.
## With three teams (3v3v3) the clock sits on top and the teams share the row
## below it, blue, green and red, in the order their bases sit on the map. When
## the teams carry tournament names (Game.team_labels), each name hangs in a
## small tab under its side.

## Room for five portraits a side. The drawn bar is narrower for smaller teams.
const BAR_SIZE := Vector2(592, 58)
const BAR_SIZE_3 := Vector2(420, 76)
## Below this window width the portraits are left out, so the wings stay clear
## of the panels in the corners.
const ROSTER_MIN_WIDTH := 1180.0

## Two-team layout: half the clock plate, the wings' height, their slanted end.
const KEEL_HALF := 70.0
const WING_H := 44.0
const SLANT := 14.0
const KILLS_W := 42.0
## Three-team layout: half the clock plate, its height, and the team plates.
const KEEL_HALF_3 := 146.0
const KEEL_H_3 := 28.0
const PLATE_Y := 30.0

const FACE := 28.0
const FACE_GAP := 3.0
const PIP_H := 4.0
## Narrowest a wing's portrait and tower column gets.
const COLUMN_MIN := 92.0

## Show the Voyager portraits. Off for spectators, whose own scoreboard at the
## bottom of the screen already has them.
var roster := true

## Most towers each team has had, so destroyed ones still show as dark pips.
var _tower_peak := [0, 0, 0]
## Any team has a tournament name, so the name tabs show.
var _named := false
var _rate := RedrawRate.new(20.0)
## The bar is drawn again only when _state() differs, and twice a second in
## case something else about it changed.
var _drawn := []
var _safety := RedrawRate.new(2.0)
## Counted by _count, each by team.
var _kills := [0, 0, 0]
var _towers := [0, 0, 0]
var _gold := [0, 0, 0]
var _rosters := [[], [], []]


## The bar's size for the teams in play.
static func bar_size() -> Vector2:
	return BAR_SIZE_3 if Game.team_count > 2 else BAR_SIZE


func _ready() -> void:
	# A reconnect only receives surviving towers. Count the same starting
	# positions as LaneMap, TriangleMap and ThreeLaneMap before the first draw.
	var starting := 0
	if Game.practice == null:
		match Game.map_id:
			MatchSetup.MAP_SPIRE:
				starting = 4 # two on the lane and two at the core
			MatchSetup.MAP_DELTA:
				starting = 4 + preload("res://data/map/triangle.tres").core_towers.size()
			MatchSetup.MAP_PRIME:
				var layout := preload("res://data/map/three_lane.tres")
				starting = layout.core_towers.size()
				for i in layout.lane_paths.size():
					starting += layout.lane_tower_distances[i].size() if i < layout.lane_tower_distances.size() else 2
	for team in Game.teams():
		_tower_peak[team] = starting
	custom_minimum_size = bar_size()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	if not _rate.due():
		return
	var state := _state()
	if state != _drawn or _safety.due():
		_drawn = state
		queue_redraw()


func _clock_text() -> String:
	if is_instance_valid(Game.practice):
		return Game.practice.clock_text()
	var t := int(Game.match_time)
	return "%02d:%02d" % [floori(t / 60.0), t % 60]


## Everything the bar shows that can change during a match.
func _state() -> Array:
	_count()
	var out := [size, get_viewport_rect().size, roster, Game.team_count, Game.player, _clock_text()]
	out.append_array(_kills)
	out.append_array(_towers)
	# The lead as it is written: "+1.2k" stays the same for a while.
	for a in Game.teams():
		out.append_array([Game.team_color(a), Game.team_name(a), Game.is_eliminated(a)])
		for b in Game.teams():
			var lead := int(_gold[a]) - int(_gold[b])
			out.append(Scoreboard.fmt_gold(lead) if lead >= Scoreboard.EVEN_GOLD else "")
	for list in _rosters:
		for c in list:
			out.append_array([c, c.data, c.alive, ceili(c.respawn_left)])
	return out


## Adds up what the bar shows.
func _count() -> void:
	_kills = [0, 0, 0]
	_towers = [0, 0, 0]
	_gold = [0, 0, 0]
	_rosters = [[], [], []]
	for u in Game.voyagers:
		if is_instance_valid(u) and Game.is_team(u.team):
			_rosters[u.team].append(u)
			_kills[u.team] += u.kills
			_gold[u.team] += Scoreboard.net_worth(u)
	for tower in Game.towers:
		if is_instance_valid(tower) and Game.is_team(tower.team) and tower.alive and not tower.is_recaptured:
			_towers[tower.team] += 1


func _draw() -> void:
	_count()
	var kills := _kills
	var towers := _towers
	var gold := _gold
	var teams := _rosters
	# Destroyed towers are freed, so remember the most each team has had.
	_named = false
	for team in Game.teams():
		_named = _named or Game.team_name(team) != Game.side_name(team)
		_tower_peak[team] = maxi(_tower_peak[team], towers[team])
	if not roster or get_viewport_rect().size.x < ROSTER_MIN_WIDTH:
		teams = [[], [], []]
	if Game.team_count > 2:
		_draw_three(teams, kills, towers, gold)
	else:
		_draw_two(teams, kills, towers, gold)


func _draw_two(teams: Array, kills: Array, towers: Array, gold: Array) -> void:
	var cx := size.x / 2.0
	var most := maxi(teams[Game.TEAM_BLUE].size(), teams[Game.TEAM_RED].size())
	var column := maxf(COLUMN_MIN, most * (FACE + FACE_GAP) - FACE_GAP)
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		# Mirrored: `d` points from the clock to this team's outer end.
		var d := -1.0 if team == Game.TEAM_BLUE else 1.0
		var inner := cx + d * KEEL_HALF
		var near := inner + d * (KILLS_W + 6.0)
		var far := near + d * column
		var outer := far + d * (SLANT + 6.0)
		_plate(PackedVector2Array([Vector2(inner, 0), Vector2(outer, 0), Vector2(outer - d * SLANT, WING_H), Vector2(inner, WING_H)]))
		# The team's color is an edge, never a fill.
		draw_line(Vector2(outer - d * 1.5, 0), Vector2(outer - d * (SLANT + 1.5), WING_H), Game.team_color(team), 3.0, true)
		_number(Rect2(minf(inner, inner + d * (KILLS_W + 6.0)), 0, KILLS_W + 6.0, WING_H), kills[team], 30, team)
		var left := minf(near, far)
		var list: Array = teams[team]
		if list.is_empty():
			_draw_pips(Rect2(left, 17, column, 10), team, towers[team], d)
		else:
			var row := list.size() * (FACE + FACE_GAP) - FACE_GAP
			_draw_faces(list, Vector2(near - row if d < 0.0 else near, 5))
			_draw_pips(Rect2(left, 36, column, PIP_H), team, towers[team], d)
		_draw_name_tab(Rect2(minf(inner, outer - d * SLANT), WING_H + 2.0, absf(outer - d * SLANT - inner), 18.0), team)
	_plate(PackedVector2Array([Vector2(cx - KEEL_HALF, 0), Vector2(cx + KEEL_HALF, 0), Vector2(cx + KEEL_HALF, 42), Vector2(cx + KEEL_HALF - 16, 58), Vector2(cx - KEEL_HALF + 16, 58), Vector2(cx - KEEL_HALF, 42)]))
	draw_string(DarkRelay.display_font(true), Vector2(cx - KEEL_HALF, 30), _clock_text(), HORIZONTAL_ALIGNMENT_CENTER, KEEL_HALF * 2.0, 28, DarkRelay.SIGNAL)
	_draw_gold_lead(cx, gold)


## "+1.2k gold" in the leading team's color, with an arrow toward their side,
## or "Gold even" when the totals are close.
func _draw_gold_lead(cx: float, gold: Array) -> void:
	var font := DarkRelay.ui_font(600)
	var lead := int(gold[Game.TEAM_BLUE]) - int(gold[Game.TEAM_RED])
	if absi(lead) < Scoreboard.EVEN_GOLD:
		draw_string(font, Vector2(cx - KEEL_HALF, 48), "Gold Even", HORIZONTAL_ALIGNMENT_CENTER, KEEL_HALF * 2.0, 12, DarkRelay.TEXT_2)
		return
	var blue_leads := lead > 0
	var col := _bright(Game.TEAM_BLUE if blue_leads else Game.TEAM_RED)
	var text := "+%s Gold" % Scoreboard.fmt_gold(absi(lead))
	draw_string(font, Vector2(cx - KEEL_HALF, 48), text, HORIZONTAL_ALIGNMENT_CENTER, KEEL_HALF * 2.0, 12, col)
	var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2.0
	var d := -1.0 if blue_leads else 1.0
	var ax := cx + d * (half + 7.0)
	DrawShapes.corners(self, PackedVector2Array([Vector2(ax + d * 5, 44), Vector2(ax - d, 40), Vector2(ax - d, 48)]), col)


## 3v3v3 layout: the clock on top between the richest team's name and its lead
## over the next-richest one, then one plate per team: blue left, green
## middle, red right.
func _draw_three(teams: Array, kills: Array, towers: Array, gold: Array) -> void:
	var cx := size.x / 2.0
	_plate(PackedVector2Array([Vector2(cx - KEEL_HALF_3, 0), Vector2(cx + KEEL_HALF_3, 0), Vector2(cx + KEEL_HALF_3 - SLANT, KEEL_H_3), Vector2(cx - KEEL_HALF_3 + SLANT, KEEL_H_3)]))
	draw_string(DarkRelay.display_font(true), Vector2(cx - 50, 22), _clock_text(), HORIZONTAL_ALIGNMENT_CENTER, 100, 22, DarkRelay.SIGNAL)
	var lead := Scoreboard.gold_leader(gold)
	var side := KEEL_HALF_3 - SLANT - 42.0
	var leader := "Gold"
	var margin := "Even"
	var col := DarkRelay.TEXT_2
	if lead[0] >= 0:
		leader = Game.team_name(lead[0])
		margin = "+%s Gold" % Scoreboard.fmt_gold(lead[1])
		col = _bright(lead[0])
	_fit_text(Rect2(cx - 38.0 - side, 0, side, 19), leader, 12, col, HORIZONTAL_ALIGNMENT_CENTER)
	_fit_text(Rect2(cx + 38.0, 0, side, 19), margin, 12, col, HORIZONTAL_ALIGNMENT_CENTER)
	var w := size.x / 3.0
	var order := Scoreboard.display_teams()
	for slot in order.size():
		var team: int = order[slot]
		var r := Rect2(w * slot + 1.0, PLATE_Y, w - 2.0, size.y - PLATE_Y)
		_plate(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y - 6), Vector2(r.end.x - 6, r.end.y), Vector2(r.position.x + 6, r.end.y), Vector2(r.position.x, r.end.y - 6)]))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Game.team_color(team))
		var list: Array = teams[team]
		var out := Game.is_eliminated(team)
		var pips := Rect2(r.position.x + 8, r.end.y - 9, r.size.x - 16, PIP_H)
		if list.is_empty():
			_number(Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, 32)), kills[team], 24, team)
		else:
			var row := list.size() * (FACE + FACE_GAP) - FACE_GAP
			_number(Rect2(r.position + Vector2(3, 4), Vector2(r.size.x - row - 12, FACE + 2)), kills[team], 24, team)
			_draw_faces(list, Vector2(r.end.x - 7 - row, r.position.y + 5))
		if out:
			draw_rect(Rect2(r.position + Vector2(1, 2), r.size - Vector2(2, 8)), Color(DarkRelay.VOID, 0.7))
			draw_string(DarkRelay.ui_font(700), Vector2(r.position.x, r.position.y + 25), Scoreboard.respawn_label(team, 0.0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, _bright(team))
		else:
			_draw_pips(pips, team, towers[team], -1.0)
		_draw_name_tab(Rect2(r.position.x + 6, size.y + 2.0, r.size.x - 12, 18), team)


## The team's Voyagers in a row from `at`: grayed with the respawn countdown
## while dead, yours outlined in white.
func _draw_faces(list: Array, at: Vector2) -> void:
	for i in list.size():
		var c = list[i]
		var r := Rect2(at + Vector2(i * (FACE + FACE_GAP), 0), Vector2(FACE, FACE))
		draw_rect(r, DarkRelay.INSET)
		var tex: Texture2D = AbilityIcons.face(c.data) if c.data != null else null
		if tex != null:
			draw_texture_rect(tex, r, false, Color.WHITE if c.alive else Color(0.36, 0.36, 0.42))
		if not c.alive and c.respawn_left > 0.0 and not Game.is_eliminated(c.team):
			var f := DarkRelay.display_font(true)
			var at_text := Vector2(r.position.x, r.position.y + 20)
			var left := str(ceili(c.respawn_left))
			draw_string_outline(f, at_text, left, HORIZONTAL_ALIGNMENT_CENTER, FACE, 17, 4, DarkRelay.VOID)
			draw_string(f, at_text, left, HORIZONTAL_ALIGNMENT_CENTER, FACE, 17, DarkRelay.SIGNAL)
		if c == Game.player:
			DrawShapes.frame(self, r, DarkRelay.SIGNAL, 2.0)
		else:
			DrawShapes.frame(self, r, DarkRelay.HULL_EDGE, 1.0)


## A pip per tower the team has had, filling `r` from the clock side (`d` -1:
## the right end) outward: team color while standing, dark once destroyed.
func _draw_pips(r: Rect2, team: int, standing: int, d: float) -> void:
	var n: int = _tower_peak[team]
	if n <= 0:
		return
	var w := minf((r.size.x + 2.0) / n, 24.0)
	for i in n:
		var x := r.end.x - (i + 1) * w + 2.0 if d < 0.0 else r.position.x + i * w
		draw_rect(Rect2(x, r.position.y, w - 2.0, r.size.y), Game.team_color(team) if i < standing else DarkRelay.HULL_EDGE)


## A tournament team name in a tab under its side. Nothing when every team has
## its default name.
func _draw_name_tab(r: Rect2, team: int) -> void:
	if not _named:
		return
	draw_rect(r, DarkRelay.UI_BG)
	draw_rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), Game.team_color(team))
	_fit_text(Rect2(r.position + Vector2(6, 0), Vector2(r.size.x - 12, 13)), Game.team_name(team), 12, _bright(team), HORIZONTAL_ALIGNMENT_CENTER)


## One line of UI text with its baseline at the bottom of `r`, shrunk (down to
## 9) until it fits.
func _fit_text(r: Rect2, text: String, fs: int, col: Color, align: HorizontalAlignment) -> void:
	var font := DarkRelay.ui_font(600)
	while fs > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x:
		fs -= 1
	draw_string(font, Vector2(r.position.x, r.end.y), text, align, r.size.x, fs, col)


## A kill count centered in `r`.
func _number(r: Rect2, n: int, fs: int, team: int) -> void:
	var f := DarkRelay.display_font(true)
	# Digits are about 0.7 of the font size tall.
	draw_string(f, Vector2(r.position.x, r.get_center().y + fs * 0.35), str(n), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, _bright(team))


## A dark plate with a seam-colored outline.
func _plate(points: PackedVector2Array) -> void:
	draw_colored_polygon(points, Color(DarkRelay.UI_BG, 0.94))
	var line := points.duplicate()
	line.append(points[0])
	draw_polyline(line, DarkRelay.HULL_EDGE, 1.0, true)


static func _bright(team: int) -> Color:
	return Game.team_color(team).lightened(0.3)
