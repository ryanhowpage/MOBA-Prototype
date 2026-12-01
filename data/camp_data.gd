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

@export_group("Buff")
## Buff the champion who kills the camp's lead monster gets ("" for none).
## "overclock": the Overclock Sentinel's buff (Champion.grant_camp_buff).
@export var buff_id := ""
@export var buff_duration := 90.0
## Bonus attack speed while the buff runs (0.15 = +15%).
@export var buff_attack_speed_pct := 0.0
## Bonus ability haste while the buff runs.
@export var buff_ability_haste := 0.0

@export_group("Pulse")
## Every Nth basic attack is a ground pulse that hits everyone hostile
## around the monster instead (0 = never). The Overclock Sentinel's
## Overclock pulse.
@export var pulse_every := 0
@export var pulse_radius := 3.0
## Seconds from the pulse's flash to its damage, so it can be dodged.
@export var pulse_delay := 0.35
## Pulse damage as a multiple of the monster's attack damage.
@export var pulse_damage_mult := 1.0

@export_group("Timing")
@export var first_spawn_seconds := 60.0
@export var respawn_seconds := 120.0
## A monster that is pulled this far from its spot gives up, walks home and heals.
@export var leash_radius := 9.0
