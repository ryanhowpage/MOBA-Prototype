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
## teams left comes out as super minions, so the final duel down their one
## shared lane ends instead of stalling.
@export var final_duel_super_minions := false
## Last team standing (3v3v3): once a team is out, towers, gates and cores
## take this much damage, for the same reason.
@export var final_duel_structure_damage_mult := 1.0
## Lane minions pay this much more gold for the last hit. The Delta raises it
## so lanes and jungles are worth fighting over.
@export var minion_gold_mult := 1.0
## False turns the Salvage drones off for the mode (The Delta): no packs
## spawn, the Relay gate and base teleport open at the time the second pack
## would have spawned, and pool items unlock at `pool_unlock_seconds`.
@export var salvage_drones := true
## Without Salvage drones: match time at which every team can buy items with
## pool gold.
@export var pool_unlock_seconds := 1080.0
## False removes the Relay gate (and with it the arena fight and the relics
## it awards) from the mode (The Delta).
@export var relay_gate := true
## The capture reactor at the map's center (data/reactor_rules.gd), or null
## for none. The Delta's replaces the Relay gate.
@export var reactor: ReactorRules = null
