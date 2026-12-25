class_name Cosmetics
extends RefCounted
## What a player wears besides Voyager skins: a title, a banner, a ward look
## and a map look (data/cosmetics.json). Looks only, never a change to how anything
## plays. An id this build doesn't know shows nothing (or the default ward).

const CATALOG := "res://data/cosmetics.json"
const KINDS := ["title", "banner", "ward", "map"]
## The lowest skin tier (VoyagerSkins) that brings a style of each kind along. The
## style has the skin's id, and whoever has the skin has it
## (tools/accounts/season.go, stylesOf).
const WITH_SKIN := {"title": 3, "banner": 3, "ward": 4}
const KIND_NAMES := {"title": "Title", "banner": "Banner", "ward": "Ward Look", "map": "Map Look", "skin": "Skin", "credits": "Credits"}

static var _catalog := {}
static var _banners := {}


static func catalog() -> Dictionary:
	if _catalog.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
		if d is Dictionary:
			_catalog = d
			# What comes with a skin waits for that skin.
			for id: String in VoyagerSkins.every():
				if not VoyagerSkins.catalog().has(id):
					for kind: String in WITH_SKIN:
						_catalog[kind].erase(id)
	return _catalog


static func entry(kind: String, id: String) -> Dictionary:
	return catalog().get(kind, {}).get(id, {}) if kind in KINDS else {}


## True for a style that comes with the higher tier skin of the same id.
static func with_skin(kind: String, id: String) -> bool:
	return kind in WITH_SKIN and VoyagerSkins.catalog().has(id)


## "Night Shift", "Rivet Ace", or "" for nothing or an unknown id.
static func item_name(kind: String, id: String) -> String:
	if kind == "skin":
		return VoyagerSkins.skin_name(id)
	if kind == "title" and ":" in id:
		return _voyager_title(id)
	return str(entry(kind, id).get("name", ""))


## A title from mastery: "ace:rivet" is "Rivet Ace".
static func _voyager_title(id: String) -> String:
	var rank := id.get_slice(":", 0)
	var voyager := id.get_slice(":", 1)
	var path := "res://data/%s.tres" % voyager
	if not catalog().get("voyager_title", {}).has(rank) or not voyager.is_valid_ascii_identifier() or not ResourceLoader.exists(path):
		return ""
	var d := load(path) as ChampionData
	return "%s %s" % [d.display_name, catalog().voyager_title[rank]] if d != null else ""


## A picture of Relay Prime in map look `id` ("" is the map's own light), or
## null (tools/map_looks).
static func map_art(id: String) -> Texture2D:
	return load("res://art/map_looks/%s.jpg" % ("default" if id == "" else id)) if id == "" or not entry("map", id).is_empty() else null


## The banner picture, or null for none or an unknown id.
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


## The ward's [paint, trim] colors in look `id`, or [] for the default and for
## one that is a model of its own.
static func ward_colors(id: String) -> Array:
	var e := entry("ward", id)
	return [Color(str(e.paint)), Color(str(e.trim))] if e.has("paint") else []
