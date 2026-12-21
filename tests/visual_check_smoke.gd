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
	FxDirector.play({"e": "calldown_pod_end", "x": 0.0, "z": 0.0})
	for move in ["hauler_slam", "gust", "dive"]:
		NpcMoveFx.impact({"mv": move, "x": 0.0, "z": 0.0})
	await get_tree().create_timer(1.5).timeout
	var rings := 0
	for mesh in Game.world.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is ShaderMaterial and mesh.material_override.shader == AbilityFx.RING_SHADER:
			rings += 1
	_check(rings == 0, "Pod and monster impact rings expire")
	var geyser := Actor.new()
	geyser.data = load("res://data/geyser.tres")
	Game.world.add_child(geyser)
	geyser.shield = 100.0
	GeyserFx.steam_mantle(geyser, FxCatalog.recipe("geyser:W"), 3.0)
	var scald: MeshInstance3D
	for mesh in geyser.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is ShaderMaterial and mesh.material_override.shader == AbilityFx.RING_SHADER and is_equal_approx(mesh.scale.x, 2.0):
			scald = mesh
	_check(is_instance_valid(scald), "Steam Mantle has a scald ring")
	geyser.shield = 0.0
	await get_tree().create_timer(0.25).timeout
	_check(not is_instance_valid(scald) or not scald.visible, "breaking Steam Mantle removes the scald ring")
	geyser.free()
	print("Visual regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
