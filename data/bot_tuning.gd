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

## In lane, a bot that is losing (odds below `disengage_odds`) walks out
## of the fight below this health share instead of waiting to hit `retreat_hp`.
@export_range(0.2, 1.0) var disengage_hp := 0.7

@export_group("Targeting")
## How a bot picks the enemy champion to hit. Each candidate gets a score
## (lower wins): seconds it needs to kill them times `target_kill_weight`,
## plus meters they stand beyond its reach times `target_distance_weight`,
## minus `target_focus_bonus` for each ally already hitting them, plus
## `target_tower_penalty` if they stand under their own tower.
@export var target_kill_weight := 0.6
@export var target_distance_weight := 0.7
@export var target_focus_bonus := 1.5
@export var target_tower_penalty := 6.0
## Trading: it also steps in to hit an enemy champion who is busy
## last-hitting a minion within this many meters beyond its reach.
@export var trade_window_reach := 1.5
## Bots whose attack range is below `melee_range` (melee) step in to trade
## with an enemy champion up to `melee_step_in` meters beyond their reach,
## so melee kits get to hit and use their close-range abilities.
@export var melee_range := 2.0
@export var melee_step_in := 3.0
## ...but not into a spot with this many enemy minions within 5 m of the
## enemy champion, since those minions would turn on it.
@export var melee_step_in_minions := 3

@export_group("Diving and peeling")
## Bots of these classes dive: they value an enemy of `backline_classes`
## `dive_target_bonus` lower (better) when scoring targets. Fighters only
## do it while a dash or blink is ready (`dive_needs_gap_closer`).
@export var dive_classes: PackedStringArray = ["Assassin", "Fighter"]
@export var dive_needs_gap_closer: PackedStringArray = ["Fighter"]
@export var backline_classes: PackedStringArray = ["Marksman", "Mage", "Enchanter"]
@export var dive_target_bonus := 4.0
## With a dash or blink ready, a diver counts distance only beyond its
## reach plus the ability's range, and walks up to `dive_approach` meters
## past that range toward a backline target to get in range.
@export var dive_approach := 4.0
## Fight odds (as for trading) it needs around the backline target to dive.
@export var dive_odds := 1.0
## Bots of these classes peel: an enemy Voyager hitting one of their own
## `backline_classes` allies within `peel_range` meters of it scores
## `peel_bonus` lower.
@export var peel_classes: PackedStringArray = ["Tank", "Warden", "Engage", "Enchanter"]
@export var peel_bonus := 4.0
@export var peel_range := 10.0

@export_group("Escorting and support casts")
## Bots of these classes escort: in lane and in fights they stay a few
## meters behind the ally they protect (the one doing the most damage,
## `backline_classes` first) instead of walking into the enemy.
@export var escort_classes: PackedStringArray = ["Enchanter"]
## How near (meters) an ally must be for it to escort it.
@export var escort_range := 14.0
## How far behind the escorted ally (toward its own base) it stands.
@export var escort_back := 2.5
## Seconds between heal, shield and buff casts on allies (random in this
## range). Kept apart from its attack-ability timer so a damage spell
## never delays a save.
@export var support_delay_min := 0.25
@export var support_delay_max := 0.6
## An ally counts as under fire while an enemy Voyager hit or crowd-
## controlled it within this many seconds, or is attacking it now.
@export var under_fire_window := 1.5
## Single-target heals go to an ally below this health share, or below
## `heal_under_fire_below` while it is under fire.
@export_range(0.1, 1.0) var heal_below := 0.6
@export_range(0.1, 1.0) var heal_under_fire_below := 0.8
## Group heals (no cast range, a radius around the caster or the whole
## team) wait for `group_heal_count` allies below `group_heal_below`
## health, or one ally below `group_heal_emergency`.
@export var group_heal_count := 2
@export_range(0.1, 1.0) var group_heal_below := 0.6
@export_range(0.05, 1.0) var group_heal_emergency := 0.3
## Shields go to an ally under fire below this health share (any ally
## under fire from two or more enemy Voyagers).
@export_range(0.1, 1.0) var shield_below := 0.9
## When picking which ally to heal, shield or speed up, a damage dealer
## (`backline_classes` other than escorts) counts as this much more hurt.
@export var carry_priority := 0.15

@export_group("Pushing")
## It hits an enemy tower only while the tower is shooting its minions (or
## the tower is nearly dead), it has at least `siege_min_hp` health and the
## enemy champions near the tower don't outweigh its side (champion odds at
## least `siege_odds`, towers left out). Gates and the core don't shoot,
## so it hits them whenever the odds allow.
@export_range(0.1, 0.9) var siege_min_hp := 0.35
@export var siege_odds := 0.9
## How near (meters) an enemy structure must be for it to start a siege.
@export var siege_range := 14.0
## The team calls a group push down one lane once it has this many more
## champions alive than the enemy (a dead enemy counts only while their
## respawn has at least `push_min_respawn` seconds left)...
@export var push_numbers := 2
@export var push_min_respawn := 8.0
## ...and from this minute on it groups to push whenever the numbers are even.
@export var group_push_minute := 20.0
## The push lane is kept at least this long unless its target falls.
@export var push_lane_seconds := 20.0
## The team defends its own structure when this many visible enemy
## champions stand near it.
@export var defend_structure_enemies := 2
## A tower that has turned on it with its damage ramp going (shot 2 or
## later, data/tower_rules.gd) is only tanked to finish it off at this much
## health or more (otherwise half health is enough).
@export_range(0.3, 1.0) var tower_ramp_stay_hp := 0.75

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
## Relay Prime's typed camps count as this many seconds closer, keyed by
## their CampData file name: the Overclock Sentinel (attack speed and haste
## buff), the Raider pack and the Scrap scouts. Camps not listed get 0.
@export var camp_bonus := {
	"overclock_sentinel_camp": 7.0,
	"raider_pack_camp": 3.0,
	"scrap_scouts_camp": 1.0,
}
## The camp bonus counts from this level. Before it the bot clears the
## camps nearest it, so the far strip camps don't slow its opening levels.
@export var camp_bonus_level := 4
## A buff camp (CampData.buff_id) is left alone while the bot still holds
## that buff for more than this many seconds (about a third of the 90 s
## Overclock), so it doesn't waste a refresh.
@export var buff_camp_hold_seconds := 30.0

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
## An enemy that a pair-synergy partner just stunned (or slowed, for bonds
## that count slows) counts as this many meters closer for the bot whose
## ability would fire the combo bond (core/synergies.gd), while it is ready.
@export var bond_focus := 4.0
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
