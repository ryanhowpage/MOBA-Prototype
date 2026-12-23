extends Node
## Gameplay-independent checks on the geometry and lifetime of effect nodes.

const Held := preload("res://tests/held.gd")

class Actor extends Node3D:
	var radius := 0.55
	var shield := 0.0
	var data: ChampionData
	var team := Game.TEAM_RED
	var alive := true


class Fog extends RefCounted:
	var seen := false

	func point_seen(_team, _point) -> bool:
		return seen

	func is_visible_to(_team, _unit) -> bool:
		return seen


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
	GeyserFx.steam_mantle(geyser, 3.0)
	var scald: MeshInstance3D
	for mesh in geyser.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is ShaderMaterial and mesh.material_override.shader == AbilityFx.RING_SHADER and is_equal_approx(mesh.scale.x, 2.0):
			scald = mesh
	_check(is_instance_valid(scald), "Steam Mantle has a scald ring")
	geyser.shield = 0.0
	await get_tree().create_timer(0.25).timeout
	_check(not is_instance_valid(scald) or not scald.visible, "breaking Steam Mantle removes the scald ring")
	geyser.free()
	var oort := Actor.new()
	oort.data = load("res://data/oort.tres")
	Game.world.add_child(oort)
	var belt := OrbitBelt.new()
	belt.owner_unit = oort
	belt.host = oort
	belt.visual_only = true
	oort.add_child(belt)
	belt._set_alive(2)
	belt.grow(8, 5.0, 3.0)
	_check(belt._edge != null and not belt._edge.find_children("Veil", "", true, false).is_empty(), "Heliopause on the belt's first frame draws its edge")
	oort.free()
	await get_tree().process_frame
	var chorus := Actor.new()
	chorus.data = load("res://data/chorus.tres")
	Game.world.add_child(chorus)
	var status := StatusFx.new()
	status.unit = chorus
	chorus.add_child(status)
	for id in ["dissonant", "broadcasting", "flaring", "drop_marked"]:
		var effect := status._build(id)
		# A thin line lying flat, its middle as far out as the status reaches.
		var ground := effect.get_node_or_null("ReachRing")
		var line := (ground.get_child(0) as MeshInstance3D).get_aabb() if ground != null else AABB()
		var diameter: float = {"dissonant": 14.0, "broadcasting": 20.0, "flaring": 5.0, "drop_marked": 3.2}[id]
		_check(ground != null and is_zero_approx(line.size.y) and absf(line.size.x - 0.26 - diameter) < 0.02 \
				and absf(line.size.z - 0.26 - diameter) < 0.02 and is_equal_approx(effect.scale.x, 1.0), id + " warning spans its reach")
		effect.free()
	chorus.free()
	var caster := Actor.new()
	Game.world.add_child(caster)
	for spec in [["klaxon", "R", 5.0], ["drydock", "R", 5.0], ["roche", "R", 7.0],
			["ballast", "W", 3.0], ["breach", "E", 0.0], ["spall", "E", 0.0]]:
		if Held.out(spec[0]):
			continue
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
	var enemy := Actor.new()
	Game.world.add_child(enemy)
	Game.spectating = true
	Game.spectate_team = Game.TEAM_BLUE
	var fog := Fog.new()
	Game.vision = fog
	var cast := {"e": "cast", "unit": enemy, "st": "flashpoint:Q", "ak": "area", "x": 0.0, "z": 0.0}
	var count := Game.world.get_child_count()
	FxDirector.play(cast, true)
	_check(Game.world.get_child_count() == count, "a hidden enemy produces no cast flash")
	_check(not FxDirector._event_seen({"e": "hit", "unit": enemy, "x": 0.0, "z": 0.0}), "camp hits respect fog")
	var ally := Actor.new()
	ally.team = Game.TEAM_BLUE
	Game.world.add_child(ally)
	_check(FxDirector._event_seen({"e": "passive", "st": "passive:sharkbite", "pe": "mark", "unit": enemy, "tgt": ally}), "the victim sees the mark")
	_check(FxDirector._event_seen({"e": "shelter_end", "sid": 5, "unit": enemy, "x": 0.0, "z": 0.0}), "a dome on screen still ends in fog")
	_check(FxDirector._event_seen({"e": "teleport_cancel", "tk": "orbit", "unit": enemy, "x": 0.0, "z": 0.0}), "a canceled landing marker still clears in fog")
	var sent := ClientVision.new()
	Game.vision = sent
	Game.spectating = false
	_check(FxDirector._event_seen({"e": "calldown_pod_fall", "x": 500.0, "z": 500.0}), "an online player draws what the server sent")
	Game.spectating = true
	Game.vision = fog
	sent.free()
	ally.free()
	var area := AreaEffect.new()
	area.ability = AbilityData.new()
	area.team = Game.TEAM_RED
	area.fx_style = "flashpoint:Q"
	Game.world.add_child(area)
	area.set_process(false)
	var before := Game.world.get_child_count()
	AbilityFx.area_land(area)
	_check(Game.world.get_child_count() == before, "an unseen landing produces no burst")
	area.show_all = true
	AbilityFx.area_land(area)
	_check(Game.world.get_child_count() > before, "public landings still appear")
	var field := FieldEffect.new()
	field.ability = AbilityData.new()
	field.ability.duration = 8.0
	field.team = Game.TEAM_RED
	field.fx_style = "rime:W"
	Game.world.add_child(field)
	field.set_process(false)
	var shot := Skillshot.new()
	shot.team = Game.TEAM_RED
	shot.ability = AbilityData.new()
	shot.fx_style = "rime:Q"
	shot.visual_only = true
	Game.world.add_child(shot)
	shot.set_process(false)
	for seen in [false, true, false]:
		fog.seen = seen
		await get_tree().process_frame
		await get_tree().process_frame
		_check(field.get_child(0).is_visible_in_tree() == seen, "field follows team fog: %s" % seen)
		_check(shot.get_node("FxHead").is_visible_in_tree() == seen, "shot follows team fog: %s" % seen)
	Game.vision = null
	Game.spectating = false
	Game.spectate_team = -1
	shot.free()
	field.free()
	area.free()
	enemy.free()
	print("Visual regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
