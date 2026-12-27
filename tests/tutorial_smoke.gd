extends Node

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	var menu := MainMenu.new()
	add_child(menu)
	var button := menu.find_child("TutorialButton", true, false) as Button
	check(button != null and not menu.has_node("LessonPicker"), "tutorial is a menu choice and never opens automatically")
	button.pressed.emit()
	var picker := menu.get_node("LessonPicker") as LessonPicker
	check(picker.cards.size() == 2 and picker.faces.size() == 8, "the window offers two lessons and eight Voyagers")
	for i in 2:
		picker.pick_lesson(i)
		var info: Dictionary = LessonPicker.LESSONS[i]
		check(picker.start.text == "Start " + info.title and ResourceLoader.exists(info.scene) and LessonPicker.step_count(info) == [12, 11][i],
			"%s: Start button, scene and step count" % info.title)
	await get_tree().process_frame
	for card in picker.cards:
		var inside := card.get_child(0) as Control
		check(card.size.y > 250.0 and card.size.y >= inside.get_combined_minimum_size().y, "%s holds its picture and text" % card.name)
	picker.pick_voyager("rime")
	check(picker.faces.filter(func(f: VoyagerCard) -> bool: return f.is_picked()).map(func(f: VoyagerCard) -> String: return f.voyager.display_name) == ["Rime"],
		"one Voyager is picked at a time")
	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	picker._input(esc)
	check(picker.is_queued_for_deletion(), "Esc closes the window")
	var scene := preload("res://tutorial.tscn").instantiate() as Tutorial
	var tokens := RegEx.new()
	tokens.compile("\\{(ability|key):([^}]+)\\}")
	for i in Tutorial.VOYAGERS.size():
		var d: ChampionData = load("res://data/%s.tres" % Tutorial.VOYAGERS[i])
		var valid := d != null
		for step in scene.steps:
			valid = valid and step.trigger in Tutorial.TRIGGERS
			for token in tokens.search_all(step.prompt):
				var result := Tutorial.render_prompt(token.get_string(), d)
				valid = valid and not result.is_empty() and not result.contains("{")
		check(valid, "triggers, labels and prompt tokens for " + d.display_name)
	menu.queue_free()
	await get_tree().process_frame
	Game.picked_champion = load("res://data/rivet.tres")
	add_child(scene)
	for frame in 600:
		if scene._started:
			break
		await get_tree().process_frame
	check(scene._started and scene.steps.size() == 12, "tutorial starts with twelve steps")
	if scene._started:
		var card := scene.lesson.heading.get_parent().get_parent().get_parent() as PanelContainer
		check(card.get_global_rect().position.y >= TopBar.bar_size().y, "lesson clears the score bar")
		var old := ConfigFile.new()
		var existed := old.load(PlayerProfile.CONFIG_PATH) == OK
		for i in 11:
			if scene.trigger == "ultimate":
				scene.player.start_dash(Vector3.RIGHT, 20.0)
				scene.lesson.skip.pressed.emit()
				check(not scene.player.dashing and scene.player.can_shop(), "the shop lesson stops an ultimate dash at the fountain")
			elif scene.trigger == "purchase":
				var me := scene.player
				scene.shop.visible = true
				var before := me.gold
				for attempt in 2:
					check(me.order_buy("iron_edge") and me.gold == before, "the practice component stays free")
					check(me.order_undo() and me.gold == before, "undo cannot mint lesson gold")
				check(me.order_buy("apprentice_tome") and me.order_undo(), "buy then undo a starter")
				scene.shop.visible = false
				scene._process(0.0)
				check(scene.trigger == "purchase", "undoing the starter keeps the task open")
				if scene.trigger == "purchase":
					scene.lesson.skip.pressed.emit()
			elif scene.trigger == "bot_down":
				var ai: BotAI = scene.bots[0][1]
				var post := Vector3(8, 0, 0)
				scene.player.position = PracticeRange.PLAYER_HOME
				scene.rival.position = post + Vector3.LEFT * 4.0
				scene.rival.hp = scene.rival.max_hp * 0.1
				ai._think()
				check(scene.rival.move_target == post and not scene.rival.is_recalling(), "the wounded rival returns to the duel post when the player leaves")
				for frame in 120:
					await get_tree().physics_frame
				check(Game.flat_dist(scene.rival.position, post) < 0.2 and not scene.rival.is_recalling(), "the rival waits at its post instead of healing at the fountain")
				scene.lesson.skip.pressed.emit()
			elif scene.trigger == "dummy":
				scene.player.attack_target = scene.dummy
				scene.dummy.defeated.emit(scene.player, "double_shot")
				scene._process(0.0)
				check(scene.dummy.position == Tutorial.DUMMY_ASIDE and scene.player.attack_target == null,
					"E103 parking the training dummy stops the attack order")
			else:
				scene.lesson.skip.pressed.emit()
			await get_tree().process_frame
			check(scene.lesson.heading.text.begins_with("%d / 12" % (i + 2)), "step card updates to " + str(i + 2))
		check(scene.trigger == "finish" and scene.lesson.proceed.visible and PlayerProfile.lesson_done("basics"), "Skip Step reaches the completion card and saves completion")
		if existed:
			old.save(PlayerProfile.CONFIG_PATH)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerProfile.CONFIG_PATH))
	print("Tutorial smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
