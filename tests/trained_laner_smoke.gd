extends Node
## Headless test for the trained lane bot in played matches (core/trained_laner.gd):
## who gets it, whom it lanes against and when the normal bot takes over.
##   godot --headless --path . --fixed-fps 30 res://tests/trained_laner_smoke.tscn -- --channel=dev

const LANING_SECONDS := 75.0
var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _voyager(id: String) -> ChampionData:
	return load("res://data/%s.tres" % id)


## Plays `yours` against `theirs` (and more bots from 2v2 on).
func _match(team_size: int, yours: Array, theirs: Array, map := "") -> void:
	Game.picked_champion = _voyager(yours[0])
	Game.picked_team_size = team_size
	Game.picked_map = map
	Game.picked_bot_champions = [[null] + yours.slice(1).map(_voyager), theirs.map(_voyager), []]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 600:
		await get_tree().process_frame
		if Game.camera != null and not Game.offline_loading and _bots().size() == team_size * 2 - 1:
			break


func _bots() -> Array:
	return get_tree().root.find_children("*", "BotAI", true, false).filter(func(b): return not b.is_queued_for_deletion())


func _pilots() -> Array:
	return _bots().map(func(b): return b.lane_pilot).filter(func(p): return p != null)


func _run() -> void:
	_check(BuildChannel.is_dev(), "run with --channel=dev")
	_check(TrainedLaner.load_model(TrainedLaner.POLICY).get("voyagers", []).size() > 70, "the shipped policy fits this build")
	await _duel()
	await _team_match()
	await _skips()


## 1v1 on The Spire: the bot lanes against the player.
func _duel() -> void:
	await _match(1, ["payload"], ["truss"])
	var bots := _bots()
	_check(bots.size() == 1 and bots[0].lane_pilot != null, "1v1: the enemy bot has the trained laner")
	if bots.is_empty() or bots[0].lane_pilot == null:
		return
	var pilot = bots[0].lane_pilot
	var player: Champion = Game.camera.follow
	while Game.match_time < LANING_SECONDS:
		await get_tree().process_frame
		if player.alive and Game.match_time > 20.0:
			player.hp = player.max_hp
			if not player.has_meta("sent"):
				player.set_meta("sent", true)
				player.order_attack_move(pilot.lane.point_at(pilot.lane.length() * 0.45))
	_check(pilot.piloted > 30, "it made %d laning decisions in %d seconds" % [pilot.piloted, LANING_SECONDS])
	_check(pilot.rival == player, "it lanes against the player")
	var made: int = pilot.piloted
	Game.match_time = TrainedLaner.MINUTES * 60.0
	for i in 60:
		await get_tree().process_frame
	_check(pilot.piloted == made, "after ten minutes the normal bot plays")
	# Online a bot takes over the seat of a player who leaves, also late or with the outer tower gone.
	var late: BotAI = Game.world._new_bot(bots[0].champ, 0)
	_check(late.lane_pilot == null, "a bot that takes over after ten minutes is a normal bot")
	late.free()
	Game.match_time = 60.0
	late = Game.world._new_bot(bots[0].champ, 0)
	_check(late.lane_pilot != null, "one that takes over during the first ten is not")
	late.free()
	pilot.lane.structures[bots[0].champ.team][0].free()
	late = Game.world._new_bot(bots[0].champ, 0)
	_check(late.lane_pilot == null, "without its outer tower it is a normal bot")
	late.free()


## 5v5: bots alone on a lane, and nobody else.
func _team_match() -> void:
	await _match(5, ["payload", "truss", "comet", "rivet", "coupler"], ["corvid", "photon", "zerus", "tachyon", "magnetar"], MatchSetup.MAP_PRIME)
	var pilots := _pilots()
	_check(pilots.size() >= 4, "5v5: %d laners have the trained laner" % pilots.size())
	_check(_bots().all(func(b): return not b is JungleAI or b.lane_pilot == null), "jungle bots play as before")
	while Game.match_time < LANING_SECONDS:
		await get_tree().process_frame
	var alone := 0
	for p in pilots:
		var mates := _bots().filter(func(b): return b != p.bot and not b is JungleAI and b.lane == p.lane and b.champ.team == p.actor.team)
		if mates.is_empty():
			alone += int(p.piloted > 0)
		else:
			_check(p.piloted == 0, "%s shares its lane: the normal bot plays it" % p.actor.data.display_name)
	_check(alone >= 3, "5v5: %d bots alone on a lane play it with the trained laner" % alone)


func _skips() -> void:
	await _match(1, ["payload"], ["shear"])
	_check(_pilots().is_empty(), "a Voyager on the skip list plays with the normal bot")
	Game.picked_trained_laners = false
	await _match(1, ["payload"], ["truss"])
	_check(_bots().size() == 1 and _pilots().is_empty(), "switched off in Voyager select: normal bots")
	Game.picked_trained_laners = true
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres")
	add_child(select)
	await get_tree().process_frame
	_check(select._trained_box.visible and select._trained_box.button_pressed, "Voyager select shows the box, checked")
	select._trained_box.button_pressed = false
	_check(not select.trained_laners, "unchecking it turns the trained laners off")
	select.queue_free()
