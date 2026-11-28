class_name MvpRules
extends Resource
## Weights for the post-game MVP pick (core/match_stats.gd). Edit
## data/mvp_rules.tres; nothing here needs a code change.
##
## How the score works. For each metric below, a player's value is divided by
## the best value anyone reached in that match, so the leader gets 1.0 and the
## rest a share of it (0 when nobody scored in it). Each share is multiplied by
## its weight and the results are added up. The default weights add up to 100,
## so a player who led every metric would score 100. Players on the winning
## team then get `win_bonus` on top (0.1 = +10%). The highest score is MVP;
## ties go to the better KDA, then more damage to champions.
##
## Metrics (what MatchStats tracks):
##   kda                (kills + assists) / max(1, deaths)
##   kill_participation (kills + assists) / the team's kills (not normalized:
##                      it is already a share)
##   damage             damage dealt to enemy champions, all types
##   frontline          damage taken from enemies plus damage mitigated by
##                      armor and energy resist
##   support            healing and shielding given to allied champions
##                      (not yourself)
##   objectives         tower and gate takedowns + 2 x objective takedowns
##                      (Relay creature, final salvage drone)
##   gold               gold earned during the match (not what is left)
##   farm               minions and jungle monsters killed (last hits)
##   crowd_control      seconds of stun and slow put on enemy champions
##   vision             wards placed plus enemy wards destroyed

const PATH := "res://data/mvp_rules.tres"

@export var kda := 25.0
@export var kill_participation := 10.0
@export var damage := 15.0
@export var frontline := 10.0
@export var support := 10.0
@export var objectives := 10.0
@export var gold := 8.0
@export var farm := 5.0
@export var crowd_control := 5.0
@export var vision := 2.0
## Multiplier added to the winning team's scores (0.1 = +10%).
@export var win_bonus := 0.1

static var _cached: MvpRules = null


static func get_rules() -> MvpRules:
	if _cached == null:
		_cached = load(PATH) as MvpRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = MvpRules.new()
	return _cached


## Metric name -> weight, in the order the post-game screen lists reasons.
func weights() -> Dictionary:
	return {
		"kda": kda, "kill_participation": kill_participation, "damage": damage,
		"frontline": frontline, "support": support, "objectives": objectives,
		"gold": gold, "farm": farm, "crowd_control": crowd_control, "vision": vision,
	}
