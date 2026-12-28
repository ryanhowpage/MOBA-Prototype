class_name CasterDeck
extends Node
## Lets a Stream Deck run the Relay Spectator (tools/stream_deck). While a match
## or replay is open the app listens on PORT, on this computer only. Each packet
## is one small JSON order, {"v": 1, "do": "kill"}; an empty "do" only asks how
## things stand. The answer goes back to whoever asked: what the camera and the
## replay are doing, for the keys' pictures. Never names, accounts or addresses.

const HOST := "127.0.0.1"
const PORT := 47834
## Raise when a field changes meaning.
const FORMAT := 1
const MOST_PER_FRAME := 16

## Tests running side by side each take their own.
static var port := PORT

var hud: SpectatorHud
var _udp := PacketPeerUDP.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Taken when a second Spectator is open: the first one keeps the keys.
	set_process(_udp.bind(port, HOST) == OK)


func _exit_tree() -> void:
	_udp.close()


func _process(_delta: float) -> void:
	for i in MOST_PER_FRAME:
		if _udp.get_available_packet_count() == 0:
			return
		var bytes := _udp.get_packet()
		var json := JSON.new()
		if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary or int(json.data.get("v", 0)) != FORMAT:
			continue
		var what := str(json.data.get("do", ""))
		var done := order(what)
		var out := state()
		out["did"] = what
		out["ok"] = done
		_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
		_udp.put_packet(JSON.stringify(out).to_utf8_buffer())


## Does what a key asks. False when it can't be done now.
func order(what: String) -> bool:
	var replay := hud.replay
	match what:
		"":
			return true
		"auto":
			hud.set_director(not hud.director)
		"fight":
			var fight := ShotFinder.fight(hud.voyagers())
			if fight.is_empty():
				return false
			hud.set_follow(fight.who)
		"clean":
			hud.set_hud_hidden(hud.visible)
		"cam1", "cam2", "cam3", "cam4":
			var i := what.right(1).to_int() - 1
			if i >= ShotFinder.cameras().size():
				return false
			hud.go_to_camera(i)
		"recent", "kill":
			if replay == null or not replay.ready_to_play() or (what == "kill" and replay.kills().is_empty()):
				return false
			if what == "kill":
				replay.play_last_kill()
			else:
				replay.play_recent()
		"speed":
			if replay == null:
				return false
			var at := InstantReplay.SPEEDS.find(replay.speed)
			replay.set_speed(InstantReplay.SPEEDS[(at + 1) % InstantReplay.SPEEDS.size()])
		"back":
			if replay == null or not replay.on_air():
				return false
			replay.back_to_live()
		"team", "player", "duel", "damage", "gold", "sources":
			return hud.graphics.press(what)
		"standings":
			return hud.graphics.press_scene(BroadcastGraphics.STANDINGS)
		_:
			return false
	return true


func state() -> Dictionary:
	var replay := hud.replay
	return {
		"v": FORMAT,
		"live": replay != null and replay.ready_to_play(),
		"on_air": replay != null and replay.on_air(),
		"speed": InstantReplay.speed_text(replay.speed) if replay != null else "",
		"kills": replay.kills().size() if replay != null else 0,
		"auto": hud.director,
		"clean": not hud.visible,
		"fight": ShotFinder.fight(hud.voyagers()).get("text", ""),
		# The stats graphic that is up and the seconds it has left (0 when it
		# is kept up), and whether the Standings scene can be shown or is up.
		"graphic": hud.graphics.up,
		"graphic_left": 0 if hud.graphics.keep else ceili(hud.graphics.left),
		"standings": "up" if hud.graphics.scene == BroadcastGraphics.STANDINGS else "ready" if hud.graphics.feed.has_event() else "",
		"match_over": hud.match_over(),
		"cameras": ShotFinder.cameras().map(func(c: Dictionary) -> String: return c.name),
	}
