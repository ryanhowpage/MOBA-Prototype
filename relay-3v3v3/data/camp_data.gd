class_name CampData
extends Resource
## One kind of jungle camp: how many monsters it holds, their stats, what
## they pay and how often the camp comes back. Edit data/map/*.tres to
## rebalance. Camps are neutral and open to anyone (no jungle-only items).

@export var display_name := "Camp"
## Which model visuals/npc_models.gd builds for it ("minor_a", "minor_b",
## "minor_c" or "major"), once that file exists.
@export var model_id := "minor_a"
## Monsters in the camp. The first one is the big one when `lead_scale` > 1.
@export_range(1, 6) var count := 3
## The first monster's health and damage are multiplied by this.
@export var lead_scale := 1.0

@export_group("Monster stats")
@export var max_hp := 600.0
@export var armor := 10.0
@export var energy_resist := 10.0
@export var attack_damage := 20.0
@export var attack_range := 0.5
@export var attack_speed := 0.8
@export var move_speed := 3.4
@export var radius := 0.6

@export_group("Rewards")
## Gold and XP for the champion who lands the killing blow, per monster.
@export var gold := 20
@export var xp := 40.0

@export_group("Timing")
@export var first_spawn_seconds := 60.0
@export var respawn_seconds := 120.0
## A monster that is pulled this far from its spot gives up, walks home and heals.
@export var leash_radius := 9.0
