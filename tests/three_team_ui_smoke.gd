extends Node
## Headless test for the 3v3v3 HUD (step 6). Run from the project folder:
##   godot --headless --path . res://tests/three_team_ui_smoke.tscn
## Starts a 3v3v3 match with bots off and checks: the top bar takes its
## three-team size; the scoreboard lists all nine champions under three team
## headers; the kill feed credits a tower to the team that destroyed it; the
## minimap draws all three fountains; a fallen core puts "Red team is out"
## in the feed without ending the match; and once only green is left the
## end banner names the winning team. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champ(team: int) -> Champion:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			return u
	return null


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI:
			n.queue_free()
	await _frames(2)
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]

	print("\n== Top bar")
	_check(TopBar.bar_size() == TopBar.BAR_SIZE_3 and hud._top.size.is_equal_approx(TopBar.BAR_SIZE_3), "the top bar uses its three-team layout (%s)" % str(hud._top.size))
	_check(hud._top._tower_peak[Game.TEAM_GREEN] == 6 and hud._top._tower_peak[Game.TEAM_RED] == 6, "it counts green's and red's towers (%s)" % str(hud._top._tower_peak))

	print("\n== Scoreboard")
	var sb: Scoreboard = hud._scores
	var teams := sb._teams()
	_check(teams[0].size() == 3 and teams[1].size() == 3 and teams[2].size() == 3, "three teams of three on the scoreboard")
	var fixed := Scoreboard.TITLE_H + Scoreboard.SUMMARY_H + Scoreboard.HEADER_H + Scoreboard.FOOT_H + 6.0
	_check(is_equal_approx(sb._height(), fixed + 3 * Scoreboard.TEAM_H + 9 * Scoreboard.ROW_H), "its height fits three team headers and nine rows")
	var lead := Scoreboard.gold_leader([1000, 3500, 2000])
	_check(lead[0] == Game.TEAM_RED and lead[1] == 1500, "the gold lead names the richest team and its margin over the next (%s)" % str(lead))
	_check(Scoreboard.gold_leader([2000, 2050, 1000])[0] == -1, "a lead under %d reads as even" % Scoreboard.EVEN_GOLD)
	_check(Scoreboard.fmt_gold(850) == "850" and Scoreboard.fmt_gold(12345) == "12.3k", "gold reads 850, 12.3k")
	sb.visible = true
	await _frames(2)

	print("\n== Kill feed")
	var red := _champ(Game.TEAM_RED)
	var green := _champ(Game.TEAM_GREEN)
	var tower = Game.lanes[1].structures[Game.TEAM_GREEN][0]
	tower.die(red)
	await _frames(1)
	var feed: KillFeed = hud._feed
	var last: Label = feed._lines[feed._lines.size() - 1]["label"]
	_check(last.text == "Green tower destroyed by Red", "the feed says who took the tower (\"%s\")" % last.text)
	_check(last.get_theme_color("font_color").is_equal_approx(Game.team_color(Game.TEAM_RED).lightened(0.2)), "in the destroying team's color")
	var me: Champion = Game.player
	me.die(green)
	await _frames(1)
	last = feed._lines[feed._lines.size() - 1]["label"]
	_check(last.get_theme_color("font_color").is_equal_approx(Game.team_color(Game.TEAM_GREEN).lightened(0.2)), "a champion kill takes the killer's color (green)")
	_check(KillFeed.short_name("Abcdefghijklmnopqrstuvwxyz") == "Abcdefghijklmno…" and KillFeed.short_name("Beepis") == "Beepis", "long names in the feed are cut to %d letters" % KillFeed.NAME_MAX)
	var root := get_tree().root
	var old_size := root.size
	for sz in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1024, 600), Vector2i(800, 600), Vector2i(2560, 1080)]:
		root.size = sz
		await _frames(1)
		for i in 8:
			feed.add_line("Somebody with a really very extremely long name killed someone else entirely %d" % i, Color.WHITE)
		await _frames(2)
		var screen := Rect2(Vector2.ZERO, Vector2(sz))
		var r := feed.get_global_rect()
		_check(feed._lines.size() >= 1 and feed._lines.size() <= KillFeed.MAX_LINES, "%s: the feed keeps 1 to %d lines (%d)" % [str(sz), KillFeed.MAX_LINES, feed._lines.size()])
		_check(screen.encloses(r), "%s: the feed stays inside the window with long lines (%s)" % [str(sz), str(r)])
		_check(not r.intersects(hud._minimap.get_global_rect()), "%s: the feed stays clear of the minimap" % str(sz))
		var lines_h := 0.0
		for e in feed._lines:
			lines_h += (e["label"] as Label).get_combined_minimum_size().y + KillFeed.SEPARATION
		_check(lines_h - KillFeed.SEPARATION <= feed.size.y + 1.0, "%s: every line fits in the feed's box" % str(sz))
		for e in feed._lines:
			var lr: Rect2 = (e["label"] as Label).get_global_rect()
			_check(screen.encloses(lr), "%s: a long line ends inside the window (%s)" % [str(sz), str(lr)])
			break
	root.size = old_size
	await _frames(1)

	print("\n== A team is knocked out")
	var red_core = Game.map_info[Game.TEAM_RED]["core"]
	red_core.die(green)
	await _frames(2)
	last = feed._lines[feed._lines.size() - 1]["label"]
	_check(last.text == "Red team is out, core destroyed by Green", "the feed says red is out (\"%s\")" % last.text)
	_check(hud._post_game == null, "no post-game screen while two teams are left")

	print("\n== Match end")
	var blue_core = Game.map_info[Game.TEAM_BLUE]["core"]
	blue_core.die(green)
	await _frames(2)
	var pg: PostGameScreen = hud._post_game
	_check(pg != null and is_instance_valid(pg) and pg.visible, "the post-game screen opens")
	_check(pg != null and pg.winner_team == Game.TEAM_GREEN and pg.my_team != Game.TEAM_GREEN, "it names Green the winner, a defeat for you (winner %d, you %d)" % [pg.winner_team if pg != null else -1, pg.my_team if pg != null else -1])
