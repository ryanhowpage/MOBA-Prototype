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
##   start:  [item id, reason]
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


## Item ids of one path in buy order: starter, boots, core, then flex.
static func path_items(path: Dictionary) -> Array:
	var out := []
	for key in ["start", "boots"]:
		if path.has(key):
			out.append(path[key][0])
	for key in ["core", "flex"]:
		for pick in path.get(key, []):
			out.append(pick[0])
	return out
