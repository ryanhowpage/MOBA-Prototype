class_name FriendFace
extends Control
## A player in the friends list: their initial on a small hull plate, or
## their account badge, with a dot for what they are doing (green: can be
## invited or joined, blue: in a game, gray: offline).

const SIDE := 40.0
## Statuses where the player is busy with an online game.
const IN_GAME := ["draft", "match", "watching"]

var _letter := ""
var _badge := ""
var _status := ""


## `status` is "" where it isn't known (requests, recent players).
static func make(who: Dictionary, status := "") -> FriendFace:
	var face := FriendFace.new()
	face.custom_minimum_size = Vector2(SIDE, SIDE)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face._letter = str(who.name).left(1).to_upper()
	face._badge = str(who.get("badge", ""))
	face._status = status
	return face


static func status_color(status: String) -> Color:
	return DarkRelay.TEXT_3 if status == "offline" else DarkRelay.UI_LINE if status in IN_GAME else DarkRelay.GOOD


func _draw() -> void:
	var fade := 0.45 if _status == "offline" else 1.0
	var box := Rect2(Vector2.ZERO, Vector2(SIDE, SIDE))
	var plate := DarkRelay.inset_style()
	plate.bg_color = Color(DarkRelay.HULL, fade)
	plate.border_color = Color(DarkRelay.HULL_EDGE.lightened(0.15), fade)
	plate.set_border_width_all(1)
	draw_style_box(plate, box)
	if BadgeIcon.known(_badge):
		draw_texture_rect(BadgeIcon.texture(_badge), box.grow(-4), false, Color(1, 1, 1, fade))
	else:
		var font := DarkRelay.display_font(true)
		var width := font.get_string_size(_letter, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_TITLE).x
		draw_string(font, Vector2((SIDE - width) / 2.0, SIDE / 2.0 + 8.0), _letter, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_TITLE, Color(DarkRelay.TEXT_2, fade))
	if _status != "":
		var at := Vector2(SIDE - 4.0, SIDE - 4.0)
		draw_circle(at, 7.0, DarkRelay.VOID, true, -1.0, true)
		draw_circle(at, 4.5, status_color(_status), true, -1.0, true)
