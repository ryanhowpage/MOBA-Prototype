class_name BotTuning
extends Resource
## How the bots play: how brave they are in fights, when they back off, how
## they farm the jungle and how they group as a team for the neutral
## objectives (Salvage drones, the Relay gate, major camps). Edit
## data/bot_tuning.tres to retune them; nothing here needs a code change.
## The numbers were tuned with headless bot-vs-bot matches
## (tests/bot_sim.tscn), which can also try other values: --tune=name=value.
##
## Fight odds: a bot sums the health and damage of the champions on each
## side near a spot (towers count too) and compares them, square-law style.
## 1.0 is an even fight, 1.5 means its side is half again as strong.

const PATH := "res://data/bot_tuning.tres"
static var _cached: BotTuning = null

@export_group("Aggression")
## Scales every fight-odds check: above 1 bots take worse fights, below 1
## they wait for better ones. Each bot also rolls its own temperament
## within +- `temperament_spread` of this.
@export_range(0.3, 2.0) var aggression := 1.0
@export_range(0.0, 0.5) var temperament_spread := 0.12
## Odds it needs to trade auto-attacks with an enemy champion in lane.
@export var trade_odds := 0.95
## Odds it needs to go all in (abilities, spells, chase) on an enemy it
## expects to kill within `all_in_seconds` of damage.
@export var all_in_odds := 0.75
@export var all_in_seconds := 3.5
## Below this health share it backs off and recalls...
@export_range(0.05, 0.6) var retreat_hp := 0.3
## ...unless the fight is going its way (odds at least `stay_odds` and the
## enemy lower than itself): then it stays in down to this share.
@export_range(0.05, 0.6) var retreat_hp_winning := 0.18
@export var stay_odds := 1.4
## A bot already in a fight leaves it when the odds drop below this.
@export var disengage_odds := 0.6

@export_group("Jungle")
## Seconds of travel a camp on the enemy's side counts as costing extra.
@export var far_side_seconds := 9.0
## Camps on the enemy's side are open from this level...
@export var far_side_level := 5
## ...and earlier when the enemy champion who farms there is seen elsewhere
## (in a lane or dead), from this level.
@export var counter_jungle_level := 3
## A major camp (relay cell) counts as this many seconds closer.
@export var major_camp_bonus := 8.0
## It walks to a camp that will be up by the time it gets there, or within
## this many seconds after.
@export var route_slack := 6.0

@export_group("Neutral objectives")
## Bots start grouping at the Salvage pit this many seconds before the
## drones spawn.
@export var rally_lead := 25.0
## How many bots a team sends to an objective before `full_group_minute`,
## and from then on (the whole team).
@export var squad_early := 3
@export var squad_late := 5
@export var full_group_minute := 14.0
## Before `full_group_minute`, the jungle bot counts as this many meters
## further from the objective when the group is picked, so it keeps farming
## (it still comes to help when a fight breaks out there).
@export var jungler_farm_bias := 30.0
## When a fight breaks out at the objective, allies within this distance
## who are healthy enough come to help.
@export var help_range := 38.0
## Bots join (or stay in) an objective group only above this health share.
@export_range(0.2, 0.9) var squad_min_hp := 0.5
## At the objective it fights the enemy team while the odds are at least
## this; below `give_up_odds` its team backs off for `give_up_seconds`.
@export var contest_odds := 0.8
@export var give_up_odds := 0.55
@export var give_up_seconds := 10.0
## It starts on the drones once this many of its group stand at the pit
## (fewer if that is all the group it has).
@export var start_drones_with := 2
## The Relay gate: a team starts a fight when its pool holds this many
## entries (the rest of the group pays from their own gold, as players can),
## and goes in as a group.
@export var gate_pool_entries := 1


@export_group("Bounties")
## An enemy champion carrying the largest kill streak bounty counts as this
## many meters closer when a bot picks whom to focus (smaller bounties
## scale down from there).
@export var bounty_focus := 6.0
## ...and the fight odds a bot needs against it drop by this share (0.15:
## an even 1.0 trade becomes 0.85), so bots take a little more risk to end
## a streak.
@export_range(0.0, 0.5) var bounty_nerve := 0.15


static func get_rules() -> BotTuning:
	if _cached == null:
		_cached = load(PATH) as BotTuning if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BotTuning.new()
	return _cached


## Sets a value by name (the sim's --tune=name=value). Returns false if
## there is no such value.
static func override(key: String, value: String) -> bool:
	var r := get_rules()
	if not key in r:
		return false
	var cur = r.get(key)
	r.set(key, value.to_int() if cur is int else value.to_float())
	return true
