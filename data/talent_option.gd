class_name TalentOption
extends Resource
## One side of a talent choice. Champion talents change how abilities work
## (`ability_mods`); the default tree in data/leveling.tres uses plain stat
## bonuses (`stats`). An option can do both.

@export var display_name := "Talent"
## What it does, for the talent picker, tooltips and the champion browser.
@export_multiline var description := ""
## Item stat name -> bonus (attack_damage, ability_power, max_hp, armor, ...).
@export var stats: Dictionary = {}
## Ability key -> {AbilityData field -> change}, applied on top of the
## ability's rank (AbilityData.at_rank). Numbers add, so {"Q": {"slow_pct":
## 0.3, "slow_duration": 1.5}} makes Q slow and {"E": {"charges": 1}} gives
## E a second charge; a bool sets the field ({"W": {"pierce": true}}). See
## the "Talent effects" group in abilities/ability_data.gd for fields made
## for talents (charges, drain, burn, wounds, refunds, buffs, cleanse).
@export var ability_mods: Dictionary = {}
## PassiveData field -> change, for the champion's passive (numbers add):
## {"sample_interval": -8.0} makes field samples come 8 s sooner.
@export var passive_mods: Dictionary = {}
## Added to the champion's pet (PetData field -> amount), like "hp_mult": 0.2.
@export var pet_mods: Dictionary = {}
## How much bots like this option over the other one in its tier (higher wins;
## a tie is a coin flip). 0 = let the bot judge from the stats.
@export var bot_weight := 0.0
## Older single-field form: raise one field of one ability, e.g. key "R",
## field "stun_duration", amount 0.5. Still read; prefer ability_mods.
@export var ability_key := ""
@export var ability_field := ""
@export var ability_amount := 0.0


## Keys of the abilities this option changes.
func ability_keys() -> Array:
	var out := []
	for k in ability_mods:
		out.append(String(k))
	if ability_key != "" and not out.has(ability_key):
		out.append(ability_key)
	return out


## Adds this option's changes to ability `key` into `mods` (field -> change).
func add_mods_for(key: String, mods: Dictionary) -> void:
	var m: Dictionary = ability_mods.get(key, {})
	for f in m:
		var v = m[f]
		# Flags and lists (such as takedown_resets) replace; numbers add up.
		if typeof(v) in [TYPE_BOOL, TYPE_STRING, TYPE_PACKED_STRING_ARRAY]:
			mods[f] = v
		else:
			mods[f] = float(mods.get(f, 0.0)) + float(v)
	if ability_key == key and ability_field != "":
		mods[ability_field] = float(mods.get(ability_field, 0.0)) + ability_amount


## The text shown for it: the description, or the name for stat talents.
func text() -> String:
	return description if description != "" else display_name
