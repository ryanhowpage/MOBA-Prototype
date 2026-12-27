extends Node
## Headless test for vision control around terrain sight. Run from the
## project folder:
##   godot --headless --path . res://tests/null_buoy_smoke.tscn
## 1. The Null Buoy is a 75-gold consumable in the shop, carried up to 2.
## 2. Using it plants a visible buoy (pulled in to its place range) and
##    spends one; only one per champion stands at a time.
## 3. It sees an enemy ward in range (true sight) and blinds it, but not one
##    behind a jungle block; it sees into a static cloud.
## 4. Breaking an enemy ward shows the breaker to the ward's team.
## 5. A ward's ring follows what it sees (cut by a block next to it).
## 6. Holding the ward key shows a sight preview; letting go places the ward.
## 7. An enemy champion who leaves sight leaves a fading last-seen ghost.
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


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for u in Game.units:
		if u is Minion:
			u.die(null)
	await _frames(2)

	var it := Shop.get_item("null_buoy")
	_check(it != null and it.is_consumable() and it.cost == 75 and it.max_stack == 2 and it.purchasable,
		"Null Buoy is a 75-gold consumable, up to 2 carried")
	_check(it != null and it.icon != null, "Null Buoy has an icon")
	if it == null:
		return
	var me: Champion = Game.player
	var foe: Champion = null
	var mates := []
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_RED and foe == null:
			foe = u
		elif u is Champion and u.team == me.team and u != me:
			mates.append(u)
	for u in Game.units:
		if u is Champion:
			_put(u, Vector3(-55, 0, 55) if u.team == me.team else Vector3(55, 0, -55))
	me.inventory.add(it)
	me.inventory.add(it)
	_check(me.inventory.consumable_count("null_buoy") == 2, "two Null Buoys in one slot")

	# Plant one in the jungle, far past its place range: it is pulled in.
	var spot := Vector3(-36, 0, 3)
	_put(me, spot + Vector3(-3, 0, 0))
	var ok := me.order_place_null_buoy(spot + Vector3(20, 0, 0), "null_buoy")
	await _frames(2)
	var buoy = null
	for u in Game.units:
		if u is NullBuoy and u.team == me.team:
			buoy = u
	_check(ok and buoy != null, "using it plants a Null Buoy")
	if buoy == null:
		return
	_check(Game.flat_dist(buoy.global_position, me.global_position) <= it.param("place_range", 6.0) + 0.5,
		"the buoy lands within its place range")
	_check(me.inventory.consumable_count("null_buoy") == 1, "one is spent")
	_check(not buoy.stealthed and buoy.true_sight, "it is visible and has true sight")
	Game.vision.rebuild()
	_put(foe, buoy.global_position + Vector3(-3, 0, 0))
	foe.revealed_until = 0.0
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_RED, buoy), "enemies can see the buoy")

	# An enemy ward 5 m away in the open: seen and blinded.
	var ward_item := Shop.get_item("scout_ward")
	var ward := Ward.new()
	ward.configure(Game.TEAM_RED, foe, ward_item)
	Game.world.add_child(ward)
	ward.global_position = buoy.global_position + Vector3(0, 0, 5)
	_put(foe, Vector3(55, 0, -55))
	_put(me, Vector3(-55, 0, 55))
	await _frames(3)
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, ward), "the buoy sees an enemy ward in range")
	_check(ward.blind_time > 0.0 and not ward.reveals_fog(), "and blinds it")
	var probe := ScanProbe.new()
	probe.configure(foe.team, 8.0, 0.0, 3.0)
	Game.world.add_child(probe)
	probe.global_position = buoy.global_position
	probe._arm()
	var late_ward := Ward.new()
	late_ward.configure(me.team, me, ward_item)
	Game.world.add_child(late_ward)
	late_ward.global_position = buoy.global_position
	probe._simulate(0.05)
	_check(late_ward.blind_time > 0.0 and buoy.blind_time <= 0.0, "armed probe jams a new Sensor Buoy and skips a Null Buoy")
	late_ward.free()
	Game.world.remove_child(probe)
	probe._build_scan_ring()
	probe.free()

	# A ward beyond a jungle block (x -36.6..-31.5 at z 12.5).
	_put(me, Vector3(-38.5, 0, 12.5))
	me.inventory.add(it)
	me.order_place_null_buoy(Vector3(-38.0, 0, 12.5), "null_buoy")
	await _frames(2)
	_check(not is_instance_valid(buoy) or not buoy.alive, "a second buoy replaces the first")
	var buoy2 = null
	for u in Game.units:
		if u is NullBuoy and u.team == me.team and u.alive:
			buoy2 = u
	var walled := Ward.new()
	walled.configure(Game.TEAM_RED, foe, ward_item)
	Game.world.add_child(walled)
	walled.global_position = Vector3(-30.0, 0, 12.0)
	_put(me, Vector3(-55, 0, 55))
	await _frames(3)
	Game.vision.rebuild()
	_check(buoy2 != null and not Game.vision.is_visible_to(Game.TEAM_BLUE, walled) and walled.blind_time <= 0.0,
		"a ward behind a jungle block is neither seen nor blinded")

	# Static cloud: the brush inside the top lane's middle jungle opening, round (-63.1, -10).
	_put(foe, Vector3(-63.1, 0, -10.0))
	foe.cloud_exposed_until = 0.0
	foe.revealed_until = 0.0
	if buoy2 != null:
		buoy2.global_position = Vector3(-67.0, 0, -10.0)
		Game.vision.rebuild()
		_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "the buoy sees into a static cloud in range")

	# Breaking a ward shows the breaker.
	_put(me, ward.global_position + Vector3(1, 0, 0))
	me.revealed_until = 0.0
	for i in 3:
		ward.take_damage(10.0, me)
	await _frames(1)
	_check(me.revealed_until > Game.match_time + 1.0, "breaking a ward shows the breaker for a moment")

	# A ward's ring follows the block next to it.
	_put(me, Vector3(-38.0, 0, 12.5))
	me.inventory.ward_charges = 2
	me.order_place_ward(Vector3(-37.4, 0, 12.5))
	await _frames(3)
	var mine = null
	for u in Game.units:
		if u is Ward and not u is NullBuoy and u.team == me.team and u.alive:
			mine = u
	var near := INF
	var far := 0.0
	if mine != null and mine._ring != null and mine._ring.mesh != null:
		for v: Vector3 in mine._ring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			near = minf(near, Vector2(v.x, v.z).length())
			far = maxf(far, Vector2(v.x, v.z).length())
	_check(near < 2.5 and far > mine.sight_radius - 0.5 if mine != null else false,
		"a ward's ring is cut short by the block beside it and reaches full range elsewhere (%.1f to %.1f m)" % [near, far])

	# Ward preview: hold 7, see the shape, let go to place.
	_put(me, Vector3(-36.0, 0, 3.0))
	me.inventory.ward_charges = 2
	var before := me.inventory.ward_charges
	_key(KEY_7, true)
	await _frames(3)
	var preview = null
	for n in Game.world.get_children():
		if n is WardPreview:
			preview = n
	_check(preview != null and preview.mesh != null, "holding the ward key shows the ward's sight at the cursor")
	_check(me.inventory.ward_charges == before, "and places nothing yet")
	if preview != null:
		var rock := Vector3(-34.0, 0.0, 12.5)
		_put(me, Vector3(-38.0, 0.0, 12.5))
		var landing := me.ward_landing(rock, ward_item)
		_check(landing.distance_to(rock) > 0.1 and preview.landing(rock).is_equal_approx(Vector2(landing.x, landing.z)), "preview matches placement at the rock edge")
		me.stasis_time = 1.0
		_check(not me.order_place_ward(rock), "stasis blocks ward placement")
		me.stasis_time = 0.0
		me.knocked = true
		_check(not me.order_place_ward(rock), "knockback blocks ward placement")
		me.knocked = false
		var arena := Game.arena_rect.get_center()
		_put(me, Vector3(arena.x, 0.0, arena.y))
		var aim := me.global_position + Vector3.RIGHT
		_check(me.ward_landing(aim, ward_item).is_equal_approx(aim), "wards aimed inside the Relay Gate arena stay there")
		_put(me, Vector3(-36.0, 0.0, 3.0))
	_key(KEY_7, false)
	await _frames(3)
	_check(me.inventory.ward_charges == before - 1 and not is_instance_valid(preview), "letting go places the ward and hides the preview")

	# Last-seen ghost: seen, then behind a block.
	foe.revealed_until = 0.0
	foe.cloud_exposed_until = 0.0
	_put(me, Vector3(-38.0, 0, 12.5))
	_put(foe, Vector3(-38.0, 0, 6.0))
	for w in Game.units:
		if w is Ward and w.team == me.team:
			w.die(null)
	await _frames(4)
	_check(Game.can_see(me.team, foe), "the enemy is seen down the corridor")
	_put(foe, Vector3(-30.0, 0, 12.0))
	await _frames(4)
	var ghost = null
	for g in LastSeen.ghosts:
		if g.unit == foe:
			ghost = g
	_check(not Game.can_see(me.team, foe) and ghost != null, "slipping behind a block leaves a last-seen ghost")
	_check(ghost != null and Vector2(ghost.pos.x, ghost.pos.z).distance_to(Vector2(-38.0, 6.0)) < 1.0, "at the spot they were last seen")
	await get_tree().create_timer(LastSeen.FADE + 0.5).timeout
	var gone := true
	for g in LastSeen.ghosts:
		gone = gone and g.unit != foe
	_check(gone, "and it fades after %d s" % int(LastSeen.FADE))

	_put(me, me.spawn_point)
	me.gold = 1000
	for id in ["null_buoy", "sweep_flare"]:
		_check(me.order_buy(id) and Shop.can_undo(me), "can undo buying %s before placement" % id)
		_check(me.order_place_null_buoy(me.spawn_point, id), "deploy %s at the fountain" % id)
		_check(not me.order_undo(), "cannot refund a deployed %s" % id)


func _key(k: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
