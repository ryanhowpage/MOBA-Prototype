extends SceneTree
## Diagnostic: connects to a game server with plain ENet and prints when the
## connection opens and closes, without the game's hello. Usage:
##   godot --headless --script tools/ci/enet_probe.gd -- <address> <port>
var _peer := ENetMultiplayerPeer.new()
var _t0 := 0
var _state := -1

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var address: String = args[0] if args.size() > 0 else "127.0.0.1"
	var port: int = int(args[1]) if args.size() > 1 else 7778
	_t0 = Time.get_ticks_msec()
	print("probe: create_client %s:%d -> %s" % [address, port, error_string(_peer.create_client(address, port))])

func _process(_d: float) -> bool:
	_peer.poll()
	var s := _peer.get_connection_status()
	if s != _state:
		_state = s
		print("probe: %d ms status %s" % [Time.get_ticks_msec() - _t0, ["disconnected", "connecting", "connected"][s]])
	return Time.get_ticks_msec() - _t0 > 15000
