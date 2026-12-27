extends Node
## Exercise the live HUD at each map size, including changes without a reload.
var failures := 0
var context := ""


func _ready() -> void:
	_run.call_deferred()


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", context, " ", what)
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	for count in [5, 3, 2]:
		setup.mode = MatchSetup.Mode.THREE_TEAMS if count == 3 else MatchSetup.Mode.CLASSIC
		Game.picked_champion = load("res://data/corona.tres")
		Game.picked_team_size = count
		Game.picked_bot_champions = [[], [], []]
		Game.picked_bot_lanes = [[], [], []]
		get_tree().change_scene_to_file("res://main.tscn")
		await _frames(5)
		for node in get_tree().root.find_children("*", "", true, false):
			if node is BotAI or node is JungleAI:
				node.queue_free()
		var hud: Hud = get_tree().current_scene._match_hud
		var me = Game.player
		me.level = 11
		me.skill_points = 1
		Game.match_time = 1000.0
		await _frames()
		for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
			get_window().size = resolution
			for percent in [90, 100, 115, 130, 150, 175, 200]:
				context = "%s %s %d%%" % [Game.map_id, resolution, percent]
				get_window().content_scale_factor = percent / 100.0
				await _frames()
				if count == 5:
					_check(hud._talents.visible, "talent offered")
					hud._talents.set_process(false)
					hud._stat_points.set_process(false)
					for picker: Control in [hud._talents, hud._stat_points]:
						hud._talents.visible = picker == hud._talents
						hud._stat_points.visible = picker == hud._stat_points
						var rect := picker.get_global_rect()
						_check(not hud._buffs.visible or not rect.intersects(hud._buffs.get_global_rect()),
								"E107 clear of Ordnance " + str(picker.name))
						_check(rect.end.x <= get_viewport().get_visible_rect().size.x, "choices on screen")
						_check(hud._buffs.visible or resolution.x == 1280 and percent >= 175, "Ordnance remains usable")
					hud._stat_points.hide()
					_check(hud._buffs.visible, "Ordnance restored")
					hud._talents.set_process(true)
					hud._stat_points.set_process(true)
				var start: Button = get_tree().current_scene.find_child("SurrenderStart", true, false)
				_check(start.visible and hud._portraits.visible and not start.get_global_rect().intersects(
						hud._portraits.get_global_rect()), "E108 Surrender clears allies")
				var button := hud._quick_buy._next
				var font := button.get_theme_font("font")
				var width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						button.get_theme_font_size("font_size")).x
				_check(button.visible and button.text.ends_with("450") and width +
						button.get_theme_stylebox("normal").get_minimum_size().x <= button.size.x,
						"E109 price fits " + button.text)
				var card := StartHereCard.new()
				add_child(card)
				card.show_match(3, false)
				await _frames()
				var line := card._line
				_check(line.get_theme_font("font").get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT,
						-1, line.get_theme_font_size("font_size")).x <= line.size.x, "E110 Start Here fits")
				card.queue_free()
				hud._talents.hide()
				hud._stat_points.hide()
				var recap := hud._death_recap
				recap.open = true
				recap.show()
				hud._quick_buy._process(0.0)
				_check(not hud._quick_buy.visible, "E111 full recap hides Buy Next")
				recap.open = false
				hud._quick_buy._process(0.0)
				_check(hud._quick_buy.visible, "E111 Buy Next returns")
		if count == 5:
			get_window().size = Vector2i(1280, 720)
			get_window().content_scale_factor = 1.3
			await _frames()
			var bought := []
			hud.team_buff_pressed.connect(func(i): bought.append(i))
			var card: Control = hud._talents._cards[0]
			var at := card.get_global_rect().get_center() * get_window().content_scale_factor
			for down in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				event.position = at
				event.global_position = at
				Input.parse_input_event(event)
				await _frames(2)
			_check(bought.is_empty() and not me.talent_picks.is_empty(), "E107 click picks only a talent")
	print("HUD scale failures: ", failures)
	get_tree().quit(int(failures > 0))
