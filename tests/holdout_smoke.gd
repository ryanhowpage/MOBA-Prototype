extends Node
## Holdout (co-op survival), run by hand, one step at a time:
##   godot --headless --path . res://tests/holdout_smoke.tscn
## The waves and who pays what, the breaks and Ready, the 75 second rule and a
## boss holding it back, relic picks, The Shell's moving doors, the Reactor, a
## fallen teammate brought back, a tower's ruin, winning and losing, what opens
## the next map and Hard, and the screens: map screen, match HUD, break window
## and results.

const SAVE := "user://holdout_smoke.cfg"

var _failed := 0
var _checks := 0
var _match = null


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FAIL ", what)


func _run() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	MatchEnding.enabled = false
	HoldoutProgress.use_file(SAVE)
	_forget()
	_rules()
	_progress()
	await _map_screen()
	_forget()
	await _open_match(2)
	_waves()
	await _break_window()
	_relics()
	_doors()
	var rails: Array[int] = HoldoutRails.dashes_off_the_deck()
	_check(rails[0] > 100 and rails[1] == 0, "a dash over the rail ends on the deck (%d of %d did not)" % [rails[1], rails[0]])
	var home: Vector3 = Game.player.global_position
	var ring := HoldoutMap.poly(Game.map_info.trick.map.layout().rails[0])
	var beyond := Vector3(ring[0].x, 0, ring[0].y) * 1.02
	Game.player.global_position = beyond
	_dir().tick(0.0)
	_check(not Game.on_floor(beyond) and Game.on_floor(Game.player.global_position) and Game.flat_dist(beyond, Game.player.global_position) < 4.0, "whoever is pressed over the rail steps back onto the deck")
	Game.player.global_position = home
	var drone := _dir().land("salvage_drone", 0)
	drone.global_position = beyond
	_dir().tick(0.0)
	_check(drone.flies() and drone.global_position == beyond, "a flying enemy may cross the rail")
	_dir().foes.erase(drone)
	Game.unregister(drone)
	drone.queue_free()
	_reactor()
	_revive()
	_ruin()
	await _win()
	await _open_match(1)
	await _lose()
	_forget()
	_finish()


func _finish() -> void:
	print("holdout_smoke: %d checks, %d failures" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _forget() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	HoldoutProgress.use_file(SAVE)


func _rules() -> void:
	var r := HoldoutRules.get_rules()
	_check(r.wave_count() == 20, "twenty waves")
	_check(r.maps.map(func(m): return m.id) == ["shell", "freighter", "well", "garden"], "four maps in the order they open")
	_check(r.gold_for(1) == 230 and r.gold_for(20) == 1100, "wave 1 pays 230, wave 20 pays 800 and 300 for its boss")
	_check(is_equal_approx(r.level_after(20), 17.0), "level 17 after the last wave")
	_check(r.boss(5) != "" and r.boss(10) != "" and r.boss(15) != "" and r.boss(20) != "" and r.boss(6) == "", "bosses on 5, 10, 15 and 20")
	for w in range(1, 21):
		for id in r.crowd(w, 5):
			_check(ResourceLoader.exists(HoldoutBreak.FOES % id), "wave %d: a picture of %s" % [w, id])
			_check(r.crowd(w, 1).get(id, 0) >= 1 and r.crowd(w, 1)[id] <= r.crowd(w, 5)[id], "wave %d: fewer %s for one player" % [w, id])
	_check(r.hp_mult(20, false) > r.hp_mult(1, false) and r.hp_mult(1, true) > r.hp_mult(1, false), "later waves and Hard are tougher")


func _progress() -> void:
	_check(HoldoutProgress.is_open("shell") and not HoldoutProgress.is_open("freighter"), "only The Shell is open at first")
	_check(HoldoutProgress.held("shell", false, 9).is_empty(), "wave 9 opens nothing")
	var got := HoldoutProgress.held("shell", false, 10)
	_check(got.get("map") != null and got.map.id == "freighter" and not got.has("hard"), "wave 10 opens The Freighter")
	_check(HoldoutProgress.held("shell", false, 11).is_empty(), "it opens once")
	_check(HoldoutProgress.held("shell", false, 20).get("hard", false), "wave 20 opens Hard")
	HoldoutProgress.use_file(SAVE)
	_check(HoldoutProgress.is_open("freighter") and HoldoutProgress.hard_open("shell") and not HoldoutProgress.hard_open("freighter"), "it is saved")
	_check(HoldoutProgress.best("shell", false) == 20 and HoldoutProgress.best("shell", true) == 0, "the best wave is saved by difficulty")
	_check(not HoldoutProgress.is_open("well"), "The Well stays shut")


func _map_screen() -> void:
	_forget()
	var page := HoldoutMaps.new()
	add_child(page)
	page.fit(Vector2(1200, 700))
	await get_tree().process_frame
	var asked := []
	page.play.connect(func(id, hard): asked.append([id, hard]))
	_check(page._cards.size() == 4, "four cards")
	# A 1280 x 720 window leaves the map screen this much.
	page.fit(Vector2(827, 580))
	await get_tree().process_frame
	await get_tree().process_frame
	for l: Label in page.find_children("*", "Label", true, false):
		if l.clip_text:
			var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			_check(wide <= l.size.x, "\"%s\" fits its card (%d of %d px)" % [l.text, wide, l.size.x])
	page._cards.freighter.pressed.emit()
	_check(page._go.disabled and page._go.text == "Locked", "a locked map can't be played")
	page._on_go()
	page._cards.shell.pressed.emit()
	_check(not page._go.disabled and page._hard.disabled, "The Shell can, on Normal only")
	page._on_go()
	_check(asked == [["shell", false]], "the button asks for The Shell on Normal")
	HoldoutProgress.held("shell", false, 20)
	page.refresh()
	_check(not page._hard.disabled, "Hard is open after wave 20")
	for m in HoldoutRules.get_rules().maps:
		if not m.built():
			HoldoutProgress._file().set_value("open", m.id, true)
			page.refresh()
			page._cards[m.id].pressed.emit()
			_check(page._go.disabled and page._go.text == "Coming Soon", "%s is open but not built, and says so" % m.display_name)
	page._cards.shell.pressed.emit()
	page.queue_free()


func _open_match(size: int) -> void:
	if _match != null:
		_match.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.picked_holdout = "shell"
	Game.picked_holdout_hard = false
	Game.picked_team_size = size
	Game.picked_champion = ChampionSelect.find_champions()[0]
	_match = load(HoldoutMatch.SCENE).instantiate()
	get_tree().root.add_child(_match)
	while not _match._started:
		await get_tree().process_frame
	# From here the test moves the clock.
	_match._started = false
	for c in _match.get_children():
		if c is HoldoutBot:
			c.process_mode = Node.PROCESS_MODE_DISABLED


func _dir() -> HoldoutDirector:
	return _match.director


func _clear_wave() -> void:
	for k in 400:
		if _dir().phase != "wave":
			return
		for f in _dir().foes.duplicate():
			if is_instance_valid(f) and f.alive:
				f.die(Game.player)
		_dir().tick(0.7)
	_check(false, "wave %d can be cleared" % _dir().wave)


func _skip_to(wave: int) -> void:
	while _dir().wave < wave:
		_dir().break_left = 0.0
		_dir().tick(0.1)
		if _dir().wave < wave:
			_clear_wave()


func _waves() -> void:
	var d := _dir()
	_check(Game.holdout == d and d.players == 2 and Game.voyagers.size() == 2, "two Voyagers")
	_check(Game.player.gold == 500, "500 gold to start")
	_check(d.phase == "break" and d.break_left > 25.0, "it starts with a break")
	d.set_ready(Game.player)
	d.tick(0.1)
	_check(d.phase == "break", "one Ready of two is not enough")
	d.set_ready(Game.voyagers[1])
	d.tick(0.1)
	_check(d.phase == "wave" and d.wave == 1, "both Ready starts wave 1")
	var planned := 0
	for at in d.plan(1):
		for id in d.plan(1)[at]:
			planned += d.plan(1)[at][id]
	_check(d.left() == planned, "what the break shows is what lands")
	var gold: Array = Game.voyagers.map(func(c): return c.gold)
	_clear_wave()
	_check(d.phase == "break" and d.cleared == 1, "wave 1 cleared")
	_check(is_equal_approx(d.break_left, 20.0), "20 seconds of break")
	for i in 2:
		_check(roundi(Game.voyagers[i].gold - gold[i]) == 230, "Voyager %d is paid 230, kills pay nothing (%s)" % [i, Game.voyagers[i].gold - gold[i]])
	d.break_left = 0.0
	d.tick(0.1)
	for k in 76:
		d.tick(1.0)
	_check(d.wave == 3, "the next wave lands after 75 seconds (wave %d)" % d.wave)
	_check(d.cleared == 2, "and the one before is paid")
	_clear_wave()
	_skip_to(5)
	for k in 90:
		d.tick(1.0)
	_check(d.wave == 5 and d.boss_alive() and d.next_in() < 0.0, "a boss holds the next wave back")
	_check(d.foes.size() <= d.rules.max_alive, "never more than 40 at once")
	_check(d.boss.elite and d.boss.counts_as_voyager(), "the boss counts as an enemy Voyager")


func _break_window() -> void:
	var d := _dir()
	var doors: MovingDoors = Game.map_info.trick
	var before := doors.current
	_clear_wave()
	_check(d.boss_kills == 1 and is_equal_approx(d.break_left, 30.0), "30 seconds of break after a boss")
	_check(doors.current != before, "the doors moved")
	_check(d.offers.size() == 2 and d.offers[Game.player].size() == 3, "three relics for everyone")
	var hud = _match._match_hud
	hud._next_read = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	hud._break.refresh()
	_check(hud._break.visible and hud._break._relics.visible and not hud._break._landings.visible, "the window shows the relics first")
	# A talent waits on the left: the window steps aside for it.
	var was: Vector2i = get_window().size
	while Game.player.pending_talent_tier() == null:
		Game.player.gain_xp(Game.player.xp_to_next())
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080)]:
		get_window().size = size
		for i in 4:
			hud._next_read = 0.0
			await get_tree().process_frame
		var box: Rect2 = hud._break.get_global_rect()
		_check(hud._talents.visible and hud._break.visible and not box.intersects(hud._talents.get_global_rect()), "at %s the window is clear of the talent choice" % size)
		_check(get_viewport().get_visible_rect().encloses(box), "and on the screen")
	get_window().size = was


func _relics() -> void:
	var d := _dir()
	var card: Array = d.offers[Game.player][1]
	_check(d.pick_relic(Game.player, 1) and Game.player.relic == card[0] and Game.player.relic_tier == 1, "the picked relic is worn")
	_check(not d.pick_relic(Game.player, 0), "only one pick")
	var mate = Game.voyagers[1]
	d.offers_until = Game.match_time - 1.0
	d.tick(0.01)
	_check(mate.relic != null and d.offers.is_empty(), "the first card is taken when the time is up")
	_match._match_hud._break.refresh()
	_check(_match._match_hud._break._landings.visible, "then the next wave")
	_skip_to(10)
	_clear_wave()
	var again: Array = d.offers[Game.player].filter(func(c): return c[0].id == Game.player.relic.id)
	_check(again.size() == 1 and again[0][1] == 2, "the same relic comes back stronger")
	_check(HoldoutProgress.is_open("freighter") and _match.opened.get("map") != null, "beating wave 10 opened The Freighter")


func _doors() -> void:
	var doors: MovingDoors = Game.map_info.trick
	_check(doors.open_at().size() == 4, "four doors")
	var seen := {}
	for k in doors._sets.size():
		for at in doors.open_at():
			seen[at] = true
			var d: Dictionary = doors._sets[doors.current][2][doors.open_at().find(at)]
			var across: Vector2 = (d.b - d.a).orthogonal().normalized() * 2.0
			var a := at + Vector3(across.x, 0, across.y)
			var b := at - Vector3(across.x, 0, across.y)
			_check(not Game.walls_for(Game.TEAM_BLUE).crosses(Vector2(a.x, a.z), Vector2(b.x, b.z)) and Game.walls_for(Game.TEAM_RED).crosses(Vector2(a.x, a.z), Vector2(b.x, b.z)), "only your team walks through the door at %s" % at)
		doors.move_on()
	_check(seen.size() == 12, "twelve places in all (%d)" % seen.size())


func _reactor() -> void:
	var d := _dir()
	_skip_to(12)
	var r: HoldoutReactor = Game.map_info.reactor
	_check(r.status_text() != "" and d.wave == 12, "the Reactor is open on wave 12")
	var core = d.cores()[0]
	core.hp = core.max_hp * 0.5
	Game.player.teleport_to(r.global_position)
	for k in 45:
		r.tick(0.5)
	_check(d.captures == 1 and is_equal_approx(core.hp, core.max_hp * 0.65), "holding it repairs the Core by 15%% (%d of %d)" % [core.hp, core.max_hp])
	_clear_wave()


func _revive() -> void:
	var d := _dir()
	var mate = Game.voyagers[1]
	mate.teleport_to(Game.player.global_position + Vector3(0.5, 0, 0))
	mate.die(null)
	_check(d.markers.size() == 1 and not mate.alive, "a fallen teammate leaves a marker")
	Game.player.teleport_to(d.markers[0].global_position)
	for k in 32:
		d._tick_markers(0.1)
	_check(mate.alive and absf(mate.hp / mate.max_hp - 0.5) < 0.05, "3 seconds there brings them back at half health")
	_check(d.revives == 1 and d.revived_by.get(Game.player) == 1 and d.markers.is_empty(), "it counts, and the marker goes")


func _ruin() -> void:
	var d := _dir()
	var tower = Game.map_info.towers[0]
	tower.die(null)
	_check(d.ruins.size() == 1 and d.lost_towers == 1, "a fallen tower leaves a ruin")
	Game.player.teleport_to(d.ruins[0].global_position + Vector3(2.0, 0, 0))
	Game.player.gold = 5000
	_check(d.interact(Game.player) == "", "it can be rebuilt for gold")


func _win() -> void:
	var d := _dir()
	_skip_to(20)
	_check(d.boss_alive() or d.left() > 0, "the last wave has its boss")
	var out := []
	Game.match_ended.connect(func(w): out.append(w), CONNECT_ONE_SHOT)
	_clear_wave()
	_check(out == [Game.TEAM_BLUE] and d.phase == "over", "clearing wave 20 wins")
	_check(Game.player.level == 17, "at level 17 (%d)" % Game.player.level)
	_check(HoldoutProgress.hard_open("shell"), "and opens Hard")
	_check(await _results(true), "the results open")


func _lose() -> void:
	var d := _dir()
	_check(d.players == 1 and d.wave == 0 and d.cleared == 0, "a new match starts over")
	_skip_to(1)
	var out := []
	Game.match_ended.connect(func(w): out.append(w), CONNECT_ONE_SHOT)
	d.cores()[0].die(null)
	_check(out == [Game.TEAM_RED], "losing the Core loses the match")
	_check(await _results(false), "the results open after a loss")


func _results(won: bool) -> bool:
	for k in 600:
		await get_tree().process_frame
		for n in get_tree().root.find_children("*", "", true, false):
			if n is HoldoutResults:
				return n.won == won
	return false
