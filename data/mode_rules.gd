class_name ModeRules
extends Resource
## Numbers that differ between modes, so one shared shop and champion list
## can be tuned per mode without code changes. The Delta (3v3v3) reads
## data/modes/delta.tres; every other mode uses the defaults below.
## See Game.mode_rules().

## Heals and shields a champion gives to another champion (abilities and
## passives) are multiplied by this. Heals and shields on yourself are not.
## The Delta raises it: with three per team, allies are spread thinner and
## support output fell about 40% in bot sims.
@export var ally_heal_shield_mult := 1.0
## Last team standing (3v3v3): gold paid to each champion of the team that
## destroys a core, when that knocks the core's team out of the match.
@export var elimination_gold := 0
## Last team standing (3v3v3): once a team is out, every wave of the two
## teams left comes out as super minions on the lane they share, so the final
## duel ends instead of stalling.
@export var final_duel_super_minions := false
## Last team standing (3v3v3): once a team is out, the two lanes that led to
## it join into one long side lane through its base (Game.refresh_lanes), and
## the two teams left keep sending waves down it.
@export var final_duel_side_lane := false
## Waves on that side lane come out as super minions from the start. False:
## normal minions, until the enemy gate at the end of the lane falls.
@export var final_duel_side_super_minions := false
## Last team standing (3v3v3): once a team is out, towers, gates and cores
## take this much damage, for the same reason.
@export var final_duel_structure_damage_mult := 1.0
## Lane minions pay this much more gold for the last hit. The Delta raises it
## so lanes and jungles are worth fighting over.
@export var minion_gold_mult := 1.0
## False turns the Salvage drones off for the mode (The Delta): no packs
## spawn, the base teleport opens at the time the second pack
## would have spawned, and pool items unlock at `pool_unlock_seconds`.
@export var salvage_drones := true
@export var calldowns := true
## Without Salvage drones: match time at which every team can buy items with
## pool gold.
@export var pool_unlock_seconds := 1080.0
## False removes the Relay Leviathan (and with it the fight and the relics
## it awards) from the mode (The Delta).
@export var relay_gate := true
## The capture reactor at the map's center (data/reactor_rules.gd), or null
## for none. The Delta's replaces the Relay Gate.
@export var reactor: ReactorRules = null

@export_group("Pace")
## Respawn timer: respawn_base + respawn_per_level seconds per level.
## The Spire shortens it: a short lane needs short downtime.
@export var respawn_base := 6.0
@export var respawn_per_level := 2.5
## Seconds a recall channels before it sends the Voyager to the fountain.
@export var recall_time := 8.0
## Extra gold every Voyager starts with, on top of ShopRules.starting_gold.
@export var starting_gold_bonus := 0

## Seconds after a gate falls until it stands again, at full health and worth
## no gold, so super minions stop and the core towers left are guarded again.
## 0: gates stay down. Never during overtime.
@export var gate_rebuild_seconds := 0.0

@export_group("Waves")
## Extra lane minions in each wave, by team size (index 0 unused, 1 = 1v1,
## and so on; sizes past the end use the last entry). The extras alternate
## caster, melee, caster... so a lane shared by more Voyagers still feeds
## them. Empty: the standard wave for every size.
@export var wave_extra_minions := PackedInt32Array()
## A cannon minion joins every Nth wave, by team size (same indexing). Empty
## or 0: every 3rd wave (Main.CANNON_EVERY).
@export var cannon_every_by_size := PackedInt32Array()

## Match times (seconds) from which new waves wear the next heavier look: the
## first Armored, the second Heavy (Minion.look). Looks only, the minions are
## no stronger. Empty: every wave looks the same.
@export var minion_look_seconds := PackedFloat32Array([600.0, 1200.0])

@export_group("Overtime")
## Match time (seconds) when overtime starts: every wave comes out as super
## minions and structures take `overtime_structure_damage_mult` damage, so
## even matches end. 0: no overtime.
@export var overtime_seconds := 0.0
@export var overtime_structure_damage_mult := 1.0
## Overtime keeps biting: structures take this much more damage for every
## minute of overtime, on top of overtime_structure_damage_mult (0.25: x1.5
## at the start, x2.75 five minutes in).
@export var overtime_ramp_per_minute := 0.0


## The entry of `table` for team size `size` (see wave_extra_minions), or
## `fallback` when the table is empty.
static func by_size(table: PackedInt32Array, size: int, fallback: int) -> int:
	if table.is_empty():
		return fallback
	return table[clampi(size, 0, table.size() - 1)]
