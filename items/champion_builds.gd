class_name ChampionBuilds
extends Resource
## Recommended build paths for each champion, shown in the shop for the
## champion you are playing. Lives at data/items/champion_builds.tres.
##
## `builds` maps a champion's data file name (data/<id>.tres, for example
## "flashpoint" for Flashpoint) to an Array of paths, best first. Each path is a
## Dictionary:
##   name:   short name, for example "Burst poke"
##   tag:    one line on how the path plays
##   start:  [item id, reason] or a list of such picks for a custom opening buy
##   boots:  [item id, reason]
##   core:   [[item id, reason], ...] in buy order
##   flex:   [[item id, reason], ...] picks for the last slots
##   relic:  [relic id from data/relics/, reason]
## A suggestion only: anyone can buy anything. Bots follow the class builds in
## shop_rules.tres, not these.

@export var builds: Dictionary = {}


## The paths for a champion's data, or an empty Array if it has none.
func paths_for(data: Resource) -> Array:
	if data == null or data.resource_path == "":
		return []
	return builds.get(data.resource_path.get_file().get_basename(), [])


## Starting Buy also includes the separate boots pick in older paths.
static func starting_picks(path: Dictionary) -> Array:
	var start: Array = path.get("start", [])
	var picks := []
	if not start.is_empty():
		picks = start.duplicate() if start[0] is Array else [start]
	if path.has("boots"):
		picks.append(path["boots"])
	return picks


## Item ids of one path in buy order: starter, boots, core, then flex.
static func path_items(path: Dictionary, include_consumables := false) -> Array:
	var out := []
	for pick in starting_picks(path):
		out.append(pick[0])
	for key in ["core", "flex"]:
		for pick in path.get(key, []):
			out.append(pick[0])
	if include_consumables:
		for pick in path.get("consumables", []):
			out.append(pick[0])
	return out
