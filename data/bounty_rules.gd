class_name BountyRules
extends Resource
## Kill streak bounties and comeback XP. Edit data/bounty_rules.tres.
##
## Bounty: a champion who kills enemy champions without dying carries a gold
## bounty on its head, shown on the Tab scoreboard. Whoever ends the streak
## (the killer) collects it on top of the normal kill gold, and the champions
## who earn an assist split `assist_share` of it, the same way they split kill
## gold. A streak ends on any death, also to a tower or minion; then nobody
## collects the bounty unless an enemy champion earned an assist.
##
## Comeback XP: a champion who is behind earns extra XP for a kill or an assist
## on an enemy champion of higher level. The bonus is a share of the victim's
## normal kill XP (LevelingRules.kill_xp_base + kill_xp_per_level * level):
## `comeback_xp_per_level` for each level of difference, up to
## `comeback_xp_max`. The killer gets it on top of the kill XP; each assister
## gets the bonus alone (assists pay no XP otherwise).
##
## Worked example with the shipped numbers: a level 7 champion kills a level
## 10 enemy on a 4 kill streak. Kill gold 300 + bounty 250 = 550 gold. Kill XP
## 150 + 25 * 10 = 400, plus 3 levels * 15% = 45% comeback = 580 XP.

const PATH := "res://data/bounty_rules.tres"

@export_group("Kill streak bounty")
## Kills in a row (without dying) before a bounty appears.
@export var start_streak := 2
## Bounty at `start_streak` kills...
@export var base_bounty := 100
## ...plus this much for every kill after that...
@export var bounty_per_kill := 75
## ...up to this.
@export var max_bounty := 500
## Assisters split this share of the bounty evenly, on top of the killer's.
@export_range(0.0, 1.0) var assist_share := 0.5

@export_group("Comeback XP")
## Level gap (victim level minus yours) needed before any bonus.
@export var comeback_min_gap := 2
## Bonus per level of gap, as a share of the victim's kill XP.
@export var comeback_xp_per_level := 0.15
## Largest bonus, as a share of the victim's kill XP.
@export var comeback_xp_max := 0.6
## Also require your team to be behind: its average level lower than the
## victim team's. Stops a fed champion's low-level teammates from farming the
## bonus off an enemy who is only ahead of them.
@export var comeback_needs_team_behind := true

static var _cached: BountyRules = null


## The rules from data/bounty_rules.tres (or built-in defaults if it's missing).
static func get_rules() -> BountyRules:
	if _cached == null:
		_cached = load(PATH) as BountyRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BountyRules.new()
	return _cached


## Gold on the head of a champion with `streak` kills in a row.
func bounty_for(streak: int) -> int:
	if streak < start_streak or start_streak <= 0:
		return 0
	return mini(base_bounty + bounty_per_kill * (streak - start_streak), max_bounty)


## Share of the victim's kill XP paid as comeback bonus for a level `gap`
## (victim level minus the earner's). 0 below comeback_min_gap.
func comeback_share(gap: int) -> float:
	if gap < comeback_min_gap or gap <= 0:
		return 0.0
	return minf(comeback_xp_per_level * gap, comeback_xp_max)
