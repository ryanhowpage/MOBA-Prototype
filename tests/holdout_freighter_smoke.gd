extends Node
## The Freighter (Holdout), run by hand:
##   godot --headless --path . res://tests/holdout_freighter_smoke.tscn
## Which hatches each wave uses, locking one of them (nobody boards there, as
## many enemies as before come in by the others), the lock carried to the next
## wave, a bot locking when nobody does, hatches that open and shut, and the
## buttons in the break window. Every enemy lands on its own way and can walk
## to the Core.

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
	HoldoutProgress.use_file("user://holdout_freighter_smoke.cfg")
	await _open(5)
	_hatches(5)
	_lock()
	await _window()
	_bots_lock()
	_open_hatches()
	_ways()
	var rails: Array[int] = HoldoutRails.dashes_off_the_deck()
	_check(rails[0] > 100 and rails[1] == 0, "a dash over the rail ends on the deck (%d of %d did not)" % [rails[1], rails[0]])
	await _open(1)
	_hatches(1)
	_finish()


func _finish() -> void:
	print("holdout_freighter_smoke: %d checks, %d failures" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _open(size: int) -> void:
	if _match != null:
		_match.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.picked_holdout = "freighter"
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


func _trick() -> HatchLock:
	return _dir().trick() as HatchLock


## The break before wave `w`, with an empty deck.
func _break_before(w: int) -> void:
	var d := _dir()
	for f in d.foes:
		if is_instance_valid(f):
			f.queue_free()
	d.foes = []
	for i in d.landings().size():
		d.waiting(i).clear()
	d.boss = null
	d.offers.clear()
	d.phase = "break"
	d.wave = w - 1
	d.break_left = 20.0
	d.ready_list.clear()
	d.trick().break_started(w)
	d.break_started.emit(w)


func _count(plan: Dictionary) -> int:
	var n := 0
	for at in plan:
		for id in plan[at]:
			n += plan[at][id]
	return n


func _hatches(size: int) -> void:
	var d := _dir()
	_trick().locked = -1
	_check(d.landings().size() == 5, "five hatches")
	for w in range(1, 21):
		var at := d.landings_of(w)
		var most := 1 if w < 6 else 2 if size <= 2 else 3
		_check(at.size() == most, "wave %d uses %d hatches for %d (%s)" % [w, most, size, at])
		if w < 6:
			_check(at == [0], "wave %d comes in at the bow" % w)
		if w < 11:
			_check(not at.has(3) and not at.has(4), "the rear hatches stay shut on wave %d" % w)


func _lock() -> void:
	var d := _dir()
	var t := _trick()
	_break_before(5)
	t.lock(0)
	_check(t.locked == -1, "the only way in can't be locked")
	_break_before(6)
	var before := d.plan(6)
	_check(before.size() == 3, "three hatches on wave 6")
	t.lock(3)
	_check(t.locked == -1, "a hatch the wave doesn't use can't be locked")
	t.lock(1)
	var after := d.plan(6)
	_check(t.locked == 1 and not after.has(1) and after.size() == 2, "nobody boards at the locked hatch")
	_check(_count(after) == _count(before), "and as many come (%d of %d)" % [_count(after), _count(before)])
	_check(t.side_row() == ["Hatch Locked", "Upper Front"], "the card says which one")
	t.lock(1)
	_check(t.locked == -1 and d.plan(6).size() == 3, "pressing it again opens it")
	t.lock(0)
	_check(t.locked == 0, "the bow can be locked once there are others")
	d.ready_list = d.team()
	d.tick(0.1)
	_check(d.phase == "wave" and d.wave == 6 and d.waiting(0).is_empty() and not d.waiting(1).is_empty(), "the wave lands as shown")
	t.lock(1)
	_check(t.locked == 0, "no locking during a wave")
	d.wave_time = d.rules.wave_seconds
	d.tick(0.1)
	_check(d.wave == 7 and d.phase == "wave" and t.locked == 0 and d.waiting(0).is_empty() and not d.waiting(2).is_empty(), "the lock holds when the next wave lands on top of this one")
	_break_before(7)
	_check(t.locked == 0 and d.landings_of(7) == [1, 2], "the lock stays for the next wave")
	for w in range(8, 21):
		_break_before(w)
		_check(t.locked == -1 or t.can_lock(w, t.locked), "wave %d: never locked where the wave doesn't come" % w)
		_check(not d.landings_of(w).is_empty(), "wave %d has a way in" % w)


func _window() -> void:
	var t := _trick()
	_break_before(6)
	var w: HoldoutBreak = _match._match_hud._break
	w.refresh()
	t.lock(-1)
	t.locked = -1
	t.changed.emit()
	await get_tree().process_frame
	var buttons := w._landings.find_children("*", "Button", true, false)
	_check(buttons.size() == 3 and buttons.all(func(b): return b.text == "Lock This Hatch"), "a button under every hatch")
	buttons[2].pressed.emit()
	await get_tree().process_frame
	buttons = w._landings.find_children("*", "Button", true, false)
	_check(t.locked == 2 and buttons.size() == 3 and buttons[2].text == "Open It Again", "it locks that hatch and still shows it")
	_break_before(3)
	w.refresh()
	_check(w._landings.find_children("*", "Button", true, false).is_empty(), "no buttons with one way in")


func _bots_lock() -> void:
	var t := _trick()
	var bot: HoldoutBot = _match.get_children().filter(func(c): return c is HoldoutBot)[0]
	_break_before(11)
	t.locked = -1
	t.bot_turn(bot, _dir())
	_check(t.locked == -1, "the bots give you time to pick")
	_dir().break_left = 5.0
	t.bot_turn(bot, _dir())
	_check(t.locked in [3, 4], "then they lock a rear hatch")
	_break_before(11)
	t.locked = -1
	t.lock(0)
	t.lock(0)
	_dir().break_left = 5.0
	t.bot_turn(bot, _dir())
	_check(t.locked == -1, "but not when you chose to lock none")


func _open_hatches() -> void:
	var t := _trick()
	var d := _dir()
	_break_before(6)
	t.locked = -1
	t.lock(2)
	t.tick(1.0)
	_check(t._open == [true, true, false, false, false], "ships dock where the wave comes in (%s)" % [t._open])
	d.land("grunt", 2)
	t._open[2] = true
	t.tick(1.0)
	_check(t._open[2], "a hatch waits for the last enemy on it")
	_check(t.minimap_marks().size() == 5, "five marks on the minimap")


func _ways() -> void:
	var d := _dir()
	for i in 5:
		for id in ["grunt", "walker", "raider", "salvage_hauler", "relay_beast"]:
			var u := d.land(id, i)
			var spot: Vector3 = d.landings()[i][2]
			_check(Game.flat_dist(u.global_position, spot) < 2.5, "%s lands at hatch %d" % [id, i])
			_check(u.lane == Game.lanes[i], "%s takes its own way" % id)
		var way: Lane = Game.lanes[i]
		for s in range(6, int(way.length()), 2):
			var p := way.point_at(s)
			_check(Game.flat_dist(Game.walls.push_out(p, 1.2), p) < 0.1, "way %d is clear at %d m" % [i, s])
