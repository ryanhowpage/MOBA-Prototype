extends Node
## Match History with made-up matches: the list, the scoreboards, a slow answer
## arriving after another match was picked, and when Watch Replay works.
##   godot --headless --path . res://tests/match_history_smoke.tscn
## With a display and a folder after "--" it saves pictures instead of only
## checking: ... --resolution 1280x720 res://tests/match_history_smoke.tscn -- /tmp/shots

class TestScreen extends MatchHistoryScreen:
	func _load() -> void:
		pass

const Account := preload("res://tests/voyager_unlock_screenshot.gd")
const Matches := preload("res://tests/fixtures/matches/history.gd")

var _dir := ""
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
		DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _shot(file: String) -> void:
	for i in 6:
		await get_tree().process_frame
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%d.png" % [file, get_viewport().size.x]))


func _run() -> void:
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Account.sign_in()
	var data := Matches.make()
	var screen := TestScreen.new()
	add_child(screen)
	screen.show_list([])
	_check(not screen._pane.visible and screen._status.text.begins_with("No online matches"), "an empty history says so")
	await _shot("empty")
	for id: String in data.matches:
		screen._known[id] = MatchHistory.tidy(data.matches[id])
	screen._shared = [data.list[0].replay, data.list[2].replay, data.list[6].replay]
	screen._asked_server = true
	screen.show_list(data.list)
	await _shot("prime")
	var details: MatchDetails = screen._details
	_check(screen._list.get_child_count() == 12 and details.table.all_rows().size() == 10, "twelve matches, ten players in the newest")
	_check(not details.replay.disabled and details.replay.text == "Watch Replay", "a shared replay can be watched")
	if get_viewport().get_visible_rect().size.x < 1500:
		details.show_view(1)
		_check(details.table.columns == MatchTable.STATS, "More Stats shows the other columns")
		await _shot("stats")
		details.show_view(0)
		await _shot("prime")
	var rect := details.table.get_global_rect()
	_check(details.table.get_minimum_size().y <= details._scroll.size.y, "a 5v5 scoreboard fits without scrolling (%s)" % rect.size)
	if DisplayServer.get_name() != "headless":
		var tips: Array = details.table._tips
		_check(tips[0][1] is ItemData and details.table._get_tooltip(tips[0][0].get_center()).contains(tips[0][1].display_name), "an item has its tooltip")
		_check(details.table._get_tooltip(Vector2(30, tips[0][0].get_center().y)).contains("Damage to Voyagers"), "a row has its breakdown")
	screen.pick(1)
	_check(details.replay.disabled and details.replay.tooltip_text.contains("no longer"), "a replay the server deleted")
	screen._asked_server = false
	screen._retrying = true
	screen._show_replay()
	_check(screen._status.text.contains("Trying again") and details.replay.disabled, "failed list lookup is retried")
	screen._retrying = false
	screen._asked_server = true
	screen._shared.append(data.list[1].replay)
	screen._show_replay()
	_check(not details.replay.disabled and not screen._status.visible, "a later list enables the replay")
	screen._unreadable[data.list[1].replay] = true
	screen._show_replay()
	_check(details.replay.text == "Download Again" and not details.replay.disabled, "bad local file offers a fresh download")
	screen.pick(2)
	_check(screen._list.get_children().filter(func(r: MatchRow) -> bool: return r.button_pressed).size() == 1, "one match is lit in the list")
	await _shot("delta")
	_check(MatchHistory.result_text(data.list[2]) == "2nd Place" and details.details.teams.size() == 3 and details.details.teams[0].players[0].you, "The Delta shows places, your team first")
	screen.pick(6)
	_check(details.replay.disabled and details.replay.tooltip_text.contains("another version"), "a replay from an older version")
	screen.pick(7)
	await _shot("bots")
	screen.pick(10)
	_check(details.replay.tooltip_text.contains("wasn't recorded"), "a match without a replay")
	screen._known.erase("match-3")
	screen.pick(3)
	_check(details.details.teams.is_empty(), "the result shows while the scoreboard loads")
	screen.pick(4)
	for i in 200:
		await get_tree().process_frame
	_check(details.details.match_id == "match-4" and not screen._status.visible, "a late answer doesn't replace the match you picked")
	screen.pick(3)
	for i in 200:
		await get_tree().process_frame
	_check(screen._status.text.begins_with("Couldn't load"), "a scoreboard that didn't load says so")
	screen._fetch = ReplayFetch.new()
	screen._fetch.queue_free()
	screen._on_downloaded(1, "", "replay_other.rrep")
	_check(screen._status.text.begins_with("Couldn't load"), "another match's replay arriving keeps this match's message")
	screen._say(MatchHistoryScreen.DOWNLOADING)
	screen._on_downloaded(0, "Failed.", "replay_other.rrep")
	_check(not screen._status.visible, "another match's failed replay says nothing here")
	screen._known.erase("match-3")
	screen.pick(3)
	screen._known["match-3"] = {"teams": []}
	for i in 200:
		await get_tree().process_frame
	_check(not screen._status.visible, "an older request failing keeps the scoreboard that loaded")
	var old := MatchHistory.tidy({"winner": 0.0, "teams": [{"team": 0.0, "players": [{"name": "Kite", "kills": 3.0}]}]})
	_check(PostGameScreen.breakdown(old.teams[0].players[0]).contains("Kite"), "a report from an older server still shows")
	_check(MatchHistory.ago(Time.get_unix_time_from_system() - 7300, true) == "2h ago" and MatchHistory.ago(Time.get_unix_time_from_system() - 100000) == "Yesterday", "how long ago")
	screen.queue_free()
	screen._on_downloaded(1, "", str(screen._matches[screen._selected].get("replay", "")))
	_check(not screen._status.visible, "a replay arriving as the screen closes doesn't start")
	await get_tree().process_frame

	var profile := ProfileScreen.new()
	add_child(profile)
	await get_tree().process_frame
	profile.find_child("MatchHistoryButton", true, false).pressed.emit()
	await _shot("offline")
	var opened := profile.get_children().filter(func(c: Node) -> bool: return c is MatchHistoryScreen)
	_check(opened.size() == 1, "the Profile opens it")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	get_viewport().push_input(esc)
	await get_tree().process_frame
	_check(is_instance_valid(profile) and profile.is_inside_tree() and not is_instance_valid(opened[0]), "Esc goes back to the Profile")
	profile.queue_free()

	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	for i in 10:
		await get_tree().process_frame
	menu.open_collection()
	await _shot("collection")
	menu._collection.find_child("MatchHistoryButton", true, false).pressed.emit()
	await get_tree().process_frame
	var over := menu.get_children().filter(func(c: Node) -> bool: return c is MatchHistoryScreen)
	_check(over.size() == 1 and not menu._collection.visible and not menu._art.visible, "the Collection's side menu opens it")
	over[0].close()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu._collection.visible and not menu._art.visible, "Back returns to the Collection")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))
