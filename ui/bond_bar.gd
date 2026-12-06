class_name BondBar
extends HBoxContainer
## The player's pair synergies (bonds) over the ability bar: one chip per
## bond, with an icon for its kind (proximity: two linked dots, passive: a
## diamond, combo: a spark), its name, and a tooltip with the partner, what
## it does and whether it is on right now. A chip glows gold while its bonus
## applies (a combo's while its cooldown is ready) and flashes when a combo
## fires. Fed rows from Synergies.hud_rows (offline) or the server's private
## state (NetChampion.bond_rows), so it looks the same online.

const GOLD := Color(1.0, 0.82, 0.35)
const DIM := Color(0.7, 0.72, 0.78, 0.8)
const KIND_TEXT := {"proximity": "Proximity bond", "passive": "Passive bond", "combo": "Combo bond"}

var _chips: Array = []


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the bond rows and highlights each combo that recently fired.
func show_rows(rows: Array, flashes: Dictionary) -> void:
	visible = not rows.is_empty()
	if rows.size() != _chips.size():
		for c in _chips:
			c.queue_free()
		_chips.clear()
		for i in rows.size():
			var chip := BondChip.new()
			add_child(chip)
			_chips.append(chip)
	for i in rows.size():
		_chips[i].set_row(rows[i], flashes.get(rows[i][0], 0.0))


## The tooltip text for one row.
static func tooltip_for(row: Array) -> String:
	var kind: String = row[1]
	var on: bool = row[2]
	var state := ""
	match kind:
		"combo":
			state = "Ready" if on else "On cooldown"
		"proximity":
			state = "On: %s is close" % row[5] if on else "Off: stay near %s" % row[5]
		_:
			state = "On" if on else "Off: in combat"
	return "%s\n%s with %s\n%s\n%s" % [row[0], KIND_TEXT.get(kind, "Bond"), row[5], row[4], state]


## One bond: kind icon and name, with a tooltip.
class BondChip extends Control:
	const H := 22.0
	var row: Array = []
	var flash := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(80, H)

	func set_row(r: Array, f: float) -> void:
		var changed: bool = r != row or (r.size() > 1 and r[1] == "combo" and f != flash)
		row = r
		flash = f if r[1] == "combo" else 0.0
		tooltip_text = BondBar.tooltip_for(r)
		var font := get_theme_default_font()
		var w := font.get_string_size(str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		custom_minimum_size = Vector2(w + H + 14.0, H)
		if changed:
			queue_redraw()

	func _make_custom_tooltip(for_text: String) -> Object:
		return DarkRelay.tooltip(for_text)

	func _draw() -> void:
		if row.is_empty():
			return
		var on: bool = row[2]
		var col: Color = BondBar.GOLD if on else BondBar.DIM
		if flash > 0.0:
			col = BondBar.GOLD.lerp(Color(1, 1, 1), clampf(flash, 0.0, 1.0))
		var box := DarkRelay.panel_style(Color(col, 0.75 if on else 0.35), 1, 5)
		box.bg_color = Color(DarkRelay.UI_BG, 0.85)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var c := Vector2(H * 0.5 + 3.0, size.y * 0.5)
		_icon(str(row[1]), c, 6.0, col)
		var font := get_theme_default_font()
		var p := Vector2(H + 6.0, size.y * 0.5 + 5.0)
		draw_string_outline(font, p, str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0))
		draw_string(font, p, str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)

	func _icon(kind: String, c: Vector2, r: float, col: Color) -> void:
		match kind:
			"proximity":
				# Two Voyagers linked within range.
				draw_arc(c, r, 0.0, TAU, 20, Color(col, 0.6), 1.0)
				draw_line(c + Vector2(-r * 0.55, 0), c + Vector2(r * 0.55, 0), col, 1.5)
				draw_circle(c + Vector2(-r * 0.55, 0), 2.2, col)
				draw_circle(c + Vector2(r * 0.55, 0), 2.2, col)
			"passive":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0),
						c + Vector2(0, r), c + Vector2(-r * 0.8, 0)]), col)
			_:
				# Combo: a four-point spark.
				var pts := PackedVector2Array()
				for i in 8:
					var ang := i * TAU / 8.0 - PI / 2.0
					var rr := r if i % 2 == 0 else r * 0.35
					pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
				draw_colored_polygon(pts, col)
