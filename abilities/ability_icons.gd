class_name AbilityIcons
extends RefCounted
## Icons for champion abilities and utility spells, drawn by tools/ability_icons
## into art/abilities/. They are found by file name, so balance edits in data/
## never touch them: "<champion file>_<q|w|e|r|passive>.png" (data/flashpoint.tres
## gives flashpoint_q.png ... flashpoint_passive.png) and "spell_<spell id>.png".
## Every lookup returns null when there is no icon, so callers keep their
## text-only look for a champion or spell that has none yet.
## Champion portraits (art/portraits/<champion file>.png, drawn by
## tools/champion_portraits) and relic badges are the exception: a champion
## without a portrait gets a badge in its tint, so dropdowns always line up.

const DIR := "res://art/abilities/"
const PORTRAIT_DIR := "res://art/portraits/"
## Side of the generated badges, in pixels.
const BADGE := 48

static var _cache := {}


## The icon for one of `d`'s abilities: an AbilityData (found by its key) or
## its PassiveData. Rank-scaled copies work too, since only the key is read.
static func champion(d: ChampionData, entry) -> Texture2D:
	if d == null or entry == null or d.resource_path == "":
		return null
	var champ_id := d.resource_path.get_file().get_basename()
	var slot := "passive" if entry is PassiveData else String(entry.key).to_lower()
	return _load("%s_%s" % [champ_id, slot])


## The icon for a utility spell.
static func spell(s: SpellData) -> Texture2D:
	return null if s == null else _load("spell_" + s.id)


## A small portrait of champion `d` for lists and dropdowns.
static func portrait(d: ChampionData) -> Texture2D:
	if d == null:
		return null
	var id := d.resource_path.get_file().get_basename()
	var key := "portrait:" + id
	if not _cache.has(key):
		var path := PORTRAIT_DIR + id + ".png"
		_cache[key] = load(path) if id != "" and ResourceLoader.exists(path) else _badge(d.color_tint, false)
	return _cache[key]


## Voyager `d`'s portrait cut in to the head, for tiny frames (the top bar).
static func face(d: ChampionData) -> Texture2D:
	return small(portrait(d), 28, Rect2(0.17, 0.04, 0.66, 0.66))


## A copy of `tex` (or of its `part`, as shares of its size) made for drawing
## `side` pixels wide. The icon art has no mipmaps, so drawing it several
## times smaller than it is looks jagged; this stays smooth. Cached. Draw it
## with TEXTURE_FILTER_LINEAR_WITH_MIPMAPS.
static func small(tex: Texture2D, side: int, part := Rect2(0, 0, 1, 1)) -> Texture2D:
	if tex == null:
		return null
	var key := "small:%d:%d:%s" % [tex.get_instance_id(), side, part]
	if not _cache.has(key):
		var img := tex.get_image()
		if img == null:
			return tex
		if img.is_compressed():
			img.decompress()
		var whole := Vector2(img.get_size())
		img = img.get_region(Rect2i(Rect2(part.position * whole, part.size * whole)))
		# Twice the size, so it is still sharp on a scaled-up HUD.
		img.resize(side * 2, side * 2, Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## A diamond badge in relic `r`'s color.
static func relic(r: RelicData) -> Texture2D:
	if r == null:
		return null
	var key := "relic:" + r.id
	if not _cache.has(key):
		_cache[key] = _badge(r.color, true)
	return _cache[key]


## A dark tile with a glowing disc (or diamond) in `col`.
static func _badge(col: Color, diamond: bool) -> Texture2D:
	var img := Image.create(BADGE, BADGE, false, Image.FORMAT_RGBA8)
	var c := (BADGE - 1) * 0.5
	var bg := Color(0.08, 0.09, 0.14)
	for y in BADGE:
		for x in BADGE:
			var dx := absf(x - c) / c
			var dy := absf(y - c) / c
			var d := dx + dy if diamond else sqrt(dx * dx + dy * dy)
			var px := bg
			if d < 0.55:
				px = col.lightened(0.25 * (1.0 - d / 0.55))
			elif d < 0.72:
				px = col.darkened(0.35)
			elif d < 0.8:
				px = col
			if maxf(dx, dy) > 0.94:
				px = col.darkened(0.5)
			img.set_pixel(x, y, px)
	return ImageTexture.create_from_image(img)


## A square, mouse-transparent TextureRect showing `tex` at `side` pixels.
static func rect(tex: Texture2D, side: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return t


static func _load(icon_name: String) -> Texture2D:
	if not _cache.has(icon_name):
		var path := DIR + icon_name + ".png"
		_cache[icon_name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[icon_name]
