class_name HoldoutBar
extends Control
## A health bar of the Holdout screens: the Core's small one on the wave plate
## and a boss's wide one with its name.

var share := 1.0
var color := DarkRelay.UI_LINE
var text := ""


func _init(at_least: Vector2, tint: Color) -> void:
	custom_minimum_size = at_least
	color = tint
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `of` (0 to 1), and draws again only when that looks different.
func show_share(of: float, words := "") -> void:
	of = clampf(of, 0.0, 1.0)
	if absf(of - share) * maxf(size.x, 400.0) < 0.5 and words == text and (of > 0.0) == (share > 0.0):
		return
	share = of
	text = words
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(DarkRelay.VOID, 0.92))
	var inside := r.grow(-2.0)
	draw_rect(Rect2(inside.position, Vector2(inside.size.x * share, inside.size.y)), color)
	draw_rect(Rect2(inside.position, Vector2(inside.size.x * share, inside.size.y * 0.35)), Color(1, 1, 1, 0.14))
	draw_rect(r, DarkRelay.STEEL, false, 1.0)
	if text != "":
		var font := DarkRelay.display_font()
		var px := int(size.y * 0.66)
		draw_string_outline(font, Vector2(0, size.y * 0.74), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, 5, Color(DarkRelay.VOID, 0.85))
		draw_string(font, Vector2(0, size.y * 0.74), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, DarkRelay.SIGNAL)
