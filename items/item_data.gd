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
##                  `gold_to_upgrade` it turns into `upgrades_to` in the ward slot.
##                  Params: gold_per_champion_hit, hit_cooldown, gold_per_minion,
##                  radius, gold_to_upgrade.
##   wounds:        your damage to enemy champions cuts their healing.
##                  Params: heal_reduction (0-1), duration.
##   last_stand:    dropping below a health share grants a shield.
##                  Params: hp_threshold (0-1), shield, shield_per_level,
##                  duration, cooldown.
##   ward:          ward-slot item that places wards (key 4). Charges refill
##                  over time. Params: charges, start_charges, recharge_time,
##                  duration, sight_radius, reveal_radius (how close an enemy
##                  must be to see it), place_range, max_active (oldest is
##                  removed past this), hits_to_kill, kill_gold. Optional:
##                  trickle_gold, trickle_radius: gold when an enemy minion
##                  dies that near you without your last hit (no quest item held).
##   roaming:       bonus move speed after a while without dealing or taking
##                  damage, lost as soon as you fight.
##                  Params: out_of_combat_delay, bonus_move_speed.
##   none:          no passive.
##
## Actives: an item with `active` set has a button (Z for the first active
## item held, X for the second). Pressing it runs that AbilityData through
## AbilityRunner, like a champion ability, with no mana cost and a fixed
## cooldown (ability haste does not shorten it). The cooldown starts ready
## when the item is bought. ShopRules.max_active_items caps how many a
## champion can hold.

## Stat fields summed by Inventory.stat_totals(), in display order.
const STAT_FIELDS := [
	"attack_damage", "attack_speed_pct", "armor_pen", "lifesteal",
	"ability_power", "energy_pen", "ability_haste", "max_hp", "armor",
	"energy_resist", "max_mana",
	"hp_regen", "mana_regen", "move_speed", "heal_shield_power",
]
const TIERS := ["starter", "component", "completed"]

@export var id := ""
@export var display_name := "Item"
@export_enum("starter", "component", "completed") var tier: String = "component"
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

@export_group("Stats")
@export var attack_damage := 0.0
## Bonus attack speed as a share of base: 0.12 means +12%.
@export var attack_speed_pct := 0.0
## Share of the target's armor ignored: 0.3 means 30%.
@export var armor_pen := 0.0
## Share of auto-attack damage healed: 0.05 means 5%.
@export var lifesteal := 0.0
@export var ability_power := 0.0
## Share of the target's energy resist ignored: 0.25 means 25%.
@export var energy_pen := 0.0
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

@export_group("Effect")
@export_enum("none", "utility_quest", "wounds", "last_stand", "roaming", "ward") var effect: String = "none"
@export var effect_params: Dictionary = {}
## Item id this one turns into when its quest completes.
@export var upgrades_to := ""
## The item's active, or null for a passive-only item. Its `cooldown` is
## fixed; `mana_cost` is ignored. See "Actives" above.
@export var active: AbilityData = null


func stat(field: String) -> float:
	return float(get(field))


func param(key: String, fallback: float) -> float:
	return float(effect_params.get(key, fallback))


## Stats as short readable text, for example "+15 AD, +50% attack speed".
func stat_text() -> String:
	var parts := PackedStringArray()
	for f in STAT_FIELDS:
		var v := stat(f)
		if v == 0.0:
			continue
		match f:
			"attack_damage": parts.append("+%d AD" % int(v))
			"attack_speed_pct": parts.append("+%d%% attack speed" % roundi(v * 100.0))
			"armor_pen": parts.append("%d%% armor pen" % roundi(v * 100.0))
			"lifesteal": parts.append("+%d%% lifesteal" % roundi(v * 100.0))
			"ability_power": parts.append("+%d AP" % int(v))
			"energy_pen": parts.append("%d%% energy pen" % roundi(v * 100.0))
			"ability_haste": parts.append("+%d ability haste" % int(v))
			"max_hp": parts.append("+%d health" % int(v))
			"armor": parts.append("+%d armor" % int(v))
			"energy_resist": parts.append("+%d energy resist" % int(v))
			"max_mana": parts.append("+%d mana" % int(v))
			"hp_regen": parts.append("+%.1f health/s" % v)
			"mana_regen": parts.append("+%.1f mana/s" % v)
			"move_speed": parts.append("+%.2f move speed" % v)
			"heal_shield_power": parts.append("+%d%% heal and shield power" % roundi(v * 100.0))
	return ", ".join(parts)
