class_name MinimapArt
extends RefCounted
## Painted minimap art (art/minimap/<map>.png), one per map: a top-down render
## of the map's own Lit Hull ground, baked by tools/minimap_art/bake_minimap.tscn
## and painted by tools/minimap_art/paint_minimap.py. Each picture covers
## exactly the minimap's area (Game.map_half + Minimap.MARGIN), so the minimap
## draws it full size in place of its flat ground, river, lanes, rocks and
## walls, and keeps drawing every live mark on top.
##
## Only for real matches: the practice range and the tutorial build their own
## small maps under The Spire's id, so they keep the drawn minimap. A picture
## whose shape doesn't match the area in play (a map changed since the bake)
## is also skipped; rebake it with the tools above.

const DIR := "res://art/minimap/"
## How far the picture's width/height ratio may be off the area's (2%).
const ASPECT_SLACK := 0.02

static var _cache := {}


## The painted art for the map in play, or null to draw the map instead.
## `area_half` is the area the minimap covers (half-extents in x and z).
static func for_current_map(area_half: Vector2) -> Texture2D:
	if Game.practice != null or Game.map_id == "":
		return null
	return for_map(Game.map_id, area_half)


static func for_map(map_id: String, area_half: Vector2) -> Texture2D:
	if not _cache.has(map_id):
		var path := DIR + map_id + ".png"
		_cache[map_id] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = _cache[map_id]
	if tex == null or area_half.y <= 0.0 or tex.get_height() <= 0:
		return null
	var want := area_half.x / area_half.y
	var have := float(tex.get_width()) / tex.get_height()
	return tex if absf(have / want - 1.0) <= ASPECT_SLACK else null
