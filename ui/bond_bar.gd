class_name BondBar
extends HBoxContainer
## One chip per bond above the ability bar. The icon and color identify
## its template. Its tooltip describes the effect, partner and current state.
## Offline and online use the same rows from Synergies.hud_rows.

const GOLD := DarkRelay.GOLD
const DIM := Color(DarkRelay.TEXT_2, 0.8)

const TEMPLATE_NAMES := {"crew": "Crossfire", "echo": "Ult Echo"}
const ICONS := preload("res://ui/bond_icons.gd")
const TEMPLATE_COLORS := ICONS.COLORS

var _chips: Array = []


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the bond rows and highlights each bond that recently fired.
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
	var status := "Formed" if kind == "squad" else ("Ready" if on else "On cooldown")
	return "%s\n%s · %s\n%s\n%s" % [row[0], TEMPLATE_NAMES.get(kind, kind.capitalize()), row[5], row[4], status]


## One bond: kind icon and name, with a tooltip.
class BondChip extends Control:
	const H := 22.0
	var row: Array = []
	var flash := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(80, H)

	func set_row(r: Array, f: float) -> void:
		var changed: bool = r != row or f != flash
		row = r
		flash = f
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
		var tint: Color = BondBar.TEMPLATE_COLORS.get(row[1], BondBar.GOLD)
		var col: Color = tint if on else tint.lerp(BondBar.DIM, 0.7)
		if flash > 0.0:
			col = tint.lerp(Color(1, 1, 1), clampf(flash, 0.0, 1.0))
		var box := DarkRelay.panel_style(Color(col, 0.75 if on else 0.35), 1, 5)
		box.bg_color = Color(DarkRelay.UI_BG, 0.85)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var c := Vector2(H * 0.5 + 3.0, size.y * 0.5)
		BondBar.ICONS.draw(self, str(row[1]), c, 6.0, col)
		var font := get_theme_default_font()
		var p := Vector2(H + 6.0, size.y * 0.5 + 5.0)
		draw_string_outline(font, p, str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0))
		draw_string(font, p, str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
