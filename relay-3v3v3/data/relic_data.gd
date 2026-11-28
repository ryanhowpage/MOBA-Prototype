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


func at(arr: PackedFloat32Array, tier: int) -> float:
	if arr.is_empty():
		return 0.0
	return arr[clampi(tier - 1, 0, arr.size() - 1)]


## The description with this tier's numbers filled in.
func text_at(tier: int) -> String:
	return description.format({
		"a": _num(at(amount, tier)), "b": _num(at(amount_b, tier)),
		"c": _num(at(duration, tier)), "cd": _num(at(cooldown, tier)),
	})


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
