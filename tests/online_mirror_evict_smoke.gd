extends Node3D
## N62: online, when Photon places a mirror past her cap the server drops
## one of her mirrors, and clients drop their copy of that same mirror (no
## ghost mirror left until its timer runs out). The server names the
## dropped mirrors in the new mirror's message ("ev"), so this holds when
## a refresh (Lightstep) changed which one is oldest, and when the client
## doesn't know Photon (placed while she was unseen). Runs the server's
## effect collector and ClientWorld._on_effects directly (no sockets):
##   godot --headless --path . res://tests/online_mirror_evict_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## A client world that skips its boot (no server to connect to here).
class TestClient extends ClientWorld:
	func _ready() -> void:
		pass

var failures := 0
var server: DedicatedServer
var client: TestClient
var photon: Champion


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


## Sends `m` (new or refreshed) from the server to the client.
func _send(m: Mirror) -> void:
	server._new_effects.append(m)
	var sent := []
	for e in server._collect_effects():
		sent.append(e.fx)
	client._on_effects(sent)
	await get_tree().process_frame


func _place(at: Vector3) -> int:
	var m := Mirror.place(photon, at, 6.0, 2)
	var id := m.mirror_id
	await _send(m)
	return id


func _copy_ids() -> Array:
	return client.get_children().filter(func(n): return n is Mirror and not n.is_queued_for_deletion()) \
		.map(func(m): return m.mirror_id)


func _clear() -> void:
	for m in Mirror.all.duplicate():
		if is_instance_valid(m):
			m.free()
	await get_tree().process_frame


func _run() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	photon = Champion.new()
	photon.apply_data(load("res://data/photon.tres"), 0)
	add_child(photon)
	photon.set_meta("net_id", 7)
	var puppet := Champion.new()
	puppet.apply_data(load("res://data/photon.tres"), 0)
	puppet.puppet = true
	add_child(puppet)
	server = DedicatedServer.new()
	client = TestClient.new()
	client.net = DedicatedServer.new()
	client.net.my_team = 1
	client._units[7] = puppet
	add_child(client)
	client.set_process(false)
	client.set_physics_process(false)

	print("== Three mirrors in a row")
	var a := await _place(Vector3(0, 0, 0))
	var b := await _place(Vector3(3, 0, 0))
	var c := await _place(Vector3(6, 0, 0))
	var ids := _copy_ids()
	check(Mirror.of(photon).size() == 2, "the server keeps 2 of Photon's mirrors")
	check(ids.size() == 2, "the client keeps 2 copies too, not 3 (%d)" % ids.size())
	check(not ids.has(a) and ids.has(b) and ids.has(c), "the copy dropped is the oldest one")
	var bm = Mirror.by_id(b)
	bm.refresh()
	await _send(bm)
	check(_copy_ids().size() == 2, "a refreshed mirror keeps both copies")
	await _clear()

	print("== Lightstep refresh changes which mirror is oldest")
	var m1 := await _place(Vector3(0, 0, 0))
	var m2 := await _place(Vector3(3, 0, 0))
	var r = Mirror.by_id(m1)
	r.refresh()
	await _send(r)
	var m3 := await _place(Vector3(6, 0, 0))
	var server_ids := Mirror.of(photon).map(func(m): return m.mirror_id)
	ids = _copy_ids()
	check(server_ids.has(m1) and not server_ids.has(m2), "the server drops m2 (m1 was refreshed)")
	check(ids.has(m1) and not ids.has(m2) and ids.has(m3), "the client drops m2 too, not m1 (%s)" % [ids])
	await _clear()

	print("== Photon unseen by the client")
	client._units.erase(7)
	var u1 := await _place(Vector3(0, 0, 0))
	var u2 := await _place(Vector3(3, 0, 0))
	var u3 := await _place(Vector3(6, 0, 0))
	ids = _copy_ids()
	check(ids.size() == 2 and not ids.has(u1) and ids.has(u2) and ids.has(u3), "copies with no known caster are dropped too (%s)" % [ids])

	client.net.free()
	server.free()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
