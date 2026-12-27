extends Node

var failures := 0


class Strip extends AllyPortraits:
	func _allies() -> Array:
		return [null, null]


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var data := ChampionSelect.find_champions()
	var practice := PracticeRange.new()
	var c := Champion.new()
	c.apply_data(data[0], 0)
	practice.player = c
	Game.practice = practice
	var inv := c.inventory
	var ids := ["tungsten_slug", "nanogel_injector", "", "armor_breaker", "", "arc_driver"]
	for i in ids.size():
		if ids[i] != "":
			inv.slots[i] = Shop.get_item(ids[i])
			inv.counts[i] = 3 if i == 1 else 1
	inv.ward = Shop.get_item("sweeper_lens")
	practice._carry_over()
	var other := Champion.new()
	other.apply_data(data[1], 0)
	other.puppet = true
	add_child(other)
	practice.player = other
	practice._restore_items()
	check(other.inventory.slots == inv.slots and other.inventory.counts == inv.counts and other.inventory.ward == inv.ward, "D35 inventory")
	Game.practice = null
	other.free()
	practice.free()

	var net := NetChampion.new()
	net.team = 0
	for mode in ["high_contrast", "red_green"]:
		TeamColors.use(mode)
		var side := 1 if mode == "high_contrast" else 2
		var row := {"kind": "camp", "name": "Hull crawler", "side": side, "at": Game.match_time + 65.0}
		net.objective_timers = [row]
		var local := ObjectiveTimers.label(row, 0)
		var classic := "Red Hull crawler" if side == 1 else "Green Hull crawler"
		check(SmartPings.feed_text("Red", "Red Alert (R) ready in 1:05") == "Red  Red Alert (R) ready in 1:05", "D53 skill names")
		check(SmartPings.objective_request(net, local) == classic, "D53 wire label")
		check(SmartPings.describe(net, SmartPings.OBJECTIVE, 0, classic) == local + " in 1:05", "D53 canonical request")
		check(SmartPings.feed_text("Red", classic + " in 1:05") == "Red  " + local + " in 1:05", "D53 localized feed")
	TeamColors.use("classic")
	net.free()

	var controller := PlayerController.new()
	var preview := WardPreview.new()
	controller._ward_preview = preview
	Game.game_over = true
	controller._process(0.0)
	check(controller._ward_preview == null, "D54 preview")
	if not preview.is_queued_for_deletion():
		preview.free()
	controller.free()
	Game.game_over = false
	var hud := Hud.new()
	hud.champ = c
	add_child(hud)
	hud.notice("Red team surrendered.")
	hud._show_post_game(0)
	check(hud._post_game._notice[0] == "Red team surrendered.", "D73 deciding surrender")
	hud.notice("Playtest note sent")
	check(hud._post_game._notice[0] == "Playtest note sent", "D73 results notice")
	hud.free()
	for map in [MatchSetup.MAP_SPIRE, MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA]:
		Game.map_id = map
		Game.team_count = MatchSetup.teams_on(map)
		var bar := TopBar.new()
		add_child(bar)
		var expected := 4 if map == MatchSetup.MAP_SPIRE else (6 if Game.team_count == 3 else 11)
		check(bar._tower_peak[Game.team_count - 1] == expected, "D75 " + map)
		bar.free()
	Game.team_count = 2
	var strip := Strip.new()
	strip.size = AllyPortraits.SIZE
	check(strip.has_method("_has_point") and not strip._has_point(Vector2(12, 12)) and strip._has_point(Vector2(145, 12)), "D76 row")
	strip.vertical = true
	strip.size = AllyPortraits.VSIZE
	check(strip.has_method("_has_point") and not strip._has_point(Vector2(12, 150)) and strip._has_point(Vector2(12, 12)), "D76 column")
	strip.free()

	var banner := SurrenderBanner.new()
	add_child(banner)
	var panel := PracticePanel.new()
	add_child(panel)
	var code := KEY_F7
	for action in ["surrender", "practice_panel", "practice_meter", "toggle_shop"]:
		var key := InputEventKey.new()
		key.keycode = code
		key.shift_pressed = true
		Keybinds.bind(action, 0, key, false)
		code += 1
	banner._process(0.0)
	panel._process(0.0)
	panel.meter_view._process(0.0)
	check(banner._start.tooltip_text.contains(Keybinds.label("surrender")), "D77 surrender")
	check(panel._tab.tooltip_text.contains(Keybinds.labels("practice_panel")), "D77 tab")
	check(panel._checks.free_items.tooltip_text.contains(Keybinds.labels("toggle_shop")), "D77 shop")
	for button in panel.meter_view.find_children("*", "Button", true, false):
		if button.text == "X":
			check(button.tooltip_text.contains(Keybinds.labels("practice_meter")), "D77 meter")
	panel.free()
	banner.free()

	Audio.enabled = true
	var heard := []
	Audio.played.connect(func(sound): heard.append(sound))
	var channel := AudioStreamPlayer3D.new()
	add_child(channel)
	Audio._end_channel_after(channel, 0.05)
	channel.free() # D56 must not log a freed lambda capture on timeout.
	Game.world = Node3D.new()
	check(Audio.play_death_moment(c, Vector3.ZERO), "D55 fixture")
	Game.world.free()
	Game.world = null
	c.free()
	await get_tree().create_timer(VoyagerMoments.BODY_GONE + 0.2).timeout
	check(not heard.has("death_vanish"), "D55 leaving match")
	print("Ingame regressions: ", failures, " failures")
	get_tree().quit(int(failures > 0))
