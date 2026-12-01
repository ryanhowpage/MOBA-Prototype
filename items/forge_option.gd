class_name ForgeOption
extends Resource
## One stat a Forge Core can offer (see ForgeRules). Picking it adds `stats`
## once, or `stats` x ForgeRules.overcharge_mult when the offer rolled
## Overcharged.

## Stable name sent over the network and kept in Champion.forge_picks.
@export var id := "kinetic"
## Short name shown on the offer ("Kinetic", "Hull").
@export var display_name := "Kinetic"
## Item stat name (ItemData.STAT_FIELDS) -> flat bonus per pick.
@export var stats: Dictionary = {}
## Bot weight by kit: [spell caster, attacker, frontline]. Bots take the
## offer with the higher weight for their kit.
@export var bot_weights: Array = [1.0, 1.0, 1.0]


## "+9 KIN" style text for one pick, times `mult`.
func stat_text(mult := 1.0) -> String:
	var it := ItemData.new()
	for k in stats:
		it.set(k, float(stats[k]) * mult)
	return it.stat_text().replace("\n", ", ")
