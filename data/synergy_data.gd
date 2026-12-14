class_name SynergyData
extends Resource
## A bond between two specific champions on the same team (never roles, so
## the positionless rule holds). Modest bonuses, a reward for playing
## together. Edit or add files in data/synergies/ to change them.
##   proximity: `stats` for both while they stand within `range` of each other
##   passive:   `stats` for both all match, as long as both are picked
##   combo:     when champion_b's ability hits a target that champion_a
##              stunned (or slowed, if `combo_any_cc`) in the last moments,
##              it deals `combo_damage` extra (cooldown `combo_cooldown`)

@export var display_name := "Bond"
@export_multiline var description := ""
@export var champion_a: ChampionData
@export var champion_b: ChampionData
@export_enum("proximity", "passive", "combo", "setup", "callout", "rescue", "relay", "crew", "echo", "rival", "squad") var trigger: String = "proximity"
@export var bond_id := ""
@export var faction := ""
@export var params: Dictionary = {}
## Proximity: how close the two must be, in meters.
@export var range := 6.0
## Proximity and passive: stat bonuses for both, keyed like item stats
## (armor, attack_speed_pct, move_speed, ability_haste, hp_regen, ...).
@export var stats: Dictionary = {}
## Passive only: when above 0, each champion gets `stats` only after this many
## seconds out of combat (the same timer as Roaming Greaves), and loses them
## on entering combat.
@export var out_of_combat := 0.0
@export_group("Combo")
@export var combo_damage := 60.0
@export var combo_damage_per_level := 8.0
## How enemies resist the combo damage.
@export_enum("kinetic", "energy", "true") var combo_damage_type: String = "energy"
@export var combo_cooldown := 8.0
## Count slows as well as stuns as champion_a's setup.
@export var combo_any_cc := false
## Empty for any hit, otherwise the finishing ability must have this kind.
@export var combo_ability_kind := ""


## True if `a` and `b` (ChampionData) are this pair, in either order.
func is_pair(a: ChampionData, b: ChampionData) -> bool:
	return (_same(a, champion_a) and _same(b, champion_b)) or (_same(a, champion_b) and _same(b, champion_a))


static func _same(x: ChampionData, y: ChampionData) -> bool:
	return x != null and y != null and (x == y or x.resource_path == y.resource_path)
