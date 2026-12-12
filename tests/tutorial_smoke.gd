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
	check(button != null and menu.find_child("TutorialPicker", true, false) == null, "tutorial is a menu choice and never opens automatically")
	button.pressed.emit()
	var picker := menu.get_node("TutorialPicker") as PopupMenu
	check(picker.item_count == 8, "picker offers eight Voyagers")
	var scene := preload("res://tutorial.tscn").instantiate() as Tutorial
	var tokens := RegEx.new()
	tokens.compile("\\{(ability|key):([^}]+)\\}")
	for i in Tutorial.VOYAGERS.size():
		var d: ChampionData = load("res://data/%s.tres" % Tutorial.VOYAGERS[i])
		var valid := d != null and picker.get_item_text(i) == "%s · %s" % [d.display_name, d.champion_class]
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
			if scene.trigger == "dummy":
				scene.dummy.defeated.emit(scene.player, "double_shot")
				scene._process(0.0)
			else:
				scene.lesson.skip.pressed.emit()
			await get_tree().process_frame
			check(scene.lesson.heading.text.begins_with("%d / 12" % (i + 2)), "step card updates to " + str(i + 2))
		check(scene.trigger == "finish" and scene.lesson.proceed.visible and PlayerProfile.tutorial_done(), "Skip Step reaches the completion card and saves completion")
		if existed:
			old.save(PlayerProfile.CONFIG_PATH)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerProfile.CONFIG_PATH))
	print("Tutorial smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
