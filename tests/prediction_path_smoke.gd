extends Node
## Online, our own Voyager is only pulled toward the server when it really
## stood somewhere else (ClientWorld.path_offset), not when it walked the same
## path a moment sooner or later, and one slow moment on the connection does
## not throw off the round trip it compares with (ClientWorld._round_trip).
##   godot --headless --path . res://tests/prediction_path_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


class PingServer extends DedicatedServer:
	var last_ms := 50.0

	func last_round_trip_ms() -> float:
		return last_ms


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


## One second of walking 5 m/s along X, then turning to walk along Z at 0.5 s.
func _corner() -> Array:
	var out := []
	for i in 121:
		var t := i / 120.0
		out.append([int(t * 1000000.0), Vector3(minf(t, 0.5) * 5.0, 0.0, maxf(0.0, t - 0.5) * 5.0)])
	return out


func _ready() -> void:
	var path := _corner()
	var last: Vector3 = path[-1][1]
	var off := func(server: Vector3, at: float) -> float:
		return ClientWorld.path_offset(path, server, int(at * 1000000.0), last).length()
	check(off.call(Vector3(1.0, 0, 0), 0.2) < 0.01, "the same place at the same time needs no pull")
	check(off.call(Vector3(1.2, 0, 0), 0.2) < 0.01 and off.call(Vector3(0.7, 0, 0), 0.2) < 0.01, "a little ahead or behind on our own path needs no pull")
	check(off.call(Vector3(2.5, 0, 0.1), 0.48) < 0.01, "nor does it around a corner")
	check(absf(off.call(Vector3(1.0, 0, 0.6), 0.2) - 0.6) < 0.01, "a step to the side is pulled in full")
	check(off.call(Vector3(2.4, 0, 0), 0.2) > 1.0, "so is being far ahead on the path")
	check(off.call(Vector3(0, 0, 0), 0.2) > 0.6, "and being held in place while we walked on")
	var pull := ClientWorld.path_offset(path, Vector3(1.0, 0, 0.6), 200000, last)
	check(pull.z > 0.5 and absf(pull.x) < 0.01, "the pull points at the server's place")
	check(ClientWorld.path_offset([], Vector3(1, 0, 0), 0, Vector3.ZERO).is_equal_approx(Vector3(1, 0, 0)), "without a path it measures from where we stand")

	var client := ClientWorld.new()
	var net := PingServer.new()
	client.net = net
	for ms in [50.0, 52.0, 400.0, 48.0, 51.0]:
		net.last_ms = ms
		client._rtt_sampled_usec = -1000000
		client._round_trip()
	check(absf(client._round_trip() - 51.0) < 0.1, "one slow moment leaves the round trip alone (%.0f ms)" % client._round_trip())
	for i in ClientWorld.RTT_SAMPLES:
		net.last_ms = 90.0
		client._rtt_sampled_usec = -1000000
		client._round_trip()
	check(is_equal_approx(client._round_trip(), 90.0), "a connection that got slower is followed")
	client.free()
	net.free()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)
