extends Node3D
## N62: online, when Photon places a mirror past her cap the server drops
## her oldest one, and clients drop their copy of it too (no ghost mirror
## left until its timer runs out). Runs the server's effect collector and
## ClientWorld._on_effects directly (no sockets):
##   godot --headless --path . res://tests/online_mirror_evict_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## A client world that skips its boot (no server to connect to here).
class TestClient extends ClientWorld:
	func _ready() -> void:
		pass

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var photon := Champion.new()
	photon.apply_data(load("res://data/photon.tres"), 0)
	add_child(photon)
	photon.set_meta("net_id", 7)
	var puppet := Champion.new()
	puppet.apply_data(load("res://data/photon.tres"), 0)
	puppet.puppet = true
	add_child(puppet)
	var server := DedicatedServer.new()
	var client := TestClient.new()
	client.net = DedicatedServer.new()
	client.net.my_team = 1
	client._units[7] = puppet
	add_child(client)
	client.set_process(false)
	client.set_physics_process(false)
	var placed := []
	var placed_ids := []
	for i in 3:
		var m := Mirror.place(photon, Vector3(i * 3.0, 0, 0), 6.0, 2)
		placed.append(m)
		placed_ids.append(m.mirror_id)
		server._new_effects.append(m)
		var sent := []
		for e in server._collect_effects():
			sent.append(e.fx)
		client._on_effects(sent)
		await get_tree().process_frame
	var copies: Array = client.get_children().filter(func(n): return n is Mirror and not n.is_queued_for_deletion())
	check(Mirror.of(photon).size() == 2, "the server keeps 2 of Photon's mirrors")
	check(copies.size() == 2, "the client keeps 2 copies too, not 3 (%d)" % copies.size())
	var ids := copies.map(func(m): return m.mirror_id)
	check(not ids.has(placed_ids[0]) and ids.has(placed_ids[1]) and ids.has(placed_ids[2]), "the copy dropped is the oldest one")
	# A refresh (Lightstep) re-sends a standing mirror: nothing is dropped.
	placed[1].refresh()
	server._new_effects.append(placed[1])
	var again := []
	for e in server._collect_effects():
		again.append(e.fx)
	client._on_effects(again)
	await get_tree().process_frame
	copies = client.get_children().filter(func(n): return n is Mirror and not n.is_queued_for_deletion())
	check(copies.size() == 2, "a refreshed mirror keeps both copies")
	client.net.free()
	server.free()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
