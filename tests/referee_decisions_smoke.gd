extends Node

class Decisions extends "res://ui/referee_decisions.gd":
	var calls := []

	func _send_remake(reason: String) -> void:
		calls.append(["remake", reason])

	func _send_winner(team: int) -> void:
		calls.append(["winner", team])


var failures := 0


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _ready() -> void:
	var server := DedicatedServer.new()
	server.lobby = {"referee": false, "spectator": false, "in_match": true,
		"team_count": 3, "comp": {"draft": "tournament"}}
	Game.team_labels = ["Sun", "Moon", "Stars"]
	var controls := Decisions.new()
	controls.net = server
	add_child(controls)
	check(not controls.visible, "hidden for players")
	server.lobby.spectator = true
	controls._sync()
	check(not controls.visible, "hidden for ordinary spectators")
	server.lobby.referee = true
	server.lobby.in_match = false
	controls._sync()
	check(not controls.visible, "hidden between matches")
	server.lobby.in_match = true
	controls._sync()
	check(controls.visible, "referee can see controls")
	var remake := controls.get_child(0) as Button
	var award := controls.get_child(1) as Button
	check(remake.focus_mode == Control.FOCUS_NONE and award.focus_mode == Control.FOCUS_NONE, "decision openers leave Space for free camera after Cancel")
	remake.pressed.emit()
	check(controls.calls.is_empty(), "remake waits for confirmation")
	controls._confirm.pressed.emit()
	check(controls.calls == [["remake", ""]], "early remake")
	remake.pressed.emit()
	Game.match_time = 180.0
	controls._confirm.pressed.emit()
	check(controls.calls.size() == 1 and controls._confirm.disabled, "deadline requires an explicit reason")
	controls._choices.select(1)
	controls._choices.item_selected.emit(1)
	controls._confirm.pressed.emit()
	check(controls.calls.back() == ["remake", "bug"], "late bug remake")
	Game.match_time = 30.0
	remake.pressed.emit()
	var victim := Champion.new()
	victim.is_champion = true
	controls._on_death(victim, null)
	victim.free()
	controls._confirm.pressed.emit()
	check(controls._confirm.disabled and controls.calls.size() == 2, "first death invalidates early confirmation")
	controls._dialog.hide()
	for count in [2, 3]:
		server.lobby.team_count = count
		award.pressed.emit()
		check(controls._choices.item_count == count + 1 and controls._confirm.disabled, "team choice required")
		controls._choices.select(count)
		controls._choices.item_selected.emit(count)
		check(controls._title.text.contains(Game.team_name(count - 1)), "confirm named team")
		controls._confirm.pressed.emit()
		check(controls.calls.back() == ["winner", count - 1], "zero-based winner")
	award.pressed.emit()
	controls._choices.select(1)
	controls._choices.item_selected.emit(1)
	server.lobby.referee = false
	controls._confirm.pressed.emit()
	check(not controls._dialog.visible and controls.calls.size() == 4, "role loss cancels pending decision")
	server.free()
	print("Referee decisions failures: ", failures)
	get_tree().quit(int(failures > 0))
