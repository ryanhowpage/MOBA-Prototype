class_name MonsterBrains
extends RefCounted
## Per-creature behavior for jungle monsters, picked by model id. A brain is
## any object with `think(m, delta) -> bool` (return true to skip the
## default fight-or-go-home logic this frame) and
## `damaged(m, amount, source)`. think runs every frame, walking home
## included (check m.is_resetting()). Monsters without one (the old camps) just
## use Monster's default. Simulation only: brains run on the server or an
## offline game, never on a puppet.
##
## Add one line per creature here; keep the brain in its own file.


## A fresh brain for model `id`, or null for the default behavior.
static func make(id: String):
	match id:
		"raider":
			return RaiderBrain.new()
	return null
