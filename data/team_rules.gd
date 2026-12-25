class_name TeamRules
extends Resource
## Numbers for the 5v5 team systems: the team gold pool, recapturable tower
## ruins, Salvage drones and the base teleport. Edit data/team_rules.tres to
## retune them; nothing here needs a code change. These systems run only on
## the three-lane 5v5 map.

@export_group("Team pool")
## Bonus gold the team pool gains on top of every gold gain (last hits,
## kills, quest gold, camps, towers), as a share of that gain. The player
## keeps the full amount; this is new gold, not a cut of theirs.
@export_range(0.0, 0.5) var pool_bonus := 0.10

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

@export_group("Fountain turret")
## Every map: a turret in each fountain shoots enemy Voyagers (and pets)
## that come in, so a team can't camp the other's spawn. It can't be hit.
## True damage per shot.
@export var fountain_turret_damage := 400.0
## Shots per second.
@export var fountain_turret_attack_speed := 2.0
## Reach from the fountain's center, in meters (the pad is 6 m across).
@export var fountain_turret_range := 9.0

@export_group("Salvage drones")
@export var drones_first_spawn := 360.0
## Next pack spawns this long after the previous one is taken.
@export var drones_respawn := 300.0
@export var drone_count := 3
@export var drone_hp := 1100.0
@export var drone_armor := 25.0
@export var drone_energy_resist := 25.0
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
## Each later pack pays this much more than the one before (per Voyager and
## to the pool), for up to `drop_growth_packs` steps.
@export var drop_gold_each_step := 0
@export var drop_gold_pool_step := 0
@export var drop_growth_packs := 4
## Taking this many packs unlocks buying items with pool gold. The other team
## unlocks it `unlock_delay` seconds later; both unlock at `unlock_fallback`.
@export var packs_to_unlock := 2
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

@export_group("Ordnance")
@export var impact_shake_range := 15.0
@export var rail_bot_min_targets := 2
@export var recon_bot_min_unseen := 3
@export var pod_bot_min_allies := 2
@export var calldown_fight_range := 10.0
@export var pod_bot_injured := 0.5
@export var pod_bot_collect := 0.7
@export var pod_bot_seek_range := 10.0
@export var rail_bot_execute := 0.4
@export var recon_bot_unseen := 20.0
@export var calldown_lockout := 20.0

@export_group("Objective warnings")
## Every team gets a feed line this many seconds before a Salvage drone pack
## spawns and before the Relay gate creature forms (0: no warning).
@export var objective_warning_seconds := 0.0

@export_group("Relay gate")
## Legacy resource fields. The on-map fight has no entry charge.
@export var gate_start_cost := 0
@export var gate_follow_cost := 0
## Entering or leaving takes a short channel next to the gate or the arena's
## exit portal (damage cancels it).
@export var gate_channel := 1.0
@export var gate_use_range := 4.5
## How long a fight lasts before the creature disappears without a winner.
@export var gate_fight_seconds := 90.0
## After a fight ends (won or not) the creature reforms this much later.
@export var gate_reform_seconds := 180.0
## The arena: a separate area off the edge of the map.
@export var arena_center := Vector2(108, 108)
@export var arena_half := 13.0
## The creature in the arena. Its health is fixed, whoever comes.
@export var beast_hp := 9000.0
@export var beast_armor := 40.0
@export var beast_energy_resist := 40.0
@export var beast_damage := 110.0
@export var beast_attack_range := 4.5
@export var beast_attack_speed := 0.6
@export var beast_radius := 1.8
## Its slam: a telegraphed ring on the ground, then damage inside it.
@export var beast_slam_every := 7.0
@export var beast_slam_windup := 1.4
@export var beast_slam_radius := 5.0
## Energy damage.
@export var beast_slam_damage := 160.0
## Wing Gust: a telegraphed cone in front of it, then energy damage and a
## knockback away from it for everyone inside. Range and knockback in meters,
## the angle is the cone's full width in degrees.
@export var beast_gust_every := 12.0
@export var beast_gust_windup := 1.0
@export var beast_gust_range := 8.0
@export var beast_gust_angle := 90.0
@export var beast_gust_damage := 120.0
@export var beast_gust_knockback := 3.0
## Abyssal Dive: once per fight, when its health first drops below this
## fraction, it sinks out of reach and resurfaces under the farthest fighter.
## `beast_dive_hidden` is the whole time it can't be hit (sinking plus the
## warning ring, which shows for `beast_dive_windup`).
@export var beast_dive_at := 0.5
@export var beast_dive_hidden := 1.5
@export var beast_dive_windup := 1.2
@export var beast_dive_radius := 3.0
## Energy damage, and the knockup in seconds.
@export var beast_dive_damage := 200.0
@export var beast_dive_knockup := 0.75
## Enrage: for the last this many seconds of the fight it attacks faster.
@export var beast_enrage_last := 20.0
## Fraction added to its attack speed while enraged (0.3 = +30%).
@export var beast_enrage_attack_speed := 0.3
## After a win, a player has this long to pick a relic before the first of
## their loadout is chosen for them.
@export var relic_pick_seconds := 20.0
## Gold for every Voyager on the winning team: `gate_win_gold_each`, plus
## `gate_win_gold_step` for each fight won before it this match (any team).
@export var gate_win_gold_each := 0
@export var gate_win_gold_step := 0

@export_group("Leviathan siege")
## From this gate win of the match on (counting every team's wins; 0: never),
## the winning team gets a siege buff for `siege_seconds`: its minion waves
## spawn stronger and its units deal more damage to structures.
@export var siege_from_win := 0
@export var siege_seconds := 150.0
@export var siege_minion_hp_mult := 1.4
@export var siege_minion_damage_mult := 1.4
@export var siege_structure_damage_mult := 1.25

@export_group("Base teleport")
## Channel time inside your fountain before you arrive.
@export var teleport_channel := 3.0
## Usable at the start of the match until this time, then off until the
## second Salvage drone pack spawns, then on for good.
@export var teleport_opening_window := 90.0
## How long the arrival marker (visible to the enemy) shows before you land.
@export var teleport_marker_seconds := 3.0
## Whether the base teleport can land at your furthest tower on each lane.
## Off since 12/20: free trips to lane took away the choice between pushing a
## wave and rotating, so only Signal Cell beacons are destinations.
@export var teleport_to_towers := false
## Whether the base teleport can land at ruins your team has recaptured.
@export var teleport_to_ruins := false
