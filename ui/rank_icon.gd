class_name RankIcon
extends Control
## A ranked emblem (art/ranked/): Orbit, Lunar, Solar, Stellar or Galactic, by
## the rank's place in the ladder (0 to 4). -1 is a player still in placements,
## who has no emblem yet.
##
## As a node: `RankIcon.make(2, 96)`. Screens that draw themselves call
## `RankIcon.draw_on(self, 2, rect)` from _draw().

## Same order as "ranks" in tools/accounts/ranked.json.
const IDS := ["orbit", "lunar", "solar", "stellar", "galactic"]
const TITLES := ["Orbit", "Lunar", "Solar", "Stellar", "Galactic"]
const COLORS := [Color("8FA3BF"), Color("CFD8EA"), Color("FFB13D"), Color("7FE3FF"), Color("C79BFF")]
const STEPS := ["", "I", "II", "III"]

static var _textures := {}

var rank := -1:
	set(value):
		rank = value
		queue_redraw()


static func make(new_rank: int, side: float) -> RankIcon:
	var icon := RankIcon.new()
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.rank = new_rank
	return icon


static func known(r: int) -> bool:
	return r >= 0 and r < IDS.size()


## "Solar II", "Galactic", or "Unranked" during placements.
static func title(r: int, step := 0) -> String:
	if not known(r):
		return "Unranked"
	return (TITLES[r] + " " + STEPS[clampi(step, 0, 3)]).strip_edges()


static func color(r: int) -> Color:
	return COLORS[r] if known(r) else DarkRelay.TEXT_2


static func texture(r: int) -> Texture2D:
	if not _textures.has(r):
		var path := "res://art/ranked/%s.svg" % IDS[r]
		_textures[r] = load(path) if ResourceLoader.exists(path) else null
	return _textures[r]


static func draw_on(canvas: CanvasItem, r: int, rect: Rect2) -> void:
	if known(r):
		var image := texture(r)
		if image != null:
			canvas.draw_texture_rect(image, rect, false)
		return
	# Placements: an empty hexagon where the emblem will go.
	var points := PackedVector2Array()
	for i in 7:
		points.append(rect.get_center() + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * rect.size.x * 0.39)
	canvas.draw_colored_polygon(points.slice(0, 6), DarkRelay.INSET)
	canvas.draw_polyline(points, DarkRelay.TEXT_3, maxf(1.0, rect.size.x * 0.025), true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_on(self, rank, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)))
