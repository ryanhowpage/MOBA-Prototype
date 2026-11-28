class_name TeamBuffData
extends Resource
## One team-wide buff bought with team pool gold (5v5 only). All buffs cost
## the same (TeamRules.buff_cost) and only one can run per team at a time.
## `effect` picks what the buff does; the other fields are its numbers.
## Files live in data/team_buffs/ and are loaded by core/team_systems.gd.

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
## Position in the HUD strip and the F5..F8 key it sits on (0 = F5).
@export var order := 0
## "stats" (bonus stats to every allied champion), "lattice" (shields and
## sturdier towers), "sweep" (map and ward reveal), "wave" (stronger waves).
@export_enum("stats", "lattice", "sweep", "wave") var effect := "stats"
## How long the buff counts as active. No other buff can start meanwhile.
@export var duration := 60.0
@export var color := Color(1.0, 0.82, 0.35)

@export_group("Stats")
## Added to every allied champion while active (Champion stat names, e.g.
## attack_speed_pct, ability_haste).
@export var stats := {}

@export_group("Shield Lattice")
@export var shield_base := 0.0
@export var shield_per_level := 0.0
## Damage taken by allied towers and recaptured ruins is multiplied by this.
@export var structure_damage_taken := 1.0

@export_group("Relay Sweep")
## Every enemy is visible for this long (wards excepted).
@export var reveal_seconds := 0.0
## Enemy wards are visible for this long.
@export var ward_reveal_seconds := 0.0

@export_group("Reinforced Wave")
## The next this-many waves (every lane) spawn reinforced.
@export var waves := 0
@export var minion_hp_mult := 1.0
@export var minion_damage_mult := 1.0
