extends Node
## Clicks inside the shop never reach the world: right-clicking an item tile
## or a build path node buys it without moving the Voyager, and a left or
## right click on an empty part of the shop does nothing in the world. With
## the shop closed, a right-click on the same spot still walks there.
## Run: godot --headless --path . res://tests/shop_click_through_smoke.tscn

var failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _mouse(pos: Vector2, button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = (1 << (button - 1)) if pressed else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _motion(pos: Vector2) -> void:
	get_viewport().warp_mouse(pos)
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Clicks `button` at `pos` and reports whether the Voyager got a move order.
func _click_moves(me: Champion, pos: Vector2, button := MOUSE_BUTTON_RIGHT) -> bool:
	me.stop()
	me.move_target = null
	await _frames(1)
	_motion(pos)
	await _frames(1)
	_mouse(pos, button, true)
	await _frames(1)
	_mouse(pos, button, false)
	await _frames(2)
	return me.move_target != null


## Scrolls every ScrollContainer above `c` so it is on screen.
func _scroll_into_view(c: Control) -> void:
	var n := c.get_parent()
	while n != null:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(c)
		n = n.get_parent()
	await _frames(3)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	# Headless windows start at 64x64, where the HUD's own buttons cover
	# everything. Test at a size people play at.
	get_window().size = Vector2i(1280, 720)
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	var me: Champion = Game.player
	me.global_position = me.spawn_point
	me._last_pos = me.spawn_point
	me.stop()
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var shop: ShopPanel = hud._shop
	shop.show()
	await _frames(4)
	_check(me.can_shop() and shop.visible, "the shop is open at the fountain")
	var shop_rect := shop.get_global_rect()

	# --- Right-click an item tile: it is bought, the Voyager stays put.
	# Prefer an item with a recipe, so its build path shows next; scroll it
	# into view (longer item lists push recipe items below the fold).
	me.gold = 20000
	var tile: Button = null
	var tile_item: ItemData = null
	for want_recipe in [true, false]:
		for id in shop._tiles:
			var t: Dictionary = shop._tiles[id]
			var it: ItemData = t["item"]
			if (t["button"] as Button).is_visible_in_tree() and Shop.why_cannot_buy(me, it) == "" \
					and (not want_recipe or not it.recipe.is_empty()):
				tile = t["button"]
				tile_item = it
				break
		if tile != null:
			break
	if tile != null:
		await _scroll_into_view(tile)
	_check(tile != null and shop_rect.has_point(_center(tile)), "found an item tile on screen to right-click")
	if tile != null:
		var gold_before := me.gold
		var moved := await _click_moves(me, _center(tile))
		_check(me.gold < gold_before, "right-clicking %s buys it" % tile_item.display_name)
		_check(not moved, "right-clicking an item tile does not move the Voyager")

	# --- Right-click a node in the build path (the tree rebuilds mid-click).
	var tree: BuildTree = shop._d_tree
	await _frames(2)
	var node: Button = null
	if tree.is_visible_in_tree():
		for id in tree.nodes:
			for b in tree.nodes[id]:
				if (b as Button).is_visible_in_tree():
					node = b
					break
			if node != null:
				break
	if node != null:
		await _scroll_into_view(node)
	_check(node != null and shop_rect.has_point(_center(node)), "found a build path node on screen to right-click")
	if node != null:
		var gold_before := me.gold
		var moved := await _click_moves(me, _center(node))
		_check(me.gold < gold_before, "right-clicking a build path node buys it")
		_check(not moved, "right-clicking a build path node does not move the Voyager")

	# --- Anywhere in the shop window: a grid of points over the header, the
	# filters, the item list, the details pane and the empty edges. Neither
	# button may reach the world. A click on the close button hides the shop,
	# so it is reopened before each click.
	shop_rect = shop.get_global_rect()
	var corner := shop_rect.position + Vector2(4, shop_rect.size.y - 4)
	var points := []
	for gx in range(1, 10):
		for gy in range(1, 10):
			points.append(shop_rect.position + shop_rect.size * Vector2(gx / 10.0, gy / 10.0))
	points.append_array([corner, shop_rect.position + Vector2(4, 4), shop_rect.end - Vector2(4, 4)])
	var leaks := []
	var tried := 0
	for p in points:
		for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if not shop.visible:
				shop.show()
				await _frames(2)
			me.gold = 20000
			tried += 1
			if await _click_moves(me, p, button):
				leaks.append("%s at %s" % ["left" if button == MOUSE_BUTTON_LEFT else "right", p])
	_check(leaks.is_empty(), "%d clicks all over the shop window never move the Voyager%s" % [tried, "" if leaks.is_empty() else " (moved: %s)" % ", ".join(leaks)])

	# --- Shop closed: the same spot is open ground again.
	shop.hide()
	await _frames(2)
	_check(await _click_moves(me, corner, MOUSE_BUTTON_RIGHT), "with the shop closed, right-clicking there walks the Voyager")
