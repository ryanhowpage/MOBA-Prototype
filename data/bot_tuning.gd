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
## _cached with three_team_overrides on top (built once, see get_rules).
static var _three: BotTuning = null
## Names set by override(): they win over three_team_overrides.
static var _forced := {}
## override_team() values, team -> {name: text}, and the rules built from them.
static var _team_forced := {}
static var _by_team := {}

## Use approved per-Voyager build scores when available. Off by default.
@export var learned_builds := false

## Average time before reacting to a visible Leviathan warning, in seconds.
@export var beast_dodge_react := 0.2

## Recall Image to leave a losing Slip trade.
@export var redshift_recall_trade := true
## Step out of ranged pressure while Redshift's Slip is on cooldown.
@export var melee_poke_backoff := true
## Distance in meters used to check for enemy Voyagers during a clear.
@export var camp_threat_range := 14.0
## Minimum projected health fraction when a nearby enemy would win a trade.
@export var camp_threat_hp := 0.5
## Health fraction below which a bot leaves an attacking objective monster.
@export var monster_leave_hp := 0.3
## ...or below what the monsters hitting it deal in this many seconds, so
## a few drones or a big camp don't finish it on the way out.
@export var monster_leave_seconds := 4.0
## Retreating, it walks around the reach of enemy towers (lane and ruin
## towers) instead of through it, and steps out of one by the shortest way
## that still leads home. Off: straight home.
@export var retreat_around_towers := true

## Burst horizon in seconds for finishing a Voyager under tower fire.
@export var tower_dive_seconds := 2.0
## Minimum health fraction for a tower dive.
@export var tower_dive_min_hp := 0.6

## Share of each nearby minion's health and damage included in fight odds.
@export var minion_odds_weight := 0.5
## Visible enemy minions needed to discourage a trade.
@export var minion_aggro_count := 3
## Distance in meters used to count the threatening wave.
@export var minion_aggro_radius := 6.0
## Health fraction below which a nearby wave discourages trading.
@export var minion_aggro_hp := 0.55
## Health fraction below which a bot backs away from attacking minions.
@export var minion_flee_hp := 0.3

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
@export var stay_odds := 1.15
## A bot already in a fight leaves it when the odds drop below this.
@export var disengage_odds := 0.6

## In lane, a bot that is losing (odds below `disengage_odds`) walks out
## of the fight below this health share instead of waiting to hit `retreat_hp`.
@export_range(0.2, 1.0) var disengage_hp := 0.7

## Reading a lost fight: with a visible enemy Voyager within
## `fall_back_range` meters and the odds where it stands below
## `fall_back_odds` (its own towers count), it walks back to its nearest
## tower on the lane whatever its health, instead of holding by its wave.
## 0 range: off.
@export var fall_back_range := 13.0
@export var fall_back_odds := 0.62
@export_group("Lane pressure")
## Two-team maps: a healthy bot shoves its wave (hits the lowest minions and
## walks level with its front minion) instead of waiting for last hits while
## no enemy Voyager it can see stands within `shove_enemy_range` meters, or
## while the fight odds against the nearest one are at least `shove_odds`.
## Off: it only last-hits and holds behind its wave.
@export var shove_when_free := true
@export var shove_enemy_range := 16.0
@export var shove_odds := 1.15
## Pressing a won lane: it walks after a hurt enemy Voyager (below
## `press_enemy_hp` health share and lower than its own) up to `press_range`
## meters away while the odds are at least `press_odds`, never under their
## tower. 0 range turns it off.
@export var press_range := 12.0
@export_range(0.1, 1.0) var press_enemy_hp := 0.5
@export var press_odds := 1.0
## It also goes after an enemy Voyager who is recalling in the open within
## `press_range` (damage doesn't stop a recall, so that is free damage).
@export var press_recallers := true
## Zoning: while the odds against the focused enemy Voyager are at least
## `zone_odds` and it is above `zone_min_hp` health, it steps up to
## `zone_step` meters beyond its reach to hit them (never under their tower).
@export var zone_odds := 1.25
@export var zone_step := 4.0
@export_range(0.2, 1.0) var zone_min_hp := 0.6
## Hurt (below `retreat_hp`) with a visible enemy Voyager within this many
## meters, it keeps walking away instead of recalling in front of them,
## unless one of its own towers covers it.
@export var recall_safe_dist := 14.0
## It doesn't start a recall with an enemy minion within this many meters
## (they would keep hitting it): it walks back down its lane first. 0: off.
@export var recall_minion_clear := 7.0
## Resetting: below `reset_hp` health with no enemy Voyager in sight within
## `reset_clear_range` meters, it recalls to heal instead of holding the
## lane hurt. 0 turns it off.
@export_range(0.0, 0.9) var reset_hp := 0.45
@export var reset_clear_range := 22.0
## Last hits: it works out which of its own minions' and towers' hits land
## on a minion before its own attack would, and starts the swing when that
## leaves the minion in killing range (off: it waits until its attack alone
## kills). It walks up to `last_hit_walk` meters beyond its reach for one.
@export var last_hit_lookahead := true
@export var last_hit_walk := 4.0
## Maximum seconds of cooldown or walking before committing to a last hit.
@export var last_hit_commit := 0.25
## Seconds beyond the earliest landing to reserve an upcoming last hit.
@export var last_hit_window := 1.6
## Save routine trades for after a last hit due within one attack period.
@export var last_hit_hold_trades := true
## Allow a setup hit before an allied tower shot.
@export var last_hit_tower_prep := true
## Basic damage casts for otherwise missed last hits. Mana is a fraction
## of maximum, cooldown and minimum spacing are in seconds.
@export var ability_last_hits := true
@export var ability_last_hit_max_cd := 10.0
@export var ability_last_hit_mana := 0.5
@export var ability_last_hit_gap := 4.0
## Behind its wave it holds this far back from its front minion: its attack
## range less `hold_reach_margin`, between `hold_back_min` and 2.5 m, so
## melee Voyagers stand close enough to reach the enemy minions.
@export var hold_reach_margin := 1.0
@export var hold_back_min := 0.5
## Finishing: it stays in below `retreat_hp` (and ignores a losing fight)
## when its damage over this many seconds kills the focused enemy Voyager.
@export var finish_seconds := 2.0
## How close (meters) an enemy Voyager must be for an all in.
@export var all_in_range := 11.0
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
## ...or this many more with three or fewer a side (The Spire), where one
## enemy down is already a big edge.
@export var push_numbers_small := 1
@export var push_min_respawn := 8.0
## Lead push: from `lead_push_minute` on, a team whose Voyagers' levels add
## up to at least `lead_push_levels` times the enemy's (or their earned gold
## to `lead_push_gold` times) groups to push while
## the numbers are even, instead of farming the lead.
@export var lead_push_minute := 6.0
@export var lead_push_levels := 1.07
@export var lead_push_gold := 1.15
## A push called on numbers carries on this long after the enemy is back up
## (while the numbers stay even).
@export var push_hold_seconds := 25.0
## Following a push call, bots shove the wave (hit every minion, walk level
## with their front minion) instead of only last-hitting.
@export var push_shoves := true
## It tanks a tower without minions when its damage plus that of allies
## near the tower kills it within this many seconds (and it is above half
## health). 0: only its own two seconds of damage count, as before.
@export var siege_finish_seconds := 3.5
## With no enemy Voyager in sight within this many meters, a bot in reach of
## an enemy structure hits it before going for last hits. 0: off.
@export var siege_first_clear := 16.0
## ...and from this minute on it groups to push whenever the numbers are even.
@export var group_push_minute := 20.0
## The push lane is kept at least this long unless its target falls.
@export var push_lane_seconds := 20.0
## The team defends its own structure when this many visible enemy
## champions stand near it.
@export var defend_structure_enemies := 2
## A lone enemy (or fewer than `defend_structure_enemies`) at one of its
## structures with no ally Voyager within `split_answer_cover` meters of it:
## the team sends its closest healthy bot within `split_answer_range` meters
## (one per enemy there, at most two), even out of a group call, as long as
## the group keeps at least two members. Off: lone split pushers go unanswered
## unless that lane's own bot is there.
@export var split_answer := true
## Minimum unescorted wave at an undefended structure. Zero disables this call.
@export var siege_answer_minions := 4
## Minimum Voyager and tower odds to duel a lone escort.
@export var escort_duel_odds := 1.2
@export var split_answer_cover := 16.0
@export var split_answer_range := 110.0
## With no nearby escort or favorable escort odds, it clears a wave of at least this many
## enemy minions (within 4 m of each other, never in an enemy tower's reach)
## with its damage abilities: with `wave_clear_mana` of its mana when the wave
## is at one of its towers, outnumbers its own minions there or is at a
## structure it was sent to answer; with `wave_clear_free_mana` anywhere else
## (above 1: only in those cases). 0 minions: off.
@export var wave_clear_minions := 4
## Minimum Voyager and tower odds to cast past an escort. Zero always saves the spell.
@export var wave_clear_escort_odds := 1.3
@export_range(0.0, 1.0) var wave_clear_mana := 0.4
@export_range(0.0, 1.1) var wave_clear_free_mana := 0.6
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
## Every camp counts as this many seconds closer per 100 XP its monsters
## give in all, so between two camps about as far it takes the richer one.
@export var camp_xp_seconds := 3.0
## Too hurt for the camps that are up, it waits for one it can clear that
## comes back soon instead of recalling, if it has this much health left.
@export_range(0.0, 1.0) var wait_for_camp_hp := 0.5
## The camp bonus counts from this level. Before it the bot clears the
## camps nearest it, so the far strip camps don't slow its opening levels.
@export var camp_bonus_level := 4
## A buff camp (CampData.buff_id) is taken from this level on.
@export var buff_camp_level := 4
## A buff camp (CampData.buff_id) is left alone while the bot still holds
## that buff for more than this many seconds (about a third of the 90 s
## Overclock), so it doesn't waste a refresh.
@export var buff_camp_hold_seconds := 30.0

@export_group("Three teams")
## Values used instead of the ones in this file while three teams play
## (The Delta), by name. Anything not listed is shared with the other maps.
@export var three_team_overrides := {}
## The Delta only: finish hurt enemy Voyagers instead of farming next to them.
## 0 health share turns it off.
@export_range(0.0, 0.9) var hunt_enemy_hp := 0.6
## How far beyond its attack reach it goes after one, in meters.
@export var hunt_reach := 8.0
## Minimum health share of its own, and odds (minions left out).
@export var hunt_min_hp := 0.35
@export var hunt_odds := 0.9
## Longest it expects to need for the kill, with allies next to the target.
@export var hunt_seconds := 8.0
## Longest hunt before it goes back to its lane.
@export var hunt_give_up := 8.0
## Health share it must expect to keep after the tower's shots to follow
## them under their tower, and the longest kill it tries there (seconds).
@export var hunt_dive_keep_hp := 0.2
@export var hunt_dive_seconds := 3.0
## The Delta only: how far its jungle bot looks for a gank, the health share
## under which a lone enemy is worth one, and the pause between ganks.
@export var gank_reach_three := 42.0
@export var gank_enemy_hp_three := 0.75
@export var gank_pause_three := 12.0
## The Delta only: call a push at a team with fewer Voyagers up, or while
## empowered waves from a Reactor capture are out.
@export var push_three := true


@export_group("Neutral objectives")
## Bots start grouping at the Salvage pit this many seconds before the
## drones spawn.
@export var rally_lead := 25.0
## Release stalled drone and gate calls and stop waiting at the edge when everyone has arrived.
@export var objective_stall_release := true
## Number of retreats in one call before the squad disperses.
@export var objective_give_ups := 2
## Seconds since the squad reached a live pack before checking for a stall.
@export var objective_stall_seconds := 60.0
## Release a long drone call above this fraction of the visible pack's health.
@export var objective_stall_hp := 0.5
## Seconds to skip a stalled objective unless there is an opening to contest or finish it.
@export var objective_stall_cooldown := 75.0
## Seconds a bot will hold at the edge of a fight before giving up with no help on the way.
@export var edge_hold_seconds := 8.0
## Send available bots to unattended waves during quiet calls.
@export var lane_cover := true
## Maximum simultaneous wave covers per team.
@export var lane_cover_max := 2
## Maximum distance in meters a bot will travel to cover an empty lane.
@export var lane_cover_range := 60.0
## Seconds to arrive before an uncontested objective opens.
@export var objective_leave_margin := 4.0
## Maximum seconds to finish a nearby wave after joining a squad.
@export var objective_wave_seconds := 10.0
## Extra meters in squad selection for a bot already farming a wave.
@export var squad_wave_bias := 25.0
## Let one healthy bot cover a side wave during a quiet five-bot push.
@export var push_side_farmer := true
## Maximum seconds to farm nearby minions before backing off to shop.
@export var shop_wave_wait := 15.0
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


@export_group("Learned policy")
@export_range(0.0, 1.0) var learned_weight := 0.0
@export var learned_odds_scale := 0.5
@export_file("*.json") var learned_policy_path := "res://data/bot_fight_policy.json"


## The rules for the match being played: the file's values, with
## `three_team_overrides` on top while three teams play.
static func get_rules() -> BotTuning:
	if _cached == null:
		_cached = load(PATH) as BotTuning if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BotTuning.new()
	if Game.team_count < 3 or _cached.three_team_overrides.is_empty():
		return _cached
	if _three == null:
		_three = _cached.duplicate() as BotTuning
		for key in _cached.three_team_overrides:
			if not key in _three:
				push_error("Unknown bot tuning value in three_team_overrides: " + str(key))
			elif not _forced.has(key):
				_three.set(key, _cached.three_team_overrides[key])
	return _three


## Sets a value by name (the sim's --tune=name=value). Returns false if
## there is no such value.
static func override(key: String, value: String) -> bool:
	get_rules()  # Loads the file on first use.
	if not _set_value(_cached, key, value):
		return false
	_forced[key] = true
	_three = null
	_by_team.clear()
	return true


static func for_team(team: int) -> BotTuning:
	if not _team_forced.has(team):
		return get_rules()
	var three := Game.team_count > 2
	var id := team + (10 if three else 0)
	if not _by_team.has(id):
		var rules := get_rules().duplicate() as BotTuning
		for key in _team_forced[team]:
			_set_value(rules, key, _team_forced[team][key])
		_by_team[id] = rules
	return _by_team[id]


## One team's value, on top of the global overrides and the three-team ones.
static func override_team(team: int, key: String, value: String) -> bool:
	if team < 0 or team > 2:
		return false
	var rules := for_team(team)
	var valid := false
	for property in rules.get_property_list():
		if property.name == key and property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			match property.type:
				TYPE_STRING: valid = key == "learned_policy_path" and value.begins_with("res://") and value.get_extension() == "json"
				TYPE_BOOL: valid = value in ["true", "false", "1", "0"]
				TYPE_INT: valid = value.is_valid_int()
				TYPE_FLOAT: valid = value.is_valid_float() and is_finite(value.to_float())
			break
	if not valid:
		return false
	if not _set_value(rules.duplicate() as BotTuning, key, value):
		return false
	if not _team_forced.has(team):
		_team_forced[team] = {}
	_team_forced[team][key] = value
	_by_team.clear()
	return true


static func _set_value(r: BotTuning, key: String, value: String) -> bool:
	if not key in r:
		return false
	var cur = r.get(key)
	if cur is Dictionary:
		return false
	if cur is String:
		if key != "learned_policy_path" or not value.begins_with("res://") or value.get_extension() != "json":
			return false
		r.set(key, value)
	elif cur is bool:
		r.set(key, value in ["1", "true"])
	else:
		r.set(key, value.to_int() if cur is int else value.to_float())
	return true

@export_group("Prism Koi")
@export var koi_rally_lead := 5.0
@export var koi_join_radius := 25.0
@export var koi_min_hp := 0.5
@export var koi_danger_radius := 12.0
@export var koi_far_detour := 25.0
