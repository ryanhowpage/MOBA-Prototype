class_name Scoreboard
extends Control
## Hold Tab to see every champion in the match, grouped by team: level, K/D,
## CS, gold, utility spells (dimmed with a countdown once a spell has been
## seen used) and items. Also shown when the match ends. Works for any number of
## champions per team, with the map's name in the header. Read-only.

const WIDTH := 1080.0
const ROW_H := 34.0
const HEADER_H := 30.0
const TEAM_H := 30.0
const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const COL_GOLD := Color(1.0, 0.85, 0.35)
const COL_DIM := Color(0.72, 0.74, 0.8)
## Column x positions: champion, level, K/D/A, CS, gold, spells, items.
const COLS := [16.0, 250.0, 310.0, 390.0, 450.0, 530.0, 646.0]

var champ = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		var h := _height()
		if not is_equal_approx(size.y, h):
			size = Vector2(WIDTH, h)
		queue_redraw()


func _teams() -> Array:
	var out := [[], []]
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			out[u.team].append(u)
	return out


func _height() -> float:
	var t := _teams()
	return HEADER_H + 2 * TEAM_H + (t[0].size() + t[1].size()) * ROW_H + 12.0


func _draw() -> void:
	var box := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.7), 2, 14)
	box.bg_color.a = 0.94
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var headers := ["Champion", "Level", "K/D/A", "CS", "Gold", "Spells", "Items"]
	for i in headers.size():
		draw_string(font, Vector2(COLS[i], 21), headers[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
	var y := HEADER_H
	var teams := _teams()
	# Map name, top right (the map in play; before one is built, the default
	# for the team size: bots fill every slot, so the bigger team is the size).
	var map := MatchSetup.map_name(maxi(teams[0].size(), teams[1].size()), Game.map_id)
	draw_string(font, Vector2(0, 21), map, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 13, DarkRelay.UI_LINE)
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var col := COL_BLUE if t == Game.TEAM_BLUE else COL_RED
		var kills := 0
		for c in teams[t]:
			kills += c.kills
		draw_rect(Rect2(6, y + 2, size.x - 12, TEAM_H - 4), Color(col, 0.22))
		var title := ("Blue team" if t == Game.TEAM_BLUE else "Red team") + "   %d kills   %d towers left" % [kills, _towers_left(t)]
		draw_string(font, Vector2(16, y + 21), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col.lightened(0.3))
		y += TEAM_H
		for c in teams[t]:
			_draw_row(font, c, y, col)
			y += ROW_H


func _towers_left(t: int) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.alive and u.team == t:
			n += 1
	return n


func _draw_row(font: Font, c, y: float, col: Color) -> void:
	var me: bool = c == champ
	if me:
		draw_rect(Rect2(6, y, size.x - 12, ROW_H), Color(1, 1, 1, 0.07))
	var base := y + 22
	draw_circle(Vector2(COLS[0] + 8, y + ROW_H / 2.0), 7.0, col)
	var name_text: String = c.unit_name + ("  (you)" if me else "")
	draw_string(font, Vector2(COLS[0] + 24, base), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1) if c.alive else COL_DIM)
	var sub: String = c.data.champion_class if c.alive else "respawn %d" % int(ceilf(c.respawn_left))
	draw_string(font, Vector2(COLS[0] + 24 + font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10, base), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_DIM)
	draw_string(font, Vector2(COLS[1], base), str(c.level), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[2], base), "%d/%d/%d" % [c.kills, c.deaths, c.assists], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[3], base), str(c.cs), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[4], base), str(c.gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_GOLD)
	_draw_spells(font, c, Vector2(COLS[5], y + 5))
	_draw_items(font, c, Vector2(COLS[6], y + 5))


## The champion's two utility spells. A spell's cooldown shows once it has
## been used (your own always), as with abilities under the health bar.
func _draw_spells(font: Font, c, at: Vector2) -> void:
	var w := 52.0
	for i in c.spells.size():
		var sp: SpellData = c.spells[i]
		var r := Rect2(at.x + i * (w + 4), at.y, w, ROW_H - 10)
		draw_rect(r, DarkRelay.HULL.lerp(sp.color, 0.15))
		var left: float = c.spell_cooldown(i) if (c == champ or c.seen_spells.has(i)) else 0.0
		if left > 0.0:
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_string(font, Vector2(r.position.x, r.position.y + 17), str(int(ceilf(left))), HORIZONTAL_ALIGNMENT_CENTER, w, 13, COL_DIM)
		else:
			draw_string(font, Vector2(r.position.x, r.position.y + 16), sp.short_name, HORIZONTAL_ALIGNMENT_CENTER, w, 11, sp.color.lightened(0.3))
		draw_rect(r, Color(sp.color, 0.6), false, 1.0)


## One small box per item slot (six, then the ward slot) with a short name.
func _draw_items(font: Font, c, at: Vector2) -> void:
	if c.inventory == null:
		return
	var inv: Inventory = c.inventory
	var w := 56.0
	var x := at.x
	for idx in Inventory.ITEM_SLOTS + 1:
		var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		if slot == Inventory.WARD_SLOT:
			x += 8
		var r := Rect2(x, at.y, w, ROW_H - 10)
		draw_rect(r, DarkRelay.HULL)
		var it: ItemData = inv.get_slot(slot)
		if it != null and it.icon != null:
			var side := minf(r.size.x, r.size.y) - 2.0
			draw_texture_rect(it.icon, Rect2(r.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		elif it != null:
			draw_string(font, Vector2(r.position.x + 2, r.position.y + 16), _short(it.display_name), HORIZONTAL_ALIGNMENT_CENTER, w - 4, 11, Color(1, 1, 1))
		draw_rect(r, Color(0.35, 0.37, 0.45), false, 1.0)
		x += w + 4


## Fallback for items without an icon: "Failsafe Barrier" -> "Failsafe",
## "Strafe Thrusters" -> "Strafe": short enough for a 56 px box.
func _short(n: String) -> String:
	if n.length() <= 9:
		return n
	var words := n.split(" ")
	return words[0].substr(0, 9)
