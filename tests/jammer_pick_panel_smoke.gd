extends Node
## Headless checks for the Jammer spot pick panel (ui/jammer_pick_panel.gd,
## ui/jammer_map_view.gd): five spots on each team's half, mirrored for red;
## the captain's clicks and keys, teammate pings, spectator Fog Of War, and
## the placed lock. Screenshots: tests/jammer_pick_screenshot.tscn.

var _failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var panel := JammerPickPanel.new()
	panel.size = Vector2(1000, 600)
	add_child(panel)
	await get_tree().process_frame
	var map := panel.map
	_check(map.spots.size() == 5 and panel.spot_names.size() == 5, "five Jammer spots with names")
	panel.set_time_left(30.0)
	panel.set_time_left(15.0)
	_check(is_equal_approx(panel._timer_bar.value, 0.5), "the timer bar follows a clock longer than the usual one")
	for i in map.spots.size():
		var b := map.spot_world(0, i)
		var r := map.spot_world(1, i)
		var center := Jammer.RULES.world(i, 0)
		_check(b.is_equal_approx(Vector2(center.x, center.z)), "picker matches live ring %d" % i)
		_check(b.is_equal_approx(-r), "spot %d: red's is blue's turned half a turn" % (i + 1))
		_check(b.y > b.x, "spot %d: blue's spot is on blue's half (%s)" % [i + 1, b])

	# Captain: a click on a ring or a card picks it; keys 1-5 too.
	var chosen := []
	var hovered := []
	panel.spot_chosen.connect(func(i): chosen.append(i))
	panel.spot_hovered.connect(func(i): hovered.append(i))
	panel.setup(JammerPickPanel.Role.CAPTAIN, 0)
	map.size = Vector2(500, 500)
	var at := map.to_view(map.spot_world(0, 2))
	_check(map.ring_at(at) == 2, "the map finds ring 3 under the mouse")
	_check(map.ring_at(map.to_view(map.spot_world(1, 2))) == -1, "red's rings can't be clicked by blue's captain")
	map.ring_clicked.emit(2)
	_check(chosen == [2], "clicking ring 3 picks spot 3")
	panel._cards[4].button.pressed.emit()
	_check(chosen == [2, 4], "clicking card 5 picks spot 5")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	panel._unhandled_key_input(key)
	_check(chosen.back() == 0, "key 1 picks spot 1")
	map.ring_hovered.emit(3)
	_check(hovered.back() == 3, "hovering ring 4 is reported for teammates")
	var confirmed := [0]
	panel.confirm_requested.connect(func(): confirmed[0] += 1)
	panel.set_team_state(0, 0, -1)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	panel._unhandled_key_input(enter)
	_check(confirmed[0] == 1, "Enter places the Jammer once a spot is picked")
	panel.set_placed(true)
	map.ring_clicked.emit(1)
	_check(chosen.back() == 0, "after placing, clicks don't change the spot")
	_check(panel._cards[1].button.disabled, "after placing, the cards are locked")
	_check(map.shown_teams == [0] and map.half_labels[1] == "Enemy Half", "players never see the enemy's half")
	panel.set_placed(false)

	# Teammate: clicks ping instead of picking.
	var pinged := []
	panel.spot_pinged.connect(func(i): pinged.append(i))
	panel.setup(JammerPickPanel.Role.TEAMMATE, 1)
	_check(panel.spot_name(0).ends_with("North Major Camp") and panel.spot_name(2).ends_with("East Major Camp")
			and panel.spot_name(1).ends_with("Bottom Jungle Hollow") and panel.spot_name(4).ends_with("Top Jungle Hollow")
			and panel.spot_name(1, 0).ends_with("Top Jungle Hollow"), "Jammer labels use the displayed team's directions")
	var before := chosen.size()
	map.ring_clicked.emit(3)
	_check(pinged == [3] and chosen.size() == before, "a teammate's click pings spot 4")
	_check(map.pings[1] == 3, "the ping flashes on the map")
	panel.set_team_state(1, -1, 2)
	_check(map.hovers[1] == 2, "teammates see the captain's hover")
	_check(map.shown_teams == [1] and map.half_labels[1] == "Your Half", "red players see their own half")

	# Spectator: both teams at once, Fog Of War per team.
	panel.setup(JammerPickPanel.Role.SPECTATOR, 0)
	panel.set_team_state(0, 3, -1)
	panel.set_team_state(1, -1, 4)
	_check(map.shown_teams.size() == 2, "spectators see both teams' spots with the fog off")
	_check(map.clickable_team == -1, "spectators can't pick")
	_check(not map.gold_pick, "spectators see picks in team colors")
	_check(panel._fog_buttons.size() == 3, "Fog Of War has Off, Blue View and Red View")
	var fog_events := [0]
	panel.fog_changed.connect(func(): fog_events[0] += 1)
	panel._fog_buttons[2][0].pressed.emit()
	_check(panel.fog == 1 and map.shown_teams == [1], "Red View shows only red's spot")
	_check(panel._col_status[0].text == "Hidden" and panel._col_status[1].text != "Hidden", "fog hides only the other side's status")
	_check(Game.spectate_team == -1, "the panel's fog leaves the match vision alone")
	_check(map.half_labels[0] == "Hidden From Red", "Red View labels blue's half hidden")
	_check(panel._cols[0].is_empty() and panel._cols[1].size() == 5, "Red View hides blue's list")
	panel._fog_buttons[0][0].pressed.emit()
	_check(panel.fog == -1 and map.shown_teams.size() == 2, "Off shows both again")
	_check(fog_events[0] == 2, "each switch is reported to the screen")
	_check(panel._status_text(1) == "Hovering 5" and panel._status_text(0) == "Placed", "spectator columns say what each captain is doing (a server spot is placed)")
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
