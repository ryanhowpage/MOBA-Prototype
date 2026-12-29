extends Node
## Headless test for the in-match playtest note (F3, ui/playtest_note.gd,
## core/playtest_reports.gd), offline:
##   godot --headless --path . res://tests/playtest_note_smoke.tscn
## With a display it also checks F3 takes a real screenshot; give a path to
## keep a copy of it:  godot --path . res://tests/playtest_note_smoke.tscn -- /tmp/shot.jpg
## Checks: the controls reminder names the key; F3 opens the note box; typing
## goes into the box and never reaches the match (Q doesn't cast, F1 doesn't
## restart, Esc closes the box instead of opening the leave prompt); Enter
## saves the note with the player, Voyager, map and match time, writes the
## .txt, notes.jsonl and index.html; the cooldown stops a second note right
## away; an empty box just closes; and a JPEG screenshot is saved and shown
## in index.html. With a display it also checks the mouse is kept inside the
## window during the match and freed on Alt+Tab and on leaving. The online path (the server saving notes) is checked by
## tests/server_smoke.gd.
## Prints PASS/FAIL lines; exits 1 on any failure.

const PLAYTEST_NOTICE := "Playtest: click Send Note"

var _failures := 0
var _dir := ""


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1280, 720)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_dir = "user://test_playtest_reports_%d" % Time.get_ticks_usec()
	PlaytestReports.folder_override = _dir
	await _run()
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	_cleanup()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _cleanup() -> void:
	var d := DirAccess.open(_dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	DirAccess.remove_absolute(_dir)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(k: Key, unicode := 0) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.unicode = unicode if pressed else 0
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _feed_has(hud: Hud, part: String) -> bool:
	for e in hud._feed._lines:
		if part.to_lower() in (e["label"] as Label).text.to_lower():
			return true
	return false


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main = get_tree().current_scene
	var hud: Hud = null
	for c in main.get_children():
		if c is Hud:
			hud = c
	if hud == null:
		_check(false, "the match has a HUD")
		return
	var champ = hud.champ
	# Learn Q so a stray Q press would cast it.
	champ.ranks["Q"] = 1
	await _frames(5)

	_check(_feed_has(hud, PLAYTEST_NOTICE) == BuildChannel.is_dev(), "only the DEV client shows the first-match playtest notice")
	hud._show_basics()
	await _frames(2)
	_check(hud._help.get_line_count() == 3 and "Basics" in hud._help.text, "Basics fits in three lines at 1280x720")
	hud._basics_tween.custom_step(59.0)
	_check("Basics" in hud._help.text, "Basics stays visible for the first minute")
	hud._basics_tween.custom_step(1.5)
	_check(hud._help.text.replace(" ", " ") == "F2: Controls", "Basics fades to the folded hint")
	hud._show_basics()
	await _key(KEY_F2)
	_check(hud._basics_tween == null and hud._help_expanded, "F2 dismisses Basics and opens all controls")
	_check(not hud._help.text.contains("F3"), "the controls list no longer names F3 (the Send Note button does it)")
	_check(hud._controls_button.button_pressed, "the Controls button shows the list is open")
	hud._controls_button.pressed.emit()
	_check(not hud._help_expanded and not hud._help_scroll.visible, "the Controls button folds the list away")
	hud._controls_button.pressed.emit()
	_check(hud._help_expanded and hud._help_scroll.visible, "the Controls button opens it again")
	hud._shop.show()
	await _frames(2)
	_check(not hud._help_scroll.visible, "the shop hides the open Controls list")
	hud._shop.hide()
	await _frames(2)
	_check(hud._help_scroll.is_visible_in_tree() and hud._controls_card.is_visible_in_tree(), "closing the shop brings the Controls list back")
	_check(hud._note_button.visible == BuildChannel.is_dev(), "Send Note shows only in the DEV client")
	_check(hud._menu_button.visible, "the Menu button is on the HUD")
	var corner_was := hud._note_button.visible
	hud._note_button.visible = true
	await _frames(1)
	for b in [hud._note_button, hud._controls_button, hud._menu_button]:
		var r: Rect2 = b.get_global_rect()
		get_viewport().warp_mouse(r.get_center())
		Input.parse_input_event(_motion(r.get_center()))
		await _frames(1)
		_check(hud.mouse_over_ui(), "%s counts as HUD, so a right-click there never moves your Voyager" % b.name)
	hud._note_button.visible = corner_was

	await _key(KEY_F3)
	_check(hud._note.is_open(), "F3 opens the playtest note box")
	var note: PlaytestNote = hud._note
	_check(note.line.has_focus(), "the text box has the keyboard")
	_check(champ.can_cast("Q"), "Q is ready before typing")
	await _key(KEY_Q, "q".unicode_at(0))
	_check(note.line.text == "q", "typing goes into the box")
	_check(champ.cooldowns["Q"] <= 0.0, "typing Q doesn't cast the ability")
	await _key(KEY_F1)
	_check(get_tree().current_scene == main and is_instance_valid(main), "F1 while typing doesn't restart the match")
	await _key(KEY_ESCAPE)
	_check(not hud._note.is_open(), "Esc closes the box")
	var prompt := false
	for c in main.get_children():
		if c is LeavePrompt:
			prompt = true
	_check(not prompt, "Esc in the box doesn't open the leave prompt")
	_check(PlaytestReports.load_all(_dir).is_empty(), "a canceled note isn't saved")

	await _key(KEY_F3)
	_check(hud._note.is_open(), "F3 opens the box again")
	await _key(KEY_ENTER)
	_check(not hud._note.is_open(), "Enter on an empty box just closes it")
	_check(PlaytestReports.load_all(_dir).is_empty(), "an empty note isn't saved")

	Game.match_time = 125.0
	await _key(KEY_F3)
	note.line.text = "Tower shot <me> through the wall"
	await _key(KEY_ENTER)
	_check(not hud._note.is_open(), "Enter sends and closes the box")
	var recs := PlaytestReports.load_all(_dir)
	_check(recs.size() == 1, "the note is saved (%d)" % recs.size())
	if recs.size() == 1:
		var r: Dictionary = recs[0]
		var d: Dictionary = r.details
		_check(r.note == "Tower shot <me> through the wall", "the text is kept")
		_check(d.get("Voyager", "") == champ.data.display_name, "the Voyager is attached (%s)" % d.get("Voyager", ""))
		_check(d.get("Map", "") == Game.map_name(), "the map is attached (%s)" % d.get("Map", ""))
		_check(d.get("Match time", "") == "02:05", "the match time is attached (%s)" % d.get("Match time", ""))
		_check(str(d.get("Player", "")) != "", "the player name is attached")
		_check(str(d.get("Client build", "")).contains("protocol"), "the build version is attached")
		_check(FileAccess.file_exists(_dir.path_join(r.file)), "the .txt is written")
		var txt := FileAccess.get_file_as_string(_dir.path_join(r.file))
		_check(txt.contains("Voyager: ") and txt.contains("Tower shot"), "the .txt has the details and the note")
		var html := FileAccess.get_file_as_string(_dir.path_join(PlaytestReports.INDEX_NAME))
		_check(html.contains("Tower shot &lt;me&gt;"), "index.html lists the note, escaped")
		if DisplayServer.get_name() != "headless":
			var jpg_path := _dir.path_join(str(r.screenshot))
			var size := FileAccess.get_file_as_bytes(jpg_path).size() if str(r.screenshot) != "" else 0
			_check(size > 1000, "with a display, F3 takes a screenshot of the match (%d KB)" % (size / 1024))
			if size > 1000 and OS.get_cmdline_user_args().size() > 0:
				DirAccess.copy_absolute(jpg_path, OS.get_cmdline_user_args()[0])
	_check(_feed_has(hud, "Playtest note saved"), "the feed says where it was saved")

	await _key(KEY_F3)
	_check(not hud._note.is_open(), "a second note right away waits for the cooldown")
	_check(_feed_has(hud, "another playtest note in"), "the feed says how long to wait")

	# Screenshot handling (headless has no picture, so feed one in).
	var img := Image.create(320, 180, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.4, 0.8))
	var jpg := img.save_jpg_to_buffer(0.7)
	_check(PlaytestReports.valid_jpg(jpg), "a JPEG passes the check")
	_check(not PlaytestReports.valid_jpg("not a jpeg".to_utf8_buffer()), "other bytes don't")
	var path := PlaytestReports.save("With picture", {"Player": "Tester / 1"}, jpg)
	_check(path.get_file().contains("Tester___1"), "file names are made safe (%s)" % path.get_file())
	var shot := path.get_basename() + ".jpg"
	_check(FileAccess.file_exists(shot), "the screenshot is saved next to the note")
	var html2 := FileAccess.get_file_as_string(_dir.path_join(PlaytestReports.INDEX_NAME))
	_check(html2.contains(shot.get_file()) and html2.find("With picture") < html2.find("Tower shot"), "index.html shows the screenshot, newest first")
	_check(PlaytestReports.clean_text("x".repeat(900)).length() == PlaytestReports.MAX_TEXT, "long notes are capped")

	var server := DedicatedServer.new()
	for message_text in ["first async", "last async"]:
		var saved := PlaytestReports.save(message_text, {}, PackedByteArray(), false)
		server._pending_indexes[saved.get_base_dir()] = true
		server._poll_indexes()
	server._poll_indexes(true)
	var rebuilt := FileAccess.get_file_as_string(_dir.path_join(PlaytestReports.INDEX_NAME))
	_check(rebuilt.contains("last async") and rebuilt.find("last async") < rebuilt.find("first async"), "the server drains queued index writes newest first")
	server.free()

	# The mouse stays inside the window during the match (needs a display).
	if DisplayServer.get_name() != "headless":
		hud._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		_check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "the mouse is kept inside the window in a match")
		hud._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Alt+Tab frees the mouse")
		hud._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		_check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "coming back keeps it inside again")
		get_tree().change_scene_to_file("res://menu.tscn")
		await _frames(10)
		_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "leaving the match frees the mouse")

	# A second match in the same process keeps the F2 preference and skips the DEV notice.
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var next_hud: Hud = get_tree().current_scene.find_children("*", "Hud", true, false)[0]
	_check(next_hud._help_expanded and next_hud._basics_tween == null, "the next match restores the F2 preference")
	_check(not _feed_has(next_hud, PLAYTEST_NOTICE), "the next match skips the playtest notice")


func _motion(at: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	return e
