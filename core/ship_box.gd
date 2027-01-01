class_name ShipBox
extends StyleBox
## One metal part of the ship panel style (a frame, button or field), stretched
## to any size: the corners keep their shape and only the middle grows. The parts
## are drawn in art/ui/ship/ship_ui.png at 2 px per design px, so they stay sharp
## up to a 200% UI scale.
##
## Most code gets its boxes from DarkRelay (window_style, ui_theme) or ShipStyle.
## The fields below are named like StyleBoxFlat's, so a screen can still ask for
## its own glass color (bg_color) and light color (border_color).

const SHEET := preload("res://art/ui/ship/ship_ui.png")
## Under this height a button uses the part made for small buttons.
const SMALL_UNDER := 46.0
const SMALL := {
	&"button": &"small", &"button_hover": &"small_hover", &"button_down": &"small_down",
	&"button_on": &"small_on", &"button_off": &"small_off",
	&"primary": &"psmall", &"primary_hover": &"psmall_hover", &"primary_down": &"psmall_down",
}

## The part's name in ShipParts.
@export var part := &"panel"
## Color of the glass inside a window or panel frame.
@export var bg_color := Color("0E1526", 0.93)
## Color of the light along the inside of a window or panel frame. Violet is the
## ship's own light; use cyan only where the frame itself can be clicked.
@export var border_color := Color("8F72E0")
## Soft light (or shadow) around the part, and how far it reaches.
@export var shadow_color := Color(0, 0, 0, 0)
@export var shadow_size := 0
@export var shadow_offset := Vector2.ZERO
## Draws the part this much smaller on every side (a bar's filling in its rail).
@export var draw_inset := 0.0
## Tints the whole part (for fading it, or coloring a bar's filling).
@export var modulate := Color.WHITE


static func make(part_name: StringName, margin_x := 0.0, margin_y := -1.0) -> ShipBox:
	var box := ShipBox.new()
	box.part = part_name
	box.content_margin_left = margin_x
	box.content_margin_right = margin_x
	box.content_margin_top = margin_x if margin_y < 0.0 else margin_y
	box.content_margin_bottom = box.content_margin_top
	return box


## Same call as StyleBoxFlat's: a wider soft edge in `color`.
func glow(color: Color, size: int) -> ShipBox:
	shadow_color = color
	shadow_size = size
	return self


func _draw(item: RID, rect: Rect2) -> void:
	rect = rect.grow(-draw_inset)
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	if shadow_size > 0 and shadow_color.a > 0.0:
		var soft := rect.grow(shadow_size)
		soft.position += shadow_offset
		draw_part(item, &"soft", soft, shadow_color * modulate)
	var name := part
	if SMALL.has(name) and rect.size.y < SMALL_UNDER:
		name = SMALL[name]
	if name == &"window" or name == &"panel":
		draw_part(item, &"window_glass" if name == &"window" else &"panel_glass", rect, bg_color * modulate)
		draw_part(item, name, rect, modulate)
		draw_part(item, &"window_lamp" if name == &"window" else &"panel_lamp", rect, border_color * modulate)
	else:
		draw_part(item, name, rect, modulate)


## Draws part `name` over `rect` on a canvas item. Parts too big for the rect
## shrink their corners to fit.
static func draw_part(item: RID, name: StringName, rect: Rect2, tint := Color.WHITE) -> void:
	var info: Array = ShipParts.PARTS[name]
	var src: Rect2 = info[0]
	var m: Vector4 = info[1]
	var tex := SHEET.get_rid()
	if m == Vector4.ZERO:
		RenderingServer.canvas_item_add_texture_rect_region(item, rect, tex, src, tint)
		return
	var k := minf(1.0, minf(rect.size.x / maxf(m.x + m.z, 1.0), rect.size.y / maxf(m.y + m.w, 1.0)))
	# Part edges, then the same edges on screen.
	var sx := [0.0, m.x * 2.0, src.size.x - m.z * 2.0, src.size.x]
	var sy := [0.0, m.y * 2.0, src.size.y - m.w * 2.0, src.size.y]
	var dx := [0.0, m.x * k, rect.size.x - m.z * k, rect.size.x]
	var dy := [0.0, m.y * k, rect.size.y - m.w * k, rect.size.y]
	for row in 3:
		var h: float = dy[row + 1] - dy[row]
		if h <= 0.01:
			continue
		for col in 3:
			var w: float = dx[col + 1] - dx[col]
			if w <= 0.01:
				continue
			RenderingServer.canvas_item_add_texture_rect_region(item,
				Rect2(rect.position + Vector2(dx[col], dy[row]), Vector2(w, h)), tex,
				Rect2(src.position + Vector2(sx[col], sy[row]), Vector2(sx[col + 1] - sx[col], sy[row + 1] - sy[row])), tint)


## A part as a picture `size` px big, for places that take a texture (slider
## knobs, check boxes).
static func picture(name: StringName, size: Vector2i) -> Texture2D:
	var img := SHEET.get_image()
	if img == null or img.is_empty():  # Headless builds may carry no pictures.
		var blank := PlaceholderTexture2D.new()
		blank.size = size
		return blank
	if img.is_compressed():
		img.decompress()
	var tex := ImageTexture.create_from_image(img.get_region(Rect2i(ShipParts.PARTS[name][0])))
	tex.set_size_override(size)
	return tex
