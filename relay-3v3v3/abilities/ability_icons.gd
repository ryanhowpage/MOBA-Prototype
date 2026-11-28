class_name AbilityIcons
extends RefCounted
## Icons for champion abilities and utility spells, drawn by tools/ability_icons
## into art/abilities/. They are found by file name, so balance edits in data/
## never touch them: "<champion file>_<q|w|e|r|passive>.png" (data/ember.tres
## gives ember_q.png ... ember_passive.png) and "spell_<spell id>.png".
## Every lookup returns null when there is no icon, so callers keep their
## text-only look for a champion or spell that has none yet.

const DIR := "res://art/abilities/"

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
