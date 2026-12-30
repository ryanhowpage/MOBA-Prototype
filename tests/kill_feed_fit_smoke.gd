extends Node
## Headless test: the kill feed stays on screen in every mode. Run from the
## project folder:
##   godot --headless --path . res://tests/kill_feed_fit_smoke.tscn
## Starts a match on Relay Prime (5v5), The Spire (1v1) and The Delta (3v3v3)
## with bots off, resizes the window from 800x600 up to 2560x1080 (plus a
## tall portrait one), fills the feed with long lines and long names, and
## checks the feed and every line stay inside the window and clear of the
## minimap, at most KillFeed.MAX_LINES lines show and each fits its box.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SIZES := [Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1024, 600),
		Vector2i(900, 720), Vector2i(1024, 520), Vector2i(800, 600), Vector2i(2560, 1080), Vector2i(720, 1280)]
const LONG := "Somebody with a really very extremely long name killed someone else entirely"

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_mode := setup.mode
	var old_size := get_tree().root.size
	for m in [["Relay Prime 5v5", MatchSetup.Mode.CLASSIC, 5], ["The Spire 1v1", MatchSetup.Mode.CLASSIC, 1],
			["The Delta 3v3v3", MatchSetup.Mode.THREE_TEAMS, 3]]:
		await _run(m[0], m[1], m[2])
	setup.mode = old_mode
	get_tree().root.size = old_size
	print("\n== Title Case")
	_check(CaptureReactor.open_notice() == "The Reactor Is Online at the Center: Hold Its Ring Alone to Capture It", "Reactor opening uses Title Case")
	_check(TeamSystems.drone_wave_notice(2) == "Salvage Drones Have Spawned in the River", "two-team drone notice")
	_check(TeamSystems.drone_wave_notice(3) == "Salvage Drones Have Spawned in the Next Pocket", "three-team drone notice")
	for pair in [["%s killed %s", "%s Killed %s"], ["%s tower destroyed by %s", "%s Tower Destroyed by %s"],
			["Nobody killed the Leviathan", "Nobody Killed the Leviathan"],
			["%s killed the Leviathan (+%d gold)", "%s Killed the Leviathan (+%d Gold)"],
			["%s Leviathan siege: +%d%% structure damage (%d s)", "%s Leviathan Siege: +%d%% Structure Damage (%d s)"],
			["  (+%d bounty)", "  (+%d Bounty)"], ["a tower", "A Tower"]]:
		_check(KillFeed.title_case(pair[0]) == pair[1], "title_case(\"%s\") = \"%s\" (got \"%s\")" % [pair[0], pair[1], KillFeed.title_case(pair[0])])
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run(title: String, mode: int, size: int) -> void:
	print("\n== %s" % title)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI:
			n.queue_free()
	await _frames(2)
	_check(title.begins_with(Game.map_name()), "%s: the match is on %s" % [title, Game.map_name()])
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var feed: KillFeed = hud._feed
	var root := get_tree().root
	for sz in SIZES:
		root.size = sz
		await _frames(1)
		for expanded in [true, false]:
			hud._set_help_expanded(expanded)
			for i in 8:
				feed.add_line("%s %d" % [LONG, i], Color.WHITE)
			# A champion kill with long names on both sides.
			feed.add_line(KillFeed.title_case("%s killed %s") % [KillFeed.short_name("Abcdefghijklmnopqrstuvwxyz"), KillFeed.short_name("ZyxwvutsrqponmlkjihgfedcbA")], Color.WHITE)
			await _frames(2)
			var tag := "%s %dx%d help=%s" % [title, sz.x, sz.y, expanded]
			var screen := Rect2(Vector2.ZERO, Vector2(sz))
			var r := feed.get_global_rect()
			var mid := hud.get_viewport().get_visible_rect().get_center()
			_check(absf(r.get_center().x - mid.x) < 1.0, "%s: announcements are centered across the screen" % tag)
			if sz.x >= 1280 and sz.y >= 720:
				_check(r.get_center().y <= sz.y * 0.34 and r.position.y >= TopBar.bar_size().y, "%s: announcements sit in the upper third, under the top bar (%s)" % [tag, str(r)])
			_check(feed._lines.size() >= 1 and feed._lines.size() <= KillFeed.MAX_LINES, "%s: 1 to %d lines show (%d)" % [tag, KillFeed.MAX_LINES, feed._lines.size()])
			_check(screen.encloses(r), "%s: the feed is inside the window (%s)" % [tag, str(r)])
			_check(not r.intersects(hud._objective_status.get_global_rect()), "%s: the feed is clear of the objective status" % tag)
			_check(not r.intersects(hud._minimap.get_global_rect()), "%s: the feed is clear of the minimap (%s vs %s)" % [tag, str(r), str(hud._minimap.get_global_rect())])
			_check(not hud._help_scroll.visible or not r.intersects(hud._help_scroll.get_global_rect()), "%s: controls clear the feed" % tag)
			_check(not r.intersects(hud._recall.get_global_rect()), "%s: recall clears the feed" % tag)
			var lines_h := -float(KillFeed.SEPARATION)
			var inside := true
			for e in feed._lines:
				var l: Label = e["label"]
				lines_h += l.get_combined_minimum_size().y + KillFeed.SEPARATION
				inside = inside and screen.encloses(l.get_global_rect()) and r.encloses(l.get_global_rect())
			_check(lines_h <= feed.size.y + 1.0, "%s: every line fits in the feed's height" % tag)
			_check(inside, "%s: every line ends inside the feed and the window" % tag)
			if not expanded and sz.y >= 720 and sz.x >= 900:
				_check(r.size.x >= Hud.FEED_WIDTH - 0.5 and r.size.x <= Hud.FEED_WIDE + 0.5 and r.get_center().y <= sz.y * 0.34, "%s: collapsed Controls leave room for the full feed" % tag)
			hud.set_process(false)
			hud._respawn.show()
			await _frames(2)
			_check(not feed.get_global_rect().intersects(hud._respawn.get_global_rect()), "%s: feed clears the respawn countdown without a banner" % tag)
			hud._respawn.hide()
			hud.set_process(true)
	root.size = Vector2i(1920, 1080)
	await _frames(2)
	var lev := KillFeed.title_case("%s killed the Leviathan (+%d gold)") % ["Blue", 150]
	feed.add_line(lev, Color.WHITE)
	await _frames(2)
	var lev_label: Label = feed._lines[-1]["label"]
	_check(lev_label.get_line_count() == 1, "%s 1920x1080: the Leviathan kill line fits on one row (%d rows)" % [title, lev_label.get_line_count()])
	_check(feed.get_global_rect().encloses(lev_label.get_global_rect()), "%s: the Relay Leviathan kill line stays inside the feed" % title)
	feed.add_line(KillFeed.title_case("%s killed %s") % [KillFeed.short_name("Abcdefghijklmnopqrstuvwxyz"), KillFeed.short_name("ZyxwvutsrqponmlkjihgfedcbA")], Color.WHITE)
	await _frames(2)
	_check((feed._lines[-1]["label"] as Label).text == "Abcdefghijklmno… Killed Zyxwvutsrqponml…", "%s: long names are cut to %d letters" % [title, KillFeed.NAME_MAX])
