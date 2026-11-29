extends Node
## Test helper: a UDP relay that adds latency, jitter and packet loss between
## online clients and a dedicated server, so you can feel (or measure) what
## players on a slow connection get. Run it between a server and clients:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/lag_proxy.tscn -- --listen=7778 --target-port=7777 --delay-ms=50 &
##   godot --headless --path . res://tests/latency_probe.tscn -- --port=7778
## Options: --listen=N  --target=ADDRESS  --target-port=N
##   --delay-ms=N   added one way, so 50 adds 100 ms to the round trip
##   --jitter-ms=N  plus a random 0..N ms on each packet (may reorder)
##   --loss=F       drop this fraction of packets (0.05 = 5%), both ways
## It runs until killed.

var _listen := 7778
var _target := "127.0.0.1"
var _target_port := DedicatedServer.DEFAULT_PORT
var _delay_ms := 50.0
var _jitter_ms := 0.0
var _loss := 0.0
var _server := UDPServer.new()
## One entry per client: {"client": PacketPeerUDP (to the client),
## "upstream": PacketPeerUDP (to the server)}.
var _links: Array = []
## Packets waiting to go out: [due_usec, PacketPeerUDP, PackedByteArray].
var _queue: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--listen="):
			_listen = v.to_int()
		elif a.begins_with("--target="):
			_target = v
		elif a.begins_with("--target-port="):
			_target_port = v.to_int()
		elif a.begins_with("--delay-ms="):
			_delay_ms = v.to_float()
		elif a.begins_with("--jitter-ms="):
			_jitter_ms = v.to_float()
		elif a.begins_with("--loss="):
			_loss = v.to_float()
	var err := _server.listen(_listen)
	if err != OK:
		push_error("LagProxy: could not listen on UDP %d" % _listen)
		get_tree().quit(1)
		return
	print("LagProxy: UDP %d -> %s:%d, +%.0f ms each way (+0..%.0f jitter), %.1f%% loss"
		% [_listen, _target, _target_port, _delay_ms, _jitter_ms, _loss * 100.0])


func _process(_delta: float) -> void:
	_server.poll()
	while _server.is_connection_available():
		var client := _server.take_connection()
		var up := PacketPeerUDP.new()
		up.connect_to_host(_target, _target_port)
		_links.append({"client": client, "upstream": up})
	for link in _links:
		var client: PacketPeerUDP = link.client
		var up: PacketPeerUDP = link.upstream
		while client.get_available_packet_count() > 0:
			_delay(up, client.get_packet())
		while up.get_available_packet_count() > 0:
			_delay(client, up.get_packet())
	var now := Time.get_ticks_usec()
	var i := 0
	while i < _queue.size():
		var q: Array = _queue[i]
		if q[0] <= now:
			(q[1] as PacketPeerUDP).put_packet(q[2])
			_queue.remove_at(i)
		else:
			i += 1
	# Wake often so the added delay stays accurate (about half a millisecond).
	OS.delay_usec(500)


func _delay(to: PacketPeerUDP, packet: PackedByteArray) -> void:
	if _loss > 0.0 and randf() < _loss:
		return
	var ms := _delay_ms + randf() * _jitter_ms
	_queue.append([Time.get_ticks_usec() + int(ms * 1000.0), to, packet])
