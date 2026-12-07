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
	log.close()
	var result := _validate(path, Game.match_time - start)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if result != "":
		_fail(result)
		return
	print("PASS decision_log_smoke")
	get_tree().quit(0)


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
