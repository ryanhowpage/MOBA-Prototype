class_name PickCard
extends Button
## One choice in the talent and stat point pickers: a card you click anywhere,
## with a picture, a name, the key that picks it and, when it has one, a line
## or more on what it does. The card is as tall as its text needs.

const PAD := 10.0
const ICON := 40.0
const GLYPH := 20.0
const LINE_GAP := 3.0
const NAME_SIZE := DarkRelay.FS_BODY
const BODY_SIZE := DarkRelay.FS_SMALL

## Which drawn sign stands for a stat, for choices without an ability picture.
const STAT_GLYPHS := {
	"attack_damage": "power", "ability_power": "power",
	"max_hp": "health", "max_mana": "health",
	"ability_haste": "haste", "attack_speed_pct": "haste",
	"armor": "guard", "energy_resist": "guard",
	"move_speed": "speed",
}

var title := ""
var body := ""
## The ability's (or passive's) picture, and the key letter on its corner.
var picture: Texture2D = null
var badge := ""
## Sign drawn when there is no picture: a value of STAT_GLYPHS.
var glyph := ""
## Input action that picks this card; its live key shows top right.
var action := ""
## Draws the green edge and Recommended tag (core/recommended.gd).
var recommended := false
## Times it was taken already ("x2" by the key); 0 shows nothing.
var count := 0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Redraws the card with its current fields at `width`.
func refresh(width: float) -> void:
	custom_minimum_size = Vector2(width, _height(width))
	queue_redraw()


## The key that picks this card (such as Ctrl and 1), or "" when it is unbound.
func key_text() -> String:
	return Keybinds.label(action)


## The sign for a choice that adds `stats`, from its first known stat.
static func glyph_for(stats: Dictionary) -> String:
	for id in stats:
		if STAT_GLYPHS.has(String(id)):
			return STAT_GLYPHS[String(id)]
	return "power"


func _text_x() -> float:
	return PAD + (ICON if picture != null else GLYPH) + PAD


func _body_height(width: float) -> float:
	if body == "":
		return 0.0
	return DarkRelay.ui_font().get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, width - _text_x() - PAD, BODY_SIZE).y


func _height(width: float) -> float:
	var text_h := DarkRelay.ui_font(700).get_height(NAME_SIZE)
	if body != "":
		text_h += LINE_GAP + _body_height(width)
	return ceilf(maxf(text_h, ICON if picture != null else GLYPH) + PAD * (2.0 if body != "" or picture != null else 1.6))


func _draw() -> void:
	var alpha := 0.45 if disabled else 1.0
	var name_font := DarkRelay.ui_font(700)
	var name_h := name_font.get_height(NAME_SIZE)
	var x := _text_x()
	var y := PAD if body != "" else (size.y - name_h) / 2.0
	# Picture, or the drawn sign.
	if picture != null:
		var pic := Rect2(PAD, PAD, ICON, ICON)
		draw_texture_rect(AbilityIcons.small(picture, int(ICON)), pic, false, Color(1, 1, 1, alpha))
		if badge != "":
			_draw_key(badge, Vector2(pic.end.x + 3, pic.end.y - 13), DarkRelay.SIGNAL)
	else:
		var gy := y + name_h / 2.0
		_draw_glyph(Vector2(PAD + GLYPH / 2.0, gy), Color(DarkRelay.GOLD, alpha))
	# Key and count, top right.
	var right := size.x - PAD
	var key := key_text()
	if key != "":
		right -= _draw_key(key, Vector2(right, y + name_h / 2.0 - 8.0), Color(DarkRelay.SIGNAL if is_hovered() else DarkRelay.TEXT_2, alpha)) + 8.0
	if count > 0:
		var n := "x%d" % count
		var w := name_font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE).x
		draw_string(name_font, Vector2(right - w, y + name_h / 2.0 + 5.0), n, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE, Color(DarkRelay.GOLD, alpha))
		right -= w + 8.0
	if recommended:
		var tag_font := DarkRelay.ui_font(700)
		var tag_w := tag_font.get_string_size("Recommended", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 12.0
		var tag := Rect2(right - tag_w, y + name_h / 2.0 - 8.0, tag_w, 16)
		draw_rect(tag, DarkRelay.GOOD)
		draw_string(tag_font, tag.position + Vector2(6, 12), "Recommended", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO, DarkRelay.VOID)
		right -= tag_w + 8.0
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), DarkRelay.GOOD, false, 2.0)
	# Name, shrunk if the key leaves too little room, then what it does.
	var fs := NAME_SIZE
	while fs > DarkRelay.FS_MICRO and name_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > right - x:
		fs -= 1
	draw_string(name_font, Vector2(x, y + name_font.get_ascent(NAME_SIZE)), title, HORIZONTAL_ALIGNMENT_LEFT, right - x, fs, Color(DarkRelay.SIGNAL, alpha))
	if body != "":
		var font := DarkRelay.ui_font()
		draw_multiline_string(font, Vector2(x, y + name_h + LINE_GAP + font.get_ascent(BODY_SIZE)), body, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - PAD, BODY_SIZE, -1, Color(DarkRelay.TEXT_2, alpha))


## A small key chip whose top right corner is at `at`. Returns its width.
func _draw_key(key: String, at: Vector2, col: Color) -> float:
	var font := DarkRelay.ui_font(700)
	var w := maxf(16.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 10.0)
	var box := Rect2(at - Vector2(w, 0), Vector2(w, 16))
	draw_rect(box, DarkRelay.VOID)
	draw_rect(box, DarkRelay.HULL_EDGE, false, 1.0)
	draw_string(font, Vector2(box.position.x, at.y + 12), key, HORIZONTAL_ALIGNMENT_CENTER, w, DarkRelay.FS_MICRO, col)
	return w


## Line signs, 20 px across, centered on `c`.
func _draw_glyph(c: Vector2, col: Color) -> void:
	match glyph:
		"health":
			draw_rect(Rect2(c - Vector2(2.5, 8), Vector2(5, 16)), col)
			draw_rect(Rect2(c - Vector2(8, 2.5), Vector2(16, 5)), col)
		"haste":
			draw_arc(c, 8.0, 0.0, TAU, 32, col, 2.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(0, -5), c, c + Vector2(4, 2)]), col, 2.0, true)
		"speed":
			for dx in [-6.0, 1.0]:
				draw_polyline(PackedVector2Array([c + Vector2(dx, -7), c + Vector2(dx + 6, 0), c + Vector2(dx, 7)]), col, 2.5, true)
		"guard":
			draw_polyline(PackedVector2Array([c + Vector2(0, -8), c + Vector2(7, -5), c + Vector2(6, 3), c + Vector2(0, 8), c + Vector2(-6, 3), c + Vector2(-7, -5), c + Vector2(0, -8)]), col, 2.0, true)
		_:
			# A four-point spark.
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(2.5, -2.5), c + Vector2(9, 0), c + Vector2(2.5, 2.5), c + Vector2(0, 9), c + Vector2(-2.5, 2.5), c + Vector2(-9, 0), c + Vector2(-2.5, -2.5)]), col)
