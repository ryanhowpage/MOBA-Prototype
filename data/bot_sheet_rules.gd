class_name BotSheetRules
extends Resource
## What each step of a Manager Night team sheet does to a bot
## (docs/events/manager-night.md). Every list holds five values, for steps 1
## to 5. Values named after a BotTuning property replace it for that bot or
## team; the rest are read by BotAI and JungleAI. Edit
## data/bot_sheet_rules.tres to retune them. Bots without a sheet ignore all
## of this.

const PATH := "res://data/bot_sheet_rules.tres"
static var _cached: BotSheetRules = null

@export_group("Farming")
## Chance to miss a last hit it was in place for. The miss sticks: it lets
## that minion go.
@export var miss_last_hit: Array[float] = [0.5, 0.32, 0.18, 0.08, 0.02]
## Seconds the jungle bot stands around after clearing a camp.
@export var camp_rest: Array[float] = [9.0, 5.0, 2.0, 0.5, 0.0]
## BotTuning property -> its value at each step.
@export var farming := {
	"last_hit_lookahead": [false, true, true, true, true],
	"last_hit_walk": [1.5, 2.5, 4.0, 4.5, 5.0],
	"ability_last_hits": [false, false, true, true, true],
	"route_slack": [0.0, 3.0, 6.0, 7.0, 8.0],
	"camp_xp_seconds": [0.0, 1.5, 3.0, 3.0, 3.0],
	"wait_for_camp_hp": [0.9, 0.7, 0.5, 0.45, 0.4],
}

@export_group("Reactions")
## Seconds between decisions.
@export var decision_interval: Array[float] = [0.6, 0.45, 0.3, 0.25, 0.2]
## Multiplies the pauses between its abilities, and between its heals and
## shields.
@export var ability_delay: Array[float] = [2.5, 1.7, 1.25, 1.0, 0.8]
@export var reactions := {
	"beast_dodge_react": [0.7, 0.45, 0.3, 0.2, 0.1],
}

@export_group("Fight Sense")
## How far off its reading of a fight can be: 0.4 reads an even fight as
## anything up to 1.4 times better than it is, and as much as half that
## worse. It leans to bravery, so a poor reader joins fights it should leave.
## It changes its mind every few seconds.
@export var odds_error: Array[float] = [2.0, 0.9, 0.25, 0.1, 0.0]
@export var odds_error_seconds := 6.0
## Who it hits, when it goes for a kill and which ally it saves. A poor
## fighter hits whoever is closest, alone, and lets hurt enemies walk off.
@export var fight_sense := {
	"target_kill_weight": [0.0, 0.3, 0.6, 0.7, 0.8],
	"target_distance_weight": [2.5, 1.2, 0.7, 0.7, 0.6],
	"target_focus_bonus": [0.0, 0.8, 1.5, 2.0, 2.5],
	"target_tower_penalty": [1.0, 3.0, 6.0, 7.0, 8.0],
	"dive_target_bonus": [0.0, 2.0, 4.0, 4.5, 5.0],
	"peel_bonus": [0.0, 2.0, 4.0, 4.5, 5.0],
	"finish_seconds": [0.5, 1.2, 2.0, 2.3, 2.6],
	"all_in_seconds": [1.2, 2.3, 3.5, 3.8, 4.2],
	"all_in_range": [6.0, 9.0, 11.0, 12.0, 13.0],
	"press_enemy_hp": [0.2, 0.35, 0.5, 0.55, 0.6],
	"tower_dive_seconds": [5.0, 3.2, 2.0, 2.0, 2.0],
	"melee_poke_backoff": [false, true, true, true, true],
	"heal_below": [0.35, 0.5, 0.6, 0.65, 0.7],
	"heal_under_fire_below": [0.5, 0.65, 0.8, 0.85, 0.9],
	"group_heal_below": [0.35, 0.5, 0.6, 0.65, 0.7],
}

@export_group("Map Sense")
## Meters at which it notices enemy Voyagers.
@export var awareness_range: Array[float] = [9.0, 12.0, 14.0, 16.0, 16.0]
## Multiplies the wait between its wards.
@export var ward_delay: Array[float] = [6.0, 2.5, 1.3, 0.8, 0.4]
@export var map_sense := {
	"help_range": [10.0, 22.0, 32.0, 40.0, 55.0],
	"split_answer_range": [30.0, 70.0, 100.0, 120.0, 140.0],
	"lane_cover_range": [15.0, 40.0, 55.0, 65.0, 80.0],
	"fall_back_range": [0.0, 9.0, 12.0, 14.0, 16.0],
}

@export_group("Style")
## 1 is Cautious, 5 is Bold.
@export var style := {
	"aggression": [0.6, 0.8, 1.0, 1.25, 1.6],
	"retreat_hp": [0.45, 0.37, 0.3, 0.22, 0.14],
	"retreat_hp_winning": [0.32, 0.25, 0.18, 0.13, 0.08],
	"disengage_hp": [0.9, 0.8, 0.7, 0.5, 0.35],
	"reset_hp": [0.6, 0.52, 0.45, 0.35, 0.25],
	"press_range": [0.0, 8.0, 12.0, 15.0, 18.0],
	"tower_dive_min_hp": [0.95, 0.8, 0.6, 0.45, 0.35],
}

@export_group("Team plan")
## 1 is Late, 5 is Early.
@export var group_up := {
	"squad_early": [2, 3, 3, 4, 5],
	"full_group_minute": [24.0, 18.0, 14.0, 9.0, 5.0],
	"group_push_minute": [30.0, 25.0, 20.0, 14.0, 9.0],
	"jungler_farm_bias": [60.0, 45.0, 30.0, 15.0, 0.0],
}
## 1 is Give Up, 5 is Contest.
@export var objectives := {
	"neutral_squad_bonus": [-2, -1, 0, 1, 2],
	"rally_lead": [0.0, 12.0, 25.0, 35.0, 45.0],
	"contest_odds": [1.5, 1.1, 0.8, 0.6, 0.45],
	"give_up_odds": [1.1, 0.8, 0.55, 0.4, 0.25],
	"squad_min_hp": [0.7, 0.6, 0.5, 0.45, 0.4],
}
## 1 is Farm First, 5 is Push First.
@export var towers := {
	"push_numbers": [4, 3, 2, 1, 1],
	"lead_push_minute": [40.0, 15.0, 6.0, 5.0, 4.0],
	"lead_push_levels": [1.3, 1.15, 1.07, 1.0, 0.92],
	"lead_push_gold": [1.5, 1.3, 1.15, 1.05, 0.95],
	"siege_min_hp": [0.6, 0.45, 0.35, 0.3, 0.25],
	"siege_odds": [1.3, 1.1, 0.9, 0.8, 0.7],
	"siege_finish_seconds": [0.0, 2.0, 3.5, 5.0, 6.5],
	"siege_first_clear": [30.0, 22.0, 16.0, 13.0, 10.0],
}


static func get_rules() -> BotSheetRules:
	if _cached == null:
		_cached = load(PATH) as BotSheetRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BotSheetRules.new()
	return _cached


## `base` with the team plan's values.
func team_tuning(base: BotTuning, plan: Dictionary) -> BotTuning:
	var out := base.duplicate() as BotTuning
	_set_step(out, group_up, plan.group_up)
	_set_step(out, objectives, plan.objectives)
	_set_step(out, towers, plan.towers)
	return out


## `team` with one player's values (a row of BotSheet.players).
func player_tuning(team: BotTuning, player: Dictionary) -> BotTuning:
	var out := team.duplicate() as BotTuning
	out.temperament_spread = 0.0
	_set_step(out, farming, player.skills.farming)
	_set_step(out, reactions, player.skills.reactions)
	_set_step(out, fight_sense, player.skills.fight_sense)
	_set_step(out, map_sense, player.skills.map_sense)
	_set_step(out, style, player.style)
	return out


static func _set_step(tuning: BotTuning, table: Dictionary, step: int) -> void:
	for key in table:
		assert(key in tuning, "BotSheetRules: no BotTuning value named " + key)
		tuning.set(key, table[key][step - 1])
