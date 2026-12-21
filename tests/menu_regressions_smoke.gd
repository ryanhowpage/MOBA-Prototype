extends Node
## Exercise the real menu callbacks without connecting or starting a match.
class SelectionHost extends "res://core/main.gd":
	func _ready() -> void:
		pass

	func _start_match() -> void:
		pass


var failed := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", message)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres").duplicate()
	select.reactor_saves = false
	add_child(select)
	select._set_team_size(5)
	select._confirm()
	var bot: Dictionary = select._bot_controls[0][1]
	select._refresh()
	_check(select._mode_pick.disabled and select._random_box.disabled and bot.champ.disabled
			and bot.lane.disabled and select._start.disabled, "Jammer locks setup through refresh")
	select._close_jammer()
	_check(not select._mode_pick.disabled and not bot.lane.disabled and not select._random_box.disabled,
			"Back restores setup controls")
	select.queue_free()
	await get_tree().process_frame
	print("MENU REGRESSIONS: ", failed)
	get_tree().quit(1 if failed else 0)
