class_name ItemData
extends Resource
## One item. Every number lives in the .tres files under data/items/, so items
## can be rebalanced without code changes. Stat fields add to the champion's
## stats through Champion.recalculate_stats(); `effect` names a passive that
## Inventory runs, tuned by `effect_params`.
##
## Effects:
##   utility_quest: earns gold from hitting enemy champions and from enemy
##                  minions that die near you without your last hit; at
##                  `gold_to_upgrade` it pays `completion_gold` and turns into
##                  `upgrades_to` in the ward slot. While held it also pays
##                  `passive_gold` every `passive_gold_interval` seconds (on top
##                  of base passive income; not counted toward the quest).
##                  Params: gold_per_champion_hit, hit_cooldown, gold_per_minion,
##                  radius, gold_to_upgrade, passive_gold, passive_gold_interval,
##                  completion_gold.
##   wounds:        your damage to enemy champions cuts their healing.
##                  Params: heal_reduction (0-1), duration.
##   razorwire:     an enemy Voyager whose basic attack hits you takes
##                  `thorns` + `thorns_bonus_armor_ratio` x your bonus armor
##                  as kinetic damage and is wounded (heal_reduction for
##                  duration). Stunning an enemy Voyager wounds them
##                  stun_heal_reduction for stun_duration.
##   last_stand:    dropping below a health share grants a shield.
##                  Params: hp_threshold (0-1), shield, shield_per_level,
##                  duration, cooldown.
##   ward:          ward-slot item that places wards (key 7). Charges refill
##                  over time. Params: charges, start_charges, recharge_time,
##                  duration, sight_radius, reveal_radius (how close an enemy
##                  must be to see it), place_range, max_active (oldest is
##                  removed past this), hits_to_kill, kill_gold. Optional:
##                  trickle_gold, trickle_radius: gold when an enemy minion
##                  dies that near you without your last hit (no quest item held).
##                  passive_gold, passive_gold_interval: income while held,
##                  like the utility quest item's (no quest item held).
##   roaming:       bonus move speed after a while without dealing or taking
##                  damage, lost as soon as you fight.
##                  Params: out_of_combat_delay, bonus_move_speed.
##   restore:       a consumable (tier "consumable"). Using it (the number
##                  key of its item slot) spends one from the stack and restores
##                  health and/or mana over time. Params: hp, mana (totals
##                  restored), duration, cooldown (seconds before another of
##                  the same item can be used).
##   energy_shred:  your energy damage to an enemy champion lowers their
##                  energy resist (does not stack; a new hit refreshes it).
##                  Params: amount, duration.
##   energy_burst:  your first energy hit on an enemy champion every
##                  `cooldown` seconds deals extra energy damage.
##                  Params: damage, ap_ratio, cooldown.
##   frost_slow:    your kinetic damage to an enemy champion slows them, at
##                  most once every `cooldown` seconds.
##                  Params: slow_pct (0-1), duration, cooldown.
##   starless:      Nebula-Touched items (unique_group "starless", one per
##                  Voyager). After `shroud_time` seconds unseen by every enemy
##                  team, your next hit on an enemy Voyager while still unseen
##                  or within `window` seconds of being seen again is a
##                  Starless hit (at most once every `cooldown` seconds). It
##                  caps the target's sight at `sight_cap_radius` m for
##                  `sight_cap_duration` s, then does what `starless` names:
##                    "bonus_damage": bonus_pct of the hit again, same type.
##                    "brand": marks the target for brand_duration s; your
##                      hits on it deal brand_max_hp_ratio of its max health
##                      (at most every brand_interval s).
##                    "shred": shred_stacks armor shred stacks of
##                      shred_pct_per each (up to shred_max_stacks) for
##                      shred_duration s.
##                    "ground": grounds enemies within ground_radius m of the
##                      target for ground_duration s and shields you for
##                      shield + shield_per_level * level for shield_duration s.
##                    "isolated": bonus_pct of the hit again if the target has
##                      no allied Voyager within isolated_radius m.
##   stacking_resist: each hit you take from an enemy champion adds a stack
##                  of armor and energy resist; all stacks fall off together
##                  `duration` seconds after the last hit.
##                  Params: armor_per_stack, energy_resist_per_stack,
##                  max_stacks, duration.
##   null_ward:     a consumable (tier "consumable") that plants a Null Buoy
##                  (entities/null_buoy.gd) at the cursor when its item key is
##                  pressed: a visible counter-ward with true sight that
##                  blinds enemy wards it sees and stands until destroyed.
##                  Params: sight_radius, place_range, max_active (oldest is
##                  removed past this), hits_to_kill, kill_gold, kill_reveal.
##   none:          no passive.
##
## Actives: an item with `active` set has a button (Z for the first active
## item held, X for the second). Pressing it runs that AbilityData through
## AbilityRunner, like a champion ability, with no mana cost and a fixed
## cooldown (ability haste does not shorten it). The cooldown starts ready
## when the item is bought. ShopRules.max_active_items caps how many a
## champion can hold.
##
## Consumables: tier "consumable" items take one item slot as a stack
## (Inventory.counts) of up to `max_stack`. They give no stats while held and
## are never part of item builds.

## Stat fields summed by Inventory.stat_totals(), in display order.
const STAT_FIELDS := [
	"attack_damage", "attack_speed_pct", "armor_pen", "flat_armor_pen", "lifesteal",
	"ability_power", "energy_pen", "flat_energy_pen", "ability_haste", "max_hp", "armor",
	"energy_resist", "max_mana",
	"hp_regen", "mana_regen", "move_speed", "heal_shield_power",
	"crit_chance", "crit_damage", "spell_crit_chance", "spell_crit_damage",
	"tenacity",
]
const TIERS := ["consumable", "starter", "component", "advanced", "completed"]

@export var id := ""
@export var display_name := "Item"
@export_enum("consumable", "starter", "component", "advanced", "completed") var tier: String = "component"
## Total price. Buying with owned components charges only the difference.
@export var cost := 0
## Ids of the items this one is built from. Repeat an id to need two.
@export var recipe: Array = []
## What the item is for, in five words or fewer.
@export var identity := ""
## Square picture shown in the shop and the item bar (art/items/<id>.png).
## Without one the UI falls back to the item's name.
@export var icon: Texture2D
## Longer text for the shop panel, mainly to explain the effect.
@export_multiline var description := ""
## A champion can hold only one copy.
@export var unique := false
## A champion can hold only one item from each non-empty group (for example
## "boots"). Upgrading an item into another of the same group is allowed.
@export var unique_group := ""
## Goes in the ward slot instead of one of the six item slots.
@export var ward_slot := false
## False for items you can only get another way (quest rewards).
@export var purchasable := true
## Consumables only: how many one champion can carry.
@export var max_stack := 1

@export_group("Stats")
@export var attack_damage := 0.0
## Bonus attack speed as a share of base: 0.12 means +12%.
@export var attack_speed_pct := 0.0
## Share of the target's armor ignored: 0.3 means 30%.
@export var armor_pen := 0.0
## Points of the target's armor ignored, after armor_pen (kinetic damage).
@export var flat_armor_pen := 0.0
## Share of auto-attack damage healed: 0.05 means 5%.
@export var lifesteal := 0.0
@export var ability_power := 0.0
## Share of the target's energy resist ignored: 0.25 means 25%.
@export var energy_pen := 0.0
## Points of the target's energy resist ignored, after energy_pen.
@export var flat_energy_pen := 0.0
@export var ability_haste := 0.0
@export var max_hp := 0.0
## Reduces kinetic damage taken.
@export var armor := 0.0
## Reduces energy damage taken.
@export var energy_resist := 0.0
@export var max_mana := 0.0
## Per second.
@export var hp_regen := 0.0
## Per second.
@export var mana_regen := 0.0
## Flat, in meters per second.
@export var move_speed := 0.0
## Heals and shields you give other champions are this much stronger:
## 0.08 means 8%. Does nothing for heals and shields on yourself.
@export var heal_shield_power := 0.0
## Basic attack crit chance: 0.12 means +12% (core/crits.gd).
@export var crit_chance := 0.0
## Added to the attack crit multiplier: 0.35 turns 150% into 185%.
@export var crit_damage := 0.0
## Tenacity: shortens stuns, slows and silences on you. 0.15 means they
## last 15% less. Knockbacks and pulls are not shortened. Capped by
## Champion.MAX_TENACITY.
@export var tenacity := 0.0
## Ability crit chance: 0.1 means +10%.
@export var spell_crit_chance := 0.0
## Added to the spell crit multiplier: 0.3 turns 130% into 160%.
@export var spell_crit_damage := 0.0

@export_group("Effect")
@export_enum("none", "utility_quest", "wounds", "last_stand", "roaming", "ward", "restore", "energy_shred", "energy_burst", "frost_slow", "stacking_resist", "null_ward", "starless", "razorwire") var effect: String = "none"
@export var effect_params: Dictionary = {}
## Item id this one turns into when its quest completes.
@export var upgrades_to := ""
## The item's active, or null for a passive-only item. Its `cooldown` is
## fixed; `mana_cost` is ignored. See "Actives" above.
@export var active: AbilityData = null


func is_consumable() -> bool:
	return tier == "consumable"


## Consumables: what using one does, for example "Restores 120 health over 10 s".
func restore_text() -> String:
	if effect == "null_ward":
		return "Plants a visible Null Buoy: true sight in %s m, blinds enemy wards" % _num(param("sight_radius", 8.0))
	if effect != "restore":
		return ""
	var parts := PackedStringArray()
	if param("hp", 0.0) > 0.0:
		parts.append("%d health" % roundi(param("hp", 0.0)))
	if param("mana", 0.0) > 0.0:
		parts.append("%d mana" % roundi(param("mana", 0.0)))
	return "Restores %s over %s s (%s s cooldown)" % [" and ".join(parts),
			_num(param("duration", 10.0)), _num(param("cooldown", 10.0))]


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func stat(field: String) -> float:
	return float(get(field))


func param(key: String, fallback: float) -> float:
	return float(effect_params.get(key, fallback))


func param_str(key: String, fallback := "") -> String:
	return str(effect_params.get(key, fallback))


## Stats as short readable text, for example "+15 KIN, +50% attack speed".
func stat_text() -> String:
	var parts := PackedStringArray()
	for f in STAT_FIELDS:
		var v := stat(f)
		if v == 0.0:
			continue
		match f:
			"attack_damage": parts.append("+%d KIN" % int(v))
			"attack_speed_pct": parts.append("+%d%% attack speed" % roundi(v * 100.0))
			"armor_pen": parts.append("%d%% kinetic pen" % roundi(v * 100.0))
			"flat_armor_pen": parts.append("+%d kinetic pen" % int(v))
			"lifesteal": parts.append("+%d%% lifesteal" % roundi(v * 100.0))
			"ability_power": parts.append("+%d NRG" % int(v))
			"energy_pen": parts.append("%d%% energy pen" % roundi(v * 100.0))
			"flat_energy_pen": parts.append("+%d energy pen" % int(v))
			"ability_haste": parts.append("+%d ability haste" % int(v))
			"max_hp": parts.append("+%d health" % int(v))
			"armor": parts.append("+%d Kinetic Resist" % int(v))
			"energy_resist": parts.append("+%d Energy Resist" % int(v))
			"max_mana": parts.append("+%d mana" % int(v))
			"hp_regen": parts.append("+%.1f health/s" % v)
			"mana_regen": parts.append("+%.1f mana/s" % v)
			"move_speed": parts.append("+%.2f move speed" % v)
			"heal_shield_power": parts.append("+%d%% heal and shield power" % roundi(v * 100.0))
			"crit_chance": parts.append("+%d%% crit chance" % roundi(v * 100.0))
			"crit_damage": parts.append("+%d%% crit damage" % roundi(v * 100.0))
			"spell_crit_chance": parts.append("+%d%% spell crit chance" % roundi(v * 100.0))
			"spell_crit_damage": parts.append("+%d%% spell crit damage" % roundi(v * 100.0))
			"tenacity": parts.append("+%d%% tenacity" % roundi(v * 100.0))
	return ", ".join(parts)
