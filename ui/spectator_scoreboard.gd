class_name SpectatorScoreboard
extends Control
## The spectator's scoreboard along the bottom of the screen, laid out like a
## broadcast scoreboard (ui/spectator_hud.gd builds it).
##
## Two teams: the teams face each other across the middle. Each row is one
## Voyager, mirrored on the right: portrait (with level and respawn timer)
## next to the middle, then utility spells, name with health and mana, K/D/A,
## CS and items toward the edges. The number key that follows that Voyager
## sits in the middle column. The header strip carries each team's kills, net
## worth (with the gold lead) and towers left.
## Three teams (The Delta): one block per team side by side, the same facts
## in two lines per row.
##
## Click a row to follow that Voyager (voyager_clicked); hover an item for
## its name. The HUD feeds it `order` (every Voyager, team by team, in number
## key order) and `following` each frame, and places and scales it.

signal voyager_clicked(c)

## Full width in pixels at scale 1 (the HUD shrinks it on narrow screens).
const WIDTH := 1100.0
const WIDTH_THREE := 1140.0
const HEADER_H := 34.0
## The names of the columns, under the header.
const NAMES_H := 16.0
const ROW_H := 38.0
const ROW_H_THREE := 44.0
## The middle column between the two teams (number keys).
const MID := 40.0
const ITEM := 24.0
const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_GOLD := DarkRelay.GOLD
const COL_HP := Color(0.35, 0.85, 0.4)
const COL_MANA := Color(0.35, 0.6, 1.0)

## Every Voyager in number key order (team by team, display order).
var order: Array = []
## The Voyager the camera follows, or null.
var following = null
## [Rect2, Voyager] for clicks, [Rect2, ItemData] for item tooltips; rebuilt
## by every draw.
var _row_hits: Array = []
var _item_hits: Array = []


## Thirty looks a second: numbers and bars that nobody can tell from more.
var _rate := RedrawRate.new(30.0)
## The board is drawn again only when _state() differs, and four times a second
## in case something else about it changed (a portrait that finished loading, a
## rebound key). Health and mana change all the time, so they have a layer of
## their own.
var _drawn := []
var _safety := RedrawRate.new(4.0)
var _panel: StyleBoxFlat
var _bars := Bars.new()


## The health and mana bars, over the board.
class Bars extends Control:
	## [Voyager, health bar, mana bar (no size without mana), fills from the
	## right]; the board lists the living ones every time it is drawn.
	var rows: Array = []
	var _drawn := PackedFloat32Array()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Draws again if a bar has moved.
	func refresh() -> void:
		var now := PackedFloat32Array()
		for row in rows:
			if is_instance_valid(row[0]):
				now.append(row[0].hp / maxf(row[0].max_hp, 1.0))
				now.append(row[0].mana_ratio())
		if now != _drawn:
			_drawn = now
			queue_redraw()

	func _draw() -> void:
		for row in rows:
			var c = row[0]
			if not is_instance_valid(c):
				continue
			_bar(row[1], c.hp / maxf(c.max_hp, 1.0), COL_HP, row[3])
			if row[2].has_area():
				_bar(row[2], c.mana_ratio(), SharkbiteKit.BAR_COLOR if c.shark != null else COL_MANA, row[3])

	## A bar filling from the middle outward (left team: from the right edge).
	func _bar(r: Rect2, ratio: float, col: Color, from_right: bool) -> void:
		draw_rect(r, Color(0, 0, 0, 0.6))
		var w := r.size.x * clampf(ratio, 0.0, 1.0)
		draw_rect(Rect2(r.end.x - w if from_right else r.position.x, r.position.y, w, r.size.y), col)


func _ready() -> void:
	_panel = DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.55), 1, 10)
	_panel.bg_color.a = 0.86
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Item names show on hover (_get_tooltip needs some tooltip text set).
	tooltip_text = " "
	add_child(_bars)


## The unscaled size for these teams.
static func size_for(teams: Array, voyagers: Array) -> Vector2:
	var rows := 1
	for t in teams:
		rows = maxi(rows, voyagers.filter(func(c): return c.team == t).size())
	if teams.size() >= 3:
		return Vector2(WIDTH_THREE, 30.0 + rows * ROW_H_THREE + 8.0)
	return Vector2(WIDTH, HEADER_H + NAMES_H + rows * ROW_H + 8.0)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not _rate.due():
		return
	var state := _state()
	if state != _drawn or _safety.due():
		_drawn = state
		queue_redraw()
	_bars.refresh()


## Everything on the board that can change during a match, but for the bars.
func _state() -> Array:
	var totals := _totals()
	var out := [size, following]
	var teams: Array = Scoreboard.display_teams()
	for t in teams:
		out.append_array([t, Game.team_color(t), Game.team_name(t), Game.eliminated.has(t),
			totals[1][t], totals[2][t], Scoreboard.fmt_gold(totals[0][t])])
		for other in teams:
			var lead: int = totals[0][t] - totals[0][other]
			out.append(Scoreboard.fmt_gold(lead) if lead > 0 else "")
	for c in order:
		out.append_array([c, c.team, c.data, c.player_name, c.unit_name, c.bond_badges, c.alive, ceili(c.respawn_left),
			c.kills, c.deaths, c.assists, c.cs, c.level, c.uses_mana()])
		if "spells" in c:
			for i in mini(c.spells.size(), 2):
				out.append(c.spells[i])
				out.append(c.seen_spells.has(i) and c.spell_cooldown(i) > 0.0)
		if c.inventory != null:
			for slot in Inventory.ITEM_SLOTS:
				out.append(c.inventory.get_slot(slot))
			out.append(c.inventory.get_slot(Inventory.WARD_SLOT))
	return out


func _draw() -> void:
	_row_hits.clear()
	_item_hits.clear()
	_bars.rows.clear()
	var teams: Array = Scoreboard.display_teams()
	var totals := _totals()
	var gold: Array = totals[0]
	var kills: Array = totals[1]
	var towers: Array = totals[2]
	var font := get_theme_default_font()
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	if teams.size() >= 3:
		_draw_three(font, teams, gold, kills, towers)
	elif teams.size() == 2:
		_draw_two(font, teams, gold, kills, towers)
	_bars.queue_redraw()


## Reserve the measured facts and an eight-pixel gap before fitting the name.
static func _name_width(font: Font, available: float, facts: String, fs: int) -> float:
	var used := font.get_string_size(facts, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return floorf(available - used - 8.0)


static func _fit_header(font: Font, team: String, out: bool, fs: int, width: float) -> String:
	var suffix := "  (out)" if out else ""
	var text := team + suffix
	while font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		if team.is_empty():
			return suffix.strip_edges()
		team = team.left(-1)
		text = team + "…" + suffix
	return text


# ------------------------------------------------------------ two teams

## X of a box `w` wide whose inner edge sits `d` pixels from the middle
## column, on the left (side 0) or right (side 1) team's half.
func _x(side: int, d: float, w: float) -> float:
	var cx := size.x / 2.0
	return cx - MID / 2.0 - d - w if side == 0 else cx + MID / 2.0 + d


## Net worth, kills and original towers standing, each by team.
static func _totals() -> Array:
	var gold := [0, 0, 0]
	var kills := [0, 0, 0]
	var towers := [0, 0, 0]
	for u in Game.voyagers:
		if is_instance_valid(u) and Game.is_team(u.team):
			gold[u.team] += Scoreboard.net_worth(u)
			kills[u.team] += u.kills
	for tower in Game.towers:
		if is_instance_valid(tower) and Game.is_team(tower.team) and tower.alive and not tower.is_recaptured:
			towers[tower.team] += 1
	return [gold, kills, towers]


func _draw_two(font: Font, teams: Array, gold: Array, kills: Array, towers: Array) -> void:
	var cx := size.x / 2.0
	draw_line(Vector2(cx, 6), Vector2(cx, size.y - 6), Color(DarkRelay.UI_LINE, 0.25), 1.0)
	draw_line(Vector2(10, HEADER_H), Vector2(size.x - 10, HEADER_H), Color(DarkRelay.UI_LINE, 0.25), 1.0)
	for side in 2:
		var t: int = teams[side]
		var col := Game.team_color(t)
		var al := HORIZONTAL_ALIGNMENT_RIGHT if side == 0 else HORIZONTAL_ALIGNMENT_LEFT
		var far := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		# Header: kills next to the middle, then gold (and lead), towers, and
		# the team name at the outer edge.
		draw_string(font, Vector2(_x(side, 4, 56), 27), str(kills[t]), al, 56, 24, col.lightened(0.25))
		var lead: int = gold[t] - gold[teams[1 - side]]
		var gold_text := Scoreboard.fmt_gold(gold[t]) + ("  +" + Scoreboard.fmt_gold(lead) if lead > 0 else "")
		_coin(Vector2(_x(side, 72, 12) + 6, 18))
		draw_string(font, Vector2(_x(side, 90, 130), 23), gold_text, al, 130, 15,
			COL_GOLD if lead <= 0 else COL_GOLD.lightened(0.2))
		_tower_glyph(Vector2(_x(side, 236, 12) + 6, 18), col)
		var tower_text := "%d Tower%s" % [towers[t], "" if towers[t] == 1 else "s"]
		draw_string(font, Vector2(_x(side, 254, 90), 23), tower_text, al, 90, 15, Color(1, 1, 1))
		# Towers are the last fact, aligned toward the middle on either side.
		var edge := cx - MID / 2.0 - 10.0
		var name_w := _name_width(font, edge - 254.0, tower_text, 15)
		var name_text := _fit_header(font, Game.team_name(t), Game.eliminated.has(t), 16, name_w)
		draw_string(font, Vector2(_x(side, edge - name_w, name_w), 23), name_text, far, name_w, 16, col.lightened(0.3))
		var names_y := HEADER_H + 14.0
		var p := ROW_H - 4.0
		draw_string(font, Vector2(_x(side, p + 190, 74), names_y), "K/D/A", HORIZONTAL_ALIGNMENT_CENTER, 74, 12, COL_DIM)
		draw_string(font, Vector2(_x(side, p + 266, 40), names_y), "CS", HORIZONTAL_ALIGNMENT_CENTER, 40, 12, COL_DIM)
		draw_string(font, Vector2(_x(side, p + 304, 80), names_y), "Items", al, 80, 12, COL_DIM)
		var y := HEADER_H + NAMES_H + 4.0
		for c in order:
			if c.team != t:
				continue
			_draw_row_two(font, c, side, y, col)
			y += ROW_H


func _draw_row_two(font: Font, c, side: int, y: float, col: Color) -> void:
	var half := Rect2(_x(side, 0, size.x / 2.0 - MID / 2.0 - 8), y, size.x / 2.0 - MID / 2.0 - 8, ROW_H - 2)
	var hit := half.merge(Rect2(_x(side, -MID / 2.0, MID / 2.0), y, MID / 2.0, ROW_H - 2))
	_row_hits.append([hit, c])
	if c == following:
		draw_rect(hit, Color(col, 0.24))
	var al := HORIZONTAL_ALIGNMENT_RIGHT if side == 0 else HORIZONTAL_ALIGNMENT_LEFT
	# Number key in the middle column.
	var key := key_label(order.find(c))
	draw_string(font, Vector2(_x(side, -MID / 2.0 + 2, MID / 2.0 - 4), y + 23), key, al, MID / 2.0 - 4, 12, COL_DIM)
	var p := ROW_H - 4.0
	_portrait(font, c, Rect2(_x(side, 2, p), y + 1, p, p), col)
	_spells(font, c, Vector2(_x(side, p + 8, 16), y + 2))
	# Name, then health (and mana) under it, or the respawn timer.
	var nx := _x(side, p + 30, 150)
	_name(font, c, nx, y, 150, al)
	if c.alive:
		_bars.rows.append([c, Rect2(nx, y + 20, 150, 7), Rect2(nx, y + 29, 150, 4) if c.uses_mana() else Rect2(), side == 0])
	else:
		draw_string(font, Vector2(nx, y + 31), "Respawn %ds" % int(ceilf(maxf(c.respawn_left, 0.0))), al, 150, 12, COL_DIM)
	draw_string(font, Vector2(_x(side, p + 190, 74), y + 24), "%d/%d/%d" % [c.kills, c.deaths, c.assists],
		HORIZONTAL_ALIGNMENT_CENTER, 74, 15, Color(1, 1, 1))
	draw_string(font, Vector2(_x(side, p + 266, 40), y + 24), str(c.cs), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, COL_DIM)
	# Items: slot 1 nearest the middle, the ward slot outermost.
	var d := p + 304.0
	for idx in Inventory.ITEM_SLOTS + 1:
		var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		if slot == Inventory.WARD_SLOT:
			d += 4.0
		_item(font, c, slot, Rect2(_x(side, d, ITEM), y + (ROW_H - 2 - ITEM) / 2.0, ITEM, ITEM))
		d += ITEM + 2.0


# ---------------------------------------------------------- three teams

func _draw_three(font: Font, teams: Array, gold: Array, kills: Array, towers: Array) -> void:
	var gap := 10.0
	var bw := (size.x - gap * (teams.size() + 1)) / teams.size()
	for i in teams.size():
		var t: int = teams[i]
		var col := Game.team_color(t)
		var x0 := gap + i * (bw + gap)
		var out := Game.eliminated.has(t)
		draw_rect(Rect2(x0, 6, bw, 24), Color(col, 0.14))
		var facts := "%d Kills   %s   %d Towers" % [kills[t], Scoreboard.fmt_gold(gold[t]), towers[t]]
		var name_w := _name_width(font, bw - 16.0, facts, 13)
		var name_text := _fit_header(font, Game.team_name(t), out, 15, name_w)
		draw_string(font, Vector2(x0 + 8, 23), name_text, HORIZONTAL_ALIGNMENT_LEFT, name_w, 15, col.lightened(0.3))
		draw_string(font, Vector2(x0 + 16 + name_w, 23), facts, HORIZONTAL_ALIGNMENT_RIGHT, bw - 24 - name_w, 13, Color.WHITE)
		var y := 34.0
		for c in order:
			if c.team != t:
				continue
			var row := Rect2(x0, y, bw, ROW_H_THREE - 2)
			_row_hits.append([row, c])
			if c == following:
				draw_rect(row, Color(col, 0.24))
			draw_string(font, Vector2(x0 + 2, y + 26), key_label(order.find(c)), HORIZONTAL_ALIGNMENT_CENTER, 14, 12, COL_DIM)
			var p := ROW_H_THREE - 6.0
			_portrait(font, c, Rect2(x0 + 18, y + 2, p, p), col)
			var tx := x0 + 18 + p + 6
			var right := x0 + bw - 6
			_name(font, c, tx, y, 150, HORIZONTAL_ALIGNMENT_LEFT)
			draw_string(font, Vector2(right - 120, y + 15), "%d/%d/%d   %d CS" % [c.kills, c.deaths, c.assists, c.cs],
				HORIZONTAL_ALIGNMENT_RIGHT, 120, 13, Color(1, 1, 1))
			if c.alive:
				_bars.rows.append([c, Rect2(tx, y + 24, 96, 7), Rect2(tx, y + 33, 96, 4) if c.uses_mana() else Rect2(), false])
			else:
				draw_string(font, Vector2(tx, y + 35), "Respawn %ds" % int(ceilf(maxf(c.respawn_left, 0.0))), HORIZONTAL_ALIGNMENT_LEFT, 96, 12, COL_DIM)
			var ix := right - (Inventory.ITEM_SLOTS + 1) * 22.0 - 4.0
			for idx in Inventory.ITEM_SLOTS + 1:
				var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
				if slot == Inventory.WARD_SLOT:
					ix += 4.0
				_item(font, c, slot, Rect2(ix, y + 20, 20, 20))
				ix += 22.0
			y += ROW_H_THREE


# ------------------------------------------------------------- pieces

## The number key shown for list position `i` ("1".."9", "0", or the player's
## own binding), "" past the tenth.
static func key_label(i: int) -> String:
	if i < 0 or i >= Keybinds.SPECTATE_FOLLOW.size():
		return ""
	return Keybinds.short_label(Keybinds.SPECTATE_FOLLOW[i], "")


## The player's name with their bond marks beside it.
func _name(font: Font, c, x: float, y: float, w: float, al: HorizontalAlignment) -> void:
	var marks := MatchBonds.KINDS.filter(func(kind: String) -> bool:
		return c.bond_badges & (Champion.RIVAL_BADGE if kind == "rival" else Champion.SQUAD_BADGE))
	var room := w - marks.size() * 15.0
	var text := FollowPanel._fit(font, SpectatorHud._name_of(c), 13, room)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var right := al == HORIZONTAL_ALIGNMENT_RIGHT
	draw_string(font, Vector2(x + w - tw if right else x, y + 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1) if c.alive else COL_DIM)
	for i in marks.size():
		var d := tw + 10.0 + i * 15.0
		Champion.BOND_ICONS.draw(self, marks[i], Vector2(x + w - d if right else x + d, y + 10), 5.5, Champion.BOND_ICONS.COLORS[marks[i]])


func _portrait(font: Font, c, r: Rect2, col: Color) -> void:
	draw_rect(r, DarkRelay.HULL)
	var tex: Texture2D = AbilityIcons.portrait(c.data) if c.data != null else null
	if tex != null:
		draw_texture_rect(tex, r, false, Color(1, 1, 1) if c.alive else Color(0.35, 0.35, 0.4))
	DrawShapes.frame(self, r, Color(col, 0.9), 2.0 if c == following else 1.0)
	if not c.alive and c.respawn_left > 0.0:
		draw_string(font, Vector2(r.position.x, r.get_center().y + 6), str(int(ceilf(c.respawn_left))),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(1, 1, 1))
	# Level badge in the bottom corner.
	var lv := Rect2(r.end.x - 15, r.end.y - 12, 15, 12)
	draw_rect(lv, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(lv.position.x, lv.end.y - 2), str(c.level), HORIZONTAL_ALIGNMENT_CENTER, lv.size.x, 10, Color(1, 1, 1))


## The two utility spells as small stacked icons; one darkens with its
## cooldown once it has been seen used.
func _spells(font: Font, c, at: Vector2) -> void:
	if not ("spells" in c):
		return
	for i in mini(c.spells.size(), 2):
		var sp: SpellData = c.spells[i]
		if sp == null:
			continue
		var r := Rect2(at.x, at.y + i * 17.0, 16, 16)
		draw_rect(r, DarkRelay.HULL.lerp(sp.color, 0.35))
		var icon := AbilityIcons.spell(sp)
		if icon != null:
			draw_texture_rect(icon, r, false)
		var left: float = c.spell_cooldown(i) if c.seen_spells.has(i) else 0.0
		if left > 0.0:
			draw_rect(r, Color(0, 0, 0, 0.6))
		if icon == null:
			draw_string(font, Vector2(r.position.x, r.position.y + 12), sp.short_name.left(1), HORIZONTAL_ALIGNMENT_CENTER, 16, 10,
				sp.color.lightened(0.4) if left <= 0.0 else COL_DIM)
		DrawShapes.frame(self, r, Color(sp.color, 0.7), 1.0)


func _item(font: Font, c, slot: int, r: Rect2) -> void:
	draw_rect(r, DarkRelay.HULL)
	var it: ItemData = c.inventory.get_slot(slot) if c.inventory != null else null
	if it != null:
		_item_hits.append([r, it])
		if it.icon != null:
			draw_texture_rect(it.icon, r.grow(-1), false)
		else:
			draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.7), it.display_name.left(2),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color(1, 1, 1))
	DrawShapes.frame(self, r, Color(0.35, 0.37, 0.45), 1.0)


func _coin(at: Vector2) -> void:
	DrawShapes.circle(self, at, 6.0, COL_GOLD)
	DrawShapes.circle(self, at, 3.0, COL_GOLD.darkened(0.45))


func _tower_glyph(at: Vector2, col: Color) -> void:
	DrawShapes.corners(self, PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 6), at + Vector2(-6, 6)]), col.lightened(0.2))


static func _short(s: String, n: int) -> String:
	return s if s.length() <= n else s.left(n - 1) + "…"


## The Voyager whose row is under `at` (scoreboard coordinates), or null.
func voyager_at(at: Vector2):
	for h in _row_hits:
		if (h[0] as Rect2).has_point(at):
			return h[1]
	return null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c = voyager_at(event.position)
		if c != null:
			voyager_clicked.emit(c)
			accept_event()


func _get_tooltip(at_position: Vector2) -> String:
	for h in _item_hits:
		if (h[0] as Rect2).has_point(at_position):
			return (h[1] as ItemData).display_name
	var c = voyager_at(at_position)
	if c == null:
		return ""
	return "\n".join([SpectatorHud._name_of(c)] + MatchBonds.with(c, order).map(func(b: Dictionary) -> String:
		return "%s. %s." % [MatchBonds.line(b, c), MatchBonds.about(b)]))
