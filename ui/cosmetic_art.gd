class_name CosmeticArt
extends Control
## The picture of a cosmetic's card in the ship panel style: the art with cut
## corners, dark at the bottom where the words go, in a steel frame that lights
## up when the card is pointed at or picked. Used by ShopCard and SkinCard.

## The frame's cut corners: top left and bottom right, and the other two.
const CUT := 15.0
const NICK := 5.0
## The frame's lines sit this far in.
const RIM := 3.0

var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## Part of ShipParts: "card", "card_hover" or "card_on".
var frame := &"card":
	set(value):
		if value != frame:
			frame = value
			queue_redraw()
## Darkens what the player doesn't have.
var tint := Color.WHITE:
	set(value):
		if value != tint:
			tint = value
			queue_redraw()
## How much of the height the dark behind the words takes, 0 for none.
var fade := 0.55


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-RIM)
	if r.size.x < CUT * 2.0 or r.size.y < CUT * 2.0:
		return
	var shape := _shape(r)
	draw_colored_polygon(shape, DarkRelay.INSET)
	if texture != null:
		# Covers the card, cropped evenly.
		var art := Vector2(texture.get_size())
		var k := maxf(r.size.x / art.x, r.size.y / art.y)
		var span := r.size / (art * k)
		var from := (Vector2.ONE - span) * 0.5
		var uvs := PackedVector2Array()
		for p in shape:
			uvs.append(from + (p - r.position) / r.size * span)
		draw_colored_polygon(shape, tint, uvs, texture)
	if fade > 0.0:
		var top := r.end.y - r.size.y * fade
		var mid := r.end.y - r.size.y * fade * 0.55
		var clear := Color(DarkRelay.VOID, 0.0)
		var some := Color(DarkRelay.VOID, 0.72)
		var most := Color(DarkRelay.VOID, 0.94)
		draw_polygon(PackedVector2Array([Vector2(r.position.x, top), Vector2(r.end.x, top), Vector2(r.end.x, mid), Vector2(r.position.x, mid)]),
			PackedColorArray([clear, clear, some, some]))
		draw_polygon(PackedVector2Array([Vector2(r.position.x, mid), Vector2(r.end.x, mid), Vector2(r.end.x, r.end.y - CUT), Vector2(r.end.x - CUT, r.end.y),
			Vector2(r.position.x + NICK, r.end.y), Vector2(r.position.x, r.end.y - NICK)]), PackedColorArray([some, some, most, most, most, most]))
	ShipBox.draw_part(get_canvas_item(), frame, Rect2(Vector2.ZERO, size))


static func _shape(r: Rect2) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + CUT, a.y), Vector2(b.x - NICK, a.y), Vector2(b.x, a.y + NICK), Vector2(b.x, b.y - CUT),
		Vector2(b.x - CUT, b.y), Vector2(a.x + NICK, b.y), Vector2(a.x, b.y - NICK), Vector2(a.x, a.y + CUT)])
