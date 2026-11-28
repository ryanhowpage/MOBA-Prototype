class_name StatPointOption
extends Resource
## One stat a leftover skill point can buy (see StatPointRules). Each point
## adds `stats` once more, and raises each stat in `stats_pct` by that share
## of its total (0.02 = 2% more).

## Stable name sent over the network and saved in Champion.stat_point_picks.
@export var id := "damage"
@export var display_name := "+2% damage"
## Item stat name -> flat bonus per point (ability_haste, armor, ...).
@export var stats: Dictionary = {}
## Stat -> share of the total added per point. Works for max_hp, max_mana,
## attack_damage, ability_power, armor, energy_resist and move_speed.
@export var stats_pct: Dictionary = {}
