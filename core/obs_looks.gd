class_name ObsLooks
extends RefCounted
## Where the casters' cameras stand in the Relay scenes of OBS, for a
## 1920 x 1080 stream. core/obs_link.gd puts the cameras there; the draft board,
## the standings and the match (ui/caster_frame.gd) leave the space free and
## draw a frame round it, with the caster's name in a strip under the picture.

const DESIGN := Vector2(1920, 1080)
## The height of the name's strip, inside the box.
const STRIP := 36.0
## Clear of the scoreboard, whose left edge is at 390 in 3v3v3.
const MATCH_BOX := Rect2(16, 786, 364, 240)
const STANDINGS_BOX := Rect2(1286, 146, 586, 330)


## The box of each camera in `scene` when `count` casters have one, from the
## left. `three` is for The Delta's draft board.
static func boxes(scene: String, count: int, three := false) -> Array:
	match scene:
		ObsLink.DRAFT:
			if three:
				return [Rect2(40, 230, 576, 330), Rect2(1304, 230, 576, 330)]
			if count < 2:
				return [Rect2(676, 462, 568, 320)]
			return [Rect2(540, 462, 412, 320), Rect2(968, 462, 412, 320)]
		ObsLink.MATCH:
			return [MATCH_BOX]
		ObsLink.STANDINGS:
			if count < 2:
				return [STANDINGS_BOX]
			var half := Vector2(STANDINGS_BOX.size.x / 2.0 - 6.0, STANDINGS_BOX.size.y)
			return [Rect2(STANDINGS_BOX.position, half), Rect2(STANDINGS_BOX.end - half, half)]
	return []


## Every box a camera can have in `scene`: one found anywhere else was moved by
## the caster, and stays there.
static func every_box(scene: String) -> Array:
	var out := []
	for count in [1, 2]:
		for three in [false, true]:
			for box in boxes(scene, count, three):
				if not box in out:
					out.append(box)
	return out


## The camera's part of a box.
static func picture(box: Rect2) -> Rect2:
	return Rect2(box.position, box.size - Vector2(0, STRIP))


## A camera's frame and its caster's name. The camera itself is OBS's.
static func draw_frame(on: CanvasItem, box: Rect2, caster: String) -> void:
	on.draw_rect(box.grow(2), DarkRelay.HULL_EDGE)
	on.draw_rect(box, DarkRelay.INSET)
	var strip := Rect2(box.position.x, box.end.y - STRIP, box.size.x, STRIP)
	on.draw_rect(Rect2(strip.position, Vector2(5, STRIP)), DarkRelay.GOLD)
	var font := DarkRelay.display_font(true)
	var fs := 22
	while fs > 12 and font.get_string_size(caster, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > box.size.x - 32:
		fs -= 1
	on.draw_string(font, Vector2(strip.position.x + 18, strip.get_center().y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0),
		caster, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 28, fs, DarkRelay.TRUE_TEXT)


## A box without a camera, so the board looks finished without one.
static func draw_empty(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box, DarkRelay.INSET)
	on.draw_rect(box, DarkRelay.HULL_EDGE, false, 1.0)
	var logo := _logo()
	var h := minf(190.0, box.size.y - 60.0)
	var at := Vector2(h * logo.get_width() / logo.get_height(), h)
	on.draw_texture_rect(logo, Rect2(box.get_center() - at / 2.0, at), false)


static var _logo_kept: Texture2D

static func _logo() -> Texture2D:
	if _logo_kept == null:
		_logo_kept = RelayLogo.logo_texture(380.0)
	return _logo_kept
