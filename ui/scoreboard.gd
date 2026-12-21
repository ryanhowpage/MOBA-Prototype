class_name Scoreboard
extends Control
## Hold Tab to see every champion in the match, grouped by team: level, K/D,
## kill streak bounty (a gold badge by the name, see BountyRules), CS, gold, utility spells (dimmed with a countdown once a spell has been
## seen used) and items. Also shown when the match ends. Works for any number of
## champions per team, with the map's name in the header. Read-only.
##
## Gold is net worth: unspent gold plus the price of the items held, so buying
## an item doesn't look like losing gold. It only adds up what the rows already
## show (everyone's gold and items), so it reveals nothing new. A strip at the
## top compares the teams' totals (two, or three in 3v3v3) and names who
## leads, and by how much (over the next-richest team).

const WIDTH := 1080.0
const ROW_H := 34.0
const TITLE_H := 30.0
const SUMMARY_H := 50.0
const HEADER_H := 24.0
const TEAM_H := 30.0
const FOOT_H := 22.0
const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const COL_GOLD := DarkRelay.GOLD
const COL_DIM := Color(0.72, 0.74, 0.8)
## Column x positions: champion, level, K/D/A, CS, gold, spells, items.
## Level and CS are centered on their x, gold is right-aligned to GOLD_RIGHT.
const COLS := [16.0, 270.0, 310.0, 410.0, 440.0, 536.0, 650.0]
const GOLD_RIGHT := 512.0
## Voyager portrait at the start of each row (AbilityIcons.portrait), and
## where the name starts after it.
const PORTRAIT := 30.0
const NAME_X := 52.0
## A lead smaller than this reads as "Even".
const EVEN_GOLD := 100

var champ = null


## Item boxes drawn this frame: [Rect2, ItemData, owner], for hover tooltips.
var _item_boxes: Array = []
## [Rect2, SpellData, champion] per utility spell icon drawn this frame (tooltips).
var _spell_boxes: Array = []
## [Rect2, ReactorPageOption, champion] per Reactor Module icon drawn this frame.
var _module_boxes: Array = []


var _panel: StyleBoxFlat


func _ready() -> void:
	_panel = DarkRelay.window_style()
	_panel.bg_color.a = 0.94
	# Passes clicks through, but takes hovers so items (yours and the
	# enemy's) show what they do.
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = " "
	# Draw over the rest of the HUD (the controls reminder, the item bar).
	z_index = 10


func _process(_delta: float) -> void:
	if visible:
		var h := _height()
		if not is_equal_approx(size.y, h):
			# Stay centered on screen as rows come and go.
			offset_top = -h / 2.0
			offset_bottom = h / 2.0
			size = Vector2(WIDTH, h)
		var view := get_viewport_rect().size
		pivot_offset = size * 0.5
		scale = Vector2.ONE * minf(1.0, minf((view.x - 16.0) / WIDTH, (view.y - 16.0) / h))
		queue_redraw()


## Gold in short form, the same everywhere: 850, 2.7k, 12.3k, 104k.
static func fmt_gold(n: int) -> String:
	var a := absi(n)
	var neg := "-" if n < 0 else ""
	if a < 1000:
		return neg + str(a)
	if a < 100000:
		return neg + "%.1fk" % (a / 1000.0)
	return neg + "%dk" % roundi(a / 1000.0)


## Unspent gold plus the price of every item held (stacks count each one).
static func net_worth(c) -> int:
	var total: int = c.gold
	if c.inventory != null:
		var inv: Inventory = c.inventory
		for idx in Inventory.ITEM_SLOTS + 1:
			var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
			var it: ItemData = inv.get_slot(slot)
			if it != null:
				total += it.cost * inv.count_at(slot)
	return total


## Net worth of every champion on `team`, added up.
static func team_gold(team: int) -> int:
	var total := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			total += net_worth(u)
	return total


## The teams in play in the order every HUD panel lists them: in 3v3v3 Blue,
## Green, Red (left to right on the top bar and the gold strip, the order
## their bases sit on the map); otherwise Blue, Red.
static func display_teams() -> Array:
	var order := [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED] if Game.team_count > 2 else [Game.TEAM_BLUE, Game.TEAM_RED]
	return order.filter(func(t) -> bool: return Game.teams().has(t))


func _teams(gold := [0, 0, 0], towers := [0, 0, 0]) -> Array:
	var teams := [[], [], []]
	for u in Game.units:
		if not is_instance_valid(u) or not Game.is_team(u.team):
			continue
		if u.is_champion:
			teams[u.team].append(u)
			gold[u.team] += net_worth(u)
		elif u is Tower and u.alive:
			towers[u.team] += 1
	return teams


func _height() -> float:
	var rows := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and Game.is_team(u.team):
			rows += 1
	return TITLE_H + SUMMARY_H + HEADER_H + Game.team_count * TEAM_H + rows * ROW_H + FOOT_H + 6.0


func _draw() -> void:
	_item_boxes.clear()
	_spell_boxes.clear()
	_module_boxes.clear()
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var gold := [0, 0, 0]
	var towers := [0, 0, 0]
	var teams := _teams(gold, towers)
	# Title, and the map in play top right.
	draw_string(DarkRelay.display_font(), Vector2(16, 22), "Scoreboard", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1))
	draw_string(font, Vector2(0, 21), Game.map_name(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 13, DarkRelay.UI_LINE)
	if is_instance_valid(Game.player):
		var st = Game.team_systems.calldown_state(Game.player) if Game.team_systems != null else Game.player.get("team_buffs")
		if st is Dictionary and not st.get("enemy", []).is_empty():
			draw_string(font, Vector2(112, 21), "Enemy used", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_DIM)
			var x := 186.0
			for id in st.enemy:
				var icon := TeamBuffBar.icon_for(id)
				if icon != null:
					draw_texture_rect(icon, Rect2(x, 5, 18, 18), false, COL_DIM)
				else:
					draw_string(font, Vector2(x, 21), TeamBuffBar.GLYPHS[id], HORIZONTAL_ALIGNMENT_LEFT, 18, 14, COL_DIM)
				x += 21.0
	if Game.team_count > 2:
		_draw_summary_three(font, TITLE_H, gold)
	else:
		_draw_summary(font, TITLE_H, gold)
	var y := TITLE_H + SUMMARY_H
	_draw_headers(font, y)
	y += HEADER_H
	for t in display_teams():
		var col := Game.team_color(t)
		var kills := 0
		for c in teams[t]:
			kills += c.kills
		draw_rect(Rect2(6, y + 2, size.x - 12, TEAM_H - 4), Color(col, 0.22))
		var title := Game.team_name(t) + " team"
		draw_string(font, Vector2(16, y + 21), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col.lightened(0.3))
		var detail := "%d kills   %d towers left" % [kills, towers[t]]
		draw_string(font, Vector2(120, y + 21), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
		# The team's total, in the gold column so it lines up with the rows.
		draw_string(font, Vector2(GOLD_RIGHT - 80, y + 21), fmt_gold(gold[t]), HORIZONTAL_ALIGNMENT_RIGHT, 80, 15, COL_GOLD)
		y += TEAM_H
		for c in teams[t]:
			_draw_row(font, c, y, col)
			y += ROW_H
	draw_string(font, Vector2(16, size.y - 10), "Gold is each Voyager's unspent gold plus the price of their items. A gold badge is a kill streak bounty, paid to whoever ends the streak.", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(COL_DIM, 0.7))


## The team gold strip: each team's total at its end, who leads (and by how
## much) in the middle, and a bar split by each team's share.
func _draw_summary(font: Font, y: float, gold: Array) -> void:
	var blue_hi := Game.team_color(Game.TEAM_BLUE).lightened(0.3)
	var red_hi := Game.team_color(Game.TEAM_RED).lightened(0.3)
	draw_string(font, Vector2(16, y + 13), Game.team_name(Game.TEAM_BLUE).to_upper() + " TEAM GOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(blue_hi, 0.8))
	draw_string(font, Vector2(16, y + 33), fmt_gold(gold[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, blue_hi)
	draw_string(font, Vector2(0, y + 13), Game.team_name(Game.TEAM_RED).to_upper() + " TEAM GOLD", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 10, Color(red_hi, 0.8))
	draw_string(font, Vector2(0, y + 33), fmt_gold(gold[1]), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 20, red_hi)
	var lead: int = gold[0] - gold[1]
	var cx := size.x / 2.0
	if absi(lead) < EVEN_GOLD:
		draw_string(font, Vector2(cx - 100, y + 28), "Gold even", HORIZONTAL_ALIGNMENT_CENTER, 200, 15, COL_DIM)
	else:
		var blue_leads := lead > 0
		var col := blue_hi if blue_leads else red_hi
		var text := "%s leads by %s" % [Game.team_name(Game.TEAM_BLUE if blue_leads else Game.TEAM_RED), fmt_gold(absi(lead))]
		draw_string(font, Vector2(cx - 120, y + 28), text, HORIZONTAL_ALIGNMENT_CENTER, 240, 15, col)
		# Arrow pointing at the leading team's side.
		var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0
		var ax := cx - half - 12.0 if blue_leads else cx + half + 12.0
		var d := -1.0 if blue_leads else 1.0
		draw_colored_polygon(PackedVector2Array([Vector2(ax + d * 6, y + 23), Vector2(ax - d * 2, y + 17), Vector2(ax - d * 2, y + 29)]), col)
	# Share bar, with a tick at the halfway mark.
	var bar := Rect2(16, y + 40, size.x - 32, 5)
	var total: int = gold[0] + gold[1]
	var share := 0.5 if total <= 0 else float(gold[0]) / total
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Game.team_color(Game.TEAM_BLUE))
	draw_rect(Rect2(bar.position + Vector2(bar.size.x * share, 0), Vector2(bar.size.x * (1.0 - share), bar.size.y)), Game.team_color(Game.TEAM_RED))
	draw_rect(Rect2(cx - 1, bar.position.y - 3, 2, bar.size.y + 6), Color(1, 1, 1, 0.8))


## The leading team and its margin over the next-richest one, from `gold`
## (indexed by team). Returns [team, margin]; team is -1 when it's even.
static func gold_leader(gold: Array) -> Array:
	var order := Game.teams().duplicate()
	order.sort_custom(func(a, b): return gold[a] > gold[b])
	var margin: int = gold[order[0]] - gold[order[1]]
	return [order[0] if margin >= EVEN_GOLD else -1, margin]


## 3v3v3: blue's, green's and red's totals at the left, middle and right (the
## order their bases sit on the map), who leads (over the next-richest team)
## centered on the title row, and a bar split by each team's share.
func _draw_summary_three(font: Font, y: float, gold: Array) -> void:
	var slots := [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED]
	var aligns := [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT]
	for i in 3:
		var t: int = slots[i]
		var hi := Game.team_color(t).lightened(0.3)
		draw_string(font, Vector2(16, y + 13), Game.team_name(t).to_upper() + " TEAM GOLD", aligns[i], size.x - 32, 10, Color(hi, 0.8))
		draw_string(font, Vector2(16, y + 33), fmt_gold(gold[t]), aligns[i], size.x - 32, 20, hi)
	var lead := gold_leader(gold)
	var cx := size.x / 2.0
	if lead[0] < 0:
		draw_string(font, Vector2(cx - 140, 21), "Gold even", HORIZONTAL_ALIGNMENT_CENTER, 280, 15, COL_DIM)
	else:
		var text := "%s leads by %s" % [Game.team_name(lead[0]), fmt_gold(lead[1])]
		draw_string(font, Vector2(cx - 140, 21), text, HORIZONTAL_ALIGNMENT_CENTER, 280, 15, Game.team_color(lead[0]).lightened(0.3))
	var bar := Rect2(16, y + 40, size.x - 32, 5)
	var total: int = gold[0] + gold[1] + gold[2]
	var x := bar.position.x
	for t in slots:
		var w: float = bar.size.x / 3.0 if total <= 0 else bar.size.x * gold[t] / float(total)
		draw_rect(Rect2(x, bar.position.y, w, bar.size.y), Game.team_color(t))
		x += w


func _draw_headers(font: Font, y: float) -> void:
	var base := y + 17
	draw_line(Vector2(6, y), Vector2(size.x - 6, y), Color(DarkRelay.UI_LINE, 0.25), 1.0)
	draw_string(font, Vector2(COLS[0], base), "Voyager", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
	draw_string(font, Vector2(COLS[1] - 30, base), "Level", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, COL_DIM)
	draw_string(font, Vector2(COLS[2], base), "K/D/A", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
	draw_string(font, Vector2(COLS[3] - 30, base), "CS", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, COL_DIM)
	draw_string(font, Vector2(GOLD_RIGHT - 80, base), "Gold", HORIZONTAL_ALIGNMENT_RIGHT, 80, 13, COL_DIM)
	draw_string(font, Vector2(COLS[5], base), "Spells", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)
	draw_string(font, Vector2(COLS[6], base), "Items", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_DIM)


static func respawn_label(team: int, seconds: float, unit := "") -> String:
	if Game.is_eliminated(team):
		return "Eliminated"
	return "respawn %d%s" % [ceili(maxf(seconds, 0.0)), unit]


func _draw_row(font: Font, c, y: float, col: Color) -> void:
	var me: bool = c == champ
	if me:
		draw_rect(Rect2(6, y, size.x - 12, ROW_H), Color(1, 1, 1, 0.07))
	var base := y + 22
	_draw_portrait(font, c, Rect2(COLS[0] - 4, y + 2, PORTRAIT, PORTRAIT), col)
	var name_text: String = c.unit_name + ("  (you)" if me else "")
	var sub_end := COLS[1] - 34.0
	var bounty: int = c.bounty
	if bounty > 0:
		sub_end = _draw_bounty(font, bounty, y) - 6.0
	# A long name next to a bounty badge steps down a size so it never runs under the badge.
	var name_size := 16
	if NAME_X + font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > sub_end:
		name_size = 13
	draw_string(font, Vector2(NAME_X, base), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color(1, 1, 1) if c.alive else COL_DIM)
	var sub: String = c.data.class_and_style() if c.alive else respawn_label(c.team, c.respawn_left)
	var sub_x: float = NAME_X + font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x + 10
	if c.bond_badges:
		sub_x = Champion.BOND_ICONS.draw_badges(self, c.bond_badges, Vector2(sub_x, base - 5.0)) + 2
	# Skip the class (or respawn timer) when the bounty badge leaves no room.
	if sub_x + font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= sub_end:
		draw_string(font, Vector2(sub_x, base), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_DIM)
	draw_string(font, Vector2(COLS[1] - 30, base), str(c.level), HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[2], base), "%d/%d/%d" % [c.kills, c.deaths, c.assists], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[3] - 30, base), str(c.cs), HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color(1, 1, 1))
	draw_string(font, Vector2(GOLD_RIGHT - 80, base), fmt_gold(net_worth(c)), HORIZONTAL_ALIGNMENT_RIGHT, 80, 16, COL_GOLD)
	_draw_spells(font, c, Vector2(COLS[5], y + 5))
	_draw_items(font, c, Vector2(COLS[6], y + 5))


## The Voyager's portrait with a 3 px team edge on its left (design system:
## team color only as an edge). Grayed while dead, with the respawn countdown
## on it.
func _draw_portrait(font: Font, c, r: Rect2, col: Color) -> void:
	draw_rect(r, DarkRelay.HULL)
	var tex: Texture2D = AbilityIcons.portrait(c.data) if c.data != null else null
	if tex != null:
		draw_texture_rect(tex, r, false, Color(1, 1, 1) if c.alive else Color(0.35, 0.35, 0.4))
	draw_rect(r, Color(DarkRelay.UI_LINE, 0.35), false, 1.0)
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), col)
	if not c.alive and c.respawn_left > 0.0 and not Game.is_eliminated(c.team):
		draw_string(font, Vector2(r.position.x, r.get_center().y + 6), str(int(ceilf(c.respawn_left))),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1))


## A gold badge at the right end of the champion column: the kill streak
## bounty paid to whoever takes this champion down. Returns its left edge.
func _draw_bounty(font: Font, bounty: int, y: float) -> float:
	var text := "%d" % bounty
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 26.0
	var r := Rect2(COLS[1] - 34.0 - w, y + 7, w, ROW_H - 14)
	draw_rect(r, Color(COL_GOLD, 0.16))
	draw_rect(r, Color(COL_GOLD, 0.85), false, 1.0)
	# A small coin, then the amount.
	var coin := Vector2(r.position.x + 9, r.get_center().y)
	draw_circle(coin, 5.0, COL_GOLD)
	draw_circle(coin, 2.5, Color(COL_GOLD.darkened(0.45)))
	draw_string(font, Vector2(r.position.x + 17, y + 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
	return r.position.x


## The champion's two utility spells as their icons. A spell's cooldown shows
## (dimmed icon and a countdown) once it has been used (your own always), as
## with abilities under the health bar. Hovering an icon names the spell.
func _draw_spells(font: Font, c, at: Vector2) -> void:
	var side := ROW_H - 10.0
	for i in c.spells.size():
		var sp: SpellData = c.spells[i]
		var r := Rect2(at.x + i * (side + 4), at.y, side, side)
		_spell_boxes.append([r, sp, c])
		draw_rect(r, DarkRelay.INSET)
		var icon := AbilityIcons.spell(sp)
		if icon != null:
			draw_texture_rect(icon, r.grow(-1.0), false)
		else:
			draw_string(font, Vector2(r.position.x, r.position.y + 16), sp.short_name.substr(0, 3), HORIZONTAL_ALIGNMENT_CENTER, side, 11, sp.color.lightened(0.3))
		var left: float = c.spell_cooldown(i) if (c == champ or c.seen_spells.has(i)) else 0.0
		if left > 0.0:
			draw_rect(r, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(r.position.x, r.position.y + 17), str(int(ceilf(left))), HORIZONTAL_ALIGNMENT_CENTER, side, 13, DarkRelay.SIGNAL)
		draw_rect(r, Color(sp.color, 0.7), false, 1.0)
	# The Reactor Module after the spells; hover for the whole page.
	var page = c.get("reactor_page")
	if page is Dictionary and not page.is_empty():
		var m := ReactorPage.rules().find(String(page.get("module", "")))
		if m != null and m.is_module():
			var r := Rect2(at.x + c.spells.size() * (side + 4) + 4, at.y, side, side)
			_module_boxes.append([r, m, c])
			draw_rect(r, DarkRelay.INSET)
			draw_texture_rect(AbilityIcons.reactor(m), r.grow(-1.0), false)
			draw_rect(r, Color(ReactorPanel.option_color(m), 0.7), false, 1.0)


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
		if it != null:
			_item_boxes.append([r, it, c])
		if it != null and it.icon != null:
			var side := minf(r.size.x, r.size.y) - 2.0
			draw_texture_rect(it.icon, Rect2(r.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		elif it != null:
			draw_string(font, Vector2(r.position.x + 2, r.position.y + 16), _short(it.display_name), HORIZONTAL_ALIGNMENT_CENTER, w - 4, 11, Color(1, 1, 1))
		draw_rect(r, Color(0.35, 0.37, 0.45), false, 1.0)
		x += w + 4


## Hovering an item box shows the item's name, owner (and whether they are
## an enemy), each stat on its own line, what the item does and its price.
func _get_tooltip(at_position: Vector2) -> String:
	for b in _item_boxes:
		if (b[0] as Rect2).has_point(at_position):
			var it: ItemData = b[1]
			var owner: String = b[2].unit_name
			if _is_enemy(b[2]):
				owner += ", enemy"
			return NewContent.tag_item(TooltipFormat.item_text(it, owner), it)
	for b in _spell_boxes:
		if (b[0] as Rect2).has_point(at_position):
			var sp: SpellData = b[1]
			var i: int = b[2].spells.find(sp)
			var seen: bool = b[2] == champ or b[2].seen_spells.has(i)
			var left: float = b[2].spell_cooldown(i) if seen else 0.0
			var state := ("Ready in %d s" % int(ceilf(left))) if left > 0.0 else ("Ready" if seen else "Not seen yet")
			return "%s  (%s)\n%s" % [sp.display_name, b[2].unit_name, state]
	for b in _module_boxes:
		if (b[0] as Rect2).has_point(at_position):
			return reactor_text(b[2].reactor_page, b[2].unit_name)
	return ""


## A Reactor page for a tooltip: the Module, then each tree's nodes with
## points, then the Strain.
static func reactor_text(page: Dictionary, who: String) -> String:
	var r := ReactorPage.rules()
	var m := r.find(String(page.get("module", "")))
	var lines := ["Reactor  (%s)" % who]
	if m != null:
		lines.append("Module: %s. %s" % [m.display_name, m.description])
	for t in ReactorPageRules.TREES:
		var parts := PackedStringArray()
		for o in r.options:
			if o.is_node() and o.tree == t and int(page.get("nodes", {}).get(o.id, 0)) > 0:
				var n := int(page.nodes[o.id])
				parts.append(o.display_name + (" %d" % n if o.max_points > 1 else ""))
		if not parts.is_empty():
			lines.append("%s %d: %s" % [ReactorPanel.TREE_TITLES[t], ReactorPage.tree_points(page, t), ", ".join(parts)])
	var s := r.find(String(page.get("strain", "")))
	if s != null:
		lines.append("Strain: %s. %s" % [s.display_name, s.description])
	return "\n".join(lines)


## True when `c` is on another team than the local player's Voyager.
func _is_enemy(c) -> bool:
	var me = Game.player
	if me == null or not is_instance_valid(me):
		return false
	return c.team != me.team


func _make_custom_tooltip(for_text: String) -> Object:
	if for_text.strip_edges() == "":
		return null
	var icon: Texture2D = null
	for b in _item_boxes:
		if NewContent.strip(for_text).begins_with((b[1] as ItemData).display_name + "  ("):
			icon = (b[1] as ItemData).icon
			break
	for b in _spell_boxes:
		if icon == null and for_text.begins_with((b[1] as SpellData).display_name + "  ("):
			icon = AbilityIcons.spell(b[1])
			break
	return DarkRelay.tooltip(for_text, icon)


## Fallback for items without an icon: "Failsafe Barrier" -> "Failsafe",
## "Strafe Thrusters" -> "Strafe": short enough for a 56 px box.
func _short(n: String) -> String:
	if n.length() <= 9:
		return n
	var words := n.split(" ")
	return words[0].substr(0, 9)
