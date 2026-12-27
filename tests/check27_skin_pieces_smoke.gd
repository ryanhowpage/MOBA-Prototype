extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerSkins.show_unfinished()
	words()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func words() -> void:
	const MATTERS := ["light","fire","ice","metal","rock","volt","air","void","glass","life","water"]
	for id in VoyagerSkins.every():
		var kit := SkinKit.of(id)
		if kit == null or kit.stuff.is_empty():
			continue
		var known: bool = kit.stuff.size() == 2 and kit.stuff[0] in MATTERS and (kit.stuff[1] == "shard" or MomentKit.mesh(kit.stuff[1]) != TossFx.shard())
		if not known:
			check(false,"D137 unknown material or piece for %s: %s" % [id,kit.stuff])
