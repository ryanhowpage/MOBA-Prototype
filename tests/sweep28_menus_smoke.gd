extends Node
## Isolated menu and results regressions. No match or service needed.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	_failures += int(not ok)


func _run() -> void:
	await _hover()
	get_tree().quit(_failures)


class HoverNet extends DedicatedServer:
	var hovers := []

	func send_hover(path: String) -> void:
		hovers.append(path)


func _hover() -> void:
	var net := HoverNet.new()
	var lobby := LobbyScreen.new()
	lobby.net = net
	net.voyager_locks = {"locked": true}
	net.draft_state = {"phase": Draft.PHASE_PICK}
	lobby._send_hover("open")
	lobby._send_hover("locked")
	net.draft_state.phase = Draft.PHASE_BAN
	lobby._send_hover("locked")
	_check(net.hovers == ["open", "", "locked"], "W23: locked selection clears the pick hover but can still be banned")
	lobby.free()
	net.free()
