extends Node
## The Garden (Holdout, map/holdout/seed_beds.gd), run by hand, one step at a
## time:
##   godot --headless --path . res://tests/holdout_garden_smoke.tscn
## Which Cores a wave goes for, the break window, seeds and what grows from
## them, the lifts for the player and for bots, losing one Core and losing both.

const SAVE := "user://holdout_garden_smoke.cfg"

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
	await _open_match(2)
	_small_team()
	_deck()
	await _seeds()
	_tree()
	_thorns()
	_at_the_bed()
	_lift()
	_bot_lift()
	_nobody_picks()
	await _open_match(5)
	_big_team()
	await _core_lost()
	_both_lost()
	_finish()


func _finish() -> void:
	print("holdout_garden_smoke: %d checks, %d failures" % [_checks, _failed])
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	get_tree().quit(1 if _failed > 0 else 0)


func _open_match(size: int) -> void:
	if _match != null:
		_match.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.picked_holdout = "garden"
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


func _beds() -> SeedBeds:
	return Game.map_info.trick


func _sides(w: int) -> Array:
	var out := []
	for at in _dir().landings_of(w):
		if not out.has(SeedBeds.side_of(at)):
			out.append(SeedBeds.side_of(at))
	return out


func _next_wave() -> void:
	_dir().break_left = 0.0
	_dir().tick(0.1)


func _clear_wave() -> void:
	for k in 400:
		if _dir().phase != "wave":
			return
		for f in _dir().foes.duplicate():
			if is_instance_valid(f) and f.alive:
				f.die(Game.player)
		_dir().tick(0.7)
	_check(false, "wave %d can be cleared" % _dir().wave)


func _put(c, p: Vector3) -> void:
	c.teleport_to(Vector3(p.x, c.global_position.y, p.z))
	c.attack_target = null
	c.move_target = null
	c.last_hit_taken_at = -INF


func _small_team() -> void:
	_check(_dir().cores().size() == 2 and _dir().cores()[0].max_hp < 4000.0, "two Cores, each with less health than on the other maps")
	for w in range(1, 20):
		_check(_sides(w).size() == 1 and _sides(w) != _sides(w + 1), "two players: wave %d goes for one Core, the next for the other" % w)
	_check(_sides(5) != _sides(10), "bosses take turns")


func _deck() -> void:
	var dashes := HoldoutRails.dashes_off_the_deck()
	_check(dashes[0] > 50 and dashes[1] == 0, "no dash over the rail ends off the deck (%d of %d)" % [dashes[1], dashes[0]])


func _seeds() -> void:
	var d := _dir()
	var b := _beds()
	_check(b.seeds == 0 and b.break_panel(1) == null and not b.plant(0, SeedBeds.TREE), "no seed before the first boss")
	while d.wave < 5:
		_next_wave()
		_clear_wave()
	_check(b.seeds == 1, "a boss leaves a seed")
	for c in d.offers.keys():
		d.pick_relic(c, 0)
	var hud = _match._match_hud
	hud._next_read = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	hud._break.refresh()
	var beds: Array = hud._break.find_children("Bed?", "Button", true, false)
	_check(beds.size() == 4 and beds.all(func(x): return not x.disabled), "the break window has a button for every bed")
	_check(hud._break.visible and hud._break._landings.visible, "under what comes next")
	if beds.size() == 4:
		beds[1].pressed.emit()
	_check(b.planted[1] == SeedBeds.TREE and b.seeds == 0, "the button plants the tree there")
	_check(b.side_row() == ["Seed Beds", "1 Of 4 Planted"], "the side panel counts it")


func _tree() -> void:
	var b := _beds()
	var c = Game.player
	_put(c, b.beds[1] + Vector3(3, 0, 0))
	c.hp = c.max_hp * 0.5
	b._grow()
	_check(c.hp > c.max_hp * 0.5, "the tree heals a Voyager near it")
	_put(c, b.beds[1] + Vector3(b.reach + 2.0, 0, 0))
	var was: float = c.hp
	b._grow()
	_check(c.hp == was, "and nobody farther away")


func _thorns() -> void:
	var d := _dir()
	var b := _beds()
	b.seeds = 2
	_check(b.plant(0, SeedBeds.THORNS) and not b.plant(0, SeedBeds.THORNS), "thorns grow once in a bed")
	_check(b.why_not(0, SeedBeds.THORNS) == "Thorns already grow here", "and it says why")
	_next_wave()
	d.tick(1.0)
	var f = d.foes[0]
	f.global_position = b.beds[0] + Vector3(3, f.global_position.y, 0)
	var was: float = f.hp
	b._grow()
	_check(f.hp < was, "thorns hurt an enemy")
	_check(is_equal_approx(f.slow_pct, 0.3) and f.slow_time > 0.0, "and slow it by 30%")
	_check(b.seeds == 0, "a seed left over is planted when the wave lands")
	_clear_wave()


func _at_the_bed() -> void:
	var b := _beds()
	b.seeds = 1
	b.choice = SeedBeds.THORNS
	_put(Game.player, b.beds[3] + Vector3(2.5, 0, 0))
	b.planted[3] = ""
	_check(_dir().interact(Game.player) == "" and b.planted[3] == SeedBeds.THORNS, "G plants the chosen seed at the bed")


func _ride(c) -> void:
	for k in 60:
		_beds().tick(0.1)
		if c.channel_left >= 0.0:
			c.channel_left -= 0.1
			if c.channel_left <= 0.0:
				c.channel_left = -1.0
				c._channel_done.call()
				return


func _lift() -> void:
	var b := _beds()
	var c = Game.player
	_put(c, b.lifts[0])
	c.last_hit_taken_at = Game.match_time
	b.tick(0.1)
	_check(not c.is_channeling(), "no lift right after a hit")
	_put(c, b.lifts[0])
	b.tick(0.1)
	_check(c.is_channeling() and is_equal_approx(c.channel_time, 3.0), "standing on a lift starts it, 3 seconds")
	_ride(c)
	_check(Game.flat_dist(c.global_position, b.lifts[1]) < 0.5, "it takes you to the other Core")
	b.tick(0.1)
	_check(not c.is_channeling(), "and doesn't take you straight back")
	_check(Game.flat_dist(c.spawn_point, b.homes[1]) < 6.0, "home is the Core you are at")
	_put(c, b.lifts[1] + Vector3(4, 0, 0))
	b.tick(0.1)
	_put(c, b.lifts[1])
	b.tick(0.1)
	_check(c.is_channeling(), "stepping off and on starts it again")
	c.cancel_recall()


func _bot_lift() -> void:
	var b := _beds()
	var c = Game.voyagers[1]
	_put(c, b.homes[0])
	b.tick(0.1)
	c.order_move(b.beds[2])
	_check(c.move_target != null and Game.flat_dist(c.move_target, b.lifts[0]) < 0.1, "a bot bound for the other side goes to the lift")
	_put(c, b.lifts[0])
	c.order_move(b.beds[2])
	b.tick(0.1)
	_check(c.is_channeling(), "and takes it")
	_ride(c)
	c.order_move(b.beds[2])
	_check(Game.flat_dist(c.global_position, b.lifts[1]) < 0.5 and Game.flat_dist(c.move_target, b.lifts[1]) > 3.0, "then walks on")
	_put(c, Vector3(-12, 0, 12))
	b.tick(0.1)
	c.order_move(Vector3(12, 0, 12))
	_check(Game.flat_dist(c.move_target, b.lifts[0]) > 3.0, "it walks when that is quicker")


func _nobody_picks() -> void:
	var d := _dir()
	var b := _beds()
	_check(d.phase == "break", "a break")
	b.seeds = 1
	b.planted.fill("")
	d.break_left = 10.0
	b.tick(0.1)
	_check(b.seeds == 1, "the seed waits for the players")
	d.break_left = 2.0
	b.tick(0.1)
	_check(b.seeds == 0 and b.planted.has(SeedBeds.TREE), "then a bot plants it")


func _big_team() -> void:
	for w in range(1, 20):
		_check(_sides(w).size() == 2, "five players: wave %d goes for both Cores" % w)
	_check(_sides(8) != _sides(14), "the drones don't always start with the same Core")
	_check(SeedBeds.side_of(_dir().landings_of(5)[0]) != SeedBeds.side_of(_dir().landings_of(10)[0]), "the bosses take turns")
	_check(_match._match_hud != null and _beds().core_names() == ["Left Core", "Right Core"], "the Cores have names")


func _core_lost() -> void:
	var d := _dir()
	var b := _beds()
	_next_wave()
	d.tick(1.0)
	var right := d.foes.filter(func(f): return SeedBeds.side_of(Game.lanes.find(f.get("lane"))) == 1)
	_check(not right.is_empty(), "enemies are on the way to the Right Core")
	var all := d.left()
	var said := []
	b.called.connect(func(t, _c): said.append(t))
	for c in Game.voyagers:
		_put(c, b.homes[1])
	b.tick(0.1)
	d.cores()[1].die(null)
	d.tick(0.01)
	_check(not Game.game_over, "one lost Core is not the end")
	_check(said == ["Right Core Lost: Hold The Left Core"], "it is called (%s)" % [said])
	_check(d.left() == all, "no enemy went missing (%d of %d)" % [d.left(), all])
	_check(d.foes.all(func(f): return SeedBeds.side_of(Game.lanes.find(f.get("lane"))) == 0), "the enemies turn to the other Core")
	_check(d.waiting(2).is_empty() and d.waiting(3).is_empty(), "nobody lands for the lost one")
	for w in range(2, 20):
		_check(_sides(w) == [0], "wave %d goes for the Core that stands" % w)
	_check(Game.voyagers.all(func(c): return Game.flat_dist(c.spawn_point, b.homes[0]) < 6.0), "everyone comes back to life at the Core that stands")
	_check(b.lift_goal(0) == -1 and b.lift_goal(1) == 0, "the lift to the lost Core is closed, the way back is open")
	for k in 40:
		await get_tree().process_frame
	_clear_wave()
	_check(d.phase == "break" and d.cleared == 1, "the match goes on")
	b.seeds = 1
	d.break_left = 2.0
	b.tick(0.1)
	_check(b.planted[0] != "" or b.planted[1] != "", "a bot plants on the side that stands")


func _both_lost() -> void:
	var out := []
	Game.match_ended.connect(func(w): out.append(w), CONNECT_ONE_SHOT)
	_dir().cores()[0].die(null)
	_dir().tick(0.01)
	_check(out == [Game.TEAM_RED], "losing both Cores loses the match")
