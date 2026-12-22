class_name Cosmetics
extends RefCounted
## What a player wears besides Voyager skins: a title, a banner and a ward
## look (data/cosmetics.json). Looks only, never a change to how anything
## plays. An id this build doesn't know shows nothing (or the default ward).

const CATALOG := "res://data/cosmetics.json"
const KINDS := ["title", "banner", "ward"]
const KIND_NAMES := {"title": "Title", "banner": "Banner", "ward": "Ward Look", "credits": "Credits"}

static var _catalog := {}
static var _banners := {}


static func catalog() -> Dictionary:
	if _catalog.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
		if d is Dictionary:
			_catalog = d
	return _catalog


static func entry(kind: String, id: String) -> Dictionary:
	return catalog().get(kind, {}).get(id, {}) if kind in KINDS else {}


## "Night Shift", or "" for nothing or an unknown id.
static func item_name(kind: String, id: String) -> String:
	return str(entry(kind, id).get("name", ""))


static func banner(id: String) -> Texture2D:
	if entry("banner", id).is_empty():
		return null
	if not _banners.has(id):
		_banners[id] = load("res://art/banners/%s.svg" % id)
	return _banners[id]


## Fills `rect` of a screen that draws itself with the middle of the banner,
## darkened by `shade` (0 to 1) so text on it stays readable.
static func draw_banner(on: CanvasItem, id: String, rect: Rect2, shade := 0.0) -> void:
	var art := banner(id)
	if art == null or not rect.has_area():
		return
	var full := art.get_size()
	var crop := rect.size / maxf(rect.size.x / full.x, rect.size.y / full.y)
	on.draw_texture_rect_region(art, rect, Rect2((full - crop) * 0.5, crop))
	if shade > 0.0:
		on.draw_rect(rect, Color(DarkRelay.VOID, shade))


## The ward's [paint, trim] colors in look `id`, or [] for the default.
static func ward_colors(id: String) -> Array:
	var e := entry("ward", id)
	return [Color(str(e.paint)), Color(str(e.trim))] if not e.is_empty() else []
