class_name TeamRules
extends Resource
## Numbers for the 5v5 team systems: the team gold pool, recapturable tower
## ruins, Salvage drones and the base teleport. Edit data/team_rules.tres to
## retune them; nothing here needs a code change. These systems run only on
## the three-lane 5v5 map.

@export_group("Team pool")
## Share of every gold gain (last hits, kills, quest gold, camps, towers) that
## goes to the team pool instead of the player. Skims income, not savings.
@export_range(0.0, 0.2) var pool_skim := 0.03

@export_group("Recapturable ruins")
## Cost and strength (share of a fresh tower's damage and health) of the
## first three flips. After that, cost x `flip_cost_growth` and strength
## + `flip_strength_step` per flip, with no cap.
@export var flip_costs := PackedInt32Array([300, 450, 675])
@export var flip_strengths := PackedFloat32Array([0.4, 0.5, 0.6])
@export var flip_cost_growth := 1.5
@export var flip_strength_step := 0.1
## Channel time at the ruin; taking damage cancels it, like recall.
@export var recapture_channel := 4.0
## How close a champion must stand to a ruin to recapture it.
@export var recapture_range := 3.5
## Destroying a recaptured tower pays this share of what it cost, split
## among the destroying team.
@export var recaptured_kill_share := 0.33

@export_group("Salvage drones")
@export var drones_first_spawn := 360.0
## Next pack spawns this long after the previous one is taken.
@export var drones_respawn := 300.0
@export var drone_count := 4
@export var drone_hp := 1100.0
@export var drone_armor := 25.0
@export var drone_damage := 40.0
@export var drone_attack_range := 4.0
@export var drone_attack_speed := 0.8
@export var drone_leash := 11.0
## The last drone's drop: picked up with a channel that damage cancels.
@export var drop_channel := 1.5
@export var drop_pickup_range := 2.5
@export var drop_lifetime := 45.0
@export var drop_gold_each := 150
@export var drop_gold_pool := 250
## Taking this many packs unlocks buying items with pool gold. The other team
## unlocks it `unlock_delay` seconds later; both unlock at `unlock_fallback`.
@export var packs_to_unlock := 3
@export var unlock_delay := 150.0
@export var unlock_fallback := 1800.0

@export_group("Relay cells (major camps)")
## Each major camp drops a cell when cleared. Picked up with a channel (G).
@export var cell_pickup_channel := 1.0
@export var cell_pickup_range := 2.5
## A cell fades this long after it drops unless used (carried or not).
@export var cell_lifetime := 60.0
## Carriers move this much slower and can't recall or base-teleport.
@export var carrier_slow := 0.1
## Power Cell: overload an allied tower or held ruin.
@export var overload_seconds := 90.0
@export var overload_damage_mult := 1.5
@export var overload_range_mult := 1.5
## Power Cell: cash in at your own fountain for this much team pool gold.
@export var cell_cash_pool := 150
## How close to a ruin or tower you must be to use a Power Cell on it.
@export var cell_use_range := 4.0
## Signal Cell: planted as a beacon that reveals an area and is a teleport
## destination. Enemies can destroy it.
@export var plant_channel := 1.0
@export var beacon_seconds := 90.0
@export var beacon_sight := 16.0
@export var beacon_hp := 400.0

@export_group("Team buffs")
## Every team buff (data/team_buffs/) costs this much, pool gold first.
@export var buff_cost := 400
## After a buff ends, that same buff can't be bought again for this long.
## Only one buff per team runs at a time either way.
@export var buff_cooldown := 180.0

@export_group("Base teleport")
## Channel time inside your fountain before you arrive.
@export var teleport_channel := 3.0
## Usable at the start of the match until this time, then off until the
## second Salvage drone pack spawns, then on for good.
@export var teleport_opening_window := 90.0
## How long the arrival marker (visible to the enemy) shows before you land.
@export var teleport_marker_seconds := 3.0
