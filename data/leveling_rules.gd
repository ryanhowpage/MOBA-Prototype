class_name LevelingRules
extends Resource
## Match-wide leveling: level cap, XP needed per level, when ability ranks
## unlock, kill XP and the default talent tree. Edit data/leveling.tres.
## Every level gives one skill point, spent on an ability rank. The point of a
## talent level is kept for its talent until you pick one.

const PATH := "res://data/leveling.tres"

@export var max_level := 25
## XP needed to go from level N to N+1, starting at level 1. Levels past the
## end of the table reuse its last value.
@export var xp_to_next: PackedFloat32Array = PackedFloat32Array([200, 300, 400, 480, 560, 640, 720, 800, 880, 960, 1040, 1120, 1200, 1300, 1400, 1500, 1600, 1700, 1800, 1950, 2100, 2250, 2400, 2550])
## Champion level needed for each rank of Q, W and E.
@export var basic_rank_levels: PackedInt32Array = PackedInt32Array([1, 3, 5, 7])
## Champion level needed for each rank of R.
@export var ultimate_rank_levels: PackedInt32Array = PackedInt32Array([6, 12, 18])

@export_group("Kills")
## XP for killing a champion: base + per_level * victim level.
@export var kill_xp_base := 150.0
@export var kill_xp_per_level := 25.0

@export_group("Talents")
## Used by champions whose ChampionData.talents is empty.
@export var default_talents: Array = []

static var _cached: LevelingRules = null


## The rules from data/leveling.tres (or built-in defaults if it's missing).
static func get_rules() -> LevelingRules:
	if _cached == null:
		_cached = load(PATH) as LevelingRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = LevelingRules.new()
	return _cached


func xp_for_level(level: int) -> float:
	if xp_to_next.is_empty():
		return 1000.0
	return xp_to_next[clampi(level - 1, 0, xp_to_next.size() - 1)]


## Levels at which ability `a` gains each rank.
func rank_levels_for(a: AbilityData) -> PackedInt32Array:
	if not a.rank_levels.is_empty():
		return a.rank_levels
	return ultimate_rank_levels if a.is_ultimate() else basic_rank_levels
