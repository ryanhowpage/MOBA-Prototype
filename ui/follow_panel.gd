class_name FollowPanel
extends Control
## The Voyager a spectator follows, top left: portrait, player, level, health
## and mana, the four abilities with their cooldowns, score and items
## (ui/spectator_hud.gd places it).

const SIZE := Vector2(420, 172)
const ICON := 46.0
const ITEM := 30.0
const BOND_H := 24.0
const COL_HP := Color(0.35, 0.85, 0.4)

var champ = null
## {key: the match second the ability is ready} (WatchFeed.read_cooldowns).
## Empty when the recording or server doesn't say: the icons then show no state.
var cooldowns := {}
## The marked bonds they are part of (MatchBonds.with), named along the bottom.
var bonds: Array = []

var _rate := RedrawRate.new(30.0)


func _ready() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	if visible and _rate.due():
		queue_redraw()


## The panel's height with a line for the bonds, if there are any.
func height() -> float:
	return SIZE.y + (BOND_H if not bonds.is_empty() else 0.0)


## What the ability's icon says: "" when ready, the seconds left, or null for
## one with no rank yet or when nothing is known.
static func cooldown_text(row: Dictionary, key: String, now: float) -> Variant:
	if not row.has(key):
		return null
	var at := float(row[key])
	if at == WatchFeed.UNLEARNED:
		return null
	var left := at - now
	if left <= 0.0:
		return ""
	return "%.1f" % left if left < 1.0 else str(ceili(left))


func _draw() -> void:
	if champ == null or not is_instance_valid(champ):
		return
	var col := Game.team_color(champ.team)
	var box := DarkRelay.panel_style(Color(DarkRelay.HULL_EDGE, 0.9), 1, 10)
	box.bg_color.a = 0.9
	draw_style_box(box, Rect2(0, 0, SIZE.x, height()))
	draw_rect(Rect2(0, 10, 4, height() - 20), col)
	var face := Rect2(16, 16, 104, 104)
	draw_rect(face, DarkRelay.INSET)
	var tex: Texture2D = AbilityIcons.portrait(champ.data) if champ.data != null else null
	if tex != null:
		draw_texture_rect(tex, face, false, Color.WHITE if champ.alive else Color(0.36, 0.36, 0.42))
	DrawShapes.frame(self, face, Color(col, 0.9), 1.0)
	if not champ.alive and champ.respawn_left > 0.0:
		_text(DarkRelay.display_font(true), Vector2(face.position.x, face.get_center().y + 14), str(ceili(champ.respawn_left)), 40, DarkRelay.SIGNAL, face.size.x)
	var x := face.end.x + 14.0
	var w := SIZE.x - x - 14.0
	var player: String = champ.player_name if str(champ.player_name) != "" else champ.unit_name
	var about := "Level %d" % champ.level if player == champ.unit_name else "%s · %d" % [champ.unit_name, champ.level]
	var small := DarkRelay.ui_font()
	var about_w := small.get_string_size(about, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(DarkRelay.display_font(), Vector2(x, 36), _fit(DarkRelay.display_font(), player, 22, w - about_w - 10), HORIZONTAL_ALIGNMENT_LEFT, w, 22, col.lightened(0.25))
	draw_string(small, Vector2(x, 35), about, HORIZONTAL_ALIGNMENT_RIGHT, w, 15, DarkRelay.TEXT_2)
	_bar(Rect2(x, 46, w, 9), champ.hp / maxf(champ.max_hp, 1.0) if champ.alive else 0.0, COL_HP)
	if champ.uses_mana():
		_bar(Rect2(x, 57, w, 4), champ.mana_ratio(), SharkbiteKit.BAR_COLOR if champ.shark != null else DarkRelay.MANA)
	for i in WatchFeed.KEYS.size():
		_ability(Rect2(x + i * (ICON + 10.0), 70, ICON, ICON), WatchFeed.KEYS[i])
	var score := "%d/%d/%d" % [champ.kills, champ.deaths, champ.assists]
	draw_string(DarkRelay.display_font(), Vector2(16, 149), score, HORIZONTAL_ALIGNMENT_LEFT, 104, 18, DarkRelay.SIGNAL)
	var items_x := SIZE.x - 14.0 - Inventory.ITEM_SLOTS * (ITEM + 4.0) + 4.0
	draw_string(small, Vector2(100, 148), "%s Gold" % Scoreboard.fmt_gold(Scoreboard.net_worth(champ)), HORIZONTAL_ALIGNMENT_LEFT, items_x - 104, 14, DarkRelay.GOLD)
	for slot in Inventory.ITEM_SLOTS:
		_item(Rect2(items_x + slot * (ITEM + 4.0), 128, ITEM, ITEM), slot)
	var bond_x := 16.0
	var bond_w := (SIZE.x - 30.0) / maxf(1.0, bonds.size())
	for b in bonds:
		var tint := MatchBonds.color(b.kind)
		Champion.BOND_ICONS.draw(self, b.kind, Vector2(bond_x + 7, 178), 6.5, tint)
		var said := MatchBonds.line(b, champ) if bonds.size() == 1 else MatchBonds.short(b, champ)
		draw_string(DarkRelay.ui_font(600), Vector2(bond_x + 20, 183), _fit(DarkRelay.ui_font(600), said, 14, bond_w - 26), HORIZONTAL_ALIGNMENT_LEFT, bond_w - 24, 14, tint.lightened(0.2))
		bond_x += bond_w


func _ability(r: Rect2, key: String) -> void:
	draw_rect(r, DarkRelay.INSET)
	var a: AbilityData = champ.abilities.get(key)
	var state = cooldown_text(cooldowns, key, Game.match_time)
	var icon: Texture2D = AbilityIcons.champion(champ.data, a) if a != null else null
	if icon != null:
		draw_texture_rect(icon, r, false, Color.WHITE if cooldowns.is_empty() or (state is String and state == "") else Color(0.32, 0.34, 0.42))
	if state is String and state != "":
		_text(DarkRelay.display_font(true), Vector2(r.position.x, r.get_center().y + 9), state, 24, DarkRelay.SIGNAL, r.size.x)
	DrawShapes.frame(self, r, DarkRelay.UI_LINE if state is String and state == "" else DarkRelay.HULL_EDGE, 1.0)
	_text(DarkRelay.ui_font(700), Vector2(r.position.x + 3, r.end.y - 3), key, 11, DarkRelay.SIGNAL)


func _item(r: Rect2, slot: int) -> void:
	draw_rect(r, DarkRelay.INSET)
	var it: ItemData = champ.inventory.get_slot(slot) if champ.inventory != null else null
	if it != null and it.icon != null:
		draw_texture_rect(it.icon, r.grow(-1), false)
	elif it != null:
		draw_string(DarkRelay.ui_font(), Vector2(r.position.x, r.get_center().y + 4), it.display_name.left(2), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, DarkRelay.SIGNAL)
	DrawShapes.frame(self, r, DarkRelay.HULL_EDGE, 1.0)


func _bar(r: Rect2, ratio: float, col: Color) -> void:
	draw_rect(r, DarkRelay.INSET)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0.0, 1.0), r.size.y)), col)


## Outlined, so it reads over any picture. Centered in `w` when it is given.
func _text(font: Font, at: Vector2, s: String, fs: int, col: Color, w := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if w > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, at, s, align, w, fs, 5, DarkRelay.VOID)
	draw_string(font, at, s, align, w, fs, col)


## `s`, cut short with "…" if it is wider than `w`.
static func _fit(font: Font, s: String, fs: int, w: float) -> String:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
		return s
	while s.length() > 1 and font.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		s = s.left(-1)
	return s + "…"
