extends Node


class TestWorld extends ClientWorld:
	func rewind_to(_state: ReplayState) -> void:
		Game.game_over = false


class TestPlayer extends ReplayPlayer:
	var world := TestWorld.new()

	func _world() -> ClientWorld:
		return world


func _ready() -> void:
	Keybinds.reset_all(false)
	var failures := 0
	var action := "spectate_scoreboard"
	for code in [KEY_K, KEY_J, KEY_L, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.physical_keycode = code
		var note := Keybinds.bind(action, 0, ev, false)
		if not note.contains("replay") or Keybinds.label(action) != "Tab":
			print("FAIL replay conflict ", code)
			failures += 1
	# A saved binding from an older build still owns its key.
	var k := InputEventKey.new()
	k.physical_keycode = KEY_K
	k.pressed = true
	InputMap.action_add_event(action, k)
	var player := ReplayPlayer.new()
	player._unhandled_input(k)
	if player.is_paused():
		print("FAIL saved spectator shortcut also paused the replay")
		failures += 1
	player.free()
	Keybinds.reset_all(false)
	var replay := TestPlayer.new()
	replay.net = DedicatedServer.new()
	replay.net.replaying = true
	replay.net.match_over.connect(func(_team: int) -> void: Game.game_over = true)
	replay._veil = ColorRect.new()
	replay.messages = [[5.0, "_match_over", [1, [42], 10.0, 5.0]], [15.0, "_gone", [PackedInt32Array()]]]
	replay._index.messages = replay.messages
	replay._length = 15.0
	replay.seek(15.0)
	replay._process(5.0)
	if not Game.game_over or replay.net.winner_team != 1 or replay.net.final_stats != [42]:
		print("FAIL seeking past the result loses the winner or stats")
		failures += 1
	if not replay.is_paused():
		print("FAIL playback did not pause at the end")
		failures += 1
	replay.seek(10.0)
	replay._process(5.0)
	if replay.is_paused() or Engine.time_scale == 0.0:
		print("FAIL jumping back from the end should resume playback")
		failures += 1
	replay.set_paused(true)
	replay.seek(0.0)
	if not replay.is_paused():
		print("FAIL seeking should preserve a viewer pause")
		failures += 1
	replay.set_paused(false)
	replay.seek(15.0)
	replay._process(5.0)
	replay.set_paused(not replay.is_paused())
	if replay.is_paused() or replay.time() != replay.start_time():
		print("FAIL one press should restart the replay")
		failures += 1
	Engine.time_scale = 1.0
	replay.world.free()
	replay._veil.free()
	replay.net.free()
	replay.free()
	print("Replay controls: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
