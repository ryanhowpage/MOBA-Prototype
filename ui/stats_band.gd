class_name StatsBand
extends BroadcastCanvas
## The band along the bottom of the Relay Spectator's broadcast, in the
## scoreboard's place while it is up: Team Stats, Player Card, Head To Head,
## Damage, Gold Story or Gold Sources. ui/broadcast_graphics.gd picks which, and for whom.

const SIZE := Vector2(1320, 256)
const HEAD_H := 44.0
const TITLES := {"team": "Team Stats", "player": "Player Card", "duel": "Head To Head", "damage": "Damage To Voyagers", "gold": "Gold Story", "sources": "Where The Gold Came From",
	"tower": "Tower Bought Back", "ordnance": "Team Ordnance", "bonds": "Bonds In This Match"}
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
## The side that trails is drawn this faint.
const TRAIL := 0.5

var hud: SpectatorHud
var board := ""
## Who the Player Card is about, and who Head To Head puts them against.
var subject = null
var rival = null


func _draw() -> void:
	if hud == null or not TITLES.has(board):
		return
	panel(Rect2(Vector2.ZERO, SIZE))
	draw_line(Vector2(0, HEAD_H), Vector2(SIZE.x, HEAD_H), DarkRelay.HULL_EDGE, 1.0)
	var title: String = TITLES[board]
	var rebuilt: Array = hud.stats().get("rebuilt", [])
	if board == "tower" and not rebuilt.is_empty():
		title = "%s Bought Back A Tower" % hud.team_name(rebuilt[1])
	head(24, HEAD_H / 2.0, 900, title, 24, DarkRelay.GOLD)
	if board == "damage":
		_key(SIZE.x - 24, HEAD_H / 2.0)
	elif board == "bonds":
		small(SIZE.x - 524, HEAD_H / 2.0, 500, "Look for these marks next to player names", 18, DarkRelay.TEXT_2, RIGHT)
	else:
		small(SIZE.x - 224, HEAD_H / 2.0, 200, BroadcastStats.clock(Game.match_time), 18, DarkRelay.TEXT_2, RIGHT)
	var rows := BroadcastStats.players(hud.voyagers(), hud.stats())
	match board:
		"team":
			_team(rows)
		"player":
			_player(rows)
		"duel":
			_duel(rows)
		"damage":
			_damage(rows)
		"gold":
			_gold()
		"sources":
			_sources()
		"tower":
			_tower(rebuilt)
		"ordnance":
			_ordnance()
		"bonds":
			_bonds()


## Two numbers with their bars growing out from a label between them. A full
## bar is `most`, or the larger number when that is 0.
func _mirror(y: float, x: float, w: float, label_w: float, label: String, a: float, b: float, ta: String, tb: String, ca: Color, cb: Color, most := 0.0) -> void:
	const NUM := 104.0
	const GAP := 16.0
	if most <= 0.0:
		most = maxf(maxf(a, b), 0.001)
	var bar := (w - label_w) / 2.0 - NUM - GAP * 2.0
	head(x, y, NUM, ta, 27, DarkRelay.TRUE_TEXT if a >= b else DarkRelay.TEXT_2, RIGHT)
	var left := Rect2(x + NUM + GAP, y - 7, bar, 14)
	draw_rect(left, DarkRelay.INSET)
	draw_rect(Rect2(left.end.x - bar * a / most, left.position.y, bar * a / most, 14), Color(ca, 1.0 if a >= b else TRAIL))
	small(left.end.x + GAP, y, label_w, label, 19, DarkRelay.TRUE_TEXT, CENTER)
	var right := Rect2(left.end.x + GAP * 2.0 + label_w, y - 7, bar, 14)
	draw_rect(right, DarkRelay.INSET)
	draw_rect(Rect2(right.position, Vector2(bar * b / most, 14)), Color(cb, 1.0 if b >= a else TRAIL))
	head(right.end.x + GAP, y, NUM, tb, 27, DarkRelay.TRUE_TEXT if b >= a else DarkRelay.TEXT_2, LEFT)


func _team(rows: Array) -> void:
	var by := BroadcastStats.teams(rows, hud.stats())
	var teams: Array = by.keys()
	var lines := [["Gold", "gold"], ["Towers Destroyed", "towers"], ["Damage To Voyagers", "damage"], ["Objectives Taken", "objectives"]]
	if teams.size() == 2:
		for i in 2:
			var t: int = teams[i]
			var al := LEFT if i == 0 else RIGHT
			var x := 24.0 if i == 0 else SIZE.x - 234.0
			head(x, 134, 210, hud.team_name(t), 30, team_text(t), al)
			small(x, 171, 210, _count(by[t].kills, "Kill"), 18, DarkRelay.TEXT_2, al)
		for i in lines.size():
			var a: int = by[teams[0]][lines[i][1]]
			var b: int = by[teams[1]][lines[i][1]]
			_mirror(78 + i * 48, 236, SIZE.x - 472, 210, lines[i][0], a, b, Scoreboard.fmt_gold(a), Scoreboard.fmt_gold(b),
				Game.team_color(teams[0]), Game.team_color(teams[1]))
		return
	# Three teams: a column each, the best of every line at full strength.
	var label_w := 250.0
	var col_w := (SIZE.x - 48.0 - label_w) / teams.size()
	for i in teams.size():
		var t: int = teams[i]
		var x := 24.0 + label_w + i * col_w
		head(x, 70, col_w - 90, hud.team_name(t), 26, team_text(t))
		small(x + col_w - 100, 70, 76, _count(by[t].kills, "Kill"), 18, DarkRelay.TEXT_2, RIGHT)
		for j in lines.size():
			var v: int = by[t][lines[j][1]]
			var most: int = teams.map(func(o: int) -> int: return by[o][lines[j][1]]).max()
			var y: float = 109.0 + j * 38.0
			head(x, y, 84, Scoreboard.fmt_gold(v), 25, DarkRelay.TRUE_TEXT if v == most else DarkRelay.TEXT_2)
			var bar := Rect2(x + 92, y - 7, col_w - 116, 14)
			draw_rect(bar, DarkRelay.INSET)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * v / maxf(most, 1), 14)), Color(Game.team_color(t), 1.0 if v == most else TRAIL))
	for j in lines.size():
		small(24, 109 + j * 38, label_w - 20, lines[j][0], 19, DarkRelay.TRUE_TEXT)


## Each team's gold by where it came from, set out like Team Stats.
func _sources() -> void:
	var by := BroadcastStats.gold_sources(hud.stats())
	var teams: Array = by.keys()
	var names: Array = MatchStats.GOLD_GROUPS.keys()
	var totals := {}
	var most := 1.0
	for t in teams:
		totals[t] = "%s Gold" % Scoreboard.fmt_gold(int(MatchStats._sum(by[t])))
		most = maxf(most, by[t].max())
	if teams.size() == 2:
		for i in 2:
			var al := LEFT if i == 0 else RIGHT
			var x := 24.0 if i == 0 else SIZE.x - 234.0
			head(x, 134, 210, hud.team_name(teams[i]), 30, team_text(teams[i]), al)
			small(x, 171, 210, totals[teams[i]], 18, DarkRelay.TEXT_2, al)
		for i in names.size():
			var a: int = by[teams[0]][i]
			var b: int = by[teams[1]][i]
			_mirror(69 + i * 33, 236, SIZE.x - 472, 150, names[i], a, b, Scoreboard.fmt_gold(a), Scoreboard.fmt_gold(b),
				Game.team_color(teams[0]), Game.team_color(teams[1]), most)
		return
	var label_w := 170.0
	var col_w := (SIZE.x - 48.0 - label_w) / maxi(teams.size(), 1)
	for i in teams.size():
		var t: int = teams[i]
		var x := 24.0 + label_w + i * col_w
		head(x, 67, col_w - 140, hud.team_name(t), 26, team_text(t))
		small(x + col_w - 134, 67, 110, totals[t], 18, DarkRelay.TEXT_2, RIGHT)
		for j in names.size():
			var v: int = by[t][j]
			var top := teams.all(func(o: int) -> bool: return by[o][j] <= v)
			var y := 99.0 + j * 27.0
			head(x, y, 84, Scoreboard.fmt_gold(v), 23, DarkRelay.TRUE_TEXT if top else DarkRelay.TEXT_2)
			var bar := Rect2(x + 92, y - 6, col_w - 116, 12)
			draw_rect(bar, DarkRelay.INSET)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * v / most, 12)), Color(Game.team_color(t), 1.0 if top else TRAIL))
	for j in names.size():
		small(24, 99 + j * 27, label_w - 20, names[j], 19, DarkRelay.TRUE_TEXT)


func _row_of(rows: Array, who) -> Dictionary:
	for r in rows:
		if is_same(r.champ, who):
			return r
	return {}


func _player(rows: Array) -> void:
	var r := _row_of(rows, subject)
	if r.is_empty():
		return
	var col := team_text(r.team)
	_big_face(r, 1, false)
	head(244, 114, 300, r.name, 44, col)
	small(244, 154, 300, r.voyager if r.voyager != r.name else hud.team_name(r.team), 22, DarkRelay.TRUE_TEXT)
	small(244, 186, 300, "%s · Level %d" % [hud.team_name(r.team), r.level] if r.voyager != r.name else "Level %d" % r.level)
	head(572, 92, 720, BroadcastStats.player_line(r, rows, hud.team_name(r.team)), 28, DarkRelay.GOLD)
	var knows := not hud.stats().is_empty()
	var cells := [["K/D/A", "%d/%d/%d" % [r.kills, r.deaths, r.assists], 170], ["Gold", Scoreboard.fmt_gold(r.gold), 130], ["CS", str(r.cs), 110],
		["Damage", Scoreboard.fmt_gold(r.damage) if knows else "–", 140], ["Damage Share", BroadcastStats.percent(r.share) if knows else "–", 150]]
	var x := 572.0
	for c in cells:
		small(x, 146, c[2], c[0])
		head(x, 188, c[2] - 12, c[1], 42)
		x += c[2]


## A portrait the height of the band, on its left or right end.
func _big_face(r: Dictionary, inset: float, on_right: bool) -> void:
	var side := SIZE.y - HEAD_H - 14.0
	var box := Rect2(SIZE.x - side - inset - 12.0 if on_right else inset + 12.0, HEAD_H + 7, side, side)
	face(r.champ, box, Game.team_color(r.team), 3.0)


func _duel(rows: Array) -> void:
	var a := _row_of(rows, subject)
	var b := _row_of(rows, rival)
	if a.is_empty() or b.is_empty():
		return
	for i in 2:
		var r: Dictionary = [a, b][i]
		var al := LEFT if i == 0 else RIGHT
		var x := 230.0 if i == 0 else SIZE.x - 360.0
		_big_face(r, 0, i == 1)
		head(x, 118, 130, r.name, 26, team_text(r.team), al)
		small(x, 150, 130, r.voyager if r.voyager != r.name else hud.team_name(r.team), 18, DarkRelay.TRUE_TEXT, al)
		head(x, 184, 130, "%d/%d/%d" % [r.kills, r.deaths, r.assists], 22, DarkRelay.TEXT_2, al)
	var lines := [["Gold", a.gold, b.gold, Scoreboard.fmt_gold(a.gold), Scoreboard.fmt_gold(b.gold)],
		["Damage", a.damage, b.damage, Scoreboard.fmt_gold(a.damage), Scoreboard.fmt_gold(b.damage)],
		["Kill Participation", a.part, b.part, BroadcastStats.percent(a.part), BroadcastStats.percent(b.part)],
		["CS", a.cs, b.cs, str(a.cs), str(b.cs)]]
	for i in lines.size():
		var l: Array = lines[i]
		_mirror(78 + i * 48, 364, SIZE.x - 728, 170, l[0], l[1], l[2], l[3], l[4], Game.team_color(a.team), Game.team_color(b.team))


func _key(right: float, y: float) -> void:
	for part in [["True", DarkRelay.TRUE_TEXT, 44], ["Energy", DarkRelay.ENERGY_TEXT, 66], ["Kinetic", DarkRelay.KINETIC_TEXT, 68]]:
		small(right - part[2], y, part[2], part[0], 18, DarkRelay.TRUE_TEXT)
		draw_rect(Rect2(right - part[2] - 24, y - 8, 16, 16), part[1])
		right -= part[2] + 48


## Every Voyager in the scoreboard's order, a column per team. Two teams mirror
## each other, with the bars growing out from the names.
func _damage(rows: Array) -> void:
	var teams: Array = Scoreboard.display_teams()
	var most := 1.0
	for r in rows:
		most = maxf(most, r.damage)
	var col_w := (SIZE.x - 48.0 - 24.0 * (teams.size() - 1)) / teams.size()
	for i in teams.size():
		var team: Array = rows.filter(func(r: Dictionary) -> bool: return r.team == teams[i])
		var flip := teams.size() == 2 and i == 0
		var x := 24.0 + i * (col_w + 24.0)
		var step := minf(50.0, (SIZE.y - HEAD_H - 12.0) / maxi(team.size(), 1))
		var top := HEAD_H + (SIZE.y - HEAD_H - step * team.size()) / 2.0
		for j in team.size():
			_damage_row(team[j], Rect2(x, top + j * step, col_w, step), most, flip)


func _damage_row(r: Dictionary, box: Rect2, most: float, flip: bool) -> void:
	const FACE := 34.0
	const NAME := 134.0
	const NUM := 76.0
	var y := box.get_center().y
	var at := func(d: float, w: float) -> float: return box.end.x - d - w if flip else box.position.x + d
	var al := RIGHT if flip else LEFT
	face(r.champ, Rect2(at.call(0.0, FACE), y - FACE / 2.0, FACE, FACE), Game.team_color(r.team))
	small(at.call(FACE + 12.0, NAME), y, NAME, r.name, 19, DarkRelay.TRUE_TEXT, al)
	var bar := box.size.x - FACE - NAME - NUM - 36.0
	var d := FACE + NAME + 24.0
	draw_rect(Rect2(at.call(d, bar), y - 9, bar, 18), DarkRelay.INSET)
	var cols := [DarkRelay.KINETIC_TEXT, DarkRelay.ENERGY_TEXT, DarkRelay.TRUE_TEXT]
	for k in 3:
		var w: float = bar * r.types[k] / most
		draw_rect(Rect2(at.call(d, w), y - 9, w, 18), cols[k])
		d += w
	head(at.call(box.size.x - NUM, NUM), y, NUM, Scoreboard.fmt_gold(r.damage), 23, DarkRelay.TRUE_TEXT, al)


# -------------------------------------------------------------- gold story

func _gold() -> void:
	var teams: Array = Scoreboard.display_teams()
	var history := BroadcastStats.gold_history(hud.stats(), hud.gold_history)
	var plot := Rect2(24, HEAD_H + 12, 1010, SIZE.y - HEAD_H - 24)
	if history.size() < 2:
		small(plot.position.x, plot.get_center().y, plot.size.x, "The graph starts in a few seconds", 20, DarkRelay.TEXT_2, CENTER)
		return
	var lines := SpectatorHud.leads(history, teams, hud.stats().get("out_at", []))
	var peak := 500.0
	for t in lines:
		for v in lines[t]:
			peak = maxf(peak, absf(v))
	var mid := plot.get_center().y
	var tall := plot.size.y / 2.0 - 22.0
	var from: float = history[0][0]
	var span := maxf(1.0, float(history.back()[0]) - from)
	var place := func(at: float, v: float) -> Vector2: return Vector2(plot.position.x + plot.size.x * (at - from) / span, mid - v / peak * tall)
	var pts := {}
	for t in lines:
		pts[t] = PackedVector2Array()
		for i in lines[t].size():
			pts[t].append(place.call(history[i][0], lines[t][i]))
	if teams.size() == 2:
		_area(pts[teams[0]], mid, Game.team_color(teams[0]), Game.team_color(teams[1]))
	draw_line(Vector2(plot.position.x, mid), Vector2(plot.end.x, mid), DarkRelay.TEXT_2, 1.0)
	for t in lines:
		# None yet for a team that went out before this client's first sample.
		if pts[t].size() > 1:
			draw_polyline(pts[t], DarkRelay.TRUE_TEXT if teams.size() == 2 else Game.team_color(t), 3.0, true)
	_moments(plot, mid, lines, history, place, teams)
	_gold_side(lines, history, teams)


## The lead, filled down to the middle line in the color of whoever is ahead.
func _area(line: PackedVector2Array, mid: float, over: Color, under: Color) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var cuts: Array = [a]
		if (a.y - mid) * (b.y - mid) < 0.0:
			cuts.append(Vector2(lerpf(a.x, b.x, (mid - a.y) / (b.y - a.y)), mid))
		cuts.append(b)
		for j in cuts.size() - 1:
			var p: Vector2 = cuts[j]
			var q: Vector2 = cuts[j + 1]
			var far := minf(p.y, q.y) if minf(p.y, q.y) < mid else maxf(p.y, q.y)
			if absf(far - mid) < 0.5 or q.x - p.x < 0.01:
				continue
			var shape := PackedVector2Array([Vector2(p.x, mid)])
			if absf(p.y - mid) > 0.01:
				shape.append(p)
			if absf(q.y - mid) > 0.01:
				shape.append(q)
			shape.append(Vector2(q.x, mid))
			draw_colored_polygon(shape, Color(over if far < mid else under, 0.45))


## A ring on the line for each moment, named above or below it, skipping any
## name that would land on another.
func _moments(plot: Rect2, mid: float, lines: Dictionary, history: Array, place: Callable, teams: Array) -> void:
	var taken: Array[Rect2] = []
	var font := DarkRelay.ui_font(600)
	for m in BroadcastStats.best_moments(hud.stats()):
		if m[0] < history[0][0] or m[0] > history.back()[0]:
			continue
		var key: int = teams[0] if teams.size() == 2 else m[1]
		if not lines.has(key):
			continue
		var i := 0
		while i < lines[key].size() - 2 and history[i + 1][0] <= m[0]:
			i += 1
		if lines[key].size() < 2:
			continue
		var share := clampf((m[0] - history[i][0]) / maxf(0.001, history[i + 1][0] - history[i][0]), 0.0, 1.0)
		var at: Vector2 = place.call(m[0], lerpf(lines[key][i], lines[key][i + 1], share))
		draw_circle(at, 8.5, team_text(m[1]))
		draw_circle(at, 5.0, DarkRelay.VOID)
		var words := BroadcastStats.moment_text(m)
		var w := font.get_string_size(words, LEFT, -1, 18).x
		var x := clampf(at.x - w / 2.0, plot.position.x, plot.end.x - w)
		for dy: float in ([-24.0, 24.0] if at.y <= mid else [24.0, -24.0]):
			var box := Rect2(x, at.y + dy - 11.0, w, 22)
			if box.position.y < HEAD_H + 2.0 or box.end.y > SIZE.y - 2.0 or taken.any(func(r: Rect2) -> bool: return r.grow(8.0).intersects(box)):
				continue
			draw_rect(box.grow_individual(5, 0, 5, 0), Color(DarkRelay.VOID, 0.72))
			small(x, box.get_center().y, w + 4.0, words, 18, DarkRelay.TRUE_TEXT)
			taken.append(box)
			break


func _gold_side(lines: Dictionary, history: Array, teams: Array) -> void:
	var x := 1064.0
	var w := SIZE.x - x - 20.0
	if teams.size() > 2:
		var order := teams.duplicate()
		var last := func(t: int) -> float: return lines[t][-1] if lines[t].size() == history.size() else -INF
		order.sort_custom(func(a: int, b: int) -> bool: return last.call(a) > last.call(b))
		small(x, 74, w, "Against The Average", 18, DarkRelay.TRUE_TEXT)
		for i in order.size():
			var t: int = order[i]
			var v: float = last.call(t)
			head(x, 116 + i * 42, w - 90, hud.team_name(t), 22, team_text(t))
			head(x + w - 84, 116 + i * 42, 84, "Out" if v == -INF else ("+" if v >= 0 else "") + Scoreboard.fmt_gold(int(v)), 24, DarkRelay.TRUE_TEXT, RIGHT)
		return
	var line: Array = lines[teams[0]]
	var now: float = line[-1]
	if absf(now) < Scoreboard.EVEN_GOLD:
		head(x, 122, w, "Gold Even", 36)
	else:
		var ahead: int = teams[0] if now > 0.0 else teams[1]
		small(x, 82, w, "%s Lead By" % hud.team_name(ahead), 18, DarkRelay.TRUE_TEXT)
		head(x, 126, w, Scoreboard.fmt_gold(int(absf(now))), 58, team_text(ahead))
	# How far behind the team ahead has been, or the most it has led by.
	var sign_now := 1.0 if now >= 0.0 else -1.0
	var worst := 0
	var best := 0
	for i in line.size():
		if line[i] * sign_now < line[worst] * sign_now:
			worst = i
		if line[i] * sign_now > line[best] * sign_now:
			best = i
	var behind: float = -line[worst] * sign_now
	var at := worst if behind >= Scoreboard.EVEN_GOLD else best
	small(x, 180, w, ("Were %s Behind" if at == worst else "Most So Far: %s") % Scoreboard.fmt_gold(int(absf(line[at]))))
	small(x, 206, w, "At %s" % BroadcastStats.clock(history[at][0]))


# ------------------------------------------------- mechanics, as they happen

## The tower that was just bought back: `r` is MatchStory.rebuilt.
func _tower(r: Array) -> void:
	if r.is_empty():
		return
	var mid := (HEAD_H + SIZE.y) / 2.0
	var picture := func(what: String, box: Rect2) -> void:
		draw_texture_rect(ModelPicture.of(self, what, Game.team_color(r[1])), box, false)
	picture.call("ruin", Rect2(18, mid - 82, 164, 164))
	head(192, mid - 18, 200, "A Tower Fell", 30)
	small(192, mid + 18, 210, "Any Team Can Buy It", 19)
	_arrow(Vector2(432, mid))
	if r[2] > 0:
		head(470, mid - 14, 150, str(r[2]), 64, DarkRelay.GOLD, CENTER)
		small(470, mid + 38, 150, "Gold", 22, DarkRelay.GOLD, CENTER)
	else:
		head(470, mid - 14, 150, "Free", 50, DarkRelay.GOLD, CENTER)
		small(470, mid + 38, 150, "With A Power Cell", 18, DarkRelay.GOLD, CENTER)
	_arrow(Vector2(658, mid))
	picture.call("tower", Rect2(680, mid - 98, 196, 196))
	head(872, mid - 18, 200, "%d%% Strength" % r[3], 30, team_text(r[1]))
	small(872, mid + 18, 196, "Now %s's Tower" % hud.team_name(r[1]), 19)
	draw_line(Vector2(1084, HEAD_H + 34), Vector2(1084, SIZE.y - 34), DarkRelay.HULL_EDGE, 1.0)
	var teams: Array = Scoreboard.display_teams()
	var step := 40.0 if teams.size() == 2 else 32.0
	var y := mid - step * (teams.size() + 1) / 2.0
	small(1108, y, 190, "Team Gold Left", 19)
	for i in teams.size():
		small(1108, y + step * (i + 1), 118, hud.team_name(teams[i]), 20, DarkRelay.TRUE_TEXT)
		head(1230, y + step * (i + 1), 68, str(Game.pool.available(teams[i])) if Game.pool != null else "–", 28, team_text(teams[i]), RIGHT)
	small(1108, y + step * (teams.size() + 1), 190, "Next Price Here: %d" % r[4], 19, DarkRelay.GOLD)


func _arrow(at: Vector2) -> void:
	draw_line(at + Vector2(-16, 0), at + Vector2(12, 0), DarkRelay.GOLD, 4.0)
	draw_polyline(PackedVector2Array([at + Vector2(2, -11), at + Vector2(13, 0), at + Vector2(2, 11)]), DarkRelay.GOLD, 4.0, true)


## Which calldowns each team has left. The newest one used stays lit a while.
func _ordnance() -> void:
	var used: Array = hud.stats().get("ordnance", [{}, {}, {}])
	var buffs := TeamSystems.load_buffs()
	var newest := ""
	var at := Game.match_time - BroadcastGraphics.OFFER_SECONDS
	for t in used.size():
		for id in used[t]:
			if used[t][id] > at:
				at = used[t][id]
				newest = "%d %s" % [t, id]
	var w := (SIZE.x - 48.0 - 194.0) / buffs.size()
	var said := ""
	var teams: Array = Scoreboard.display_teams()
	for i in teams.size():
		var t: int = teams[i]
		var y := HEAD_H + 46.0 + i * 70.0
		draw_rect(Rect2(24, y - 25, 6, 50), Game.team_color(t))
		head(42, y, 166, hud.team_name(t), 28, team_text(t))
		for j in buffs.size():
			var b: TeamBuffData = buffs[j]
			var box := Rect2(218 + j * w, y - 25, w - 12, 50)
			var gone: bool = used[t].has(b.id)
			var now := newest == "%d %s" % [t, b.id]
			if now:
				said = HowItWorksBoard.ordnance_line(b)
			draw_rect(box, Color(DarkRelay.GOLD, 0.25) if now else DarkRelay.INSET if gone else Color(Game.team_color(t), 0.22))
			draw_rect(box, DarkRelay.GOLD if now else DarkRelay.HULL_EDGE if gone else Game.team_color(t), false, 1.0)
			var words := b.display_name if not gone else "%s  %s" % [b.display_name, "Now" if now else BroadcastStats.clock(used[t][b.id])]
			small(box.position.x + 8, y, box.size.x - 16, words, 20, DarkRelay.TRUE_TEXT if now or not gone else DarkRelay.TEXT_3, CENTER)
	small(24, SIZE.y - 28, 560, "Each strike works once per match. Lit ones are still to come.", 20, DarkRelay.TRUE_TEXT)
	small(600, SIZE.y - 28, SIZE.x - 624, said, 20, DarkRelay.TEXT_2, RIGHT)


## Each marked bond: its mark, its players and what it does. Room for six.
func _bonds() -> void:
	var list := MatchBonds.of(hud.voyagers()).slice(0, 6)
	var across := list.size() if list.size() <= 2 else 2 if list.size() <= 4 else 3
	var down := ceili(list.size() / float(across)) if across > 0 else 0
	var big := down == 1
	for i in list.size():
		var b: Dictionary = list[i]
		var cell := Vector2(SIZE.x / across, (SIZE.y - HEAD_H) / down)
		var at := Vector2((i % across) * cell.x, HEAD_H + (i / across) * cell.y)
		var mid := at.y + cell.y / 2.0
		if i % across > 0:
			draw_line(Vector2(at.x, mid - cell.y * 0.35), Vector2(at.x, mid + cell.y * 0.35), DarkRelay.HULL_EDGE, 1.0)
		var tint := MatchBonds.color(b.kind)
		var r := 24.0 if big else 13.0
		Champion.BOND_ICONS.draw(self, b.kind, Vector2(at.x + 24.0 + r, mid), r, tint)
		var x := at.x + 40.0 + r * 2.0
		# The faces share a third of the cell.
		var side := minf(84.0 if big else 48.0, cell.x * 0.38 / b.members.size() - 6.0)
		for c in b.members:
			face(c, Rect2(x, mid - side / 2.0, side, side), Game.team_color(c.team))
			x += side + 6.0
		x += 12.0
		var w := at.x + cell.x - x - 16.0
		if big:
			head(x, mid - 56, w, MatchBonds.title(b), 28, tint.lightened(0.15))
			small(x, mid - 22, w, MatchBonds.who(b), 20, DarkRelay.TRUE_TEXT)
			para(x, mid + 2, w, MatchBonds.about(b), 18, DarkRelay.TEXT_2)
		else:
			head(x, mid - 34, w, MatchBonds.title(b), 21, tint.lightened(0.15))
			para(x, mid - 20, w, MatchBonds.about(b), 15, DarkRelay.TEXT_2)


static func _count(n: int, thing: String) -> String:
	return "%d %s%s" % [n, thing, "" if n == 1 else "s"]
