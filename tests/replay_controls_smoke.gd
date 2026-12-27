extends Node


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
	print("Replay controls: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
