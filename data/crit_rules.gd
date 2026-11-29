class_name CritRules
extends Resource
## Numbers for critical hits (core/crits.gd). Edit data/crit_rules.tres;
## nothing here needs a code change.
##
## Two separate systems:
##   Attack crit: basic attacks. Chance from `crit_chance` (items, plus the
##                champion's own crit_chance field), damage multiplier
##                attack_crit_base + crit_damage.
##   Spell crit:  ability damage, item actives included. Chance from
##                `spell_crit_chance`, multiplier spell_crit_base +
##                spell_crit_damage.
## Every champion on the current roster starts at 0% for both. Crits apply
## before armor and energy resist. Heals, shields, utility spells and bonus
## damage from talents, relics and synergies never crit.

const PATH := "res://data/crit_rules.tres"

## Damage multiplier of an attack crit before any crit damage (1.5 = 150%).
@export var attack_crit_base := 1.5
## Damage multiplier of a spell crit before any spell crit damage.
@export var spell_crit_base := 1.3
## Highest attack crit chance a champion can reach (1.0 = 100%).
@export var attack_crit_cap := 1.0
## Highest spell crit chance a champion can reach.
@export var spell_crit_cap := 0.5
## Attack crits also land on towers, gates and the core.
@export var attack_crits_hit_structures := true
## Spell crits also land on towers, gates and the core.
@export var spell_crits_hit_structures := false

static var _cached: CritRules = null


static func get_rules() -> CritRules:
	if _cached == null:
		_cached = load(PATH) as CritRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = CritRules.new()
	return _cached
