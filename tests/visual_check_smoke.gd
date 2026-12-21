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
	var chorus := Actor.new()
	chorus.data = load("res://data/chorus.tres")
	Game.world.add_child(chorus)
	var status := StatusFx.new()
	status.unit = chorus
	chorus.add_child(status)
	for id in ["dissonant", "broadcasting", "flaring", "drop_marked"]:
		var effect := status._build(id)
		var ground := effect.get_child(0) as CPUParticles3D
		var diameter: float = {"dissonant": 14.0, "broadcasting": 20.0, "flaring": 5.0, "drop_marked": 3.2}[id]
		_check(ground != null and ground.mesh.orientation == PlaneMesh.FACE_Y and is_equal_approx(ground.mesh.size.x, diameter), id + " warning spans its reach")
		effect.free()
	chorus.free()
	var caster := Actor.new()
	Game.world.add_child(caster)
	for spec in [["klaxon", "R", 5.0], ["drydock", "R", 5.0], ["roche", "R", 7.0],
			["ballast", "W", 3.0], ["breach", "E", 0.0], ["spall", "E", 0.0]]:
		caster.data = load("res://data/%s.tres" % spec[0])
		var a: AbilityData
		for ab in caster.data.abilities:
			if ab.key == spec[1]:
				a = ab
		_check(not CastAim.aims(a, a.cast_range), a.kind + " casts immediately")
		var preview := AbilityRangePreview.new()
		preview.setup(caster, a)
		caster.add_child(preview)
		var shapes := preview.find_children("*", "MeshInstance3D", true, false)
		if spec[2] == 0.0:
			_check(shapes.is_empty(), a.kind + " has no false range circle")
		else:
			_check(shapes.size() == 1 and is_equal_approx(shapes[0].material_override.get_shader_parameter("size").x, spec[2]), a.kind + " shows its radius")
		preview.free()
	var uplink: AbilityData = load("res://data/chorus.tres").abilities[0]
	_check(CastAim.aims(uplink, uplink.cast_range), "targeted haste still aims")
	caster.free()
	print("Visual regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
