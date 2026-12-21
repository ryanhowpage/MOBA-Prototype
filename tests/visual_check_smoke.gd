extends Node
## Gameplay-independent checks on the geometry and lifetime of effect nodes.

class Actor extends Node3D:
	var radius := 0.55
	var shield := 0.0
	var data: ChampionData
	var team := Game.TEAM_RED
	var alive := true


var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	Game.world = Node3D.new()
	add_child(Game.world)
	Game.presentation = true
	AbilityFx.force = true
	var rig := Node3D.new()
	Game.world.add_child(rig)
	var raider := RaiderAnim.new()
	raider._rig = rig
	raider._parts = {"arm_r": rig}
	raider._on_strike()
	var flash := Game.world.get_child(-1) as Node3D
	_check(flash != rig and flash.position.z > rig.position.z, "Raider strike is in front of the model")
	raider.free()
	print("Visual regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
