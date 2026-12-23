extends Node
## Results and packet cadence without launching a match or a stream app.

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		print("FAIL ", label)
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	scene_file_path = "res://net/client.tscn"
	var me := Champion.new()
	me.apply_data(load("res://data/keel.tres"), Game.TEAM_BLUE)
	add_child(me)
	me.kills = 4
	Game.player = me
	Game.match_time = 440.0
	StreamFeed.start(47898)
	Game.end_match(Game.TEAM_BLUE)
	Game.match_time = 35.0
	me.kills = 0
	Game.player = null
	Game.spectating = true
	var result: Dictionary = StreamFeed.snapshot().get("match", {})
	check(result.get("won", false) and result.get("time") == 440 and result.get("me", {}).get("kills") == 4, "clip preserves result before first packet")
	Game.game_over = false
	check(not StreamFeed.snapshot().get("match", {}).has("won"), "new match clears result")
	StreamFeed._process(0.0)
	StreamFeed._process(4.0)
	check(StreamFeed._sent == 1, "fast game time does not flood the listener")
	StreamFeed.start(47898)
	StreamFeed._process(0.0)
	OS.delay_msec(510)
	StreamFeed._process(0.0)
	check(StreamFeed._sent == 2, "real time keeps packets flowing while paused")
	StreamFeed.stop()
	print("Stream results: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
