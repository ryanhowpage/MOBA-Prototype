class_name StatPointRules
extends Resource
## What a skill point buys once there is nothing else to spend it on: every
## ability rank that can be learned is learned and no talent is waiting. With
## the default leveling that is 6 points by level 25. Each point buys one
## option, taken from the HUD (Ctrl+1-4) or chosen by bots. Edit
## data/stat_points.tres.

const PATH := "res://data/stat_points.tres"

## The stats on offer, in HUD order (Ctrl+1 is the first).
@export var options: Array = []
## Most points one option can take (0 = no limit).
@export var max_per_option := 0

static var _cached: StatPointRules = null


## The rules from data/stat_points.tres (or none on offer if it's missing).
static func get_rules() -> StatPointRules:
	if _cached == null:
		_cached = load(PATH) as StatPointRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = StatPointRules.new()
	return _cached


## The option with this id, or null.
func find(id: String) -> StatPointOption:
	for o in options:
		if o.id == id:
			return o
	return null
