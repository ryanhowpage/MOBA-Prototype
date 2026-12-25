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
	# Hold the pointer on a card while the viewport changes, then hover afresh.
	select.set_process(false)
	select._set_hover(7)
	await _settle()
	_check(hud._objectives.position == Vector2(16, 8) and hud._corner.position.y == 10.0 and hud._help_scroll.offset_top == Hud.HELP_TOP, "standard top corners")
	_check(select._hover_card.scale == Vector2.ONE, "standard hover card scale")
	for window in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		get_window().size = window
		get_window().content_scale_factor = 2.0
		await _settle()
		var bar := hud._top.get_global_rect()
		_check(not bar.intersects(hud._objectives.get_global_rect()), "V60 objective timers clear scores")
		for button in [hud._note_button, hud._controls_button, hud._menu_button]:
			if button.visible:
				_check(not bar.intersects(button.get_global_rect()), "V60 " + button.text + " clears scores")
		hud._set_help_expanded(true)
		for side in ["right", "left"]:
			Display.minimap_side = side
			hud._on_minimap_layout_changed()
			await _settle()
			var box := hud._help_scroll
			var rect := box.get_global_rect()
			var inner := box.size.y - box.get_theme_stylebox("panel").get_minimum_size().y
			var rows := 3 if window.x == 1920 else 2
			var last := hud._controls_card.get_child(rows) as Control
			if window.x == 1920:
				_check(box.scale == Vector2.ONE, "V60 full-size Controls at 1080p")
			_check(box.visible and inner >= last.get_rect().end.y, "V60 readable Controls rows " + side)
			_check(not rect.intersects(bar) and not rect.intersects(hud._corner.get_global_rect()), "V60 Controls below top HUD")
			_check(not rect.intersects(hud._minimap.get_global_rect()) and not rect.intersects(hud._portraits.get_global_rect()), "V60 Controls clear map and portraits")
			hud._feed.add_line("A long announcement that wraps onto a second line in a narrow window", Color.WHITE)
			for state in [0, 1, 2, 3]:
				hud._bond_banner.visible = bool(state & 1)
				hud._respawn.visible = bool(state & 2)
				hud._place_feed()
				await _settle()
				var feed := hud._feed.get_global_rect()
				_check(hud._feed.max_height >= 1 and not feed.intersects(box.get_global_rect()), "V60 feed clears Controls")
				for block in [hud._bond_banner, hud._respawn]:
					_check(not block.visible or not feed.intersects(block.get_global_rect()), "V60 feed clears banner and countdown")
			hud._bond_banner.hide()
			hud._respawn.hide()
		hud._set_help_expanded(false)
		_check(_fit(select._hover_card), "V60 open card after resize")
		for index in [0, 7]:
			select._set_hover(-1)
			select._set_hover(index)
			await _settle()
			_check(select._hover_card.visible and _fit(select._hover_card), "V60 fresh hover " + str(index))
			select._hover_card.cycle(1)
			await _settle()
			_check(_fit(select._hover_card), "V60 ability change")
	hud._recall.show()
	hud._objective_status.text = "Channeling"
	hud._feed.add_line("A long announcement that wraps onto a second line in a narrow window", Color.WHITE)
	hud._set_help_expanded(true)
	for window in [Vector2i(1280, 720), Vector2i(1366, 768)]:
		get_window().size = window
		for factor in [1.5, 2.0]:
			get_window().content_scale_factor = factor
			await _settle()
			for side in ["left", "right"]:
				Display.minimap_side = side
				for place in ["minimap", "left", "right"]:
					Display.portrait_place = place
					hud._on_minimap_layout_changed()
					await _settle()
					var tag: String = "V61 " + side + " map, portraits " + place
					var controls := hud._help_scroll.get_global_rect()
					var feed := hud._feed.get_global_rect()
					_check(hud._help_scroll.scale.x >= 0.75 and _fit(hud._help_scroll), tag + " readable Controls")
					_check(not controls.intersects(feed) and _fit(hud._feed), tag + " feed clears Controls")
					for block in [hud._recall, hud._objective_status]:
						_check(not feed.intersects(block.get_global_rect()), tag + " feed clears " + block.get_class())
						_check(not controls.intersects(block.get_global_rect()), tag + " Controls clear " + block.get_class())
					for block in [hud._minimap, hud._portraits, hud._top, hud._corner, hud._objectives]:
						_check(not controls.intersects(block.get_global_rect()), tag + " Controls clear " + block.get_class())
					for state in [0, 1, 2, 3]:
						hud._bond_banner.text = "Wayfinder Crew!"
						hud._bond_banner.visible = bool(state & 1)
						hud._respawn.visible = bool(state & 2)
						hud._recall.visible = not hud._respawn.visible
						hud._place_feed()
						await _settle()
						feed = hud._feed.get_global_rect()
						_check(not feed.intersects(hud._help_scroll.get_global_rect()), tag + " feed clears open Controls")
						_check(hud._feed.scale.x >= 0.75, tag + " readable announcement")
						_check(not feed.intersects(hud._portraits.get_global_rect()), tag + " feed clears portraits")
						if hud._bond_banner.visible:
							var banner := hud._bond_banner.get_global_rect()
							_check(banner.end.y <= minf(hud._panel.position.y, hud._items.position.y) - 8.0, tag + " banner above bars")
							for block in [hud._panel, hud._items, hud._minimap, hud._portraits, hud._objectives, hud._recall, hud._help_scroll, hud._feed]:
								_check(not banner.intersects(block.get_global_rect()), tag + " banner clears " + block.get_class())
					hud._bond_banner.hide()
					hud._respawn.hide()
					hud._recall.show()
	hud._set_help_expanded(false)
	await _settle()
	_check(hud._feed.scale == Vector2.ONE and hud._help_scroll.scale == Vector2.ONE, "V61 closing Controls restores scale")
	get_window().size = Vector2i(1920, 1080)
	get_window().content_scale_factor = 1.0
	hud._set_help_expanded(true)
	await _settle()
	_check(hud._help_scroll.position == Vector2(1920 - 16 - Hud.HELP_WIDTH, Hud.HELP_TOP), "V61 original Controls position at 100%")
	hud.queue_free()
	var online_hud := Hud.new()
	online_hud.online = true
	online_hud.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(online_hud)
	await _check_respawn(online_hud, "Respawning In 45")
	online_hud._relic_picker.show()
	await _check_respawn(online_hud, "Respawning In 45")
	online_hud.queue_free()
	await _check_relic_order(preload("res://data/relics/gravity_anchor.tres"))
	await _check_relic_order(preload("res://data/relics/bastion_field.tres"))
	Game.team_count = 3
	var delta_hud := Hud.new()
	delta_hud.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(delta_hud)
	await _check_respawn(delta_hud, "Your Team Is Out. Watch The Last Two Teams Fight It Out.")
	print("Menu fit failures: ", failures)
	get_tree().quit(1 if failures else 0)


func _check_relic_order(first: RelicData) -> void:
	# The first wrap can request thousands of pixels before the cards get a width.
	# Compare both opening orders, including a respawn with the choice still open.
	get_window().size = Vector2i(1920, 1080)
	get_window().content_scale_factor = 2.0
	await _settle()
	var fresh := Vector2.ZERO
	var during := Vector2.ZERO
	var settled := Vector2.ZERO
	for dead_first in [false, true]:
		var hud := Hud.new()
		hud.online = true
		hud.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(hud)
		hud._set_help_expanded(false)
		hud._respawn.text = "Respawning In 24"
		hud._respawn.visible = dead_first
		var picker := hud._relic_picker
		var player := Champion.new()
		picker.champ = player
		player.relic_loadout = [first, preload("res://data/relics/hull_plating.tres"), preload("res://data/relics/railcharge.tres")]
		player.relic_choice_pending = true
		picker._process(0.0)
		await _settle()
		await _settle()
		if not dead_first:
			settled = picker.size
			print("Fresh relic picker with ", first.display_name, ": ", settled)
			fresh = Vector2(picker.offset_top, picker.offset_bottom)
			hud._respawn.show()
			await _settle()
			during = picker.scale
		_check(picker._row.get_child_count() == 3 and picker.size.is_equal_approx(settled) and picker.size.x == 720 and picker.size.y >= 150 and picker.size.y <= 320, "V62 relics settle at card height " + str(picker.size))
		_check(picker.scale.is_equal_approx(during) and picker.scale.x >= 0.75, "V62 relics readable in either opening order")
		hud._respawn.hide()
		await _settle()
		_check(picker.visible and picker.size.is_equal_approx(settled) and picker.scale == Vector2.ONE and fresh.is_equal_approx(Vector2(picker.offset_top, picker.offset_bottom)), "V62 fresh relic offsets after respawn %s vs %s" % [fresh, Vector2(picker.offset_top, picker.offset_bottom)])
		player.free()
		hud.queue_free()


func _check_respawn(hud: Hud, message: String) -> void:
	hud._feed.add_line("A long announcement that wraps onto a second line in a narrow window", Color.WHITE)
	hud._bond_banner.text = "Bond formed: Home Team (2)"
	hud._bonds.show_rows([["Wayfinder Crew", "squad", true, 0, "Test", "Rover"]], {})
	if hud.online:
		hud._buffs.show()
	hud._respawn.text = message
	hud._recall.hide()
	hud._objective_status.text = ""
	hud._bond_banner.show()
	hud._respawn.show()
	for window in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080)]:
		get_window().size = window
		for percent in [100, 125, 150, 200]:
			get_window().content_scale_factor = percent / 100.0
			await _settle()
			for side in ["left", "right"]:
				Display.minimap_side = side
				for place in ["minimap", "left", "right"]:
					Display.portrait_place = place
					hud._on_minimap_layout_changed()
					for expanded in [false, true]:
						hud._set_help_expanded(expanded)
						hud._place_feed()
						await get_tree().process_frame
						await get_tree().process_frame
						var r := hud._respawn.get_global_rect()
						var tag := "V62 %s %s %s %s %s" % [percent, side, place, expanded, message.left(4)]
						_check(_fit(hud._respawn) and hud._respawn.get_visible_line_count() == hud._respawn.get_line_count(), tag + " fits")
						for c in [hud._top, hud._objectives, hud._note_button, hud._controls_button, hud._menu_button, hud._help_scroll, hud._feed, hud._bond_banner, hud._minimap, hud._portraits]:
							if c.visible:
								_check(not r.intersects(c.get_global_rect()), tag + " clears " + c.name)
						_check(hud._feed.scale.x >= 0.75 and hud._help_scroll.scale.x >= 0.75, tag + " readable")
						_check(hud._objectives.scale.x >= 0.75, tag + " timer scale")
						var banner := hud._bond_banner
						var text_width := banner.get_theme_font("font").get_string_size(banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, banner.get_theme_font_size("font_size")).x
						if percent > 100:
							_check(banner.scale.x >= 0.75 and banner.size.x >= text_width and _fit(banner), tag + " full banner")
							for panel in [hud._minimap, hud._portraits, hud._objectives, hud._buffs, hud._relic_picker, hud._help_scroll, hud._feed]:
								if panel != null and panel.visible:
									_check(not banner.get_global_rect().intersects(panel.get_global_rect()), tag + " banner clears " + panel.name)
						_check(hud._help_expanded == expanded and hud._controls_button.button_pressed == expanded, tag + " Controls choice preserved")
						_check(not r.intersects(hud._bonds.get_global_rect()), tag + " clears bond row")
						if hud.online:
							_check(not hud._help_scroll.visible or not hud._help_scroll.get_global_rect().intersects(hud._buffs.get_global_rect()), tag + " Controls clear Ordnance")
							_check(not r.intersects(hud._buffs.get_global_rect()), tag + " clears calldowns")
							if hud._relic_picker.visible:
								_check(not r.intersects(hud._relic_picker.get_global_rect()), tag + " clears relics")
								_check(not hud._feed.get_global_rect().intersects(hud._relic_picker.get_global_rect()), tag + " feed clears relics")
						if expanded and hud._help_scroll.visible:
							var last := hud._controls_card.get_child(2) as Control
							var padding := hud._help_scroll.get_theme_stylebox("panel").get_minimum_size().y
							_check(hud._help_scroll.size.y - padding >= last.get_rect().end.y, tag + " two key rows")
						if percent == 100:
							_check(is_equal_approx(r.get_center().x, window.x * 0.5) and is_equal_approx(r.position.y, window.y * 0.5 - 160.0), tag + " standard placement")
	get_window().size = Vector2i(1280, 720)
	await _settle()
	hud._respawn.hide()
	await _settle()
	_check(hud._help_scroll.visible and hud._objectives.scale == Vector2.ONE, "V62 Controls and timers restored on respawn")
	if hud.online:
		_check(hud._relic_picker.scale == Vector2.ONE, "V62 relic scale restored on respawn")
