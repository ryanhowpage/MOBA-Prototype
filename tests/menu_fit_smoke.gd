extends Node
## Exercise the real layout in logical pixels, including each CanvasLayer's transform.
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL  ", what, " at ", get_viewport().get_visible_rect().size)
		failures += 1


func _fit(c: Control) -> bool:
	var rect := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
	return rect.has_area() and get_viewport().get_visible_rect().grow(1).encloses(rect)


func _settle() -> void:
	for i in 6:
		await get_tree().process_frame


func _run() -> void:
	get_window().content_scale_factor = 1.0
	for i in 3:
		Game.lanes.append(Lane.new(str(i), PackedVector3Array([Vector3.ZERO, Vector3.RIGHT])))
	var hud := Hud.new()
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(hud)
	Display.minimap_scale = 100
	Display.portrait_place = "minimap"
	for picker in [hud._talents, hud._stat_points]:
		picker.show()
		for card in picker._cards:
			card.custom_minimum_size = Vector2(300, 110 if picker == hud._talents else 36)
	var select := ChampionSelect.new()
	add_child(select)
	var items := ItemsScreen.new()
	add_child(items)
	items.open_reactor()
	var draft := DraftTool.new()
	add_child(draft)
	var spectator := SpectatorHud.new()
	add_child(spectator)
	for view in [Vector2i(1280, 720), Vector2i(640, 360), Vector2i(1920, 1080), Vector2i(960, 540), Vector2i(1920, 1080)]:
		get_window().size = view
		await _settle()
		for side in ["right", "left"]:
			Display.minimap_side = side
			hud._on_minimap_layout_changed()
			await _settle()
			var grid := hud._items.get_global_rect()
			if view == Vector2i(1920, 1080):
				_check(grid.position == Vector2(363, 956) and hud._panel.get_global_rect().position == Vector2(607, 950), "standard HUD placement")
			_check(_fit(hud._items) and _fit(hud._panel), "V6 inventory and abilities")
			_check(not grid.intersects(hud._minimap.get_global_rect()), "V34 minimap clears inventory")
			for picker in [hud._talents, hud._stat_points]:
				_check(_fit(picker) and not picker.get_global_rect().intersects(hud._minimap.get_global_rect()), "V53 choices")
		_check(_fit(items._reactor._box), "V7 Reactor")
		_check(_fit(select._start) and _fit(select._back), "V35 Voyager select")
		_check(_fit(items._save) and _fit(items._delete), "V36 build actions")
		var actions := 0
		for b in draft.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text in ["Undo", "Save Plan"]:
				actions += 1
				_check(_fit(b), "V37 " + b.text)
		_check(actions == 2, "V37 draft actions visible")
		_check(_fit(spectator._help) and not spectator._help.get_global_rect().intersects(spectator._minimap.get_global_rect()), "V51 spectator help")
	print("Menu fit failures: ", failures)
	get_tree().quit(1 if failures else 0)
