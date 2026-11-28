class_name ChampionData
extends Resource
## Stats for one champion. Edit the .tres files in this folder (in the Godot
## inspector or a text editor) to rebalance without touching code.

@export var display_name := "Champion"
@export var champion_class := "Marksman"
@export var color_tint := Color(1, 1, 1)

@export_group("Story")
## Short descriptor shown under the name, e.g. "Courier pilot".
@export var title := ""
## Halcyon, Kestrel or Drifter (corridor freelancer). Story only: any
## champion can play for either team.
@export_enum("Halcyon", "Kestrel", "Drifter") var faction: String = "Drifter"
## One or two sentences of background.
@export_multiline var lore := ""
## How the champion plays, in a sentence or two, for the pick screen.
@export_multiline var description := ""

@export_group("Health and mana")
@export var max_hp := 600.0
@export var hp_per_level := 95.0
@export var hp_regen := 1.5
@export var max_mana := 300.0
@export var mana_per_level := 20.0
@export var mana_regen := 3.0

@export_group("Attack")
@export var attack_damage := 58.0
@export var ad_per_level := 3.0
@export var attack_speed := 0.68
@export var attack_range := 5.5
@export var windup_fraction := 0.18
@export var projectile_speed := 22.0

@export_group("Defense and movement")
@export var armor := 25.0
@export var armor_per_level := 4.0
@export var move_speed := 3.4
## How far this champion reveals enemies through the fog of war.
@export var sight_radius := 10.0

@export_group("Abilities")
## AbilityData resources, in Q, W, E, R order. R is the ultimate.
@export var abilities: Array = []
## Always-on effect (PassiveData). Optional.
@export var passive: PassiveData = null
## Bots put skill points into abilities in this order once they have one
## rank in each basic ability (R always comes first when it can be ranked).
## Empty = Q, W, E order.
@export var skill_priority: PackedStringArray = PackedStringArray()
## TalentTier resources. Empty = the default talents in data/leveling.tres.
@export var talents: Array = []
