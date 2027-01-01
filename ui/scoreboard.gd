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

const WIDTH := 960.0
## Added on the right for the report flags (online).
const FLAG_COL := 32.0
const ROW_H := 40.0
const TITLE_H := 34.0
const SUMMARY_H := 66.0
const HEADER_H := 24.0
const TEAM_H := 28.0
const FOOT_H := 26.0
const COL_GOLD := DarkRelay.GOLD
const COL_DIM := DarkRelay.TEXT_2
## Column x positions: champion, level, K/D/A, CS, gold, spells, items.
## Level, K/D/A and CS are centered on their x, gold is right-aligned to GOLD_RIGHT.
const COLS := [20.0, 306.0, 374.0, 438.0, 470.0, 550.0, 676.0]
const GOLD_RIGHT := 526.0
## Side of the square spell and item slots.
const SLOT := 32.0
## Voyager portrait at the start of each row (AbilityIcons.portrait), and
## where the name starts after it.
const PORTRAIT := 34.0
const NAME_X := 64.0
## A lead smaller than this reads as "Even".
const EVEN_GOLD := 100

var champ = null
## What freeze() kept, or empty while the match is live.
var _final := {}
## Online: a flag beside every other player opens the report window.
var reporting := false

## [Rect2, person (Reports.person_on), Voyager] per report flag drawn this frame.
var _flag_boxes: Array = []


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
		var w := WIDTH + (FLAG_COL if reporting else 0.0)
		if not is_equal_approx(size.y, h) or not is_equal_approx(size.x, w):
			# Stay centered on screen as rows come and go.
			offset_top = -h / 2.0
			offset_bottom = h / 2.0
			offset_left = -w / 2.0
			offset_right = w / 2.0
			size = Vector2(w, h)
		var view := get_viewport_rect().size
		pivot_offset = size * 0.5
		scale = Vector2.ONE * minf(1.0, minf((view.x - 16.0) / w, (view.y - 16.0) / h))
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


## Keeps showing the match as it is now: its Top Plays are about to run on the
## same map (ClientWorld.open_clips, which leaves these Voyagers alone).
func freeze() -> void:
	var gold := [0, 0, 0]
	var towers := [0, 0, 0]
	_final = {"teams": _teams(gold, towers), "gold": gold, "towers": towers, "used": _enemy_calldowns()}


## Team calldowns the enemy has used, as our own Voyager knows them.
func _enemy_calldowns() -> Array:
	if not _final.is_empty():
		return _final.used
	if not is_instance_valid(Game.player):
		return []
	var st = Game.team_systems.calldown_state(Game.player) if Game.team_systems != null else Game.player.get("team_buffs")
	return st.get("enemy", []).duplicate() if st is Dictionary else []


func _teams(gold := [0, 0, 0], towers := [0, 0, 0]) -> Array:
	if not _final.is_empty():
		gold.assign(_final.gold)
		towers.assign(_final.towers)
		return _final.teams
	var teams := [[], [], []]
	for u in Game.voyagers:
		if is_instance_valid(u) and Game.is_team(u.team):
			teams[u.team].append(u)
			gold[u.team] += net_worth(u)
	for tower in Game.towers:
		if is_instance_valid(tower) and Game.is_team(tower.team) and tower.alive and not tower.is_recaptured:
			towers[tower.team] += 1
	return teams


func _height() -> float:
	var rows := 0
	if _final.is_empty():
		for u in Game.voyagers:
			if is_instance_valid(u) and Game.is_team(u.team):
				rows += 1
	else:
		for team in _final.teams:
			rows += team.size()
	return TITLE_H + SUMMARY_H + HEADER_H + Game.team_count * TEAM_H + rows * ROW_H + FOOT_H + 6.0


func _draw() -> void:
	_item_boxes.clear()
	_spell_boxes.clear()
	_module_boxes.clear()
	_flag_boxes.clear()
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var gold := [0, 0, 0]
	var towers := [0, 0, 0]
	var teams := _teams(gold, towers)
	# Title, and the map in play top right.
	draw_string(DarkRelay.display_font(), Vector2(20, 26), "Scoreboard", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SUB, Color(1, 1, 1))
	draw_string(font, Vector2(0, 25), Game.map_name(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 20, 13, COL_DIM)
	var used := _enemy_calldowns()
	if not used.is_empty():
		draw_string(font, Vector2(136, 25), "Enemy Used", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_DIM)
		var x := 210.0
		for id in used:
			var icon := TeamBuffBar.icon_for(id)
			if icon != null:
				draw_texture_rect(icon, Rect2(x, 11, 18, 18), false, COL_DIM)
			else:
				draw_string(font, Vector2(x, 25), TeamBuffBar.GLYPHS[id], HORIZONTAL_ALIGNMENT_LEFT, 18, 14, COL_DIM)
			x += 21.0
	var kills := [0, 0, 0]
	for t in Game.teams():
		for c in teams[t]:
			kills[t] += c.kills
	_draw_summary(font, TITLE_H, gold, kills, towers)
	var y := TITLE_H + SUMMARY_H
	_draw_headers(y)
	y += HEADER_H
	for t in display_teams():
		var col := Game.team_color(t)
		draw_string(DarkRelay.ui_font(700), Vector2(20, y + 20), Game.team_name(t) + " Team", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col.lightened(0.3))
		var top := y
		y += TEAM_H
		for i in teams[t].size():
			_draw_row(font, teams[t][i], y, i)
			y += ROW_H
		# The team's color is an edge down its rows, never a fill.
		draw_rect(Rect2(8, top + 4, 3, y - top - 6), col)
	draw_string(font, Vector2(20, size.y - 10), "Gold is each Voyager's unspent gold plus the price of their items. A gold badge is a kill streak bounty, paid to whoever ends the streak.", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DarkRelay.TEXT_3)


## The strip under the title: each team's kills, gold and towers (left and
## right, with Green in the middle in 3v3v3), who leads in gold, and a bar
## split by each team's share.
func _draw_summary(font: Font, y: float, gold: Array, kills: Array, towers: Array) -> void:
	var order := display_teams()
	var big := DarkRelay.display_font(true)
	var bold := DarkRelay.ui_font(700)
	var cx := size.x / 2.0
	for i in order.size():
		var t: int = order[i]
		var hi := Game.team_color(t).lightened(0.3)
		var n := str(kills[t])
		var nw := big.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var info := "%s Gold  ·  %d Towers Left" % [fmt_gold(gold[t]), towers[t]]
		var tw := font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var right := i == order.size() - 1
		# The number sits on the outside, its label beside it.
		var nx := 20.0
		var tx := 20.0 + nw + 12.0
		if right:
			nx = size.x - 20.0 - nw
			tx = nx - 12.0 - tw
		elif i == 1:
			nx = cx - (nw + 12.0 + tw) * 0.5
			tx = nx + nw + 12.0
		var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		draw_string(big, Vector2(nx, y + 38), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, hi)
		draw_string(bold, Vector2(tx, y + 20), Game.team_name(t) + " Kills", align, tw, 13, hi)
		draw_string(font, Vector2(tx, y + 38), info, align, tw, 13, COL_DIM)
	var lead := gold_leader(gold)
	var text := "Gold Even"
	var col := COL_DIM
	if lead[0] >= 0:
		text = "%s Leads By %s Gold" % [Game.team_name(lead[0]), fmt_gold(lead[1])]
		col = Game.team_color(lead[0]).lightened(0.3)
	# In 3v3v3 Green's numbers take the middle, so the lead goes on the title row.
	draw_string(bold, Vector2(cx - 150, y + 29 if order.size() < 3 else 25.0), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, col)
	var bar := Rect2(20, y + 50, size.x - 40, 6)
	var total := 0
	for t in order:
		total += gold[t]
	var x := bar.position.x
	for t in order:
		var w: float = bar.size.x / order.size() if total <= 0 else bar.size.x * gold[t] / float(total)
		draw_rect(Rect2(x, bar.position.y, maxf(0.0, w - 2.0), bar.size.y), Game.team_color(t))
		x += w
	if order.size() == 2:
		# A tick at the halfway mark.
		draw_rect(Rect2(cx - 1, bar.position.y - 3, 2, bar.size.y + 6), Color(1, 1, 1, 0.8))


## The leading team and its margin over the next-richest one, from `gold`
## (indexed by team). Returns [team, margin]; team is -1 when it's even.
static func gold_leader(gold: Array) -> Array:
	var order := Game.teams().duplicate()
	order.sort_custom(func(a, b): return gold[a] > gold[b])
	var margin: int = gold[order[0]] - gold[order[1]]
	return [order[0] if margin >= EVEN_GOLD else -1, margin]


func _draw_headers(y: float) -> void:
	var base := y + 17
	var caps := DarkRelay.ui_font(700)
	var fs := DarkRelay.FS_MICRO
	var col := DarkRelay.TEXT_3
	draw_string(caps, Vector2(COLS[0], base), "Voyager", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_string(caps, Vector2(COLS[1] - 30, base), "Level", HORIZONTAL_ALIGNMENT_CENTER, 60, fs, col)
	draw_string(caps, Vector2(COLS[2] - 45, base), "K / D / A", HORIZONTAL_ALIGNMENT_CENTER, 90, fs, col)
	draw_string(caps, Vector2(COLS[3] - 30, base), "CS", HORIZONTAL_ALIGNMENT_CENTER, 60, fs, col)
	draw_string(caps, Vector2(GOLD_RIGHT - 80, base), "Gold", HORIZONTAL_ALIGNMENT_RIGHT, 80, fs, col)
	draw_string(caps, Vector2(COLS[5], base), "Spells And Module", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_string(caps, Vector2(COLS[6], base), "Items", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func respawn_label(team: int, seconds: float, unit := "") -> String:
	if Game.is_eliminated(team):
		return "Eliminated"
	return "Respawn %d%s" % [ceili(maxf(seconds, 0.0)), unit]


func _draw_row(font: Font, c, y: float, i: int) -> void:
	var me: bool = c == champ
	var row := Rect2(12, y, size.x - 24, ROW_H)
	if i % 2 == 0:
		draw_rect(row, Color(DarkRelay.INSET, 0.75))
	if me:
		draw_rect(row, Color(1, 1, 1, 0.09))
	var base := y + 26
	_draw_portrait(font, c, Rect2(COLS[0], y + 3, PORTRAIT, PORTRAIT))
	var name_text: String = c.unit_name + ("  (You)" if me else "")
	var counter: String = c.kit.counter_text() if c is Champion and c.kit != null else ""
	if counter != "":
		name_text += "  %s" % counter
	var sub_end := COLS[1] - 34.0
	var bounty: int = c.bounty
	if bounty > 0:
		sub_end = _draw_bounty(font, bounty, y) - 6.0
	var card: Array = c.get_meta("card", [])
	var badge: String = card[0] if card.size() >= 3 and BadgeIcon.known(card[0]) else ""
	var room := maxf(40.0, sub_end - NAME_X)
	var name_room := room - (22.0 if badge != "" else 0.0)
	# The name over its class (or respawn timer), so neither runs under the badge.
	draw_string(DarkRelay.ui_font(600), Vector2(NAME_X, y + 18), name_text, HORIZONTAL_ALIGNMENT_LEFT, name_room, 15, Color(1, 1, 1) if c.alive else COL_DIM)
	if badge != "":
		var name_w := minf(DarkRelay.ui_font(600).get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, name_room)
		BadgeIcon.draw_on(self, badge, Rect2(NAME_X + name_w + 3, y + 3, 18, 18))
	var sub: String = c.data.class_and_style() if c.alive else respawn_label(c.team, c.respawn_left)
	if c.alive and c is Champion and c.kit != null and c.kit.score_text() != "":
		sub = c.kit.score_text()
	var player := Reports.player_of(c)
	if player != "":
		# Who plays it, over the class: the respawn timer still shows.
		var shown := player if c.player_name != "" else player + " (Left)"
		sub = shown if c.alive else shown + "  ·  " + sub
		var person := Reports.person_on(c)
		if reporting and not me and not person.is_empty():
			var flag := Rect2(size.x - 42, y + 8, 24, 24)
			_flag_boxes.append([flag, person, c])
			Reports.draw_flag(self, flag, person, flag.has_point(get_local_mouse_position()))
	draw_string(font, Vector2(NAME_X, y + 33), sub, HORIZONTAL_ALIGNMENT_LEFT, room, 12, COL_DIM)
	if c.bond_badges:
		var sub_w := minf(font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, room)
		Champion.BOND_ICONS.draw_badges(self, c.bond_badges, Vector2(NAME_X + sub_w + 8, y + 28.0))
	draw_string(font, Vector2(COLS[1] - 30, base), str(c.level), HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[2] - 45, base), "%d / %d / %d" % [c.kills, c.deaths, c.assists], HORIZONTAL_ALIGNMENT_CENTER, 90, 16, Color(1, 1, 1))
	draw_string(font, Vector2(COLS[3] - 30, base), str(c.cs), HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color(1, 1, 1))
	draw_string(font, Vector2(GOLD_RIGHT - 80, base), fmt_gold(net_worth(c)), HORIZONTAL_ALIGNMENT_RIGHT, 80, 16, COL_GOLD)
	_draw_spells(font, c, Vector2(COLS[5], y + 4))
	_draw_items(font, c, Vector2(COLS[6], y + 4))


## The Voyager's portrait, grayed while dead with the respawn countdown on it.
func _draw_portrait(font: Font, c, r: Rect2) -> void:
	draw_rect(r, DarkRelay.HULL)
	var tex: Texture2D = AbilityIcons.portrait(c.data) if c.data != null else null
	if tex != null:
		draw_texture_rect(tex, r, false, Color(1, 1, 1) if c.alive else Color(0.35, 0.35, 0.4))
	DrawShapes.frame(self, r, DarkRelay.HULL_EDGE, 1.0)
	if not c.alive and c.respawn_left > 0.0 and not Game.is_eliminated(c.team):
		draw_string(font, Vector2(r.position.x, r.get_center().y + 6), str(int(ceilf(c.respawn_left))),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1))


## A gold badge at the right end of the champion column: the kill streak
## bounty paid to whoever takes this champion down. Returns its left edge.
func _draw_bounty(font: Font, bounty: int, y: float) -> float:
	var text := "%d" % bounty
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 26.0
	var r := Rect2(COLS[1] - 34.0 - w, y + 10, w, 20)
	draw_rect(r, Color(COL_GOLD, 0.16))
	DrawShapes.frame(self, r, Color(COL_GOLD, 0.85), 1.0)
	# A small coin, then the amount.
	var coin := Vector2(r.position.x + 9, r.get_center().y)
	draw_circle(coin, 5.0, COL_GOLD)
	draw_circle(coin, 2.5, Color(COL_GOLD.darkened(0.45)))
	draw_string(font, Vector2(r.position.x + 17, y + 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
	return r.position.x


## The champion's two utility spells as their icons. A spell's cooldown shows
## (dimmed icon and a countdown) once it has been used (your own always), as
## with abilities under the health bar. Hovering an icon names the spell.
func _draw_spells(font: Font, c, at: Vector2) -> void:
	var side := SLOT
	for i in c.spells.size():
		var sp: SpellData = c.spells[i]
		var r := Rect2(at.x + i * (side + 4), at.y, side, side)
		_spell_boxes.append([r, sp, c])
		draw_rect(r, DarkRelay.INSET)
		var icon := AbilityIcons.spell(sp)
		if icon != null:
			draw_texture_rect(icon, r.grow(-1.0), false)
		else:
			draw_string(font, Vector2(r.position.x, r.position.y + 20), sp.short_name.substr(0, 3), HORIZONTAL_ALIGNMENT_CENTER, side, 11, sp.color.lightened(0.3))
		var left: float = c.spell_cooldown(i) if (c == champ or c.seen_spells.has(i)) else 0.0
		if left > 0.0:
			draw_rect(r, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(r.position.x, r.position.y + 21), str(int(ceilf(left))), HORIZONTAL_ALIGNMENT_CENTER, side, 13, DarkRelay.SIGNAL)
		DrawShapes.frame(self, r, Color(sp.color, 0.7), 1.0)
	# The Reactor Module after the spells; hover for the whole page.
	var page = c.get("reactor_page")
	if page is Dictionary and not page.is_empty():
		var m := ReactorPage.rules().find(String(page.get("module", "")))
		if m != null and m.is_module():
			var r := Rect2(at.x + c.spells.size() * (side + 4), at.y, side, side)
			_module_boxes.append([r, m, c])
			draw_rect(r, DarkRelay.INSET)
			draw_texture_rect(AbilityIcons.reactor(m), r.grow(-1.0), false)
			DrawShapes.frame(self, r, Color(ReactorPanel.option_color(m), 0.7), 1.0)


## One square per item slot (six, then the ward slot).
func _draw_items(font: Font, c, at: Vector2) -> void:
	if c.inventory == null:
		return
	var inv: Inventory = c.inventory
	var w := SLOT
	var x := at.x
	for idx in Inventory.ITEM_SLOTS + 1:
		var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		if slot == Inventory.WARD_SLOT:
			x += 8
		var r := Rect2(x, at.y, w, w)
		var it: ItemData = inv.get_slot(slot)
		draw_rect(r, DarkRelay.HULL if it != null else Color(DarkRelay.VOID, 0.7))
		if it != null:
			_item_boxes.append([r, it, c])
		if it != null and it.icon != null:
			var side := minf(r.size.x, r.size.y) - 2.0
			draw_texture_rect(it.icon, Rect2(r.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		elif it != null:
			draw_string(font, Vector2(r.position.x + 1, r.position.y + 20), _short(it.display_name), HORIZONTAL_ALIGNMENT_CENTER, w - 2, 9, Color(1, 1, 1))
		DrawShapes.frame(self, r, DarkRelay.HULL_EDGE if it != null else Color(DarkRelay.HULL_EDGE, 0.55), 1.0)
		x += w + 4


## The report flag at this spot as [Rect2, person, Voyager], or [].
func flag_at(at: Vector2) -> Array:
	for f in _flag_boxes:
		if (f[0] as Rect2).has_point(at):
			return f
	return []


## True while the mouse is on a flag, so the click doesn't move the Voyager.
func over_flag() -> bool:
	return visible and not flag_at(get_local_mouse_position()).is_empty()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var flag := flag_at(event.position)
	if flag.is_empty():
		return
	accept_event()
	if not Reports.was_sent(flag[1]):
		Social.open_report(flag[1].merged({"voyager": flag[2].data, "team": flag[2].team}))


## Hovering an item box shows the item's name, owner (and whether they are
## an enemy), each stat on its own line, what the item does and its price.
func _get_tooltip(at_position: Vector2) -> String:
	var flag := flag_at(at_position)
	if not flag.is_empty():
		return Reports.tooltip(flag[1])
	for b in _item_boxes:
		if (b[0] as Rect2).has_point(at_position):
			var it: ItemData = b[1]
			var owner: String = b[2].unit_name
			if _is_enemy(b[2]):
				owner += ", Enemy"
			return NewContent.tag_item(TooltipFormat.item_text(it, owner), it)
	for b in _spell_boxes:
		if (b[0] as Rect2).has_point(at_position):
			var sp: SpellData = b[1]
			var i: int = b[2].spells.find(sp)
			var seen: bool = b[2] == champ or b[2].seen_spells.has(i)
			var left: float = b[2].spell_cooldown(i) if seen else 0.0
			var state := ("Ready In %d s" % int(ceilf(left))) if left > 0.0 else ("Ready" if seen else "Not Seen Yet")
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
## "Strafe Thrusters" -> "Strafe": short enough for a small box.
func _short(n: String) -> String:
	if n.length() <= 9:
		return n
	var words := n.split(" ")
	return words[0].substr(0, 9)
