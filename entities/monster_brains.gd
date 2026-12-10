class_name MonsterBrains
extends RefCounted
## Per-creature jungle behavior on top of the plain Monster (entities/monster.gd).
## Monster.configure asks make(model_id) for a brain; null means the creature
## just fights and leashes like every other camp. A brain is simulation only
## (it runs on the server or offline, never on an online puppet) and has:
##   think(m, delta) -> bool   runs first in Monster._think every frame,
##                             walking home included (check m.is_resetting());
##                             true when it handled this frame (skip the rest)
##   damaged(m, amount, source)  after the monster was hit by an enemy
## Add one line per creature here; keep the brain in its own file.


## A new brain for creatures of `model_id`, or null if they have none.
static func make(model_id: String):
	match model_id:
		"prism_koi":
			return PrismKoiBrain.new()
		"scrap_scout":
			return ScrapScoutBrain.new()
		"raider":
			return RaiderBrain.new()
	return null
