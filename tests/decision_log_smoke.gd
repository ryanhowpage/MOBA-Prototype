extends Node
## Exercises the writer with a live bots-only match and checks every stored row.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_team_size = 2
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	if Game.world == null or Game.player == null:
		_fail("match failed to start")
		return
	Game.world.add_child(Game.world._new_bot(Game.player, 0))
	var path := "user://decision-smoke-%d.dlog" % OS.get_process_id()
	var log := DecisionLog.new()
	if not log.open(path, DedicatedServer.PROTOCOL_VERSION, BuildInfo.label(), Game.map_id, 2, 2):
		_fail("could not open log")
		return
	var start: float = Game.match_time
	while Game.match_time - start < 11.0:
		log.tick()
		await get_tree().process_frame
	var result := _check_orders(log)
	log.close()
	if result == "":
		result = _validate(path, Game.match_time - start)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if result != "":
		_fail(result)
		return
	print("PASS decision_log_smoke")
	get_tree().quit(0)


func _check_orders(log: DecisionLog) -> String:
	var expected := {"push_all_in": DecisionLog.Choice.FIGHT, "push_fall_back": DecisionLog.Choice.RETREAT,
		"push_last_hit": DecisionLog.Choice.FARM, "push_push_wave": DecisionLog.Choice.FARM,
		"push_wave": DecisionLog.Choice.FARM, "push_walk": DecisionLog.Choice.HOLD,
		"push_hold": DecisionLog.Choice.HOLD, "push_siege": DecisionLog.Choice.PUSH}
	for note in expected:
		if DecisionLog._activity_choice(note) != expected[note]:
			return "incorrect group push label: " + note
	var c: Champion = Game.player
	var foe: Champion
	for u in Game.units:
		if u is Champion and u.team != c.team and u.alive:
			foe = u
			break
	if foe == null:
		return "missing attack-move target"
	foe.global_position = c.global_position
	Game.vision.rebuild()
	c.order_attack_move(c.global_position + Vector3.RIGHT)
	c._tick_attack_move()
	if c.attack_target != foe or log._orders.get(c) != DecisionLog.Choice.FIGHT:
		return "attack-move did not record its acquired Voyager"
	c._record_cast_order(foe.global_position, AbilityData.new())
	c.start_beam_channel(null, foe.global_position, AbilityData.new())
	if log._orders.get(c) != DecisionLog.Choice.FIGHT:
		return "starting the beam replaced the cast intent"
	c.end_beam_channel()
	c.stop()
	if log._orders.get(c) != DecisionLog.Choice.HOLD:
		return "an explicit stop did not replace the cast intent"
	c.start_recall()
	log._orders.clear()
	if log._inferred_choice(c) != DecisionLog.Choice.RECALL:
		return "ongoing recall fell back to hold"
	c.cancel_recall()
	c.global_position = Vector3.ZERO
	foe.global_position = Vector3(6, 0, 2)
	foe.velocity = Vector3(0, 0, -2)
	var projectile := AbilityData.new()
	projectile.kind = "skillshot"
	projectile.speed = 6.0
	projectile.cast_range = 10.0
	if not DecisionLog._aims_at(c, foe, Vector3(10, 0, 0), projectile):
		return "leading skillshot missed the predicted Voyager position"
	var jungle := JungleAI.new()
	jungle.champ = c
	jungle.gank_target = foe
	jungle.note = "objective"
	var objective := DecisionLog._label(jungle)
	jungle.note = "cast"
	c.channel_left = 2.0
	var transit := DecisionLog._label(jungle)
	c.channel_left = -1.0
	jungle.withdrawing = true
	var retreat := DecisionLog._label(jungle)
	jungle.free()
	if objective != DecisionLog.Choice.OBJECTIVE or transit != DecisionLog.Choice.HOLD or retreat != DecisionLog.Choice.RETREAT:
		return "stale gank target replaced the jungle decision"
	return ""


func _validate(path: String, elapsed: float) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_var() != DecisionLog.MAGIC or f.get_var() != 1:
		return "invalid format"
	var header: Dictionary = f.get_var()
	if header.get("feature_names") != DecisionLog.FEATURE_NAMES or header.get("unseen") != -1:
		return "invalid feature header"
	var rows := 0
	var chunks := 0
	while f.get_position() < f.get_length():
		var chunk: Dictionary = f.get_var()
		if chunk.has("result"):
			if f.get_position() != f.get_length() or not chunk.result.has("winner"):
				return "invalid result footer"
			break
		var data: PackedByteArray = chunk.data.decompress(chunk.size, FileAccess.COMPRESSION_ZSTD)
		var entries = bytes_to_var(data)
		if not entries is Array or entries.is_empty():
			return "invalid chunk"
		chunks += 1
		for row in entries:
			if row.size() != 8 or row[3] != true or row[2] == "":
				return "invalid bot row"
			if not row[5] is PackedFloat32Array or row[5].size() != header.feature_names.size():
				return "feature length"
			if row[6] < 0 or row[6] > 6 or row[7] < 0 or row[7] > 6:
				return "invalid choice"
			rows += 1
	if chunks < 2 or absf(rows - elapsed * 5 * 4) > 8:
		return "unexpected sample count %d across %d chunks" % [rows, chunks]
	return ""


func _fail(reason: String) -> void:
	push_error("decision_log_smoke: " + reason)
	get_tree().quit(1)
