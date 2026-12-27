extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = false
	var server := DedicatedServer.new()
	server.phase = DedicatedServer.PHASE_MATCH
	server._seats = [[0, 2], [0, 0]]
	var proof := "a".repeat(32)
	server._remember_departure({"name": "Guest", "team": 0, "seat": 0, "guest_proof": proof}, false)
	check(server._return_seat("proof:" + proof) == [0, 0], "Guest session retains its seat on the larger team")
	check(server._return_seat("guest:guest").is_empty(), "A name alone cannot claim the session")
	server._peers[3] = {"team": -1, "seat": -1}
	server._take_seat(3, 0, 0)
	check(server._return_seat("proof:" + proof).is_empty(), "A new occupant cancels the return")
	server.free()
	get_tree().quit(int(failures != 0))
