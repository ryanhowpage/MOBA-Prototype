class_name PassiveData
extends Resource
## A champion's passive: something that happens on its own when `trigger`
## fires. Edit it inside the champion's .tres file. Champion runs it (see
## Champion._fire_passive) so the numbers stay in data.
##
## Triggers:
## always:        permanent; use with effect "stats".
## attack_count:  every `count`-th auto-attack that lands.
## ability_hit:   one of your abilities damages an enemy champion.
## ability_cast:  you cast any ability.
## low_health:    your health drops below `threshold` (share of max).
## takedown:      you kill an enemy champion.
## enemy_dash:    an enemy champion within `radius` of you starts a dash or blink.
##
## Effects:
## stats:          adds `stats` (+ `stats_per_level` per level above 1) to your
##                 stats, using item stat names (attack_damage, armor, ...).
## bonus_damage:   `amount` extra damage to the target (attack or ability hit).
## slow_target / stun_target: slows or stuns that target for `duration`.
## shield_self / heal_self:   shields (for `duration`) or heals you.
## shield_allies / heal_allies: every allied champion within `radius`, you included.
## haste_self:     `move_speed_pct` / `attack_speed_pct` for `duration`.
## mana_restore:   restores `amount` mana.
## cooldown_refund: takes `amount` seconds off your Q, W and E cooldowns.
## mark_target:    marks the target for `duration`; your auto-attacks on it deal
##                 target_max_hp_ratio of its max health more and heal you for
##                 heal_share of that.
## shred_target:   one stack of armor shred (shred_pct each, up to
##                 shred_max_stacks) on the target for `duration`.
##
## `condition` (optional) must hold for the passive to fire: "isolated" (no
## allied champion of the target within condition_radius of it) or "unaware"
## (the target can't see you: you are in its team's fog, or its sight is capped). With reveal_duration, the target is
## revealed to your team that long whenever the passive fires on it.
##
## `amount` = amount + amount_per_level * (level - 1) + ad_ratio * attack
## damage + ap_ratio * ability power + max_hp_ratio * max health.
## `cooldown` is an internal cooldown between triggers (0 = none).
## bonus_damage uses `damage_type` ("auto": energy when ap_ratio is above
## ad_ratio, kinetic otherwise). On trigger attack_count the bonus rides on the
## auto-attack, so it uses the attack's type instead.

@export var display_name := "Passive"
@export_multiline var description := ""
@export_enum("always", "attack_count", "ability_hit", "ability_cast", "low_health", "takedown", "enemy_dash") var trigger: String = "always"
@export_enum("stats", "bonus_damage", "slow_target", "stun_target", "shield_self", "heal_self", "shield_allies", "heal_allies", "haste_self", "mana_restore", "cooldown_refund", "mark_target", "shred_target") var effect: String = "stats"

@export_group("Trigger")
## attack_count: fires on every Nth landed auto-attack.
@export var count := 3
## low_health: fires when health falls below this share of max health.
@export var threshold := 0.3
## Seconds before it can fire again.
@export var cooldown := 0.0
## Must also hold to fire: "none", "isolated" or "unaware" (see the doc above).
@export_enum("none", "isolated", "unaware") var condition: String = "none"
## condition "isolated": how close an ally of the target may stand.
@export var condition_radius := 5.0

@export_group("Effect")
@export var amount := 0.0
@export var amount_per_level := 0.0
@export var ad_ratio := 0.0
@export var ap_ratio := 0.0
@export var max_hp_ratio := 0.0
## bonus_damage: how enemies resist it (see the doc above).
@export_enum("auto", "kinetic", "energy", "true") var damage_type: String = "auto"
@export var duration := 0.0
## shield_allies / heal_allies: reach around you.
@export var radius := 6.0
@export var slow_pct := 0.0
@export var move_speed_pct := 0.0
@export var attack_speed_pct := 0.0
## mark_target: share of the marked target's max health each attack adds.
@export var target_max_hp_ratio := 0.0
## mark_target: share of that bonus damage healed back.
@export var heal_share := 0.0
## shred_target: armor cut per stack, and the most stacks.
@export var shred_pct := 0.0
@export var shred_max_stacks := 4
## Reveals the target to your team for this long when it fires (0 = off).
@export var reveal_duration := 0.0
## effect "stats": item stat name -> bonus.
@export var stats: Dictionary = {}
## effect "stats": item stat name -> bonus per champion level above 1.
@export var stats_per_level: Dictionary = {}


## The effect's number for `champ` right now.
func amount_for(champ) -> float:
	return amount + amount_per_level * (champ.level - 1) + ad_ratio * champ.attack_damage \
		+ ap_ratio * champ.ability_power + max_hp_ratio * champ.max_hp


## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE for bonus_damage.
func damage_type_id() -> int:
	if damage_type == "auto":
		return Unit.DMG_ENERGY if ap_ratio > ad_ratio else Unit.DMG_KINETIC
	return Unit.damage_type_from(damage_type)


## Stat bonuses at `level` (effect "stats" only).
func stats_at(level: int) -> Dictionary:
	var out := {}
	if effect != "stats":
		return out
	for k in stats:
		out[k] = float(stats[k])
	for k in stats_per_level:
		out[k] = float(out.get(k, 0.0)) + float(stats_per_level[k]) * (level - 1)
	return out
