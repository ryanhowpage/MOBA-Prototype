class_name HoldoutRules
extends Resource
## The numbers of Holdout (co-op survival): what lands on each wave, how it
## grows with the wave, the team and the difficulty, what a wave pays and how
## long the breaks are. Edit data/holdout/rules.tres to tune it; the maps are
## data/holdout/<id>.tres (HoldoutMapData).

const PATH := "res://data/holdout/rules.tres"
## Who a letter in `waves` stands for. Lane minions keep their usual numbers
## (Minion.configure); the rest are CampData files in data/holdout/foes/.
const FOES := {"G": "grunt", "U": "gunner", "C": "cannon", "P": "super", "S": "scrap_scout", "R": "raider", "D": "salvage_drone", "W": "walker"}
const FOE_NAMES := {"grunt": "Grunt", "gunner": "Gunner", "cannon": "Cannon", "super": "Super Grunt", "scrap_scout": "Scrap Scout",
	"raider": "Raider", "salvage_drone": "Salvage Drone", "walker": "Siege Walker", "sentinel": "Overclock Sentinel",
	"salvage_hauler": "Salvage Hauler", "major": "Hull Crawler", "relay_beast": "Relay Leviathan", "mite": "Scrap Mite"}

## The maps, in the order they open.
@export var maps: Array[HoldoutMapData] = []
@export_group("Waves")
## One line per wave: a letter of FOES and how many, for a full team ("G8 U4").
@export var waves := PackedStringArray()
## The boss of each boss wave, by wave: a CampData file's name.
@export var bosses := {5: "sentinel", 10: "salvage_hauler", 15: "major", 20: "relay_beast"}
## The boss wave that opens the next map.
@export var unlock_wave := 10
## Share of the full numbers (and of a boss's health) by players, bots included.
@export var team_share := PackedFloat32Array([0.4, 0.55, 0.7, 0.85, 1.0])
## Health added per wave after the first, as a share of the first wave's.
@export var hp_per_wave := 0.09
## Damage added per wave after the first, the same way (bosses keep theirs).
@export var damage_per_wave := 0.08
## On top of all that, on both difficulties: every enemy's health (bosses
## too) and damage. The one place to make the whole mode harder or easier.
@export var all_hp := 1.0
@export var all_damage := 1.0
@export var hard_hp := 1.35
@export var hard_damage := 1.2
## Seconds between two enemies landing at the same place.
@export var landing_gap := 0.6
## The most enemies on the map at once; the rest wait their turn.
@export var max_alive := 40
## The next wave lands this long after the last one, whatever is left of it (a
## boss holds the next wave back).
@export var wave_seconds := 75.0
@export var first_break := 30.0
@export var break_seconds := 20.0
@export var boss_break_seconds := 30.0
@export_group("Pay")
@export var start_gold := 500
@export var wave_gold := 200
@export var wave_gold_step := 30
@export var boss_gold := 300
## The level everyone reaches by clearing the last wave.
@export var last_level := 17
@export var relic_pick_seconds := 30.0
@export_group("Reactor")
@export var reactor: ReactorRules
@export var reactor_waves := PackedInt32Array([4, 8, 12, 16])
@export var reactor_seconds := 60.0
## Share of its full health a capture gives the Core and every standing tower.
@export var reactor_core_heal := 0.15
@export var reactor_tower_heal := 0.25
@export_group("Revive")
## Standing on a fallen teammate's marker this long brings them back there.
@export var revive_seconds := 3.0
@export var revive_radius := 2.0
@export var revive_hp := 0.5
@export_group("Foes")
## How much faster each Raider of a pack gets per fallen pack-mate.
@export var frenzy_attack := 0.3
@export var frenzy_move := 0.1
@export var raider_pack := 3
@export var super_hp := 1.6
@export var super_damage := 1.4
@export var walker_hp := 1600.0
@export var walker_damage := 90.0
@export var walker_range := 8.0
## Enemies this near the Overclock Sentinel attack this much faster.
@export var overclock_radius := 9.0
@export var overclock_attack := 0.25
@export var hauler_every := 4.0
@export var crawler_mites := 4
## A tower's hit on a boss, as a share of the tower's damage.
@export var tower_on_boss := 1.0

static var _loaded: HoldoutRules = null


static func get_rules() -> HoldoutRules:
	if _loaded == null:
		_loaded = load(PATH)
	return _loaded


func map_named(id: String) -> HoldoutMapData:
	for m in maps:
		if m.id == id or m.map_id() == id:
			return m
	return null


func wave_count() -> int:
	return waves.size()


## Who lands on wave `w` (from 1) against `players`: {foe: how many}, without
## the boss.
func crowd(w: int, players: int) -> Dictionary:
	var out := {}
	var share := team_share[clampi(players, 1, team_share.size()) - 1]
	for part in waves[w - 1].split(" ", false):
		out[FOES[part[0]]] = maxi(1, roundi(int(part.substr(1)) * share))
	return out


## The boss of wave `w`, or "".
func boss(w: int) -> String:
	return str(bosses.get(w, ""))


func hp_mult(w: int, hard: bool) -> float:
	return all_hp * (1.0 + hp_per_wave * (w - 1)) * (hard_hp if hard else 1.0)


func damage_mult(w: int, hard: bool) -> float:
	return all_damage * (1.0 + damage_per_wave * (w - 1)) * (hard_damage if hard else 1.0)


func boss_hp_mult(players: int, hard: bool) -> float:
	return team_share[clampi(players, 1, team_share.size()) - 1] * all_hp * (hard_hp if hard else 1.0)


## What clearing wave `w` pays each Voyager.
func gold_for(w: int) -> int:
	return wave_gold + wave_gold_step * w + (boss_gold if boss(w) != "" else 0)


## The level (with its share of the next one) everyone has earned by clearing
## wave `w`.
func level_after(w: int) -> float:
	return 1.0 + (last_level - 1.0) * w / wave_count()


## The next wave after `w` the Reactor opens on, or 0.
func next_reactor_wave(w: int) -> int:
	for at in reactor_waves:
		if at > w:
			return at
	return 0


static func foe_name(id: String, many := false) -> String:
	return FOE_NAMES.get(id, id.capitalize()) + ("s" if many else "")
