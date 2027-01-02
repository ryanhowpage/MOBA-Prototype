extends Node
## The Well (Holdout): the bridges and the slings, run by hand:
##   godot --headless --path . res://tests/holdout_well_smoke.tscn
## The map is whole and its bridges open on waves 1, 6 and 11. A dropped bridge
## takes every enemy on it but bosses and whatever flies, for no pay; the team is
## carried back; nobody walks over the gap, and everybody does once it is back
## up; each bridge drops once until a boss falls. The slings throw whoever stands
## on them, and bots use both.

const SAVE := "user://holdout_well_smoke.cfg"

var _failed := 0
var _checks := 0
var _match = null
var _trick: BridgeDrop = null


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
	await _open_match()
	_layout()
	_refusals()
	await _drop()
	await _gap()
	_markers()
	_boss()
	await _slings()
	_bots()
	_finish()


func _finish() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("holdout_well_smoke: %d checks, %d failures" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _open_match() -> void:
	Game.picked_holdout = "well"
	Game.picked_holdout_hard = false
	Game.picked_team_size = 2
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
	_trick = Game.map_info.trick


func _dir() -> HoldoutDirector:
	return _match.director


## Starts wave `w` with nobody landed yet.
func _wave(w: int) -> void:
	var d := _dir()
	for f in d.foes:
		if is_instance_valid(f) and f.alive:
			f.die(null)
	d.foes.clear()
	d._start_wave(w)
	for q in d._queues:
		q.clear()


## An enemy `id` on bridge `b`, `along` meters from the Core.
func _enemy(id: String, b: BridgeDrop.Bridge, along: float, across := 0.0) -> Unit:
	var u := _dir().land(id, b.index)
	u.global_position = _trick._place(b, along, across)
	u.process_mode = Node.PROCESS_MODE_DISABLED
	return u


func _fold(b: BridgeDrop.Bridge) -> void:
	_check(_trick.pull(b) == "", "%s can be dropped" % _trick.map.landing_names[b.index])
	_trick.tick(_trick.warning + 0.01)


func _bring_up(b: BridgeDrop.Bridge) -> void:
	_trick.tick(_trick.down + 0.01)
	_check(b.state == BridgeDrop.UP, "the bridge comes back up")


## Whether someone of `team` who steps from the Core's side onto the gap of `b`
## gets there.
func _steps_on(b: BridgeDrop.Bridge, team: int) -> bool:
	var who := Unit.new()
	who.team = team
	_match.add_child(who)
	var from := _trick._place(b, _trick._from - 1.0, 0.0)
	who.global_position = _trick._place(b, _trick._from + 0.5, 0.0)
	TeamDoors.stop(who, from)
	var on := _trick.over(b, who.global_position)
	who.free()
	return on


## Whether the player walks over `b` from the Core's side within `seconds`.
func _walks_over(b: BridgeDrop.Bridge, seconds: float) -> bool:
	var me: Champion = Game.player
	me.teleport_to(_trick._place(b, _trick._from - 2.5, 0.0))
	me.order_move(_trick._place(b, _trick._to + 3.0, 0.0))
	var to := Game.match_time + seconds
	while Game.match_time < to:
		await get_tree().process_frame
		if _trick._on(b, me.global_position).x > _trick._from + 0.5:
			return true
	return false


func _layout() -> void:
	_check(_trick.map.built() and _trick.bridges.size() == 3, "three bridges")
	_check(Game.map_info.towers.size() == 6, "two towers on each (%d)" % Game.map_info.towers.size())
	_check(_dir().landings_of(1).size() == 1, "one bridge open on wave 1")
	for w in range(1, 21):
		_check(_dir().landings_of(w).size() <= 2, "two bridges at most for two players (wave %d)" % w)
	for w: int in [5, 10, 15, 20]:
		_check(_trick.landings_used(w, [0, 1, 2])[0] == [5, 10, 15, 20].find(w) % 3, "the boss of wave %d has its bridge" % w)
	for b in _trick.bridges:
		_check(not _trick.over(b, b.switch_at) and Game.flat_dist(b.switch_at, Vector3.ZERO) < _trick._from, "its switch is on the Core's side")
	for s in _trick.slings:
		_check(not _trick.over(_trick.bridges[s.bridge], s.to), "no sling throws into a gap")
	_check(_trick.slings.size() == 6, "six slings")
	for b in _trick.bridges:
		for along: float in [_trick._from + 0.5, (_trick._from + _trick._to) * 0.5, _trick._to - 0.5]:
			for across: float in [-_trick._half + 1.0, 0.0, _trick._half - 1.0]:
				_check(Game.on_floor(_trick._place(b, along, across)), "bridge %d is part of the deck at %s, %s" % [b.index, along, across])
	var rails := HoldoutRails.dashes_off_the_deck()
	_check(rails[0] > 100 and rails[1] == 0, "no dash ends off the deck (%d of %d)" % [rails[1], rails[0]])


func _refusals() -> void:
	var b := _trick.bridges
	_check(_trick.side_row() == ["Bridges Ready", "1 Of 1"] and _trick.minimap_marks().size() == 1, "one bridge ready at first")
	_check(_trick.pull(b[0]) != "" and not b[0].used, "not before the wave lands")
	_wave(1)
	_check(_trick.pull(b[1]) != "", "not one that isn't open yet")
	Game.player.teleport_to(b[0].switch_at + Vector3(0.5, 0, 0.5))
	_check(_dir().interact(Game.player) == "" and b[0].state == BridgeDrop.WARNED, "G at the switch drops it")
	_check(_trick.pull(b[0]) != "", "not twice")
	_trick.tick(_trick.warning + 0.01)
	_check(_trick.dropped == 0, "an empty bridge drops nobody")
	_bring_up(b[0])
	_check(_trick.pull(b[0]) != "" and _trick.side_row()[1] == "0 Of 1", "used up until a boss falls")
	_check(_trick.minimap_marks()[0][2] == false, "the minimap shows it as used")
	_trick.boss_fell(5)
	_wave(6)
	_check(_trick.side_row()[1] == "2 Of 2", "a fallen boss makes it ready, and wave 6 opens another")
	_wave(11)
	_check(_trick.side_row()[1] == "3 Of 3", "wave 11 opens the last")


func _drop() -> void:
	var d := _dir()
	var b := _trick.bridges[0]
	var mid := (_trick._from + _trick._to) * 0.5
	var fall := [_enemy("grunt", b, mid), _enemy("gunner", b, mid + 3.0, 4.0), _enemy("cannon", b, mid - 3.0, -4.0), _enemy("walker", b, mid + 5.0), _enemy("raider", b, mid - 5.0)]
	var stay := [_enemy("grunt", b, _trick._from - 3.0), _enemy("grunt", b, _trick._to + 3.0), _enemy("salvage_drone", b, mid, 2.0)]
	var boss := _enemy(d.rules.boss(10), b, mid + 2.0)
	var me: Champion = Game.player
	me.teleport_to(_trick._place(b, mid, -2.0))
	var gold: float = me.gold
	var kills: int = me.kills
	var hp: float = me.hp
	_check(is_equal_approx(_trick.on_bridge(b), 1.0 + 1.0 + 2.0 + 4.0 + 1.5), "bots count what would fall (%s)" % _trick.on_bridge(b))
	d._keep_on_deck()
	_check(_trick.pull(b) == "", "pulled")
	_trick.tick(_trick.warning * 0.5)
	_check(fall.all(func(u): return u.alive), "nobody falls during the warning")
	_trick.tick(_trick.warning)
	for u in fall:
		_check(not is_instance_valid(u) or not u.alive, "%s falls" % u.get_meta("foe", "?"))
	for u in stay:
		_check(u.alive, "%s at %s stays" % [u.get_meta("foe", "?"), u.global_position])
	_check(_trick.dropped == 5, "five dropped (%d)" % _trick.dropped)
	_check(boss.alive, "a boss doesn't fall")
	for k in 20:
		_trick.tick(0.05)
	_check(not _trick.over(b, boss.global_position) and _trick._on(b, boss.global_position).x > _trick._to, "it jumps to the nearer end (%s)" % _trick._on(b, boss.global_position))
	_check(me.gold - gold < 1.0 and me.kills == kills, "no extra pay")
	for k in 120:
		await get_tree().process_frame
		if not me.knocked and k > 2:
			break
	_check(me.alive and is_equal_approx(me.hp, hp) or me.hp > hp, "a Voyager on it isn't hurt")
	_check(not _trick.over(b, me.global_position) and _trick._on(b, me.global_position).x < _trick._from, "but carried back to the Core's side (%s)" % _trick._on(b, me.global_position))


## The bridge of _drop() is still down here.
func _gap() -> void:
	var b := _trick.bridges[0]
	_check(b.state == BridgeDrop.DOWN, "still down")
	_check(not _steps_on(b, Game.TEAM_BLUE) and not _steps_on(b, Game.TEAM_RED), "nobody steps onto the gap")
	_check(_steps_on(_trick.bridges[1], Game.TEAM_RED), "the other bridges are fine")
	_check(not await _walks_over(b, 2.5), "a Voyager sent over it waits at the edge")
	var late := _enemy("grunt", b, _trick._from + 3.0)
	_dir()._keep_on_deck()
	_trick.tick(0.05)
	_check(not late.alive, "whoever is put over the gap falls too")
	_bring_up(b)
	_check(_steps_on(b, Game.TEAM_RED) and await _walks_over(b, 2.5), "both sides walk over it again")


func _markers() -> void:
	var b := _trick.bridges[1]
	var mate = Game.voyagers[1]
	mate.teleport_to(_trick._place(b, _trick._from + 4.0, 0.0))
	mate.die(null)
	_check(_dir().markers.size() == 1, "a marker on the bridge")
	_fold(b)
	_check(not _trick.over(b, _dir().markers[0].global_position), "it moves off the gap, so they can be brought back")
	_bring_up(b)
	mate.revive_now()


func _boss() -> void:
	_check(_trick.side_row()[1] == "1 Of 3", "two used (%s)" % _trick.side_row()[1])
	_trick.boss_fell(10)
	_check(_trick.side_row()[1] == "3 Of 3", "all ready after a boss")


func _slings() -> void:
	var me: Champion = Game.player
	for s in _trick.slings:
		me.stop()
		me.attack_target = null
		me.teleport_to(s.at)
		_trick.tick(_trick.sling_wait * 0.5)
		_check(not me.knocked, "a moment first")
		_trick.tick(_trick.sling_wait)
		_check(me.knocked, "the sling to bridge %d throws" % s.bridge)
		for k in 400:
			await get_tree().process_frame
			_dir()._keep_on_deck()
			_trick.tick(0.0)
			if not me.knocked:
				break
		_check(Game.flat_dist(me.global_position, s.to) < 1.5, "and lands %.1f m from its mark" % Game.flat_dist(me.global_position, s.to))
		_check(absf(me.global_position.y) < 0.01, "on the floor")
	me.teleport_to(_trick.slings[0].at)
	me.order_move(_trick.slings[0].at + Vector3(0, 0, 8))
	_trick.tick(1.0)
	_check(not me.knocked, "walking past a sling doesn't throw")


func _bots() -> void:
	var d := _dir()
	var b := _trick.bridges[0]
	var bot: HoldoutBot = null
	for c in _match.get_children():
		if c is HoldoutBot:
			bot = c
	Game.player.teleport_to(Vector3(0, 0, 3))
	_wave(10)
	bot.champ.teleport_to(b.switch_at + Vector3(0.5, 0, 0.5))
	_check(not _trick._bot_drops(bot, d), "a bot leaves an empty bridge alone")
	for k in 12:
		_enemy("grunt", b, _trick._from + 1.0 + k, 0.0)
	Game.player.teleport_to(_trick._place(b, _trick._from + 5.0, 0.0))
	_check(not _trick._bot_drops(bot, d) and b.state == BridgeDrop.UP, "and one with a teammate on it")
	Game.player.teleport_to(Vector3(0, 0, 3))
	_check(_trick._bot_drops(bot, d) and b.state == BridgeDrop.WARNED, "and drops a full one")
	bot.champ.teleport_to(_trick._place(b, _trick._from + 3.0, 0.0))
	_check(_trick.bot_turn(bot, d) and bot.champ.move_target != null, "it walks off a bridge that is about to fold")
	_trick.tick(_trick.warning + 0.01)
	_check(_trick.dropped >= 12, "its enemies fall")
