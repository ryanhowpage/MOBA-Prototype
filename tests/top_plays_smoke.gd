extends Node
## Checks replay jumps and Top Plays on a made-up recording, without opening a
## match (net/replay_state.gd, net/replay_index.gd, net/top_plays.gd):
##   godot --headless --path . res://tests/top_plays_smoke.tscn
##   - state_at() any moment equals playing every message up to it;
##   - reading a saved picture never changes it;
##   - time bars (a ward's life) run down from when the unit was described;
##   - a Triple Kill beats a solo kill, a comeback beats an even fight, a
##     team's own deaths and tower kills don't count, a pet's kill is its
##     owner's, and no two plays overlap;
##   - a clip survives being packed and carries only what it may play;
##   - bad clip bytes give nothing;
##   - a server following the match as it records it cuts the same clips, and
##     sends them in pieces (net/top_plays_reel.gd).
## The game jumps through a real recording in tests/replay_smoke.gd.

var _failures := 0
var _messages: Array = []


func _ready() -> void:
	_record()
	_check_index()
	_check_plays()
	_check_clip()
	_check_reel()
	_early_parts()
	_pause_clip()
	_pause_seek()
	_oversize()
	_credit()
	_odds()
	_long_run()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Three blue Voyagers (1-3) and three red ones (4-6), a tower (20), a pet of
## 1's (30) and a ward (40).
func _record() -> void:
	_messages = [[0.0, "_lobby", [{}]], [0.1, "_welcome", [1, 0, 1]]]
	var units := []
	for id in range(1, 7):
		units.append({"id": id, "kind": "champion", "team": 0 if id <= 3 else 1, "name": "V%d" % id, "data": "res://v%d.tres" % id, "x": 0.0, "z": 0.0})
	units.append({"id": 20, "kind": "tower", "team": 0, "x": 5.0, "z": 5.0})
	units.append({"id": 30, "kind": "pet", "team": 0, "owner": 1, "x": 0.0, "z": 0.0})
	_messages.append([0.2, "_spawn", [units]])
	var packed := PackedByteArray()
	for id in range(1, 7):
		packed.append_array(_row(id, 1.0))
	_messages.append([0.3, "_snapshot", [1, packed]])
	var deaths := {
		# V4 kills V1 alone, at half health.
		10.0: [1, 4],
		# V1 kills all three reds while alone.
		40.0: [4, 1], 44.0: [5, 1], 48.0: [6, 1],
		# A tower kill, a denied ally, and a kill by V1's pet.
		70.0: [2, 20], 80.0: [2, 3], 95.0: [5, 30]}
	var alive := {}
	for step in range(1, 1200):
		var t := step * 0.1 + 0.3
		var changed := PackedByteArray()
		for at: float in deaths:
			if is_equal_approx(t, at + 0.3):
				# The death arrives between two snapshots, as online.
				_messages.append([t - 0.05, "_died", [deaths[at][0], deaths[at][1], 300 if at == 48.0 else 0]])
				alive[deaths[at][0]] = t + 6.0
				changed.append_array(_row(deaths[at][0], 0.0, t))
		for id in alive.keys():
			if t > alive[id]:
				alive.erase(id)
				changed.append_array(_row(id, 1.0, t))
		var walker := 1 + step % 6
		if not alive.has(walker):
			changed.append_array(_row(walker, 0.15 if walker == 1 and t > 40.0 and t < 49.0 else 1.0, t))
		_messages.append([t, "_snapshot", [1 + step * 6, changed]])
		if step == 300:
			_messages.append([t, "_spawn", [[{"id": 40, "kind": "ward", "team": 0, "x": 1.0, "z": 1.0, "life": 60.0}]]])
		if step == 1000:
			_messages.append([t, "_gone", [[40]]])
		if step % 10 == 0:
			_messages.append([t, "_watch", [{"match_time": t - 0.3}]])


func _row(id: int, health: float, t := 0.0) -> PackedByteArray:
	# V2 and V3 stay far from everyone else.
	var x := 100.0 if id in [2, 3] else fmod(t, 5.0)
	return DedicatedServer._pack_row([id, x * DedicatedServer.POS_SCALE, 0.0, 0.0, 1000.0 * health, 1000.0,
		(DedicatedServer.FLAG_ALIVE | (DedicatedServer.FLAG_RECALLING if id == 2 and t > 60.0 and t < 66.0 else 0)) if health > 0.0 else 0, 0.0, 0, 0, 0, 0], DedicatedServer.ROW_ALL)


func _index() -> ReplayIndex:
	var ix := ReplayIndex.new()
	ix.messages = _messages
	ix.build()
	return ix


func _check_index() -> void:
	var ix := _index()
	_check(ix._keys.size() >= 10, "a two-minute recording keeps a picture about every 10 s (%d)" % ix._keys.size())
	var before := ix._keys.map(func(k: ReplayState) -> int: return var_to_bytes(k.pack()).hex_encode().hash())
	var wrong := []
	for t: float in [0.0, 0.25, 9.99, 10.3, 44.33, 60.0, 100.3, 100.31, 119.9, 500.0]:
		var plain := ReplayState.new()
		for m in _messages:
			if m[0] <= t:
				plain.apply(m)
		plain.time = t
		var jumped := ix.state_at(t)
		if plain.pack() != jumped.pack():
			wrong.append(t)
	for k in ix._keys:
		var jumped := ix.state_at(k.time)
		if jumped.rows != k.rows:
			wrong.append(k.time)
	_check(wrong.is_empty(), "jumping gives the same match as playing up to it (wrong at %s)" % [wrong])
	var after := ix._keys.map(func(k: ReplayState) -> int: return var_to_bytes(k.pack()).hex_encode().hash())
	_check(before == after, "jumps leave the saved pictures alone")
	var ward: Array = ix.state_at(50.3).spawns().filter(func(d: Dictionary) -> bool: return d.id == 40)
	_check(ward.size() == 1 and absf(ward[0].life - 40.0) < 0.2, "a ward placed 20 s ago has 40 of its 60 s left (%s)" % [ward])
	var recall := ix.state_at(64.3).spawns().filter(func(d: Dictionary) -> bool: return d.has("recalling"))
	_check(recall.size() == 1 and recall[0].id == 2 and absf(recall[0].recalling - 4.0) < 0.7, "a recall that began 4 s ago is that far along (%s)" % [recall])
	_check(ix.state_at(70.0).recalls.is_empty(), "and is over once they stop")
	_check(not ix.state_at(110.0).units.has(40), "it's gone after it ran out")
	_check(ReplayIndex.new().state_at(5.0).units.is_empty(), "an empty recording gives an empty match")
	var early := ReplayIndex.new()
	early.messages = _messages
	_check(early.state_at(44.33).rows == ix.state_at(44.33).rows, "a jump works before the pictures are ready")


func _check_plays() -> void:
	var plays := _index().plays
	_check(plays.size() == 3, "the match has three plays (%s)" % [plays.map(func(p: Dictionary) -> String: return p.title + " " + p.name)])
	var top: Dictionary = plays[0]
	_check(top.title == "Triple Kill" and top.name == "V1" and top.kills == 3, "the Triple Kill comes first (%s)" % top.title)
	_check(top.detail == "Won A 1 On 3, Survived On 15% Health", "it says what made it special (%s)" % top.detail)
	_check(top.from < 40.0 and top.to > 48.0 and top.to - top.from <= TopPlays.MAX_SECONDS + 0.01, "its clip holds every kill (%.1f to %.1f)" % [top.from, top.to])
	_check(plays.all(func(p: Dictionary) -> bool: return absf(p.at - 70.0) > 1.0 and absf(p.at - 80.0) > 1.0),
		"tower kills and denied allies aren't plays")
	_check(plays.any(func(p: Dictionary) -> bool: return absf(p.at - 95.0) < 1.0 and p.champ == 1), "a pet's kill is its owner's")
	var clear := true
	for a in plays:
		for b in plays:
			if a != b and a.from < b.to and b.from < a.to:
				clear = false
	_check(clear, "no two plays overlap")
	# The same kill from a real player beats a bot's.
	var finder := TopPlays.new()
	for i in 2:
		finder.kills.append({"at": 10.0 + 50.0 * i, "clock": 10.0, "by": i, "team": i, "victim": 9, "victim_team": 1 - i, "shutdown": 0,
			"hp": 1.0, "allies": 0, "enemies": 1, "x": 0.0, "z": 0.0, "wiped": false, "units": [i, 9],
			"name": "V%d" % i, "player": "Someone" if i == 1 else "", "data": ""})
	_check(finder.best()[0].champ == 1, "a player's kill beats a bot's equal one")
	for winner in [1, 0]:
		finder.watch([65.0, "_match_over", [winner, [], 5.0, 60.0]], ReplayState.new())
		_check(finder.best()[0].champ == 1 and finder.best()[0].detail == ("Won The Match" if winner == 1 else ""), "only the winners' last kill won the match (team %d)" % winner)
	_check(TopPlays.new().best().is_empty(), "a match without kills has no plays")


func _check_clip() -> void:
	var ix := _index()
	var play: Dictionary = ix.plays[0]
	var state := ix.state_at(play.from - 2.5)
	var bytes := TopPlays.pack(play, state, _messages)
	var clip := TopPlays.unpack(bytes)
	if not _check(not clip.is_empty(), "a packed clip opens (%d bytes)" % bytes.size()):
		return
	_check(clip.play == play and clip.state.rows == state.rows and clip.state.units.keys() == state.units.keys(), "it starts from the same match")
	_check(clip.messages.all(func(m: Array) -> bool: return String(m[1]) in TopPlays.CLIP_METHODS and m[0] > state.time and m[0] <= play.to),
		"it carries only its own seconds and messages")
	_check(absf(clip.rate - 60.0) < 1.0, "it knows the server's tick rate (%.1f)" % clip.rate)
	var played: ReplayState = clip.state
	for m in clip.messages:
		played.apply(m)
	_check(played.rows == ix.state_at(play.to).rows, "playing it ends where the match did")
	var other := PackedByteArray([12, 0, 0, 0])
	other.append_array(var_to_bytes("hello").compress(FileAccess.COMPRESSION_ZSTD))
	_check(TopPlays.unpack(PackedByteArray()).is_empty() and TopPlays.unpack(PackedByteArray([0, 0, 0, 0, 1])).is_empty() \
		and TopPlays.unpack(other).is_empty(), "bytes that aren't a clip give nothing")


func _check_reel() -> void:
	var rec := ReplayRecorder.new()
	rec.reel = TopPlaysReel.new()
	var dir := OS.get_cache_dir().path_join("relay_top_plays_smoke_%d" % OS.get_process_id())
	if not _check(rec.open(dir, {}), "a recording starts"):
		return
	var at := 0.0
	for m in _messages:
		# As add() does, by the recording's clock instead of ours.
		rec._chunk.append(m)
		rec.reel.watch(m)
		if m[0] - at >= ReplayRecorder.CHUNK_SECONDS:
			rec._write_chunk()
			at = m[0]
	rec.flush()
	var reel := rec.reel
	reel.start(rec.path)
	var sent := []
	var count := 0
	var end := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end and (count == 0 or sent.size() < count or reel._left.size() > 0):
		var piece := reel.next(1.0)
		if piece.is_empty():
			OS.delay_msec(1)
			continue
		count = piece[1]
		if piece[2] == 0:
			sent.append(PackedByteArray())
		sent[piece[0]].append_array(piece[4])
	rec.close()
	DirAccess.remove_absolute(rec.path)
	DirAccess.remove_absolute(dir)
	var ix := _index()
	_check(sent.size() == ix.plays.size(), "the server sends every play (%d)" % sent.size())
	for i in sent.size():
		var clip := TopPlays.unpack(sent[i])
		var play: Dictionary = ix.plays[i]
		var state := ix.state_at(maxf(0.0, play.from - ReplayPlayer.PRE_ROLL))
		_check(clip.play == play and clip.state.pack() == state.pack() and clip.messages.size() == TopPlays.unpack(TopPlays.pack(play, state, _messages)).messages.size(),
			"%s starts and runs as it did in the match" % play.title)
	var none := TopPlaysReel.new()
	none.start("")
	OS.delay_msec(50)
	_check(none.next(1.0) == [0, 0, 0, 0, PackedByteArray()] and none.next(1.0).is_empty(), "a match without plays says so once")


func _early_parts() -> void:
	var net := DedicatedServer.new()
	var p: Dictionary = _index().plays[0]
	var bytes := TopPlays.pack(p, ReplayState.new(), [])
	net._top_play(0, 1, 0, 2, bytes.slice(0, 10))
	net._match_over(0, [], 30, 100, true)
	net._top_play(0, 1, 1, 2, bytes.slice(10))
	_check(net.top_plays.size() == 1 and not net.top_plays_coming, "W46: result between two clip pieces")
	net._welcome(1, 0)
	net._top_play(0, 1, 0, 1, bytes)
	_check(net.top_plays.is_empty(), "early clips wait for the result")
	net._match_over(0, [], 30, 100, true)
	_check(net.top_plays.size() == 1 and not net.top_plays_coming, "W46: complete early clip")
	net._welcome(1, 0)
	net._top_play(0, 1, 0, 1, bytes)
	net._welcome(1, 0)
	net._match_over(0, [], 30, 100, true)
	_check(net.top_plays.is_empty() and net.top_plays_coming, "new welcome drops buffered pieces")
	net._welcome(1, 0)
	net._top_play(0, 0, 0, 0, PackedByteArray())
	net._match_over(0, [], 30, 100, true)
	_check(not net.top_plays_coming, "W46: empty reel before result")
	net._welcome(1, 0)
	net._match_over(0, [], 30, 100, true)
	net._top_play(0, 2, 0, 1, PackedByteArray())
	net._top_play(1, 2, 0, 1, bytes)
	_check(net.top_plays.size() == 1 and not net.top_plays_coming, "a damaged clip does not block later plays")
	net.free()


class ClipWorld extends ClientWorld:
	func rewind_to(_state: ReplayState) -> void:
		pass


func _pause_clip() -> void:
	var old := Game.world
	var player := ClipPlayer.new()
	player.world = ClipWorld.new()
	Game.world = player.world
	player.clips = [{"state": ReplayState.new(), "play": {"from": 2.0, "to": 10.0}, "rate": 60.0, "messages": []}]
	player.play(0)
	player.set_paused(true)
	player._process(2.1)
	_check(not player.is_landing() and not Audio.hushed and Engine.time_scale == 0.0 and player.is_idle(), "W47: pause lands on a visible frame")
	player.set_paused(false)
	_check(Engine.time_scale == 1.0, "W47: resuming restores playback speed")
	player.stop()
	Game.world = old
	player.world.free()
	player.free()


func _pause_seek() -> void:
	var ix := ReplayIndex.new()
	ix.messages = [[25.0, "_spawn", [[{"id": 1, "life": 90.0, "rl": 20.0}]]],
		[30.0, "_lobby", [{"comp": {"paused": true}}]],
		[35.0, "_lobby", [{"comp": {"paused": true}}]],
		[60.0, "_lobby", [{"comp": {"paused": false}}]], [75.0, "_watch", [{}]]]
	ix.build()
	var net := DedicatedServer.new()
	Game.paused = false
	net.load_replay_state(ix.state_at(35.0))
	_check(Game.paused, "W50: seek into a pause")
	Game.paused = true
	var after := ix.state_at(70.0)
	net.load_replay_state(after)
	_check(not Game.paused, "W50: seek beyond resume with no newer lobby message")
	Game.paused = false
	var ward: Dictionary = after.spawns()[0]
	_check(ward.life == 75.0 and ward.rl == 5.0 and ix.state_at(50.0).spawns()[0].life == 85.0, "W51: timers only age during active play")
	net.free()


func _oversize() -> void:
	var reel := TopPlaysReel.new()
	var large := PackedByteArray()
	large.resize(TopPlaysReel.PIECE * TopPlaysReel.MAX_PIECES + 1)
	var small := TopPlays.pack(_index().plays[0], ReplayState.new(), [])
	reel.clips = [large, small]
	reel.start("")
	while not WorkerThreadPool.is_task_completed(reel._task):
		OS.delay_msec(1)
	var piece := reel.next(1.0)
	var net := DedicatedServer.new()
	net._match_over(0, [], 30, 100, true)
	if not piece.is_empty():
		net.callv("_top_play", piece)
	_check(net.top_plays.size() == 1 and not net.top_plays_coming, "W53: skip oversized clips before numbering")
	reel.cancel()
	net.free()


func _credit() -> void:
	var state := _index().state_at(5.0)
	state.units[1].ign = "A"
	var finder := TopPlays.new()
	var row := [1]
	row.resize(15)
	row[14] = "B"
	state.apply([6.0, "_roster", [{"full": [row]}]])
	finder.watch([7.0, "_died", [4, 1, 0]], state)
	_check(finder.kills.back().player == "B", "W54: the replacement gets the kill")
	state.apply([8.0, "_roster", [{"diff": [[1, 14, ""]]}]])
	finder.watch([9.0, "_died", [5, 1, 0]], state)
	_check(finder.kills.back().player == "" and finder._runs().size() == 2, "W54: bot takeover gets no human bonus or inherited run")


func _odds() -> void:
	var finder := TopPlays.new()
	var state := _index().state_at(5.0)
	finder.watch([10.0, "_died", [4, 1, 0]], state)
	finder.watch([11.0, "_died", [5, 1, 0]], state)
	finder.kills[0].merge({"allies": 0, "enemies": 1}, true)
	finder.kills[1].merge({"allies": 1, "enemies": 3}, true)
	_check("Won A 2 On 3" in finder.best()[0].detail, "W55: both sides of the odds come from the same kill")


func _long_run() -> void:
	var finder := TopPlays.new()
	var state := _index().state_at(5.0)
	for i in 3:
		state.match_seconds = 10.0 + i * 9.0
		finder.watch([state.match_seconds, "_died", [4 + i, 1, 0]], state)
	var play: Dictionary = finder.best()[0]
	_check(play.title == "Triple Kill" and play.at == 10.0 and play.from <= play.at and play.to >= 28.0, "W52: include the first kill in a long Triple Kill")
	state.match_seconds = 37.5
	finder.watch([37.5, "_died", [4, 1, 0]], state)
	play = finder.best()[0]
	var ix := _index()
	var bytes := TopPlays.pack(play, ix.state_at(maxf(0.0, play.from - ReplayPlayer.PRE_ROLL)), _messages)
	_check(play.to - play.from == 30.0 and play.from <= play.at, "W52: 30-second fixture packs to %d bytes" % bytes.size())
	state.match_seconds = 46.5
	finder.watch([46.5, "_died", [5, 1, 0]], state)
	play = finder.best()[0]
	_check(play.from <= play.at and play.at == 19.0 and play.clock == 19.0 and play.kills == 4 and play.title == "Quadra Kill", "W52: drop and recount kills beyond 30 seconds")
	_large_run()


func _large_run() -> void:
	var rec := ReplayRecorder.new()
	rec.reel = TopPlaysReel.new()
	var dir := OS.get_cache_dir().path_join("relay_large_run_%d" % OS.get_process_id())
	if not _check(rec.open(dir, {}), "open oversized run fixture"):
		return
	var noise := PackedByteArray()
	noise.resize(1000000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	for i in range(0, noise.size(), 4):
		noise.encode_u32(i, rng.randi())
	var reel := rec.reel
	var messages := _messages.slice(0, 4)
	messages.append_array([[10.0, "_died", [4, 1, 500]], [10.1, "_effects", [noise]], [19.5, "_died", [5, 1, 0]]])
	for m in messages:
		rec._chunk.append(m)
		reel.watch(m)
	rec.flush()
	reel.start(rec.path)
	while not WorkerThreadPool.is_task_completed(reel._task):
		OS.delay_msec(1)
	var piece := reel.next(1.0)
	var clip := TopPlays.unpack(piece[4]) if not piece.is_empty() else {}
	_check(not clip.is_empty() and clip.play.title == "Solo Kill" and clip.play.kills == 1 and clip.play.at == 19.5 and "Bounty" not in clip.play.detail, "W52: recut an oversized run and rescore the retained kill")
	rec.close()
	DirAccess.remove_absolute(rec.path)
	DirAccess.remove_absolute(dir)


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok
