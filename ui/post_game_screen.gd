class_name PostGameScreen
extends Control
## The post-game lobby screen, shown when a match ends (single player and
## online). Victory or defeat, the map and match length, the MVP (the
## winning team's best player) with the three things that earned it, the ACE
## (the best player on a losing team, named on the MVP card and badged in
## silver in the table), and a table of every champion's stats grouped
## by team: K/D/A, KDA, CS, gold earned, damage to champions (split into
## kinetic, energy and true), damage taken, mitigated, healing, shielding,
## crowd control, tower and objective takedowns, wards and MVP score. The best
## value in each column is gold. Hover a row for its full breakdown. Hold Tab
## for the classic scoreboard (items and spells). Read-only.
##
## Rows come from MatchStats.summary_rows(): built locally offline, sent by
## the server online (DedicatedServer.final_stats), so everyone sees the same.

const WIDTH := 1220.0
const ROW_H := 30.0
const TITLE_H := 64.0
const MVP_H := 92.0
const HEAD_H := 26.0
const TEAM_H := 26.0
const FOOT_H := 34.0
const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const COL_GOLD := DarkRelay.GOLD
## The ACE badge: the best player on a losing team (silver, next to gold MVP).
const COL_ACE := Color(0.78, 0.84, 0.95)
const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_WIN := Color(0.6, 0.85, 1.0)
const COL_LOSS := Color(1.0, 0.55, 0.5)
## Damage type colors for the split bar: kinetic, energy, true.
const DMG_COLORS := [DarkRelay.KINETIC_TEXT, DarkRelay.ENERGY_TEXT, DarkRelay.TRUE_TEXT]

## Columns: header, x, width, key used to find the column's best value.
const COLUMNS := [
	["Voyager", 14.0, 196.0, ""],
	["Lvl", 212.0, 34.0, "level"],
	["K / D / A", 248.0, 84.0, ""],
	["KDA", 334.0, 40.0, "kda"],
	["CS", 376.0, 36.0, "farm"],
	["Gold earned", 414.0, 76.0, "gold_earned"],
	["Damage to Voyagers", 492.0, 170.0, "damage"],
	["Taken", 666.0, 62.0, "taken"],
	["Mitigated", 730.0, 70.0, "damage_mitigated"],
	["Healing", 802.0, 62.0, "healing"],
	["Shielding", 866.0, 68.0, "shielding"],
	["CC", 936.0, 44.0, "cc_seconds"],
	["Towers", 982.0, 52.0, "towers"],
	["Obj.", 1036.0, 36.0, "objectives"],
	["Wards", 1074.0, 48.0, "wards"],
	["Score", 1126.0, 80.0, "score"],
]

## Readable names for MVP reasons (MvpRules metric names).
const REASONS := {
	"kda": "KDA", "kill_participation": "Kill participation", "damage": "Damage to Voyagers",
	"frontline": "Damage soaked", "support": "Healing and shielding allies",
	"objectives": "Towers and objectives", "gold": "Gold earned", "farm": "Farm",
	"crowd_control": "Crowd control", "vision": "Vision",
}

var rows: Array = []
var winner_team := -1
## The viewer's champion id (net id online, instance id offline), for "(you)".
var me_id := -1
var my_team := 0
var map_name := ""
var match_seconds := 0.0
var online := false
## Online: seconds until the server goes back to the lobby (counts down).
var next_draft_in := -1.0

var _best := {}
var _row_rects := []  ## [Rect2, row] for hover tooltips
## Single player: show the Change Voyager button (off in the Practice Range).
var can_change_voyager := true

## Single player footer buttons (the restart and champion_select keys and
## Esc still work).
signal play_again_pressed
signal change_voyager_pressed
signal main_menu_pressed


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_compute_best()
	size = Vector2(WIDTH, height())
	if not online:
		_build_buttons()


func _build_buttons() -> void:
	var row := HBoxContainer.new()
	row.name = "PostGameButtons"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = -620.0
	row.offset_right = -14.0
	row.offset_top = -FOOT_H - 4.0
	row.offset_bottom = -8.0
	var again := _button(row, "Play Again", "PostGamePlayAgain", "Same Voyager, new match. Key: %s" % Keybinds.label("restart"))
	again.pressed.connect(func() -> void: play_again_pressed.emit())
	if can_change_voyager:
		var change := _button(row, "Change Voyager", "PostGameChangeVoyager", "Back to Voyager select. Key: %s" % Keybinds.label("champion_select"))
		change.pressed.connect(func() -> void: change_voyager_pressed.emit())
	var menu := _button(row, "Main Menu", "PostGameMainMenu", "Back to the main menu.")
	menu.pressed.connect(func() -> void: main_menu_pressed.emit())


func _button(row: HBoxContainer, text: String, node_name: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = node_name
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.custom_minimum_size = Vector2(140, 0)
	row.add_child(b)
	return b


## Sets the rows and works out each column's best value.
func set_rows(new_rows: Array) -> void:
	rows = new_rows
	_compute_best()
	size = Vector2(WIDTH, height())
	queue_redraw()


func height() -> float:
	var teams := _team_ids()
	return TITLE_H + MVP_H + HEAD_H + teams.size() * TEAM_H + rows.size() * ROW_H + FOOT_H + 10.0


func _process(delta: float) -> void:
	if next_draft_in > 0.0:
		next_draft_in = maxf(0.0, next_draft_in - delta)
	if visible:
		queue_redraw()


func _team_ids() -> Array:
	var out := []
	for r in rows:
		if not out.has(int(r.team)):
			out.append(int(r.team))
	# Blue, Green, Red: the order the top bar and scoreboard use.
	var rank := [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED]
	out.sort_custom(func(a, b) -> bool: return rank.find(a) < rank.find(b))
	# The viewer's team first.
	if out.has(my_team):
		out.erase(my_team)
		out.push_front(my_team)
	return out


## Value of a column for a row (what is compared for the gold highlight).
static func column_value(r: Dictionary, key: String) -> float:
	match key:
		"kda":
			return float(r.kills + r.assists) / maxf(1.0, r.deaths)
		"farm":
			return float(r.cs + r.monsters)
		"damage":
			return MatchStats._sum(r.damage_to_champions)
		"taken":
			return MatchStats._sum(r.damage_taken)
		"wards":
			return float(r.wards_placed + r.wards_destroyed)
		"":
			return 0.0
	return float(r.get(key, 0.0))


func _compute_best() -> void:
	_best = {}
	for col in COLUMNS:
		var key: String = col[3]
		if key == "":
			continue
		var b := 0.0
		for r in rows:
			b = maxf(b, column_value(r, key))
		_best[key] = b


static func team_color(t: int) -> Color:
	return Game.team_color(t)


static func team_name(t: int) -> String:
	if Game.is_team(t):
		return "%s team" % Game.team_name(t)
	return "Team %d" % (t + 1)


static func fmt(v: float) -> String:
	var n := int(roundf(v))
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func clock(seconds: float) -> String:
	var t := int(seconds)
	return "%d:%02d" % [t / 60, t % 60]


# ---------------------------------------------------------------- drawing

func _scoreboard_hint() -> String:
	var action := "spectate_scoreboard" if my_team < 0 else "scoreboard"
	return "Hold %s: items and spells   " % Keybinds.label(action)


func _draw() -> void:
	_row_rects.clear()
	var box := DarkRelay.window_style()
	box.bg_color.a = 0.96
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var won := winner_team == my_team
	var title := "Victory" if won else "Defeat"
	if winner_team < 0:
		title = "Match over"
	elif my_team < 0:
		# A spectator has no side: name the winner instead.
		title = "%s wins" % team_name(winner_team)
		won = true
	draw_string(DarkRelay.display_font(true), Vector2(0, 48), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, DarkRelay.FS_HERO, COL_WIN if won else COL_LOSS)
	var sub := "%s   %s" % [map_name, clock(match_seconds)]
	if winner_team >= 0:
		sub += "   %s wins" % team_name(winner_team)
	draw_string(font, Vector2(16, 26), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DarkRelay.TEXT_2)
	var y := TITLE_H
	_draw_mvp(font, y)
	y += MVP_H
	for col in COLUMNS:
		draw_string(font, Vector2(col[1], y + 18), col[0], HORIZONTAL_ALIGNMENT_LEFT, col[2], 12, COL_DIM)
	y += HEAD_H
	for t in _team_ids():
		var col := team_color(t)
		var team_rows := rows.filter(func(r) -> bool: return int(r.team) == t)
		var kills := 0
		for r in team_rows:
			kills += int(r.kills)
		draw_rect(Rect2(6, y + 2, size.x - 12, TEAM_H - 4), Color(col, 0.22))
		var label := team_name(t) + "   %d kills" % kills
		if t == winner_team:
			label += "   Winner"
		draw_string(font, Vector2(16, y + 19), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col.lightened(0.3))
		y += TEAM_H
		for r in team_rows:
			_draw_row(font, r, y, col)
			y += ROW_H
	var hint := _scoreboard_hint()
	if online:
		hint += ("Next draft in %d s   " % int(ceilf(next_draft_in)) if next_draft_in > 0.0 else "Back to the lobby soon   ") + "Esc: leave"
		draw_string(font, Vector2(0, size.y - 14), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, COL_DIM)
	else:
		# The buttons sit on the right of the footer.
		draw_string(font, Vector2(18, size.y - 18), hint.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_DIM)


func _draw_mvp(font: Font, y: float) -> void:
	var r := MatchStats.mvp_of(rows)
	var card := Rect2(14, y + 4, size.x - 28, MVP_H - 12)
	var sb := DarkRelay.panel_style(Color(COL_GOLD, 0.8), 2, 10)
	sb.bg_color = Color(DarkRelay.HULL, 0.9)
	draw_style_box(sb, card)
	if r.is_empty():
		draw_string(font, Vector2(card.position.x + 18, card.position.y + 46), "No MVP this match", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COL_DIM)
		return
	var tcol := team_color(int(r.team))
	draw_string(font, card.position + Vector2(18, 26), "MVP", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_GOLD)
	var name_text: String = r.name + ("  (you)" if _is_me(r) else "")
	_draw_portrait(r, Rect2(card.position + Vector2(18, 32), Vector2(40, 40)), tcol)
	draw_string(font, card.position + Vector2(68, 62), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
	var nx := card.position.x + 68 + font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 12
	draw_string(font, Vector2(nx, card.position.y + 62), "%s   %s" % [r.get("class", ""), team_name(int(r.team))], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
	# Line: K/D/A, score, then the top reasons.
	var right := card.position.x + 470.0
	draw_string(font, Vector2(right, card.position.y + 26), "%d / %d / %d   Score %.1f" % [r.kills, r.deaths, r.assists, r.score], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	for other in rows:
		if other.get("ace", false):
			var ace_text: String = "ACE  %s (%s)%s" % [other.name, team_name(int(other.team)), "  (you)" if _is_me(other) else ""]
			draw_string(font, Vector2(card.position.x, card.position.y + 26), ace_text, HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - 18, 14, COL_ACE)
	var reasons := MatchStats.top_reasons(r, 3)
	var x := right
	for m in reasons:
		var txt: String = "%s  %s" % [REASONS.get(m, m), _reason_value(r, m)]
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 22
		var chip := Rect2(x, card.position.y + 40, w, 26)
		draw_rect(chip, Color(COL_GOLD, 0.12))
		draw_rect(chip, Color(COL_GOLD, 0.5), false, 1.0)
		draw_string(font, Vector2(x + 11, chip.position.y + 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD.lightened(0.4))
		x += w + 8


## The figure behind an MVP reason, for its chip.
func _reason_value(r: Dictionary, metric: String) -> String:
	match metric:
		"kda":
			return "%.1f" % column_value(r, "kda")
		"kill_participation":
			var team_kills := 0
			for o in rows:
				if int(o.team) == int(r.team):
					team_kills += int(o.kills)
			return "%d%%" % mini(100, roundi(100.0 * (r.kills + r.assists) / maxf(1.0, team_kills)))
		"damage":
			return fmt(column_value(r, "damage"))
		"frontline":
			return fmt(column_value(r, "taken") + r.damage_mitigated)
		"support":
			return fmt(r.healing_allies + r.shielding_allies)
		"objectives":
			return "%d + %d" % [r.towers, r.objectives]
		"gold":
			return fmt(r.gold_earned)
		"farm":
			return str(int(column_value(r, "farm")))
		"crowd_control":
			return "%.1f s" % r.cc_seconds
		"vision":
			return str(int(column_value(r, "wards")))
	return ""


func _is_me(r: Dictionary) -> bool:
	return int(r.id) == me_id


## Row `r`'s Voyager portrait (AbilityIcons.portrait, from the row's
## "champion" resource path) with a 3 px team edge on its left.
func _draw_portrait(r: Dictionary, rect: Rect2, col: Color) -> void:
	draw_rect(rect, DarkRelay.HULL)
	var path: String = r.get("champion", "")
	var d = load(path) if path != "" and ResourceLoader.exists(path) else null
	if d is ChampionData:
		draw_texture_rect(AbilityIcons.portrait(d), rect, false)
	draw_rect(rect, Color(DarkRelay.UI_LINE, 0.35), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), col)


func _draw_row(font: Font, r: Dictionary, y: float, col: Color) -> void:
	var rect := Rect2(6, y, size.x - 12, ROW_H)
	_row_rects.append([rect, r])
	if _is_me(r):
		draw_rect(rect, Color(1, 1, 1, 0.07))
	if r.get("mvp", false):
		draw_rect(rect, Color(COL_GOLD, 0.08))
	var base := y + 21
	var c0: Array = COLUMNS[0]
	_draw_portrait(r, Rect2(c0[1] - 4, y + 3, ROW_H - 6, ROW_H - 6), col)
	var name_text: String = r.name + ("  (you)" if _is_me(r) else "")
	draw_string(font, Vector2(c0[1] + 28, base), name_text, HORIZONTAL_ALIGNMENT_LEFT, c0[2] - 28, 15, Color(1, 1, 1))
	if r.get("mvp", false) or r.get("ace", false):
		var nw := minf(font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, c0[2] - 68)
		var badge := "MVP" if r.get("mvp", false) else "ACE"
		var bcol := COL_GOLD if r.get("mvp", false) else COL_ACE
		draw_string(font, Vector2(c0[1] + 34 + nw, base), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, bcol)
	_cell(font, 1, base, str(r.level), "level", r)
	_cell(font, 2, base, "%d / %d / %d" % [r.kills, r.deaths, r.assists], "", r)
	_cell(font, 3, base, "%.1f" % column_value(r, "kda"), "kda", r)
	_cell(font, 4, base, str(int(column_value(r, "farm"))), "farm", r)
	_cell(font, 5, base, fmt(r.gold_earned), "gold_earned", r)
	_draw_damage(font, r, y)
	_cell(font, 7, base, fmt(column_value(r, "taken")), "taken", r)
	_cell(font, 8, base, fmt(r.damage_mitigated), "damage_mitigated", r)
	_cell(font, 9, base, fmt(r.healing), "healing", r)
	_cell(font, 10, base, fmt(r.shielding), "shielding", r)
	_cell(font, 11, base, "%.0f s" % r.cc_seconds, "cc_seconds", r)
	_cell(font, 12, base, str(r.towers), "towers", r)
	_cell(font, 13, base, str(r.objectives), "objectives", r)
	_cell(font, 14, base, str(int(column_value(r, "wards"))), "wards", r)
	_cell(font, 15, base, "%.1f" % r.score, "score", r)


## One number in column `i`; gold when it is the best in the match.
func _cell(font: Font, i: int, base: float, text: String, key: String, r: Dictionary) -> void:
	var col: Array = COLUMNS[i]
	var tint := Color(1, 1, 1)
	if key != "" and _best.get(key, 0.0) > 0.0 and is_equal_approx(column_value(r, key), _best[key]):
		tint = COL_GOLD
	draw_string(font, Vector2(col[1], base), text, HORIZONTAL_ALIGNMENT_LEFT, col[2], 15, tint)


## Total damage to champions, with a bar split by damage type, scaled to the
## best total in the match.
func _draw_damage(font: Font, r: Dictionary, y: float) -> void:
	var col: Array = COLUMNS[6]
	var total := column_value(r, "damage")
	var best: float = _best.get("damage", 0.0)
	var tint := COL_GOLD if best > 0.0 and is_equal_approx(total, best) else Color(1, 1, 1)
	draw_string(font, Vector2(col[1], y + 21), fmt(total), HORIZONTAL_ALIGNMENT_LEFT, 62, 15, tint)
	var bar := Rect2(col[1] + 64, y + 11, col[2] - 70, 9)
	draw_rect(bar, Color(DarkRelay.HULL_EDGE, 0.8))
	if best <= 0.0:
		return
	var x := bar.position.x
	for k in 3:
		var w: float = bar.size.x * float(r.damage_to_champions[k]) / best
		if w > 0.0:
			draw_rect(Rect2(x, bar.position.y, w, bar.size.y), DMG_COLORS[k])
			x += w


func _get_tooltip(at: Vector2) -> String:
	for e in _row_rects:
		if (e[0] as Rect2).has_point(at):
			return breakdown(e[1])
	return ""


## Every number for one row, for its hover tooltip.
func breakdown(r: Dictionary) -> String:
	var lines := []
	lines.append("%s (%s)" % [r.name, r.get("class", "")])
	lines.append("Damage to Voyagers: %s  (%s kinetic, %s energy, %s true)" % [
		fmt(column_value(r, "damage")), fmt(r.damage_to_champions[0]), fmt(r.damage_to_champions[1]), fmt(r.damage_to_champions[2])])
	lines.append("Total damage: %s   To structures: %s" % [fmt(r.damage_total), fmt(r.damage_to_structures)])
	lines.append("Damage taken: %s  (%s kinetic, %s energy, %s true)   Mitigated: %s" % [
		fmt(column_value(r, "taken")), fmt(r.damage_taken[0]), fmt(r.damage_taken[1]), fmt(r.damage_taken[2]), fmt(r.damage_mitigated)])
	lines.append("Healing: %s (%s on allies)   Shielding: %s (%s on allies)" % [
		fmt(r.healing), fmt(r.healing_allies), fmt(r.shielding), fmt(r.shielding_allies)])
	lines.append("Minions: %d   Monsters: %d   Gold earned: %s" % [r.cs, r.monsters, fmt(r.gold_earned)])
	lines.append("Towers: %d   Objectives: %d   Wards placed: %d   Wards destroyed: %d" % [
		r.towers, r.objectives, r.wards_placed, r.wards_destroyed])
	var extras := "Largest spree: %d   Largest multi-kill: %d   Time dead: %s" % [
		r.largest_spree, r.largest_multi_kill, clock(r.time_dead)]
	if r.get("first_blood", false):
		extras += "   First blood"
	lines.append(extras)
	var parts: Dictionary = r.get("parts", {})
	var bits := []
	for m in parts:
		if parts[m] > 0.0:
			bits.append("%s %.1f" % [REASONS.get(m, m), parts[m]])
	lines.append("MVP score %.1f: %s" % [r.get("score", 0.0), ", ".join(bits)])
	return "\n".join(lines)
