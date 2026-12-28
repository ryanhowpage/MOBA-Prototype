class_name SynergyData
extends Resource
## A bond between two specific champions on the same team (never roles, so
## the positionless rule holds). Modest bonuses, a reward for playing
## together. Edit or add files in data/synergies/ to change them. What each
## bond does is in core/lore_bonds_*.gd, by `bond_id`, with its numbers in
## `params`.

@export var display_name := "Bond"
@export_multiline var description := ""
@export var champion_a: ChampionData
@export var champion_b: ChampionData
@export_enum("setup", "callout", "rescue", "relay", "crew", "echo", "rival", "squad") var trigger: String = "setup"
@export var bond_id := ""
@export var faction := ""
@export var params: Dictionary = {}


## True if `a` and `b` (ChampionData) are this pair, in either order.
func is_pair(a: ChampionData, b: ChampionData) -> bool:
	return (_same(a, champion_a) and _same(b, champion_b)) or (_same(a, champion_b) and _same(b, champion_a))


static func _same(x: ChampionData, y: ChampionData) -> bool:
	return x != null and y != null and (x == y or x.resource_path == y.resource_path)
