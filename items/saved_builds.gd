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

## Where builds are saved. Tests point this somewhere else.
static var file_path := DEFAULT_FILE
static var _cache: Dictionary = {}   ## champion id -> Array of paths
static var _loaded_from := ""


## The data file name a champion is keyed by, for example "flashpoint".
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
			var valid := []
			for path in list:
				if not path is Dictionary:
					continue
				if not path.get("name") is String:
					path["name"] = "Untitled Build"
				for group in ["start", "core", "flex", "consumables"]:
					var picks = path.get(group, [])
					# Older saves store the first purchase as a single pair.
					if group == "start" and _valid_pick(picks) and (picks.size() == 1 or (picks.size() == 2 and picks[1] is String)):
						continue
					path[group] = picks.filter(_valid_pick) if picks is Array else []
				for group in ["boots", "relic"]:
					if path.has(group) and (not _valid_pick(path[group]) or path[group].size() < 2):
						path.erase(group)
				if path.has("custom") and not path.custom is bool:
					path.custom = true
				valid.append(path)
			_cache[key] = valid


static func _valid_pick(pick) -> bool:
	return pick is Array and not pick.is_empty() and pick[0] is String and pick[0] != ""


static func _write() -> void:
	var cfg := ConfigFile.new()
	for key in _cache:
		if not (_cache[key] as Array).is_empty():
			cfg.set_value(SECTION, key, _cache[key])
	var err := cfg.save(file_path)
	if err != OK:
		push_warning("Couldn't save item builds to %s (error %d)." % [file_path, err])


## Forget the cached builds so the next call reads the file again.
static func reload_builds() -> void:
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


const ROLE_LABELS := {"start": "Starting Buy", "core": "Core", "flex": "Flex", "consumables": "Consumable"}


static func default_role(it: ItemData, core_count: int) -> String:
	if it.is_consumable():
		return "consumables"
	if it.tier == "starter":
		return "start"
	return "core" if core_count < 3 else "flex"


## Preserve the player's buy order inside each group.
static func make_path(build_name: String, ids: Array, relic := "", roles: Dictionary = {}) -> Dictionary:
	var path := {"name": build_name, "tag": "Your build", "start": [], "core": [], "flex": [], "consumables": []}
	for id in ids:
		var it := Shop.get_item(id)
		if it == null:
			continue
		var role = roles.get(id)
		if not ROLE_LABELS.has(role):
			role = default_role(it, path["core"].size())
		path[role].append([id, ""])
	if relic != "":
		path["relic"] = [relic, ""]
	return path


## Why a list of item ids can't be saved as a build, one reason per entry.
## Empty means it is fine. Uses the shop's rules: one copy of each item, one
## item per unique group (boots), at most max_active_items actives.
static func problems(ids: Array) -> PackedStringArray:
	var out := PackedStringArray()
	if ids.is_empty():
		out.append("Add at least one item.")
		return out
	var seen := {}
	var groups := {}
	var starters := 0
	var actives := 0
	for id in ids:
		var it := Shop.get_item(str(id))
		if it == null:
			out.append("%s is not an item." % id)
			continue
		if not it.purchasable:
			out.append("%s can't be bought." % it.display_name)
		if seen.has(it.id):
			out.append("%s is listed twice." % it.display_name)
		seen[it.id] = true
		if it.unique_group != "":
			groups[it.unique_group] = int(groups.get(it.unique_group, 0)) + 1
		if it.tier == "starter":
			starters += 1
		if not it.is_consumable() and it.active != null:
			actives += 1
	if starters > 1:
		out.append("Pick one starter item.")
	for g in groups:
		if groups[g] > 1:
			out.append("Only one item of the %s group fits." % g)
	var limit := Shop.rules().max_active_items
	if actives > limit:
		out.append("You can carry only %d items with an active." % limit)
	return out
