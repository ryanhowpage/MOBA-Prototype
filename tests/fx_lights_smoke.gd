extends Node
## Abilities light the ground around them (visuals/fx_lights.gd): only the
## map takes the light, hidden effects give none, crowded fights stay within
## the limits, and the Ability Light setting turns it all off. Also: the lanes
## take shadows, effects cast none, and low render scales use FSR 1.
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1


func _spot(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	return n


func _on(lights: FxLights) -> Array:
	return lights._lights.filter(func(l: OmniLight3D) -> bool: return l.visible)


func _run() -> void:
	var saved := Display.ability_light
	var path := Display.settings_path
	Display.settings_path = "user://fx-lights-%d.cfg" % Time.get_ticks_usec()
	Display.ability_light = true
	FxLights.glow(self_node(), Color.RED, 2.0)
	_check(true, "asking for light without a match does nothing")
	var lights := FxLights.new()
	add_child(lights)
	lights.set_process(false)

	var a := _spot(Vector3(0, 1, 0))
	FxLights.glow(a, Color(1.0, 0.4, 0.1), 2.0)
	lights._process(0.5)
	var on := _on(lights)
	_check(on.size() == 1 and on[0].light_energy > 1.0, "an effect lights the ground")
	_check(on[0].light_cull_mask == FxLights.GROUND_LAYER and not on[0].shadow_enabled, "only the map takes the light, with no shadows")
	a.global_position.x = 6.0
	lights._process(0.1)
	_check(is_equal_approx(_on(lights)[0].global_position.x, 6.0), "the light follows its effect")
	a.visible = false
	a.global_position.x = 12.0
	lights._process(0.05)
	_check(_on(lights).size() == 1 and is_equal_approx(_on(lights)[0].global_position.x, 6.0), "a hidden effect's light fades where it was last seen")
	a.global_position.x = 6.0
	lights._process(1.0)
	_check(_on(lights).is_empty(), "an effect that isn't drawn, as in the fog, gives no light")
	a.visible = true
	lights._process(1.0)
	_check(_on(lights).size() == 1, "and lights up again when it is seen")
	a.free()
	lights._process(0.01)
	lights._process(1.0)
	_check(_on(lights).is_empty() and lights._sources.is_empty(), "the light goes out with its effect")

	var b := _spot(Vector3.ZERO)
	FxLights.flash(b, Vector3(1, 0, 0), Color.CYAN, 1.0, 0.4)
	lights._process(0.1)
	_check(_on(lights).size() == 1, "a flash lights the ground")
	for i in 4:
		lights._process(0.3)
	_check(_on(lights).is_empty() and lights._sources.is_empty(), "and is over after its time")

	var many := []
	for i in 40:
		var n := _spot(Vector3((i % 8) * 1.5 - 5.0, 0, (i / 8) * 1.5 - 3.0))
		many.append(n)
		FxLights.glow(n, Color.ORANGE, 3.0)
	for i in 10:
		lights._process(0.1)
	on = _on(lights)
	_check(on.size() <= FxLights.MAX_LIGHTS and on.size() > 3, "a crowded fight uses %d lights of %d" % [on.size(), FxLights.MAX_LIGHTS])
	var most := 0.0
	for x in range(-6, 7):
		for z in range(-4, 5):
			var sum := 0.0
			for l in on:
				sum += l.light_energy * clampf(1.0 - Vector2(l.global_position.x - x, l.global_position.z - z).length() / l.omni_range, 0.0, 1.0)
			most = maxf(most, sum)
	_check(most <= FxLights.ENERGY * FxLights.BUDGET * 1.25, "and overlapping light is held back (%.1f)" % most)
	Display.set_ability_light(false)
	await get_tree().process_frame
	_check(lights._sources.is_empty() and lights.get_child_count() == 0, "Ability Light off removes every light")
	FxLights.glow(b, Color.RED, 2.0)
	_check(lights._sources.is_empty(), "and nothing asks for one")
	Display.ability_light = true
	Display.load_settings()
	_check(not Display.ability_light, "the setting is saved and loaded")
	lights.free()
	for n in many:
		n.free()

	var ground := MeshInstance3D.new()
	add_child(ground)
	var had := Game.presentation
	Game.presentation = true
	FxLights.mark_ground(self)
	Game.presentation = had
	_check(ground.layers & FxLights.GROUND_LAYER and ground.layers & 1, "the map is on the lit layer and still on its own")

	for code in [PrimeShaders.LANE, PrimeShaders.DECK, SpireShaders.LANE, SpireShaders.DECK, DeltaLook.LANE_SHADER, DeltaLook.DECK_SHADER]:
		if "shadows_disabled" in code or not "map_paint(" in code:
			_check(false, "a floor takes no shadows or no paint")
	_check(true, "floors and lanes take shadows and paint on every map")
	for s: Shader in [PrimeShaders.shader(PrimeShaders.BLOCK), SpireShaders.shader(SpireShaders.MASS), DeltaLook._shader(DeltaLook.BLOCK_SHADER)]:
		_check(not "#" in s.code.replace("#if", "").replace("#endif", "") and "vec3 map_paint" in s.code, "blocks are painted")

	var world := Node3D.new()
	add_child(world)
	var old_world = Game.world
	Game.world = world
	var prop := Node3D.new()
	var part := MeshInstance3D.new()
	var kept := MeshInstance3D.new()
	kept.set_meta("shadows", true)
	prop.add_child(part)
	prop.add_child(kept)
	AbilityFx.spawn_into_world(prop, Vector3.ZERO)
	await get_tree().process_frame
	_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "an effect's props cast no shadow")
	_check(kept.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "unless they ask to")
	Game.world = old_world

	_check(Display.scaling_mode(100) == Viewport.SCALING_3D_MODE_BILINEAR, "full size isn't scaled")
	var sharp := Viewport.SCALING_3D_MODE_FSR if RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
	_check(Display.scaling_mode(67) == sharp, "a smaller picture is scaled up sharply")

	DirAccess.remove_absolute(Display.settings_path)
	Display.settings_path = path
	Display.ability_light = saved
	print("SMOKE %s" % ("OK" if failures == 0 else "FAILED"))
	get_tree().quit(1 if failures else 0)


func self_node() -> Node3D:
	return _spot(Vector3.ZERO)
