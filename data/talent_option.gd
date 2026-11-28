class_name TalentOption
extends Resource
## One side of a talent choice: stat bonuses and/or a boost to one ability.

@export var display_name := "Talent"
## Item stat name -> bonus (attack_damage, ability_power, max_hp, armor, ...).
@export var stats: Dictionary = {}
## Optional: raise one field of one ability, e.g. key "R", field
## "stun_duration", amount 0.5. Any number field of AbilityData works.
@export var ability_key := ""
@export var ability_field := ""
@export var ability_amount := 0.0
