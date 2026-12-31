extends Node

class Link extends DedicatedServer:
	var orders := []
	func send_cast(key: String, p: Vector3, _shift_request := 0, _charge_request := 0) -> void:
		orders.append([key, p])
	func send_release_charge(key: String, p: Vector3) -> void:
		orders.append([key + "-", p])

class Service extends GameAccountService:
	var calls := []
	var during_fetch := Callable()
	func fetch(_path: String, body := "") -> Dictionary:
		calls.append(JSON.parse_string(body))
		if during_fetch.is_valid():
			during_fetch.call()
		return {"code": 200, "body": "{}"}

var failures := 0
var completed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failures += int(not ok)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	Social.stand_in = answer
	Display.friend_messages = true
	# Exercise independent clients eight at a time in one headless process.
	for start in range(0, 20, 8):
		var end := mini(start + 8, 20)
		for i in range(start, end):
			trial("friend%d" % i)
		while completed < end:
			await get_tree().process_frame
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))

func trial(id: String) -> void:
	var net := Link.new()
	add_child(net)
	var client := NetChampion.new()
	client.net = net
	client.data = ChampionData.new()
	client.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(client)
	for key in ["Q", "W"]:
		var ability := AbilityData.new()
		ability.charge_time = 1.0
		client.abilities[key] = ability
		client.ranks[key] = 1
		client.cooldowns[key] = 0.0
	client.mana = 500.0
	for cancel in [false, true]:
		net.orders.clear()
		client._hold_until_usec = Time.get_ticks_usec() + 100000
		check(client.begin_charge("Q", Vector3.RIGHT) and client.release_charge(), "first tap")
		# The wind-up expired between frames, before the timer callback.
		client._hold_until_usec = 0
		check(client.begin_charge("W", Vector3.LEFT), "second press")
		if cancel:
			client.cancel_charge()
		else:
			client.release_charge(Vector3.BACK)
		await get_tree().create_timer(0.15).timeout
		var expected := [["Q", Vector3.RIGHT], ["Q-", Vector3.RIGHT], ["W", Vector3.LEFT]]
		if not cancel:
			expected.append(["W-", Vector3.BACK])
		check(net.orders == expected, "ordered taps with cancel=%s" % cancel)
	client.free()
	var service := Service.new()
	service.mode = "required"
	net.accounts = service
	net.phase = DedicatedServer.PHASE_LOBBY
	var draft := LoadedDraft.new(net)
	check(await draft.open("abcd", "a", false) == LoadedDraft.NO_VOYAGER, "reject invalid lineup")
	check(service.calls.size() == 2 and service.calls[1].get("over", false), "release rejected draft")
	service.calls.clear()
	service.during_fetch = func() -> void:
		draft.code = "abcd"
		draft.sides.append({"account": "a"})
	check(await draft.open("abcd", "a", false) == "" and service.calls.size() == 1, "preserve concurrent load")
	service.free()
	net.free()
	var path := "user://test-write-" + id
	var bytes := id.to_utf8_buffer()
	check(NativeWalk._write_whole(path, bytes) and FileAccess.get_file_as_bytes(path) == bytes, "whole file published")
	DirAccess.remove_absolute(path)
	await messages(id)
	completed += 1

func answer(path: String, body: Dictionary) -> Dictionary:
	if body.has("before") or body.get("text") == "failed":
		await get_tree().process_frame
		return {"code": 503, "data": {}}
	if path.contains("/list"):
		await get_tree().process_frame
		return {"code": 200, "data": {"messages": [{"id": 1, "at": 10, "text": "first", "from": body.id}], "more": true}}
	return {"code": 200, "data": {"id": 3, "text": "sent", "at": 30}}

func messages(id: String) -> void:
	var m := FriendMessages.new()
	add_child(m)
	m.set_process(false)
	m.read(id)
	m._take({"from": id, "id": 2, "at": 20, "text": "received"})
	await m.send(id, "sent")
	await get_tree().process_frame
	var lines: Array = m.chat(id).lines
	check(lines.size() == 3 and lines[1].id == 2 and lines[2].me, "both directions survive first read")
	var box := ChatBox.new()
	add_child(box)
	remove_child(box)
	add_child(box)
	check(Social.messages.arrived.is_connected(box._on_friend_wrote), "chat reconnects after re-entry")
	m.arrived.connect(box._on_friend_wrote)
	m.flush()
	check(m._unknown.size() == 1, "unknown sender waits")
	var friend := {"id": id, "name": "Friend", "status": "online"}
	Social.friends.append(friend)
	Social.changed.emit()
	m.flush()
	check(m._held.is_empty() and box.log_text().contains("received"), "deliver after refresh")
	for i in FriendMessages.PAGE + 2:
		m._take({"from": "missing", "id": i + 1, "text": "waiting"})
	m.flush()
	check(m._unknown.size() == FriendMessages.PAGE, "unknown backlog bounded")
	box.free()
	m.free()

	var window := MessageWindow.new(friend)
	add_child(window)
	await get_tree().process_frame
	for attempt in 2:
		window._more.pressed.emit()
		await get_tree().process_frame
		check(not window._more.disabled and window._hint.text.contains("Couldn't Load"), "history retry %d" % attempt)
	window.line.text = "failed"
	window.send()
	window.line.text = "newer"
	remove_child(window)
	await get_tree().process_frame
	check(Social.messages.drafts[id] == "newer", "failed send keeps newer draft")
	window.free()
