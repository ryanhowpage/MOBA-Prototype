class_name MonsterBrains
extends RefCounted
## Per-creature jungle behavior on top of the plain Monster (entities/monster.gd).
## Monster.configure asks make(model_id) for a brain; null means the creature
## just fights and leashes like every other camp. A brain is simulation only
## (it runs on the server or offline, never on an online puppet) and has:
##   think(m, delta) -> bool   true when it handled this frame (skip the rest)
##   damaged(m, amount, source)  after the monster was hit by an enemy


## A new brain for creatures of `model_id`, or null if they have none.
static func make(model_id: String):
	match model_id:
		"scrap_scout":
			return ScrapScoutBrain.new()
	return null
