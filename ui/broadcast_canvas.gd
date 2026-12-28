class_name BroadcastCanvas
extends Control
## What the Relay Spectator's stats graphics share: the panel, and text in the
## game's two fonts placed by its middle line. Drawn for a 1920 x 1080 stream;
## ui/broadcast_graphics.gd scales each one to the window.

const DESIGN := Vector2(1920, 1080)
const BRIGHT := 0.35
const ZONES := [["1 to 4", "Upper Bracket"], ["5 to 8", "Lower Bracket"], ["9 to 12", "Out"]]
## A row about the match being watched, or that just finished.
const HOT := Color("1F3350")
const ROW_2 := Color("0E1422")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## A team's color, light enough to read as text.
static func team_text(t: int) -> Color:
	return Game.team_color(t).lightened(BRIGHT)


func panel(r: Rect2, fill := Color(DarkRelay.VOID, 0.93), edge := DarkRelay.HULL_EDGE, width := 1) -> void:
	var box := DarkRelay.panel_style(edge, width, 12)
	box.bg_color = fill
	draw_style_box(box, r)


## Text whose middle line is at `y`, in a box `w` wide from `x`. Shrinks until
## it fits.
func text(font: Font, x: float, y: float, w: float, s: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while fs > 12 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	draw_string(font, Vector2(x, y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0), s, align, w, fs, col)


## Text over as many lines as it needs, its first line's top at `top`.
func para(x: float, top: float, w: float, s: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := DarkRelay.ui_font(400)
	draw_multiline_string(font, Vector2(x, top + font.get_ascent(fs)), s, align, w, fs, -1, col)


## Titles, names and numbers.
func head(x: float, y: float, w: float, s: String, fs: int, col := DarkRelay.TRUE_TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	text(DarkRelay.display_font(true), x, y, w, s, fs, col, align)


## Labels.
func small(x: float, y: float, w: float, s: String, fs := 18, col := DarkRelay.TEXT_2, align := HORIZONTAL_ALIGNMENT_LEFT, weight := 600) -> void:
	text(DarkRelay.ui_font(weight), x, y, w, s, fs, col, align)


func face(c, r: Rect2, col: Color, edge := 2.0) -> void:
	var tex: Texture2D = AbilityIcons.face(c.data) if is_instance_valid(c) and c.data != null else null
	draw_rect(r, DarkRelay.INSET)
	if tex != null:
		draw_texture_rect(tex, r, false)
	if edge > 0.0:
		draw_rect(r, col, false, edge)


## Places gained (up), lost (down) or none.
func move_mark(x: float, y: float, w: float, places: int, fs := 20) -> void:
	if places == 0:
		small(x, y, w, "–", fs, DarkRelay.TEXT_2, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var col := DarkRelay.GOOD if places > 0 else DarkRelay.BAD.lightened(0.25)
	var at := Vector2(x + w / 2.0 - 12.0, y)
	var up := -1.0 if places > 0 else 1.0
	draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -6 * up), at + Vector2(7, -6 * up), at + Vector2(0, 6 * up)]), col)
	small(x + w / 2.0 + 1.0, y, w / 2.0, str(absi(places)), fs, col, HORIZONTAL_ALIGNMENT_LEFT, 700)


## The cup's mark, its name and a line under it.
func lockup(x: float, y: float, title: String, under: String) -> void:
	draw_rect(Rect2(x, y - 28, 56, 56), DarkRelay.GOLD, false, 2.0)
	var at := Vector2(x + 12, y - 16)
	draw_polyline(PackedVector2Array([at + Vector2(16, 3), at + Vector2(29, 28), at + Vector2(3, 28), at + Vector2(16, 3)]), DarkRelay.GOLD, 2.6, true)
	draw_circle(at + Vector2(16, 19), 3.2, DarkRelay.GOLD)
	head(x + 74, y - 15, 760, title, 38)
	small(x + 74, y + 23, 760, under, 20)


## The color of where `place` in Stage 1 leads (EventFeed.UPPER, LOWER).
static func zone_color(place: int) -> Color:
	return DarkRelay.UI_LINE if place <= EventFeed.UPPER else DarkRelay.GOLD if place <= EventFeed.LOWER else DarkRelay.TEXT_3.lightened(0.2)
