class_name AbilityIcons
extends RefCounted
## Icons for champion abilities and utility spells, drawn by tools/ability_icons
## into art/abilities/. They are found by file name, so balance edits in data/
## never touch them: "<champion file>_<q|w|e|r|passive>.png" (data/flashpoint.tres
## gives flashpoint_q.png ... flashpoint_passive.png) and "spell_<spell id>.png".
## Every lookup returns null when there is no icon, so callers keep their
## text-only look for a champion or spell that has none yet.
## Champion portraits (art/portraits/<champion file>.png, drawn by
## tools/champion_portraits) and relics (art/relics/<id>.png) are the exception:
## one without a picture gets a badge in its color, so dropdowns always line up.

const DIR := "res://art/abilities/"
const PORTRAIT_DIR := "res://art/portraits/"
const BROADCAST_DIR := "res://art/portraits_broadcast/"
const SPLASH_DIR := "res://art/splash/"
const RELIC_DIR := "res://art/relics/"
const REACTOR_DIR := "res://art/reactor/"
## Side of the generated badges, in pixels.
const BADGE := 48

static var _cache := {}
static var _sharp: ShaderMaterial
## Headshots being read ahead (prefetch_portraits) and not yet drawn.
static var _asked := {}


## The icon for one of `d`'s abilities: an AbilityData (found by its key) or
## its PassiveData. Rank-scaled copies work too, since only the key is read.
static func champion(d: ChampionData, entry) -> Texture2D:
	var id := champion_id(d, entry)
	return null if id == "" else _load(id)


## The icon with file name `id` in art/abilities/ (see champion_id), or null.
static func by_id(id: String) -> Texture2D:
	return null if id == "" else _load(id)


## The file name of champion()'s icon, without its extension ("" for none).
static func champion_id(d: ChampionData, entry) -> String:
	if d == null or entry == null or d.resource_path == "":
		return ""
	# A borrowed ability (Wiretap's Playback) shows its owner's icon.
	if entry is AbilityData and entry.has_meta(&"icon_id"):
		return str(entry.get_meta(&"icon_id"))
	var champ_id := d.resource_path.get_file().get_basename()
	var slot := "passive" if entry is PassiveData else String(entry.key).to_lower()
	if entry is AbilityData and entry.brood_slot > 0:
		slot += str(entry.brood_slot)
	if entry is AbilityData and (entry.form_label != "" or entry.kind in ["wick", "seep", "crystallize", "chomp", "thrash", "deep_dive", "last_bite"]):
		slot = "c" + slot
	return "%s_%s" % [champ_id, slot]


## The icon an ability shows while its recast is open ("<champion file>_<slot>_recast.png",
## e.g. Sharkbite's dash back to the Javelin of Jarvis), or its normal icon when it has none.
static func champion_recast(d: ChampionData, entry) -> Texture2D:
	var base := champion(d, entry)
	if base == null or not (entry is AbilityData):
		return base
	var alt := _load(base.resource_path.get_file().get_basename() + "_recast")
	return alt if alt != null else base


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


## The material for a control that draws a large picture small, such as
## broadcast_portrait() on a Voyager select card (ui/sharp_picture.gdshader).
## Shared, so controls that use it still draw together.
static func sharp_material() -> ShaderMaterial:
	if _sharp == null:
		_sharp = ShaderMaterial.new()
		_sharp.shader = load("res://ui/sharp_picture.gdshader")
	return _sharp


## Starts reading every Voyager's 256 px headshot in the background, so that
## Voyager select opens without a wait. The main menu calls it.
static func prefetch_portraits() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for file in ResourceLoader.list_directory(BROADCAST_DIR):
		var path := BROADCAST_DIR + file
		if file.ends_with(".png") and not _asked.has(path) and not _cache.has("broadcast:" + file.get_basename()) \
				and ResourceLoader.load_threaded_request(path) == OK:
			_asked[path] = true


## Voyager `d`'s 256 px headshot (art/portraits_broadcast/, made by
## tools/champion_portraits with `-- broadcast`), for Voyager select and the
## broadcast draft board; the 128 px portrait when there is none.
static func broadcast_portrait(d: ChampionData) -> Texture2D:
	if d == null:
		return null
	var id := d.resource_path.get_file().get_basename()
	var key := "broadcast:" + id
	if not _cache.has(key):
		var path := BROADCAST_DIR + id + ".png"
		if _asked.erase(path):
			_cache[key] = ResourceLoader.load_threaded_get(path)
			if _cache[key] != null:
				return _cache[key]
		_cache[key] = load(path) if id != "" and ResourceLoader.exists(path) else portrait(d)
	return _cache[key]


## Voyager `d`'s splash art (art/splash/<champion file>.jpg, 1024 x 576, the
## Voyager lit from the knees up, made by tools/champion_portraits with
## `-- splash`), for the loading screen cards; the broadcast headshot when
## there is none. In a skin (VoyagerSkins) it is art/splash/skins/<skin id>.jpg.
static func splash(d: ChampionData, skin := "") -> Texture2D:
	if d == null:
		return null
	var id := d.resource_path.get_file().get_basename()
	if not VoyagerSkins.entry(id, skin).is_empty():
		var worn := "splash:" + skin
		if not _cache.has(worn):
			var art := SPLASH_DIR + "skins/" + skin + ".jpg"
			_cache[worn] = load(art) if ResourceLoader.exists(art) else null
		if _cache[worn] != null:
			return _cache[worn]
	var key := "splash:" + id
	if not _cache.has(key):
		var path := SPLASH_DIR + id + ".jpg"
		_cache[key] = load(path) if id != "" and ResourceLoader.exists(path) else broadcast_portrait(d)
	return _cache[key]


## Relic `r`'s icon (art/relics/<id>.png, drawn by tools/ability_icons/relics.py),
## or a diamond badge in its color for a relic that has no picture yet.
static func relic(r: RelicData) -> Texture2D:
	if r == null:
		return null
	var key := "relic:" + r.id
	if not _cache.has(key):
		var path := RELIC_DIR + r.id + ".png"
		_cache[key] = load(path) if r.id != "" and ResourceLoader.exists(path) else _badge(r.color, true)
	return _cache[key]


## Icon of a Reactor page option (core/reactor_page.gd): art/reactor/<id>.png,
## else a badge in its tree's or class's color (a diamond for Modules).
static func reactor(o: ReactorPageOption) -> Texture2D:
	if o == null:
		return null
	var key := "reactor:" + o.id
	if not _cache.has(key):
		var path := REACTOR_DIR + o.id + ".png"
		_cache[key] = load(path) if o.id != "" and ResourceLoader.exists(path) else _badge(ReactorPanel.option_color(o), o.is_module())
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
