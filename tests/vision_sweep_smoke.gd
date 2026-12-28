extends Node
## Headless test for the vision bug sweep, true-sight-only wards, the sweep
## items, Spire brush and the minimap fog. Run from the project folder:
##   godot --headless --path . res://tests/vision_sweep_smoke.tscn
## 1. A Sensor Buoy stays hidden from an enemy Voyager standing next to it;
##    true sight (a Sweep Flare) finds it and blinds it.
## 2. Sweep Flare: a 30-gold consumable (up to 3) that fires a sweep at the
##    cursor, pulled in to its range, and spends one.
## 3. Sweeper Lens: a free ward-slot item whose key sweeps instead of warding.
## 4. A ward aimed inside a jungle block lands outside it.
## 5. A sweep doesn't blind a ward behind a block.
## 6. Reveals are per team (3v3v3): breaking a ward shows the breaker only
##    to the ward's team.
## 7. Bots don't count enemy Voyagers hidden in fog in their fight math.
## 8. The fog keeps the sight sources nearest the screen when there are
##    too many, and its walls still shadow sources farther than 18 m.
## 9. The minimap shades unseen ground and leaves seen ground clear.
## 10. The Spire has four brush patches that hide a Voyager.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	if "_last_pos" in c:
		c._last_pos = p
	if c.has_method("stop"):
		c.stop()


func _load_match(mode: MatchSetup.Mode, size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	for u in Game.units:
		if u is Minion:
			u.die(null)
	await _frames(2)


func _probes(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u is ScanProbe and u.alive and u.team == team:
			out.append(u)
	return out


func _clear_probes() -> void:
	for p in _probes(Game.TEAM_BLUE) + _probes(Game.TEAM_RED):
		p.die(null)


func _run() -> void:
	await _load_match(MatchSetup.Mode.CLASSIC, 5)
	var me: Champion = Game.player
	var foe: Champion = null
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_RED and foe == null:
			foe = u
	for u in Game.units:
		if u is Champion:
			_put(u, Vector3(-55, 0, 55) if u.team == me.team else Vector3(55, 0, -55))
	await _frames(2)

	# 1. A red Sensor Buoy next to me in the open: hidden.
	var spot := Vector3(-36, 0, 3)
	var ward_item := Shop.get_item("scout_ward")
	_check(ward_item.param("reveal_radius", 5.0) <= 0.0, "Sensor Buoy has no reveal radius")
	var ward := Ward.new()
	ward.configure(Game.TEAM_RED, foe, ward_item)
	Game.world.add_child(ward)
	ward.global_position = spot
	_put(me, spot + Vector3(1.0, 0, 0))
	Game.vision.rebuild()
	_check(not Game.vision.is_visible_to(Game.TEAM_BLUE, ward), "a Sensor Buoy is hidden from a Voyager standing 1 m away")
	var lantern := Shop.get_item("scouts_lantern")
	_check(lantern != null and lantern.param("reveal_radius", 5.0) <= 0.0, "so is a Relay Beacon's")

	# 2. Sweep Flare.
	var flare := Shop.get_item("sweep_flare")
	_check(flare != null and flare.is_consumable() and flare.cost == 30 and flare.max_stack == 3 and flare.purchasable,
		"Sweep Flare is a 30-gold consumable, up to 3 carried")
	_check(flare != null and flare.icon != null and flare.restore_text() != "", "it has an icon and a use line")
	me.inventory.add(flare)
	me.inventory.add(flare)
	var ok: bool = me.order_place_null_buoy(spot + Vector3(-30, 0, 0), "sweep_flare")
	await _frames(2)
	var probes := _probes(Game.TEAM_BLUE)
	_check(ok and probes.size() == 1, "using it fires one sweep")
	_check(me.inventory.consumable_count("sweep_flare") == 1, "and spends one")
	if probes.size() == 1:
		var d: float = Game.flat_dist(probes[0].global_position, me.global_position)
		_check(d <= flare.param("place_range", 10.0) + 1.5, "the sweep lands within its range (%.1f m)" % d)
	_clear_probes()
	ok = me.order_place_null_buoy(spot, "sweep_flare")
	await get_tree().create_timer(0.5).timeout
	Game.vision.rebuild()
	_check(ok and Game.vision.is_visible_to(Game.TEAM_BLUE, ward), "a sweep on the ward shows it")
	_check(ward.blind_time > 0.0 and not ward.reveals_fog(), "and blinds it")
	_clear_probes()
	ward.blind_time = 0.0

	# 3. Sweeper Lens.
	var lens := Shop.get_item("sweeper_lens")
	_check(lens != null and lens.ward_slot and lens.cost == 0 and lens.tier == "starter", "Sweeper Lens is a free ward-slot starter")
	me.inventory.ward = null
	me.inventory.add(lens)
	_check(me.inventory.ward == lens and me.inventory.ward_item() == lens, "it goes in the ward slot and uses ward charges")
	me.inventory._tick_ward_charges(0.0)
	_check(me.inventory.ward_charges == 1, "it starts with one charge")
	var wards_before := 0
	for u in Game.units:
		if u is Ward and u.team == me.team:
			wards_before += 1
	ok = me.order_place_ward(spot)
	await _frames(2)
	var wards_after := 0
	for u in Game.units:
		if u is Ward and u.team == me.team:
			wards_after += 1
	_check(ok and _probes(Game.TEAM_BLUE).size() == 1 and wards_after == wards_before, "pressing the ward key sweeps instead of placing a ward")
	_check(me.inventory.ward_charges == 0, "and spends the charge")
	_clear_probes()
	me.inventory.ward = null
	me.inventory.add(ward_item)

	# 4. A ward aimed inside a jungle block lands outside it.
	var blk_pt := Vector3(-45.0, 0, -2.0)
	var inside: bool = Game.walls != null and Game.walls.block_at(Vector2(blk_pt.x, blk_pt.z)) >= 0
	_put(me, Vector3(-49.5, 0, -2.0))
	me.inventory.ward_charges = 2
	me.order_place_ward(blk_pt)
	await _frames(1)
	var placed = me.placed_wards.back() if not me.placed_wards.is_empty() else null
	_check(inside and placed != null and Game.walls.block_at(Vector2(placed.global_position.x, placed.global_position.z)) < 0,
		"a ward aimed inside a jungle block lands outside it")

	# 5. A sweep doesn't blind a ward behind a block.
	var hidden := Ward.new()
	hidden.configure(Game.TEAM_RED, foe, ward_item)
	Game.world.add_child(hidden)
	hidden.global_position = Vector3(-29.5, 0, 12.5)
	var probe := ScanProbe.new()
	probe.configure(Game.TEAM_BLUE, 8.0, 0.0, 2.0)
	Game.world.add_child(probe)
	probe.global_position = Vector3(-38.5, 0, 12.5)
	await _frames(3)
	var blocked: bool = SightBlockers.current().blocked(Vector2(-38.5, 12.5), Vector2(-29.5, 12.5))
	_check(blocked and hidden.blind_time <= 0.0, "a sweep doesn't blind a ward behind a block")
	probe.die(null)

	# 6. Per-team reveals.
	me.revealed_until = 0.0
	me.reveal_team_until = [0.0, 0.0, 0.0]
	ward.take_damage(1.0, me)
	ward.take_damage(1.0, me)
	ward.take_damage(1.0, me)
	await _frames(1)
	_check(me.is_revealed_to(Game.TEAM_RED), "breaking a ward shows the breaker to the ward's team")
	_check(not me.is_revealed_to(Game.TEAM_GREEN), "but not to a third team")
	foe.revealed_until = 0.0
	foe.reveal_to(Game.TEAM_BLUE, 2.0)
	_check(foe.is_revealed_to(Game.TEAM_BLUE) and not foe.is_revealed_to(Game.TEAM_GREEN), "reveal_to shows a unit to one team only")
	foe.revealed_until = 0.0
	_check(not foe.is_revealed_to(Game.TEAM_BLUE), "clearing revealed_until ends the reveal")
	me.revealed_until = 0.0

	# 7. Bot fight math ignores hidden enemies.
	var mates := []
	var foes := []
	for u in Game.units:
		if u is Champion and u != me:
			(mates if u.team == me.team else foes).append(u)
	for u in Game.units:
		if u is Champion:
			_put(u, Vector3(-55, 0, 55) if u.team == me.team else Vector3(55, 0, -55))
	var bot := BotAI.new()
	bot.champ = me
	_put(me, Vector3(-36, 0, 3))
	_put(foes[0], Vector3(-34, 0, 3))
	_put(foes[1], Vector3(-36, 0, 22))
	foes[1].revealed_until = 0.0
	Game.vision.rebuild()
	var hid: bool = not Game.can_see(me.team, foes[1])
	var n: int = bot._numbers_advantage_at(Vector3(-36, 0, 14))
	_check(hid and n == 1, "bots don't count an enemy hidden in fog (advantage %d)" % n)
	bot.free()

	# 8. Fog sources.
	var pts := PackedVector4Array()
	for i in 200:
		pts.append(Vector4(float(i), 0.0, 5.0, 0.0))
	var near: PackedVector4Array = FogOverlay._nearest_sources(pts, Vector2(-1000, 0))
	_check(near.size() == FogOverlay.MAX_SOURCES and near[0].x == 0.0 and near[near.size() - 1].x == FogOverlay.MAX_SOURCES - 1,
		"past %d sight sources the fog keeps the ones nearest the screen" % FogOverlay.MAX_SOURCES)
	_check(FogOverlay.SIGHT_GLSL.contains("i < 96"), "fog walls shadow sources up to about 43 m away")
	var overlay: FogOverlay = get_tree().root.find_children("*", "FogOverlay", true, false)[0]
	var late := ShaderMaterial.new()
	late.shader = Shader.new()
	late.shader.code = "shader_type spatial;\n" + FogOverlay.FOG_GLSL + "\nvoid fragment() { ALBEDO = fog_shade(vec3(1.0), fog_amount(UV)); }"
	FogOverlay.tinted.append(late)
	await _frames(2)
	_check(late.get_shader_parameter("fog_sight") == overlay._sight.get_texture() and late.get_shader_parameter("fog_alpha") == overlay.fog_alpha,
		"a surface added mid-match reads the team's sight picture and darkens like the ground")
	var shown: PackedVector4Array = overlay._sight_mat.get_shader_parameter("fog_sources")
	_check(overlay._sight_mat.get_shader_parameter("fog_count") > 0 and shown.size() == FogOverlay.MAX_SOURCES,
		"the sight picture is drawn from the team's sight sources")
	var swapped := ShaderMaterial.new()
	swapped.shader = late.shader
	FogOverlay.tinted[FogOverlay.tinted.find(late)] = swapped
	await _frames(2)
	_check(swapped.get_shader_parameter("fog_sight") == overlay._sight.get_texture() and swapped.get_shader_parameter("fog_alpha") == overlay.fog_alpha,
		"a surface that takes another's place mid-match gets the fog too")
	FogOverlay.tinted.erase(swapped)

	# 9. Minimap fog.
	for u in Game.units:
		if u is Champion:
			_put(u, Vector3(-55, 0, 55) if u.team == me.team else Vector3(55, 0, -55))
	_put(me, Vector3(-36, 0, 3))
	await _frames(2)
	var fog := MinimapFog.new()
	var half := Game.map_half + Minimap.MARGIN
	var t0 := Time.get_ticks_usec()
	var on := fog.update(1.0, half)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_check(on and fog.texture != null, "the minimap fog builds (%.1f ms)" % ms)
	if fog.texture != null:
		var img := fog.texture.get_image()
		var w := img.get_width()
		var h := img.get_height()
		var px := func(p: Vector3) -> Color:
			return img.get_pixel(clampi(int((p.x + half.x) / (half.x * 2.0) * w), 0, w - 1), clampi(int((p.z + half.y) / (half.y * 2.0) * h), 0, h - 1))
		_check(px.call(me.global_position).a < 0.1, "ground around my Voyager is clear on the minimap")
		_check(px.call(Vector3(30, 0, -10)).a > 0.4, "unseen ground across the map is shaded")
		# A wall block sits between here and `behind` on the line along x.
		var behind := Vector3(-27.0, 0, 12.5)
		_put(me, Vector3(-37.0, 0, 12.5))
		await _frames(2)
		fog.update(1.0, half)
		img = fog.texture.get_image()
		_check(px.call(me.global_position).a < 0.1 and px.call(behind).a > 0.4, "a block shadows the minimap fog too")

	# 10. The Spire's brush.
	await _load_match(MatchSetup.Mode.CLASSIC, 1)
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "The Spire loads")
	_check(Game.clouds.size() == 8, "The Spire has eight brush patches (%d)" % Game.clouds.size())
	var blk := SightBlockers.current()
	var me2: Champion = Game.player
	var foe2 = null
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_RED:
			foe2 = u
	if foe2 != null and not Game.clouds.is_empty():
		var c := Vector2.ZERO
		for v in Game.clouds[0]:
			c += v
		c /= Game.clouds[0].size()
		_put(foe2, Vector3(c.x, 0, c.y))
		_put(me2, Vector3(c.x, 0, 0))
		foe2.revealed_until = 0.0
		foe2.cloud_exposed_until = 0.0
		Game.vision.rebuild()
		_check(blk.cloud_at(c) == 0 and not Game.can_see(me2.team, foe2), "a Voyager in Spire brush is hidden from the lane")
