extends Node
## Headless test for vision control around terrain sight. Run from the
## project folder:
##   godot --headless --path . res://tests/null_buoy_smoke.tscn
## 1. The Null Buoy is a 75-gold consumable in the shop, carried up to 2.
## 2. Using it plants a visible buoy (pulled in to its place range) and
##    spends one; only one per champion stands at a time.
## 3. It sees an enemy ward in range (true sight) and blinds it, but not one
##    behind a lane wall; it sees into a static cloud.
## 4. Breaking an enemy ward shows the breaker to the ward's team.
## 5. A ward's ring follows what it sees (cut by a wall next to it).
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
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
	var spot := Vector3(-30, 0, -6)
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
	_put(foe, buoy.global_position + Vector3(4, 0, 0))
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

	# A ward beyond a lane wall (x = -41.3) from a buoy beside it.
	_put(me, Vector3(-44.5, 0, -12.0))
	me.inventory.add(it)
	me.order_place_null_buoy(Vector3(-43.5, 0, -12.0), "null_buoy")
	await _frames(2)
	_check(not is_instance_valid(buoy) or not buoy.alive, "a second buoy replaces the first")
	var buoy2 = null
	for u in Game.units:
		if u is NullBuoy and u.team == me.team and u.alive:
			buoy2 = u
	var walled := Ward.new()
	walled.configure(Game.TEAM_RED, foe, ward_item)
	Game.world.add_child(walled)
	walled.global_position = Vector3(-38.5, 0, -12.0)
	_put(me, Vector3(-55, 0, 55))
	await _frames(3)
	Game.vision.rebuild()
	_check(buoy2 != null and not Game.vision.is_visible_to(Game.TEAM_BLUE, walled) and walled.blind_time <= 0.0,
		"a ward behind a lane wall is neither seen nor blinded")

	# Static cloud: the top-lane cloud spans x -45.6..-42.4, z -4..2.
	_put(foe, Vector3(-44.0, 0, -1.0))
	foe.cloud_exposed_until = 0.0
	Game.vision.rebuild()
	_check(not Game.vision.is_visible_to(Game.TEAM_BLUE, foe) or buoy2 == null, "an enemy in a cloud is hidden from the buoy at 11 m (out of range)")
	if buoy2 != null:
		buoy2.global_position = Vector3(-44.0, 0, -7.5)
		Game.vision.rebuild()
		_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "the buoy sees into a static cloud in range")

	# Breaking a ward shows the breaker.
	_put(me, ward.global_position + Vector3(1, 0, 0))
	me.revealed_until = 0.0
	for i in 3:
		ward.take_damage(10.0, me)
	await _frames(1)
	_check(me.revealed_until > Game.match_time + 1.0, "breaking a ward shows the breaker for a moment")

	# A ward's ring follows the wall next to it.
	_put(me, Vector3(-44.0, 0, -12.0))
	me.inventory.ward_charges = 2
	me.order_place_ward(Vector3(-42.6, 0, -12.0))
	await _frames(3)
	var mine = null
	for u in Game.units:
		if u is Ward and not u is NullBuoy and u.team == me.team and u.alive:
			mine = u
	var ring_ok := false
	if mine != null and mine._ring != null and mine._ring.mesh != null:
		var aabb: AABB = mine._ring.mesh.get_aabb()
		ring_ok = aabb.end.x < mine.sight_radius * 0.5 and aabb.position.x < -mine.sight_radius * 0.9
	_check(ring_ok, "a ward's ring stops at the lane wall beside it")
