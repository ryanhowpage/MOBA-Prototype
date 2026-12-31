class_name BroadcastBar
extends StreamBar
## The Relay Spectator's one bar at the top of the broadcast: the stream bar's
## team names and series squares joined with the clock, kills and gold lead, and
## a line under it with the match name and the game of the series
## (ui/spectator_hud.gd feeds it like the stream bar).

const WIDE_2 := Vector2(1000, 84)
const WIDE_3 := Vector2(1240, 84)
const CLOCK_W := 190.0
const KILLS_W := 90.0
## Room under the bar for the match's name.
const LABEL_H := 28.0


static func size_for(n: int) -> Vector2:
	return WIDE_3 if n > 2 else WIDE_2


## "UPPER FINAL · GAME 2 · BEST OF 3", or "" for a single unnamed game.
func label_text() -> String:
	return label().to_upper()


## The same as it was typed: "Upper Final · Game 2 · Best Of 3".
func label() -> String:
	var parts := PackedStringArray()
	if match_label != "" and match_label != "Match":
		parts.append(match_label)
	var series := int(comp.get("series", 1))
	if series > 1:
		parts.append("Game %d" % (int(comp.get("games", 0)) + 1 if teams.size() > 2 else mini(int(comp.get("games", 0)) + 1, series)))
		parts.append("Best Of %d" % series)
	return " · ".join(parts)


func _draw() -> void:
	var totals := _totals()
	var kills: Array = totals[0]
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size - Vector2(0, 14), size - Vector2(14, 0), Vector2(14, size.y), Vector2(0, size.y - 14)]), Color(DarkRelay.VOID, 0.94))
	var block := (size.x - CLOCK_W) / teams.size()
	for i in teams.size():
		# Three teams: one left of the clock and two right of it.
		var x := i * block + (CLOCK_W if i > 0 else 0.0)
		_team(Rect2(x, 0, block, size.y), teams[i], kills[teams[i]], i == 0)
	var t := int(Game.match_time)
	var mid := Rect2(block, 0, CLOCK_W, size.y)
	draw_string(DarkRelay.display_font(true), Vector2(mid.position.x, 44), "%d:%02d" % [t / 60, t % 60], HORIZONTAL_ALIGNMENT_CENTER, CLOCK_W, 34, DarkRelay.SIGNAL)
	var lead := _lead(totals[1])
	draw_string(DarkRelay.ui_font(700), Vector2(mid.position.x, 66), lead[0], HORIZONTAL_ALIGNMENT_CENTER, CLOCK_W, 15, lead[1])
	var under := label_text()
	if under != "":
		var font := DarkRelay.ui_font(700)
		draw_string_outline(font, Vector2(0, size.y + 21), under, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 5, DarkRelay.VOID)
		draw_string(font, Vector2(0, size.y + 21), under, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, DarkRelay.TEXT_2)
	if teams.size() > 2:
		var x := block + CLOCK_W + block
		draw_line(Vector2(x, 14), Vector2(x, size.y - 14), DarkRelay.HULL_EDGE, 1.0)


func _shown() -> Array:
	var totals := _totals()
	return super() + [label_text(), totals[0], _lead(totals[1]), int(Game.match_time)]


## [kills, gold] by team.
static func _totals() -> Array:
	var kills := [0, 0, 0]
	var gold := [0, 0, 0]
	for u in Game.voyagers:
		if is_instance_valid(u) and not u.is_pet and Game.is_team(u.team):
			kills[u.team] += u.kills
			gold[u.team] += Scoreboard.net_worth(u)
	return [kills, gold]


## The richest team's lead, in its color: ["+1.2k gold", color].
func _lead(gold: Array) -> Array:
	var order := teams.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool: return gold[a] > gold[b])
	var ahead: int = gold[order[0]] - gold[order[1]]
	if ahead < Scoreboard.EVEN_GOLD:
		return ["Gold Even", DarkRelay.TEXT_2]
	return ["+%s Gold" % Scoreboard.fmt_gold(ahead), Game.team_color(order[0]).lightened(0.25)]


## One team: its color on the outer edge, the name and series squares, and its
## kills beside the clock.
func _team(r: Rect2, team: int, kills: int, left: bool) -> void:
	var col := Game.team_color(team)
	draw_rect(Rect2(r.position.x if left else r.end.x - 5, 0, 5, r.size.y - 14), col)
	var series := int(comp.get("series", 1))
	var need := series / 2 + 1
	var dots_w := need * 19.0 - 5.0 if series > 1 else 0.0
	var room := r.size.x - KILLS_W - 28.0 - (dots_w + 14.0 if dots_w > 0.0 else 0.0)
	var font := DarkRelay.display_font()
	var n := team_name(team)
	var fs := 28
	while fs > 14 and font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	var name_w := minf(font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, room)
	var bright := col.lightened(0.25)
	var name_x := r.position.x + 28.0 if left else r.end.x - 28.0 - name_w
	draw_string(font, Vector2(name_x, 42 + fs * 0.35), n, HORIZONTAL_ALIGNMENT_LEFT, room, fs, bright)
	_dots(Vector2(name_x + name_w + 14.0 if left else name_x - 14.0 - dots_w, 35), need, wins(team), col, series)
	draw_string(DarkRelay.display_font(true), Vector2(r.end.x - KILLS_W if left else r.position.x, 57), str(kills), HORIZONTAL_ALIGNMENT_CENTER, KILLS_W, 44, bright)
