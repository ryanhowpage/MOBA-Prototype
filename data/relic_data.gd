class_name RelicData
extends Resource
## A relic won at the Relay gate (5v5). One per champion class, but any
## player may pick any relic. Before the match each player chooses 3 as their
## loadout; on a win they pick 1 of those, and later wins upgrade it (tier 1
## to 3). Files live in data/relics/; effects are in core/relics.gd, keyed by
## `id`. Every number is per tier: index 0 is tier 1.

@export var id := ""
@export var display_name := ""
## The class it belongs to (one relic per class). Bots default to their own.
@export var champion_class := ""
## One line for the pick screen; {a}, {b} and {c} are replaced with this
## tier's `amount`, `amount_b` and `duration`.
@export_multiline var description := ""
@export var color := Color(0.75, 0.6, 1.0)
## True if the relic has an active (key 8) instead of a passive effect.
@export var active := false
## Per-tier numbers (meaning depends on the relic, see core/relics.gd).
@export var amount := PackedFloat32Array([0.0, 0.0, 0.0])
@export var amount_b := PackedFloat32Array([0.0, 0.0, 0.0])
@export var duration := PackedFloat32Array([0.0, 0.0, 0.0])
## Active relics: cooldown per tier.
@export var cooldown := PackedFloat32Array([0.0, 0.0, 0.0])
## Radius for relics that reach nearby units.
@export var radius := 6.0
## Flat stats the relic gives while held: Champion stat key -> 3 numbers, one
## per tier, e.g. {"attack_damage": [8.0, 12.0, 16.0]}. Keys are the same as
## item stats (max_hp, attack_damage, ability_power, ability_haste, armor,
## energy_resist, ...).
@export var stats := {}

## Player-facing names for the stat keys relics use.
const STAT_NAMES := {
	"max_hp": "health", "attack_damage": "KIN", "ability_power": "NRG",
	"ability_haste": "Haste", "armor": "Kinetic Resist", "energy_resist": "Energy Resist",
	"move_speed": "Move Speed", "max_mana": "mana",
	"attack_speed_pct": "attack speed", "crit_chance": "crit chance", "lifesteal": "lifesteal",
	"armor_pen": "kinetic pen", "energy_pen": "energy pen", "heal_shield_power": "heal and shield power",
}
## "adaptive": NRG or KIN, whichever the holder is building (Champion
## recalculate_stats). The number is the NRG amount; as KIN it gives
## ADAPTIVE_KIN of it (KIN is worth more per point).
const ADAPTIVE := "adaptive"
const ADAPTIVE_KIN := 0.6
## Stats stored as fractions (0.1) and shown as percents (+10%).
const PERCENT_STATS := ["attack_speed_pct", "crit_chance", "lifesteal", "armor_pen", "energy_pen", "heal_shield_power"]


func at(arr: PackedFloat32Array, tier: int) -> float:
	if arr.is_empty():
		return 0.0
	return arr[clampi(tier - 1, 0, arr.size() - 1)]


## The stats this relic gives at `tier` (stat key -> amount).
func stats_at(tier: int) -> Dictionary:
	var out := {}
	for k in stats:
		var arr: Array = Array(stats[k])
		if not arr.is_empty():
			out[k] = float(arr[clampi(tier - 1, 0, arr.size() - 1)])
	return out


## "+8 KIN, +5 NRG" for `tier`; "" without stats.
func stats_text(tier: int) -> String:
	var parts := PackedStringArray()
	var st := stats_at(tier)
	for k in st:
		if k == ADAPTIVE:
			parts.append("+%s NRG or +%s KIN (whichever you're building)" % [_num(st[k]), _num(roundf(st[k] * ADAPTIVE_KIN))])
			continue
		var pct: bool = k in PERCENT_STATS
		parts.append("+%s%s %s" % [_num(st[k] * 100.0 if pct else st[k]), "%" if pct else "", STAT_NAMES.get(k, String(k).capitalize())])
	return ", ".join(parts)


## The stats line, then the description with this tier's numbers filled in.
func text_at(tier: int) -> String:
	var st := stats_text(tier)
	return (st + ". " if st != "" else "") + effect_text_at(tier)


## Only the effect description with this tier's numbers filled in.
func effect_text_at(tier: int) -> String:
	return description.format({
		"a": _num(at(amount, tier)), "b": _num(at(amount_b, tier)),
		"c": _num(at(duration, tier)), "cd": _num(at(cooldown, tier)),
	})


static func _num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return ("%.2f" % v).rstrip("0").rstrip(".")
