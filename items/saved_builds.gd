class_name SavedBuilds
extends RefCounted
## Item builds the player made in the build creator (ui/items_screen.gd),
## saved on this computer in user://item_builds.cfg. All functions are static.
##
## A saved build is stored in the same shape as a recommended path in
## ChampionBuilds (name, tag, start, boots, core, flex, relic) plus
## `custom = true`, so the shop shows it exactly like a recommended path. Shop
## lists a champion's saved builds before its recommended ones.
##
## Builds are suggestions only: they never give power and anyone can still buy
## anything. They are keyed by the champion's data file name (data/<id>.tres),
## like champion_builds.tres.

const DEFAULT_FILE := "user://item_builds.cfg"
const SECTION := "builds"
## Most items a build can list: a starter plus six slot items. Consumables
## don't count; each can be listed up to its max_stack times.
const MAX_ITEMS := 7

## Where builds are saved. Tests point this somewhere else.
static var file_path := DEFAULT_FILE
static var _cache: Dictionary = {}   ## champion id -> Array of paths
static var _loaded_from := ""


## The data file name a champion is keyed by, for example "ember".
static func champion_id(data: Resource) -> String:
	if data == null or data.resource_path == "":
		return ""
	return data.resource_path.get_file().get_basename()


static func _ensure_loaded() -> void:
	if _loaded_from == file_path:
		return
	_loaded_from = file_path
	_cache = {}
	var cfg := ConfigFile.new()
	if cfg.load(file_path) != OK or not cfg.has_section(SECTION):
		return
	for key in cfg.get_section_keys(SECTION):
		var list = cfg.get_value(SECTION, key, [])
		if list is Array:
			_cache[key] = list


static func _write() -> void:
	var cfg := ConfigFile.new()
	for key in _cache:
		if not (_cache[key] as Array).is_empty():
			cfg.set_value(SECTION, key, _cache[key])
	var err := cfg.save(file_path)
	if err != OK:
		push_warning("Couldn't save item builds to %s (error %d)." % [file_path, err])


## Forget the cached builds so the next call reads the file again.
static func reload() -> void:
	_loaded_from = ""


## The saved builds for the champion with this id, in the order they were made.
static func paths_for_id(id: String) -> Array:
	_ensure_loaded()
	return (_cache.get(id, []) as Array).duplicate(true)


## The saved builds for a champion's data.
static func paths_for(data: Resource) -> Array:
	return paths_for_id(champion_id(data))


## Saves a build for champion `id`. `index` overwrites that saved build; -1
## adds a new one. Returns the index it was saved at.
static func save_build(id: String, path: Dictionary, index := -1) -> int:
	_ensure_loaded()
	var list: Array = _cache.get(id, [])
	var p := path.duplicate(true)
	p["custom"] = true
	if index >= 0 and index < list.size():
		list[index] = p
	else:
		list.append(p)
		index = list.size() - 1
	_cache[id] = list
	_write()
	return index


static func delete_build(id: String, index: int) -> void:
	_ensure_loaded()
	var list: Array = _cache.get(id, [])
	if index < 0 or index >= list.size():
		return
	list.remove_at(index)
	_cache[id] = list
	_write()


## How many ids in the list are not consumables (what MAX_ITEMS counts).
static func item_count(ids: Array) -> int:
	var n := 0
	for id in ids:
		var it := Shop.get_item(str(id))
		if it != null and not it.is_consumable():
			n += 1
	return n


## Puts item ids in the order the shop buys them: the starter first, then
## consumables, then boots, then everything else in the order given.
static func normalize(ids: Array) -> Array:
	var start := []
	var potions := []
	var boots := []
	var rest := []
	for id in ids:
		var it := Shop.get_item(str(id))
		if it == null:
			continue
		if it.tier == "starter":
			start.append(it.id)
		elif it.is_consumable():
			potions.append(it.id)
		elif it.unique_group == "boots":
			boots.append(it.id)
		else:
			rest.append(it.id)
	return start + potions + boots + rest


## A build as a path Dictionary (the ChampionBuilds shape). The starter goes
## to `start`, consumables to `consumables`, boots to `boots`, the first three other items to `core` and the
## rest to `flex`. `relic` is a relic id from data/relics/, or "" for none.
static func make_path(build_name: String, ids: Array, relic := "") -> Dictionary:
	var path := {"name": build_name, "tag": "Your build", "core": [], "flex": []}
	for id in normalize(ids):
		var it := Shop.get_item(id)
		if it.tier == "starter" and not path.has("start"):
			path["start"] = [id, ""]
		elif it.is_consumable():
			if not path.has("consumables"):
				path["consumables"] = []
			(path["consumables"] as Array).append([id, ""])
		elif it.unique_group == "boots" and not path.has("boots"):
			path["boots"] = [id, ""]
		elif (path["core"] as Array).size() < 3:
			(path["core"] as Array).append([id, ""])
		else:
			(path["flex"] as Array).append([id, ""])
	if relic != "":
		path["relic"] = [relic, ""]
	return path


## Why a list of item ids can't be saved as a build, one reason per entry.
## Empty means it is fine. Uses the shop's rules: one copy of each item, one
## item per unique group (boots), at most max_active_items actives, and no
## more items than a starter plus six slots.
static func problems(ids: Array) -> PackedStringArray:
	var out := PackedStringArray()
	if ids.is_empty():
		out.append("Add at least one item.")
		return out
	var seen := {}
	var groups := {}
	var starters := 0
	var slot_items := 0
	var actives := 0
	for id in ids:
		var it := Shop.get_item(str(id))
		if it == null:
			out.append("%s is not an item." % id)
			continue
		if not it.purchasable:
			out.append("%s can't be bought." % it.display_name)
		if it.is_consumable():
			seen[it.id] = int(seen.get(it.id, 0)) + 1
			if seen[it.id] == it.max_stack + 1:
				out.append("You can carry only %d %s." % [it.max_stack, it.display_name])
			continue
		if seen.has(it.id):
			out.append("%s is listed twice." % it.display_name)
		seen[it.id] = true
		if it.unique_group != "":
			groups[it.unique_group] = int(groups.get(it.unique_group, 0)) + 1
		if it.tier == "starter":
			starters += 1
		elif not it.ward_slot:
			slot_items += 1
		if it.active != null:
			actives += 1
	if starters > 1:
		out.append("Pick one starter item.")
	for g in groups:
		if groups[g] > 1:
			out.append("Only one item of the %s group fits." % g)
	if slot_items > Inventory.ITEM_SLOTS:
		out.append("Six item slots: remove %d item(s)." % (slot_items - Inventory.ITEM_SLOTS))
	var limit := Shop.rules().max_active_items
	if actives > limit:
		out.append("You can carry only %d items with an active." % limit)
	return out
