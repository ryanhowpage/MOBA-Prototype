extends Node
## Tests for the surrender vote (core/surrender_vote.gd, data/surrender_rules.tres):
##   godot --headless --path . res://tests/surrender_smoke.tscn
## Rules, no scene: votes needed per team size, no vote before the earliest
## time, a vote passes at 4 of 5 yes, fails as soon as passing is out of
## reach or time runs out, the retry wait, votes changing, players who left
## not counting, tournaments, and what each voter's client is shown. Then an
## offline 1v1 match: no Surrender button and no surrender before the
## earliest time; afterwards the button shows, counts as a HUD panel, and a
## real click on it makes the player's team lose (the other team wins).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


class VoteNet extends DedicatedServer:
	var votes: Array[bool] = []

	func send_surrender(yes: bool) -> void:
		votes.append(yes)


func _ready() -> void:
	_test_rules()
	_test_votes()
	_run_banner.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _rules() -> SurrenderRules:
	var r := SurrenderRules.new()
	r.earliest_seconds = 900.0
	r.vote_seconds = 60.0
	r.retry_seconds = 180.0
	r.yes_share = 0.7
	return r


func _test_rules() -> void:
	var shipped: SurrenderRules = load(SurrenderRules.PATH)
	_check(shipped != null and shipped.enabled, "data/surrender_rules.tres loads, surrender on")
	var r := _rules()
	var needed: Array = []
	for n in range(0, 6):
		needed.append(r.votes_needed(n))
	_check(needed == [0, 1, 2, 3, 3, 4], "votes needed for 0..5 players: %s" % str(needed))


func _test_votes() -> void:
	var v := SurrenderVote.new(_rules())
	var five := [11, 12, 13, 14, 15]
	_check(v.start(0, 11, "A", 899.0) != "", "no vote before 15:00")
	_check(v.cast(0, 11, true) != "", "can't vote with no vote running")
	_check(v.start(0, 11, "A", 900.0) == "", "a vote starts at 15:00")
	_check(v.start(0, 12, "B", 901.0) != "", "only one vote at a time per team")
	_check(v.start(1, 21, "R", 901.0) == "", "the other team can run its own vote")
	v.cast(0, 12, true)
	v.cast(0, 13, true)
	_check(v.evaluate(0, five, 905.0) == SurrenderVote.Result.NONE, "3 of 5 yes is not enough yet")
	var view := v.view(0, five, 905.0, 13)
	_check(view.active and view.yes == 3 and view.no == 0 and view.needed == 4 and view.mine == "yes" and view.by == "A"
		and absf(view.left - 55.0) < 0.01, "voters see the count, the starter, the time left and their vote: %s" % str(view))
	_check(v.view(0, five, 905.0, 15).mine == "", "a player who hasn't voted sees no vote")
	v.cast(0, 14, true)
	_check(v.evaluate(0, five, 906.0) == SurrenderVote.Result.PASSED, "4 of 5 yes passes")
	_check(not v.active(0) and v.view(0, five, 906.0, 11) == {"active": false}, "the vote is gone once settled")

	# Fails as soon as two say no (4 of 5 can't be reached).
	v.cast(1, 22, false)
	_check(v.evaluate(1, [21, 22, 23, 24, 25], 902.0) == SurrenderVote.Result.NONE, "one no still leaves 4 yes possible")
	v.cast(1, 23, false)
	_check(v.evaluate(1, [21, 22, 23, 24, 25], 903.0) == SurrenderVote.Result.FAILED, "two no fail the vote at once")
	_check(v.start(1, 21, "R", 1000.0).contains("again in"), "a failed vote makes the team wait")
	_check(v.start(1, 21, "R", 1083.0) == "", "the team can vote again after the retry wait")

	# Changing a vote, then time running out.
	v.cast(1, 21, false)
	var t := v.tally(1, [21, 22, 23])
	_check(t.yes == 0 and t.no == 1 and t.needed == 3, "a voter can change yes to no")
	v.cast(1, 21, true)
	_check(v.evaluate(1, [21, 22, 23], 1142.0) == SurrenderVote.Result.NONE, "still open before time runs out")
	_check(v.evaluate(1, [21, 22, 23], 1143.0) == SurrenderVote.Result.FAILED, "the vote fails when time runs out")

	# Players who leave don't count; their old vote is ignored.
	var w := SurrenderVote.new(_rules())
	w.start(0, 11, "A", 1000.0)
	w.cast(0, 12, true)
	_check(w.tally(0, [12, 13]).yes == 1 and w.tally(0, [12, 13]).needed == 2, "a player who left neither votes nor counts")
	_check(w.evaluate(0, [], 1001.0) == SurrenderVote.Result.NONE and not w.active(0), "a team with nobody left drops its vote")

	# A lone human with bots surrenders at once.
	var solo := SurrenderVote.new(_rules())
	solo.start(1, 7, "Solo", 950.0)
	_check(solo.evaluate(1, [7], 950.0) == SurrenderVote.Result.PASSED, "a lone human surrenders straight away")

	var c := SurrenderVote.new(_rules())
	c.start(2, 31, "G", 1000.0)
	c.cancel(2)
	_check(not c.active(2) and c.start(2, 31, "G", 1001.0) == "", "a canceled vote (team knocked out) leaves no retry wait")

	# Tournaments and the off switch.
	var r := _rules()
	var tv := SurrenderVote.new(r)
	_check(tv.start(0, 11, "A", 1000.0, true).contains("referee"), "tournament matches can't be surrendered by default")
	r.allow_in_tournament = true
	_check(tv.start(0, 11, "A", 1000.0, true) == "", "allow_in_tournament lets them")
	r.enabled = false
	_check(tv.start(1, 21, "R", 1000.0) != "", "enabled = false turns surrender off")


## The vote box an online player sees, fed a state like the server sends.
func _run_banner() -> void:
	print("\n== Vote box")
	var net := DedicatedServer.new()
	var box := SurrenderBanner.new()
	box.net = net
	add_child(box)
	await get_tree().process_frame
	var panel: PanelContainer = box.get_node("SurrenderPanel")
	_check(not panel.visible, "hidden with no vote running")
	net._surrender_state({"active": true, "by": "Ana", "yes": 2, "no": 1, "needed": 4, "voters": 5, "left": 42.0, "mine": ""})
	await get_tree().process_frame
	var text: String = box._sub.text
	_check(panel.visible and box._title.text.contains("42") and text.contains("Ana") and text.to_lower().contains("2 yes") and text.contains("4 of 5"),
		"shows the vote: %s / %s" % [box._title.text, text.replace("\n", " | ")])
	_check(text.contains(Keybinds.label("surrender")) and not box._yes.disabled and not box._no.disabled, "names the keys and both buttons work before voting")
	net._surrender_state({"active": true, "by": "Ana", "yes": 3, "no": 1, "needed": 4, "voters": 5, "left": 40.0, "mine": "yes"})
	await get_tree().process_frame
	_check(box._yes.disabled and not box._no.disabled and box._sub.text.to_lower().contains("you voted yes"), "after voting yes: Vote Yes grays out, Vote No stays")
	var was_place: String = Display.portrait_place
	Display.portrait_place = "right"
	await get_tree().process_frame
	await get_tree().process_frame
	_check(panel.offset_right < -16.0 - AllyPortraits.VSIZE.x, "with ally portraits on the right, the box moves left of them")
	Display.portrait_place = was_place
	Game.paused = true
	await get_tree().create_timer(0.3).timeout
	_check(box._title.text.contains("40"), "the countdown stops while the match is paused: %s" % box._title.text)
	Game.paused = false
	net.my_team = 0
	Game.eliminated = [0]
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not panel.visible, "hidden once our team is knocked out (3v3v3)")
	Game.eliminated = []
	await get_tree().process_frame
	net._surrender_state({"active": false})
	await get_tree().process_frame
	_check(not panel.visible, "hides when the vote ends")
	box.queue_free()
	net.free()
	_run_offline()


func _run_offline() -> void:
	print("\n== Offline match")
	Game.picked_champion = load("res://data/beepis.tres")
	Game.picked_team_size = 1
	var scene = (load("res://main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	for i in 30:
		await get_tree().process_frame
	_check(scene != null and scene.has_method("surrender") and Game.player != null, "the offline match is up")
	if scene == null or Game.player == null:
		_finish()
		return
	_check(scene.can_surrender(), "Settings offers Surrender in a running match")
	var won := [-2]
	Game.match_ended.connect(func(t: int) -> void: won[0] = t)
	var start: Button = scene.find_child("SurrenderStart", true, false)
	_check(start != null, "the match has a Surrender button")
	Game.match_time = 30.0
	for i in 3:
		await get_tree().process_frame
	_check(start != null and not start.visible, "no Surrender button before 15:00")
	scene.surrender()
	_check(not Game.game_over, "Surrender before 15:00 does nothing")
	Game.match_time = 901.0
	for i in 3:
		await get_tree().process_frame
	_check(start != null and start.visible, "the Surrender button shows from 15:00")
	if start != null:
		await _check_shop(scene._match_hud, start.get_parent())
		var at := start.get_global_rect().get_center()
		Input.warp_mouse(at)
		_motion(at)
		await get_tree().process_frame
		var hud: Hud = scene._match_hud
		_check(hud != null and hud.mouse_over_ui(), "the HUD counts the button as a panel, so the click doesn't move the Voyager")
		_click(at, true)
		_click(at, false)
	for i in 5:
		await get_tree().process_frame
	var mine: int = Game.player.team
	_check(Game.game_over and won[0] == 1 - mine, "clicking Surrender after 15:00 surrenders: the other team wins (winner %d)" % won[0])
	_check(Game.is_eliminated(mine), "the surrendering team is out")
	_check(not scene.can_surrender(), "no Surrender once the match is over")
	_finish()


func _check_shop(hud: Hud, banner: SurrenderBanner) -> void:
	var window := get_window()
	var old_mode := window.content_scale_mode
	var old_size := window.content_scale_size
	var old_place := Display.portrait_place
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = Vector2i(1920, 1080)
	Display.portrait_place = "minimap"
	Game.player.gold = 9000
	var shop := hud._shop
	shop.show()
	hud._on_shop_resize_dragged(3, 0, false)
	var item: ItemData = load("res://data/items/plated_greaves.tres")
	shop._select(item, -1)
	for i in 5:
		await get_tree().process_frame
	# Click the part of Buy that the closed-shop button would cover.
	var overlap := shop._buy.get_global_rect().intersection(banner._start.get_global_rect())
	_check(overlap.has_area() and not shop._buy.disabled, "Buy reaches the old Surrender hit area")
	_check(not banner._start.visible, "opening the shop hides Surrender")
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = overlap.get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await get_tree().process_frame
	_check(Game.player.inventory.has_item(item.id) and not Game.game_over, "clicking Buy buys Armored Thrusters and keeps the match running")

	var net := VoteNet.new()
	banner.net = net
	net.surrender_state = {"active": true, "left": 40.0}
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		window.content_scale_size = resolution
		var fits := true
		for place in Display.PORTRAIT_PLACES:
			Display.portrait_place = place
			for cols in range(ShopPanel.MIN_COLUMNS, ShopPanel.MAX_COLUMNS + 1):
				for height in [0.0, ShopPanel.MIN_HEIGHT, float(resolution.y)]:
					hud._on_shop_resize_dragged(cols, height, false)
					await get_tree().process_frame
					await get_tree().process_frame
					var rect := banner._panel.get_global_rect()
					fits = fits and banner._panel.visible and rect.size.x >= SurrenderBanner.SIZE.x \
						and is_equal_approx(rect.position.x, maxf(8.0, shop.get_global_rect().position.x - 8.0 - rect.size.x)) \
						and rect.end.x <= shop._d_box.get_global_rect().position.x
		_check(fits and window.get_visible_rect().size == Vector2(resolution), "full-size vote clears the details column at %s" % resolution)
	# E115: send actual pointer events through the viewport, including over shop tiles.
	var old_factor := window.content_scale_factor
	var shop_clicks := [0]
	for control in [shop] + shop.find_children("*", "Control", true, false):
		control.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton:
				shop_clicks[0] += 1)
	for resolution in [Vector2i(1108, 900), Vector2i(1304, 1080), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		window.content_scale_size = resolution
		for percent in [90, 100, 200]:
			window.content_scale_factor = percent / 100.0
			var cols := 4 if resolution.x == 1304 else 3
			hud._on_shop_resize_dragged(cols, 0, false)
			for frame in 5:
				await get_tree().process_frame
			var rect := banner._panel.get_global_rect()
			var details := shop._d_box.get_global_rect()
			var tag := "E115 %s at %d%%" % [resolution, percent]
			_check(banner._panel.scale == Vector2.ONE and rect.end.x <= details.position.x
				and window.get_visible_rect().encloses(rect) and (percent != 100 or shop._columns == cols),
				tag + " full vote clear of Buy: %s / %s" % [rect, details])
			net.votes.clear()
			for button in [banner._yes, banner._no]:
				for down in [true, false]:
					var click := InputEventMouseButton.new()
					click.button_index = MOUSE_BUTTON_LEFT
					click.pressed = down
					click.position = button.get_global_rect().get_center()
					click.global_position = click.position
					get_viewport().push_input(click, true)
					await get_tree().process_frame
			_check(net.votes == [true, false] and shop_clicks[0] == 0, tag + " only Vote Yes and Vote No receive clicks")
	window.content_scale_factor = old_factor
	banner.net = null
	net.free()
	shop.hide()
	Display.portrait_place = old_place
	window.content_scale_size = old_size
	window.content_scale_mode = old_mode
	for i in 3:
		await get_tree().process_frame
	_check(banner._start.visible, "closing the shop restores Surrender")


func _motion(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
