class_name ChampionPanel
extends Control
## The player's panel at the bottom of the screen: level badge with an XP
## ring, the Q/W/E ability boxes with cooldowns, health (with any shield) and
## mana bars, gold, CS, K/D and a compact stats grid. Hover an ability for its
## numbers. Read-only: it never changes game state.

const PANEL_SIZE := Vector2(700, 122)
const ABILITY_SIZE := 70.0
const ABILITY_GAP := 12.0
const ABILITY_X := 108.0
const BARS_RIGHT := 548.0

const COL_BG := Color(0.07, 0.08, 0.11, 0.88)
const COL_BORDER := Color(0.3, 0.55, 1.0, 0.7)
const COL_HP := Color(0.33, 0.8, 0.36)
const COL_HP_BACK := Color(0.25, 0.08, 0.08)
const COL_SHIELD := Color(0.92, 0.92, 0.92)
const COL_MANA := Color(0.3, 0.52, 1.0)
const COL_XP := Color(0.75, 0.45, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.35)
const COL_READY := Color(0.55, 0.8, 1.0)
const COL_NO_MANA := Color(0.25, 0.35, 0.8)
const COL_EMPOWER := Color(1.0, 0.8, 0.3)
const COL_TEXT := Color(1, 1, 1)
const COL_DIM := Color(0.72, 0.74, 0.8)

var champ = null


func _ready() -> void:
	custom_minimum_size = PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A non-empty tooltip turns tooltips on; _get_tooltip picks the text.
	tooltip_text = " "


func _process(_delta: float) -> void:
	queue_redraw()


func _ability_rect(i: int) -> Rect2:
	return Rect2(ABILITY_X + i * (ABILITY_SIZE + ABILITY_GAP), 6, ABILITY_SIZE, ABILITY_SIZE)


func _get_tooltip(at_position: Vector2) -> String:
	if not _has_champ():
		return ""
	for i in champ.ability_order.size():
		if _ability_rect(i).has_point(at_position):
			return _ability_tooltip(champ.abilities[champ.ability_order[i]])
	return ""


func _ability_tooltip(a: AbilityData) -> String:
	var cd: float = a.cooldown * 100.0 / (100.0 + champ.ability_haste)
	var lines := PackedStringArray()
	lines.append("[%s] %s  (%s)" % [a.key, a.display_name, a.kind])
	lines.append("Mana %d    Cooldown %.1fs" % [int(a.mana_cost), cd])
	if a.damage > 0.0:
		var what := "Shield" if a.kind == "shield" else "Damage"
		var ratios := ""
		if a.ad_ratio > 0.0:
			ratios += "  +%d%% AD" % int(a.ad_ratio * 100.0)
		if a.ap_ratio > 0.0:
			ratios += "  +%d%% AP" % int(a.ap_ratio * 100.0)
		lines.append("%s %d%s" % [what, int(a.damage), ratios])
	if a.cast_range > 0.0 and a.kind in ["skillshot", "dash", "area", "hook", "field", "blink"]:
		lines.append("Range %.0f" % a.cast_range)
	return "\n".join(lines)


func _has_champ() -> bool:
	return champ != null and is_instance_valid(champ)


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = COL_BG
	box.border_color = COL_BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	if not _has_champ():
		return
	var font := get_theme_default_font()
	_draw_level(font)
	for i in champ.ability_order.size():
		_draw_ability(font, i)
	_draw_bars(font)
	_draw_economy(font)
	_draw_stats(font)
	if not champ.alive:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.1, 0.55))


func _draw_level(font: Font) -> void:
	var c := Vector2(52, 52)
	draw_circle(c, 36.0, Color(0.12, 0.13, 0.18))
	draw_arc(c, 36.0, 0.0, TAU, 48, Color(0.25, 0.25, 0.32), 5.0, true)
	var frac := 1.0
	if champ.level < Champion.MAX_LEVEL:
		frac = clampf(champ.xp / maxf(champ.xp_to_next(), 1.0), 0.0, 1.0)
	if frac > 0.0:
		draw_arc(c, 36.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, COL_XP, 5.0, true)
	_text(font, Vector2(c.x - 40, c.y - 12), "LEVEL", 11, COL_DIM, 80, HORIZONTAL_ALIGNMENT_CENTER)
	_text(font, Vector2(c.x - 40, c.y + 16), str(champ.level), 30, COL_TEXT, 80, HORIZONTAL_ALIGNMENT_CENTER)
	_text(font, Vector2(4, 116), champ.unit_name, 13, COL_DIM, 96, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_ability(font: Font, i: int) -> void:
	var r := _ability_rect(i)
	var key: String = champ.ability_order[i]
	var a: AbilityData = champ.abilities[key]
	var left: float = champ.cooldowns[key]
	var full: float = maxf(a.cooldown * 100.0 / (100.0 + champ.ability_haste), 0.01)
	var no_mana: bool = champ.mana < a.mana_cost
	var empowered: bool = a.kind == "empower" and champ.empower_time > 0.0

	draw_rect(r, Color(0.16, 0.18, 0.24))
	# Name centred in the box (one or two lines), under the key badge.
	var name_h := font.get_multiline_string_size(a.display_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, 12).y
	_text(font, Vector2(r.position.x + 4, r.position.y + (r.size.y - name_h) / 2.0 + 18), a.display_name, 12, COL_TEXT, r.size.x - 8, HORIZONTAL_ALIGNMENT_CENTER, true)

	var border := COL_READY
	if left > 0.0:
		# Shade drains from the top as the cooldown runs out.
		var shade_h: float = r.size.y * clampf(left / full, 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x, shade_h)), Color(0, 0, 0, 0.72))
		draw_rect(Rect2(r.position + Vector2(0, shade_h), Vector2(r.size.x, r.size.y - shade_h)), Color(0, 0, 0, 0.25))
		var t := ("%.1f" % maxf(left, 0.1)) if left < 1.0 else str(int(ceilf(left)))
		_text(font, Vector2(r.position.x, r.position.y + 48), t, 24, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = Color(0.35, 0.37, 0.42)
	elif no_mana:
		draw_rect(r, Color(COL_NO_MANA, 0.45))
		border = COL_NO_MANA
	if empowered:
		border = COL_EMPOWER
	draw_rect(r, border, false, 3.0 if empowered else 2.0)

	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(16, 16)), Color(0, 0, 0, 0.75))
	_text(font, r.position + Vector2(2, 15), key, 13, COL_GOLD, 16, HORIZONTAL_ALIGNMENT_CENTER)
	if a.mana_cost > 0.0:
		_text(font, r.position + Vector2(r.size.x - 44, r.size.y - 4), str(int(a.mana_cost)), 12,
			Color(0.6, 0.75, 1.0) if not no_mana else Color(1.0, 0.5, 0.45), 40, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_bars(font: Font) -> void:
	var x0 := ABILITY_X
	var w := BARS_RIGHT - x0
	# Health, with any shield drawn as a white segment after it.
	var hp_r := Rect2(x0, 82, w, 18)
	draw_rect(hp_r, COL_HP_BACK)
	var shield: float = champ.shield if champ.shield_time > 0.0 else 0.0
	var total: float = maxf(champ.max_hp, champ.hp + shield)
	var hp_w: float = w * clampf(champ.hp / total, 0.0, 1.0)
	draw_rect(Rect2(hp_r.position, Vector2(hp_w, hp_r.size.y)), COL_HP)
	if shield > 0.0:
		var sh_w: float = w * clampf(shield / total, 0.0, 1.0)
		draw_rect(Rect2(hp_r.position + Vector2(hp_w, 0), Vector2(sh_w, hp_r.size.y)), COL_SHIELD)
	_ticks(hp_r, total)
	draw_rect(hp_r, Color(0, 0, 0, 0.8), false, 1.0)
	var hp_text := "%d / %d" % [int(ceilf(champ.hp)), int(champ.max_hp)]
	if shield > 0.0:
		hp_text += "  (+%d)" % int(shield)
	_text(font, Vector2(x0, 97), hp_text, 13, COL_TEXT, w, HORIZONTAL_ALIGNMENT_CENTER)

	# Mana.
	var mp_r := Rect2(x0, 104, w, 13)
	draw_rect(mp_r, Color(0.06, 0.08, 0.2))
	if champ.max_mana > 0.0:
		draw_rect(Rect2(mp_r.position, Vector2(w * clampf(champ.mana / champ.max_mana, 0.0, 1.0), mp_r.size.y)), COL_MANA)
	draw_rect(mp_r, Color(0, 0, 0, 0.8), false, 1.0)
	_text(font, Vector2(x0, 115), "%d / %d" % [int(champ.mana), int(champ.max_mana)], 11, COL_TEXT, w, HORIZONTAL_ALIGNMENT_CENTER)


## Faint marks every 100 health so the bar reads at a glance.
func _ticks(r: Rect2, total: float) -> void:
	if total <= 0.0:
		return
	var step := 100.0
	var x := step
	while x < total:
		var px: float = r.position.x + r.size.x * (x / total)
		var big := int(x) % 1000 == 0
		draw_line(Vector2(px, r.position.y), Vector2(px, r.position.y + (r.size.y if big else r.size.y * 0.45)), Color(0, 0, 0, 0.5), 1.0)
		x += step


func _draw_economy(font: Font) -> void:
	var x := ABILITY_X + 3 * (ABILITY_SIZE + ABILITY_GAP) + 4
	var w := BARS_RIGHT - x
	_text(font, Vector2(x, 32), "%d g" % champ.gold, 26, COL_GOLD, w, HORIZONTAL_ALIGNMENT_LEFT)
	_text(font, Vector2(x, 54), "CS %d" % champ.cs, 15, COL_TEXT, w, HORIZONTAL_ALIGNMENT_LEFT)
	_text(font, Vector2(x, 74), "K/D %d / %d" % [champ.kills, champ.deaths], 15, COL_TEXT, w, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_stats(font: Font) -> void:
	var x := BARS_RIGHT + 12
	var rows := [
		["AD", str(int(champ.attack_damage))], ["AP", str(int(champ.ability_power))],
		["Armor", str(int(champ.armor))], ["AS", "%.2f" % champ.attack_speed],
		["Haste", str(int(champ.ability_haste))], ["Move", "%.1f" % champ.move_speed],
	]
	for i in rows.size():
		var col := i % 2
		var row := i / 2
		var p := Vector2(x + col * 68, 24 + row * 22)
		_text(font, p, rows[i][0], 12, COL_DIM, 40, HORIZONTAL_ALIGNMENT_LEFT)
		_text(font, p, rows[i][1], 14, COL_TEXT, 62, HORIZONTAL_ALIGNMENT_RIGHT)
	if champ.lifesteal > 0.0 or champ.armor_pen > 0.0:
		var extra := PackedStringArray()
		if champ.lifesteal > 0.0:
			extra.append("LS %d%%" % int(champ.lifesteal * 100.0))
		if champ.armor_pen > 0.0:
			extra.append("Pen %d%%" % int(champ.armor_pen * 100.0))
		_text(font, Vector2(x, 90), "  ".join(extra), 12, COL_DIM, 132, HORIZONTAL_ALIGNMENT_LEFT)


## Outlined text. `pos` is the baseline-left of a box `width` wide.
func _text(font: Font, pos: Vector2, s: String, font_size: int, col: Color, width: float, align: HorizontalAlignment, wrap := false) -> void:
	if wrap:
		draw_multiline_string_outline(font, pos - Vector2(0, font_size), s, align, width, font_size, 2, 4, Color(0, 0, 0))
		draw_multiline_string(font, pos - Vector2(0, font_size), s, align, width, font_size, 2, col)
		return
	draw_string_outline(font, pos, s, align, width, font_size, 4, Color(0, 0, 0))
	draw_string(font, pos, s, align, width, font_size, col)
