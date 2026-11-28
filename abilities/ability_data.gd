class_name AbilityData
extends Resource
## One ability. `kind` picks the behaviour; the other fields tune it.
## skillshot: a straight projectile that hits the first enemy unit it touches.
## dash:      moves the caster toward the cursor, up to cast_range.
## area:      a circle at the cursor that deals damage after `delay` seconds.
## empower:   the next auto-attack within `duration` seconds deals bonus damage.
## shield:    absorbs damage for `duration` seconds.

@export var key := "Q"
@export var display_name := "Ability"
@export_enum("skillshot", "dash", "area", "empower", "shield") var kind: String = "skillshot"
@export var cooldown := 6.0
@export var mana_cost := 40.0
## Base damage (or shield amount). Grows 8% per champion level.
@export var damage := 50.0
## Extra damage as a share of the caster's attack damage.
@export var ad_ratio := 0.0
## Extra damage (or shield) as a share of the caster's ability power (from items).
@export var ap_ratio := 0.0
@export var cast_range := 8.0
@export var speed := 20.0
@export var width := 0.6
@export var radius := 2.0
@export var delay := 0.0
@export var duration := 0.0
