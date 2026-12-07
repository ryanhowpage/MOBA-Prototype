class_name TowerRules
extends Resource
## Lane structure gold rewards and tower shot rules against Voyagers. Edit data/tower_rules.tres.
##
## Ramp: each shot a tower fires at a Voyager hits harder than the last, up
## to `ramp_max_stage` stacks (shot 1 is plain, shot 2 is stage 1, shot 3
## and on are stage 2, the cap). The ramp follows the tower, not the target,
## so switching from one Voyager to another keeps it. It falls off (back to
## a plain shot) after `ramp_reset_shots` shots in a row at anything that
## isn't a Voyager (minions, pets), or `ramp_reset_time` seconds after the
## last shot at a Voyager, whichever comes first.
##
## Splash: shots at the cap also hit other enemy Voyagers, pets and minions
## within `splash_radius` meters of the target for `splash_share` of the
## shot's damage.
##
## Shipped numbers: 150, 210, 270 energy damage on shots 1, 2 and 3+ (40%
## per stack), and a 2.5 m splash for half the shot (135).

const PATH := "res://data/tower_rules.tres"
const OUTER := 0
const INNER := 1
const CORE := 2


## `arr`'s value for `tier` (clamped to the last entry).
static func per_tier(arr: PackedFloat32Array, tier: int, fallback: float) -> float:
	if arr.is_empty():
		return fallback
	return arr[clampi(tier, 0, arr.size() - 1)]

@export_group("Tower stats")
## Per tier, in order [outer, inner, core]: a tower's health, energy damage per
## shot and attack range (meters). Inner towers are every lane tower behind
## the first; core towers guard the core. Deeper towers are tougher so a team
## that's behind can hold its base and fight back.
@export var tower_hp := PackedFloat32Array([2500.0, 2500.0, 2500.0])
@export var tower_damage := PackedFloat32Array([150.0, 150.0, 150.0])
@export var tower_range := PackedFloat32Array([6.5, 6.5, 6.5])
@export var tower_armor := 40.0
@export var tower_energy_resist := 40.0
@export var tower_attack_speed := 0.85

@export_group("Structure rewards")
## Gold value of a fresh tower. Recaptured towers use their separate reward.
@export var tower_gold := 150
## Gold value of a destroyed lane gate.
@export var gate_gold := 100

@export_group("Ramp")
## Extra damage per stack, as a share of the tower's damage.
@export var ramp_per_stack := 0.4
## Stacks at the cap (shots in a row before the cap, minus one).
@export var ramp_max_stage := 2
## Shots in a row at non-Voyagers that drop the ramp.
@export var ramp_reset_shots := 2
## Seconds after the last shot at a Voyager that drop the ramp.
@export var ramp_reset_time := 5.0

@export_group("Splash at the cap")
## Meters around the target (to the edge of each unit hit).
@export var splash_radius := 2.5
## Share of the shot's damage dealt to each unit in the splash.
@export_range(0.0, 2.0) var splash_share := 0.5

static var _cached: TowerRules = null


## The rules from data/tower_rules.tres (or built-in defaults if it's missing).
static func get_rules() -> TowerRules:
	if _cached == null:
		_cached = load(PATH) as TowerRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = TowerRules.new()
	return _cached


## Damage multiplier for a shot at ramp `stage`.
func ramp_mult(stage: int) -> float:
	return 1.0 + ramp_per_stack * clampi(stage, 0, ramp_max_stage)
