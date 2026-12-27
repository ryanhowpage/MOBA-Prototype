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
	var storm := AllyStorm.new()
	storm.visual_only = true
	add_child(storm)
	storm._process(0.1)
	check(not storm.is_queued_for_deletion(), "Losing sight does not end a storm")
	var target := Champion.new()
	storm.target = target
	target.alive = false
	storm._process(0.1)
	target.alive = true
	check(storm.is_queued_for_deletion(), "Revive cannot restore a dead storm")
	target.free()
	get_tree().quit(int(failures != 0))
