extends Node

var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func run() -> void:
	var names = await ReplayFetch.names(self, "127.0.0.1", 1)
	check(names == null, "unreachable share is not an empty list")
	var dir := "user://replay_check_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var share := ReplayShare.new()
	share.dir = dir
	add_child(share)
	if share._server.listen(0, "127.0.0.1") == OK:
		var empty = await ReplayFetch.names(self, "127.0.0.1", share._server.get_local_port())
		check(empty is Array and empty.is_empty(), "reachable empty share returns a list")
	else:
		check(false, "listen on loopback")
	var recorder := ReplayRecorder.new()
	var header := {"protocol": DedicatedServer.PROTOCOL_VERSION}
	recorder.open(dir, header)
	recorder.close()
	var path := recorder.path
	var staged := ReplayRecorder.new()
	staged.open(dir, header, 7781, true)
	check(ReplayRecorder.list(dir).size() == 1 and not FileAccess.file_exists(staged.path), "live extra is private")
	staged.close()
	check(FileAccess.file_exists(staged.path) and not FileAccess.file_exists(staged.writing_path), "closed extra published")
	for ext in [".rrep", ".dlog"]:
		var final := dir.path_join("replay_crashed" + ext)
		DirAccess.copy_absolute(staged.path, final + ".part")
		var stamp := FileAccess.get_modified_time(final + ".part")
		ReplayRecorder.recover(dir, stamp + 599)
		check(not FileAccess.file_exists(final), "recent part protected")
		ReplayRecorder.recover(dir, stamp + 600)
		check(FileAccess.file_exists(final), "stale part recovered")
		DirAccess.remove_absolute(final)
	DirAccess.remove_absolute(staged.path)
	var original := FileAccess.get_file_as_bytes(path)
	var part := FileAccess.open(path + ".part", FileAccess.WRITE)
	part.store_string("bad")
	part.close()
	var fetch := ReplayFetch.new()
	add_child(fetch)
	fetch.dir = dir
	fetch._queue = [path.get_file()]
	fetch._on_file(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	check(FileAccess.get_file_as_bytes(path) == original, "bad replacement preserves local file")
	check(not FileAccess.file_exists(path + ".part"), "bad temporary file cleaned up")
	# A recording stopped before the first chunk must not start a scene transition.
	var error := ReplayPlayer.play(get_tree(), path)
	check(error.contains("incomplete"), "header alone rejected as incomplete")
	recorder.open(dir, header)
	recorder.add(&"_welcome", [0, -1])
	recorder.flush()
	check(ReplayPlayer.playback_error(ReplayRecorder.load_file(recorder.path)).contains("incomplete"), "welcome alone rejected")
	var row := DedicatedServer._pack_row([1, 0, 0, 0, 100, 100, 1, 0, 0, 0, 0, 0], DedicatedServer.ROW_ALL)
	recorder.add(&"_snapshot", [1, row])
	recorder.flush()
	recorder.close()
	var good := FileAccess.get_file_as_bytes(recorder.path)
	# Give a broken local file the same name as the playable server copy.
	var local := dir.path_join("local")
	DirAccess.make_dir_recursive_absolute(local)
	var broken := local.path_join(recorder.path.get_file())
	DirAccess.copy_absolute(path, broken)
	if share._server.is_listening():
		var batch := ReplayFetch.new()
		add_child(batch)
		batch.start_one("127.0.0.1", share._server.get_local_port(), "replay_missing.rrep", local)
		batch._queue.append(broken.get_file())
		check(batch._http.timeout == 0.0, "progressing downloads have no total deadline")
		var mixed: Array = await batch.finished
		check(mixed[0] == 1 and mixed[1].contains("replay_missing.rrep") and FileAccess.get_file_as_bytes(broken) == good,
			"a missing replay is reported without stopping the next download")
		DirAccess.copy_absolute(path, broken)
		var retry := ReplayFetch.new()
		add_child(retry)
		retry.start_one("127.0.0.1", share._server.get_local_port(), broken.get_file(), local)
		var result: Array = await retry.finished
		check(result == [1, ""] and FileAccess.get_file_as_bytes(broken) == good, "share replaces broken local replay")
	var cache := ReplayShare.new()
	cache.dir = dir
	for i in 10:
		DirAccess.copy_absolute(path, dir.path_join("replay_test%d.rrep" % i))
	cache._refresh_lists(0)
	check(cache._building.size() <= ReplayShare.FILES_PER_FRAME and not cache._ready_lists, "bounded first frame")
	for i in 4:
		cache._refresh_lists(0)
	check(cache._rows.size() == 12 and cache._ready_lists, "cache includes all finished files")
	for i in 10:
		DirAccess.remove_absolute(dir.path_join("replay_test%d.rrep" % i))
	cache._refresh_lists(2999)
	check(cache._rows.size() == 12, "cached response until refresh")
	cache._refresh_lists(3000)
	check(cache._rows.size() == 2 and cache._headers.size() <= 2, "removed files evicted")
	cache.free()
	share.queue_free()
	DirAccess.remove_absolute(broken)
	DirAccess.remove_absolute(local)
	DirAccess.remove_absolute(recorder.path)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
	print("Replay recovery: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
