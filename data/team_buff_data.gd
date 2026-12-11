class_name TeamBuffData
extends Resource
## A once-per-team calldown. The resource supplies all gameplay tuning.

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var order := 0
@export var cost := 0
@export var color := Color.WHITE
@export var sweep_seconds := 0.0
@export var reveal_seconds := 0.0
@export var ward_reveal_seconds := 0.0
@export var cast_range := 0.0
@export var warning := 0.0
@export var radius := 0.0
@export var damage := 0.0
@export var damage_per_level := 0.0
@export var knockback_speed := 0.0
@export var knockback := 0.0
@export var duration := 0.0
@export var touch_range := 0.0
@export var shield := 0.0
@export var shield_per_level := 0.0
@export var shield_seconds := 0.0
@export var heal_fraction := 0.0
@export var heal_seconds := 0.0
@export var haste := 0.0
@export var haste_seconds := 0.0
@export var hits := 0
@export var unit_fraction := 0.0
@export var slow := 0.0
@export var health := 0.0
@export var health_per_minute := 0.0
@export var scaling_minute := 0
@export var resist := 0.0
@export var champion_fraction := 0.0
@export var bounty := 0
@export var step_interval := 0.6
