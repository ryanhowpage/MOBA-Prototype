extends Node
## Smoke test for the Relay Spectator's link to OBS (core/obs_link.gd), against a
## stand-in for OBS Studio that speaks obs-websocket 5:
##   godot --headless --path . res://tests/obs_link_smoke.tscn
## It checks: off by default; the password handshake; Set Up Scenes makes its own
## collection, once, and never while live; each moment of a match gets its scene;
## a scene of the caster's own is left alone; a missing scene is skipped; it links
## again after OBS closes; and what it says when OBS isn't there to talk to.
## With --real-obs it links to the OBS running on this computer instead, sets up
## the scenes and goes through every moment.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _obs := FakeObs.new()
var _link: ObsLink
var _net: DedicatedServer


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ObsLink.SETTINGS))
	get_window().title = SpectatorApp.TITLE
	_net = DedicatedServer.instance(get_tree())
	_link = ObsLink.instance(get_tree())
	_moments()
	if "--real-obs" in OS.get_cmdline_user_args():
		await _real()
		return _finish()
	add_child(_obs)
	var file := ProjectSettings.globalize_path("user://obs_link_smoke.json")
	ObsLink.remote_file = file
	_check(not _link.on and _link.note == "Off", "off until the caster turns it on")

	_write(file, false)
	_link.set_on(true)
	await _wait(0.2)
	_check("WebSocket Server Settings" in _link.note, "says how to turn OBS's remote control on")
	_write(file, true)
	_obs.password = "other"
	await _until(func() -> bool: return "password" in _link.note, 8.0)
	_check("password" in _link.note and not _link.ready_to_switch, "a refused password shows")
	_obs.password = FakeObs.PASSWORD
	_check(await _until(func() -> bool: return _link.ready_to_switch, 8.0), "links with OBS's own password")
	await _wait(0.3)
	_check(_obs.program == "My Stream" and "Set Up Scenes" in _link.note, "a collection without the Relay scenes is left alone")

	await _set_up()
	await _follows()
	_finish()


func _moments() -> void:
	_net.lobby = {}
	_check(ObsLink.moment(null) == "Waiting" and ObsLink.moment(_net) == "Waiting", "no match: Waiting")
	for phase in {"lobby": "Waiting", "selection": "Draft", "draft": "Draft", "match": "Match", "results": "Results"}:
		_net.lobby = {"phase": phase}
		_check(ObsLink.moment(_net) == {"lobby": "Waiting", "selection": "Draft", "draft": "Draft", "match": "Match", "results": "Results"}[phase], "%s has its scene" % phase)
	_net.lobby = {"phase": "match"}
	_net.tape = LiveTape.new()
	_net.tape.on_air = true
	_check(ObsLink.moment(_net) == "Replay", "an instant replay has its own")
	_net.tape = null
	_net.winner_team = 0
	_check(ObsLink.moment(_net) == "Results", "the winner is Results right away")
	_net.winner_team = -1
	_net.lobby = {}
	_check(ObsLink.is_broadcast_window("The Relay Spectator:Engine:TheRelay.exe", "The Relay Spectator")
		and not ObsLink.is_broadcast_window("Control Window · The Relay Spectator:Engine:TheRelay.exe", "The Relay Spectator")
		and ObsLink.is_broadcast_window("123\r\nThe Relay Spectator\r\nGodot", "The Relay Spectator"), "the Broadcast Window is told from the Control Window")


func _set_up() -> void:
	_obs.live = true
	await _link.set_up()
	_check("live or recording" in _link.note and _obs.collections.size() == 1, "no set up while OBS is live")
	_obs.live = false
	for output in ["GetStreamStatus", "GetRecordStatus"]:
		_obs.refused = [output]
		await _link.set_up()
		_check("didn't say" in _link.note and _obs.collections.size() == 1, "no set up when %s fails" % output)
	_obs.refused = []

	# The caster opens their own collection right before the last step.
	_obs.collections.Mine["Scene"] = []
	_obs.before = {"RemoveScene": func() -> void: _obs.open_collection("Mine")}
	await _link.set_up()
	_check(_obs.scenes() == ["My Stream", "Scene"] and _obs.collection == "Mine" and "another scene collection" in _link.note, "a caster's scene with the same name as OBS's empty one stays")
	_obs.collections.erase(ObsLink.COLLECTION)
	_obs.before = {"CreateInput": func() -> void: _obs.open_collection("Mine")}
	await _link.set_up()
	_check(_obs.collections.Mine == {"My Stream": [], "Scene": []}, "nothing is added to a collection opened halfway (%s)" % _link.note)
	_obs.collections.erase(ObsLink.COLLECTION)

	# A set up that stops halfway is finished by the next one.
	_obs.refused = ["CreateInput"]
	await _link.set_up()
	_check(_obs.items.get("Waiting") == [], "a set up that fails halfway leaves an empty scene")
	_obs.refused = []
	await _link.set_up()
	_check(ObsLink.SCENES.all(func(s: String) -> bool: return ObsLink.PICTURE in _obs.items.get(s, [])), "and the next one fills it")
	_obs.collections.erase(ObsLink.COLLECTION)
	_obs.open_collection("Mine")
	await _wait(0.3)
	await _link.set_up()
	_check(_obs.collection == ObsLink.COLLECTION and _obs.scenes() == ObsLink.SCENES, "Set Up Scenes makes a collection with the five scenes (%s)" % [_obs.scenes()])
	_check(_obs.items.values().all(func(list: Array) -> bool: return ObsLink.PICTURE in list and ObsLink.MIC in list), "each has the picture and the microphone")
	_check(_obs.settings.get("capture_window", _obs.settings.get("window", "")).contains("The Relay Spectator") and not _obs.settings.values().any(func(v) -> bool: return "Control" in str(v)), "it shows the Broadcast Window")
	var asked := _obs.made
	await _link.set_up()
	_check(_obs.made == asked and _obs.collections.size() == 2, "a second time changes nothing")


func _follows() -> void:
	for step in [["draft", "Draft"], ["match", "Match"], ["results", "Results"], ["lobby", "Waiting"], ["draft", "Draft"], ["match", "Match"]]:
		_net.lobby = {"phase": step[0]}
		_check(await _until(func() -> bool: return _obs.program == step[1], 3.0), "%s switches OBS to %s" % step)
	_net.tape = LiveTape.new()
	_net.tape.on_air = true
	Engine.time_scale = 0.25
	_check(await _until(func() -> bool: return _obs.program == "Replay", 3.0), "a replay switches to Replay")
	_net.tape.on_air = false
	Engine.time_scale = 1.0
	_check(await _until(func() -> bool: return _obs.program == "Match", 3.0), "and back to Match when it ends")
	_net.tape.on_air = true
	await _until(func() -> bool: return _obs.program == "Replay", 3.0)
	await _wait(0.1)
	_net.tape.on_air = false
	await _wait(0.8)
	_check(_obs.program == "Match", "a replay that ends during the transition goes back to Match too")
	_obs.pick("Draft")
	await _wait(0.7)
	_check(_obs.program == "Draft", "a scene the caster picks stays until the next moment")
	_obs.add_scene("Caster Desk")
	_obs.pick("Caster Desk")
	await _wait(0.2)
	_net.lobby = {"phase": "results"}
	await _wait(0.8)
	_check(_obs.program == "Caster Desk" and "Caster Desk" in _link.note, "the caster's own scene is never switched away (%s)" % _link.note)
	_obs.pick("Results")
	_net.lobby = {"phase": "draft"}
	_check(await _until(func() -> bool: return _obs.program == "Draft", 3.0), "picking a Relay scene hands OBS back")
	_obs.refused = ["GetSceneList"]
	_obs.add_scene("Extra")
	await _until(func() -> bool: return not _link.ready_to_switch, 2.0)
	_obs.refused = []
	_check(await _until(func() -> bool: return _link.ready_to_switch, 5.0), "it asks again when OBS gave no answer")
	_obs.remove_scene("Match")
	await _wait(0.3)
	_net.lobby = {"phase": "match"}
	await _wait(0.3)
	_check(_obs.program == "Draft" and "no scene named Match" in _link.note, "a missing scene is skipped and named")
	_obs.add_scene("Match")
	_obs.close()
	_check(await _until(func() -> bool: return not _link.ready_to_switch, 3.0), "OBS closing shows")
	_obs.open()
	_check(await _until(func() -> bool: return _obs.program == "Match", 8.0), "it links again and catches up")
	_link.set_on(false)
	_net.lobby = {"phase": "results"}
	await _wait(0.4)
	_check(_obs.program == "Match" and _link.short_state() == "Off", "off means off")


func _real() -> void:
	_link.set_on(true)
	if "--picture=image" in OS.get_cmdline_user_args():
		# For an OBS whose screen can't capture windows.
		ObsLink.picture_kind = "image_source"
	if not await _until(func() -> bool: return _link.ready_to_switch, 10.0):
		return _check(false, "links to the real OBS (%s)" % _link.note)
	await _link.set_up()
	print("SAID ", _link.note)
	_check(_link.collection == ObsLink.COLLECTION and ObsLink.SCENES.all(func(s: String) -> bool: return s in _link.scenes),
		"the real OBS has the five scenes (%s)" % [_link.scenes])
	for step in [["draft", "Draft"], ["match", "Match"], ["results", "Results"], ["lobby", "Waiting"]]:
		_net.lobby = {"phase": step[0]}
		_check(await _until(func() -> bool: return _link.scene == step[1], 5.0), "the real OBS goes to %s" % step[1])
	var items := await _link._call("GetSceneItemList", {"sceneName": "Match"})
	print("ITEMS ", items.data.get("sceneItems", []).map(func(i: Dictionary) -> String: return "%s %s" % [i.sourceName, i.sceneItemTransform.boundsWidth]))
	var had := _link.scenes
	await _link.set_up()
	_check(_link.scenes == had, "a second set up changes nothing")


func _write(file: String, enabled: bool) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"server_enabled": enabled, "server_port": _obs.port, "server_password": FakeObs.PASSWORD}))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ObsLink.SETTINGS))
	get_tree().quit(1 if _failures > 0 else 0)


## Just enough of OBS Studio.
class FakeObs extends Node:
	const PASSWORD := "a password"
	const SALT := "salt"
	const CHALLENGE := "challenge"
	var password := PASSWORD
	var port := 0
	var live := false
	## Seconds a transition takes. OBS tells of a new scene once it has ended.
	var transition := 0.5
	## Requests that fail, and what to do right before one: {request: Callable}.
	var refused := []
	var before := {}
	var made := 0
	var collection := "Mine"
	var collections := {"Mine": {"My Stream": []}}
	var items: Dictionary:
		get: return collections[collection]
	var program := "My Stream"
	var inputs := {}
	var settings := {}
	var _tcp := TCPServer.new()
	var _ws: WebSocketPeer = null
	var _greeted := false
	var _next := 0

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		open()

	func open() -> void:
		_tcp.listen(port, "127.0.0.1")
		port = _tcp.get_local_port()

	func close() -> void:
		_tcp.stop()
		_ws.close()

	func scenes() -> Array:
		return items.keys()

	func pick(s: String) -> void:
		program = s
		await get_tree().create_timer(transition, true, false, true).timeout
		if program == s:
			_event("CurrentProgramSceneChanged", {"sceneName": s})

	func open_collection(c: String) -> void:
		_event("CurrentSceneCollectionChanging", {"sceneCollectionName": collection})
		collection = c
		program = scenes()[0]
		_event("CurrentSceneCollectionChanged", {"sceneCollectionName": c})

	## No two collections share a scene's ID.
	func uuid(s: String) -> String:
		return collection + "/" + s

	## The scene a request names, or "" when it isn't in the open collection.
	func named(d: Dictionary) -> String:
		for s: String in scenes():
			if d.get("sceneUuid", "") == uuid(s) or d.get("sceneName", "") == s:
				return s
		return ""

	func add_scene(s: String) -> void:
		items[s] = []
		_event("SceneListChanged", {})

	func remove_scene(s: String) -> void:
		items.erase(s)
		_event("SceneListChanged", {})

	func _process(_delta: float) -> void:
		if _tcp.is_listening() and _tcp.is_connection_available():
			_ws = WebSocketPeer.new()
			_ws.accept_stream(_tcp.take_connection())
			_greeted = false
		if _ws == null:
			return
		_ws.poll()
		if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return
		if not _greeted:
			_greeted = true
			_send(0, {"rpcVersion": 1, "authentication": {"salt": SALT, "challenge": CHALLENGE}})
		while _ws.get_available_packet_count() > 0:
			var m: Dictionary = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
			if int(m.op) == 1:
				if m.d.authentication != ObsLink.answer(password, SALT, CHALLENGE):
					_ws.close(ObsLink.WRONG_PASSWORD, "no")
					return
				_send(2, {"negotiatedRpcVersion": 1})
			elif int(m.op) == 6:
				var data = _do(m.d.requestType, m.d.get("requestData", {}))
				_send(7, {"requestType": m.d.requestType, "requestId": m.d.requestId,
					"requestStatus": {"result": data != null, "code": 100 if data != null else 600}, "responseData": data})

	func _do(what: String, d: Dictionary) -> Variant:
		if before.has(what):
			var act: Callable = before[what]
			before.erase(what)
			act.call()
		if what in refused:
			return null
		match what:
			"GetSceneCollectionList":
				return {"currentSceneCollectionName": collection, "sceneCollections": collections.keys()}
			"GetSceneList":
				return {"currentProgramSceneName": program, "scenes": scenes().map(func(s: String) -> Dictionary: return {"sceneName": s, "sceneUuid": uuid(s)})}
			"GetCurrentProgramScene":
				return {"currentProgramSceneName": program}
			"GetSceneItemList":
				return {"sceneItems": items[named(d)]} if named(d) != "" else null
			"GetStreamStatus", "GetRecordStatus":
				return {"outputActive": live}
			"GetVideoSettings":
				return {"baseWidth": 1920, "baseHeight": 1080}
			"GetInputKindList":
				return {"inputKinds": ObsLink.sources().map(func(s: Array) -> String: return s[1])}
			"GetInputList":
				return {"inputs": inputs.keys().map(func(s: String) -> Dictionary: return {"inputName": s})}
			"CreateSceneCollection":
				made += 1
				collections[d.sceneCollectionName] = {"Scene": []}
				inputs = {}
				open_collection(d.sceneCollectionName)
			"SetCurrentSceneCollection":
				open_collection(d.sceneCollectionName)
			"CreateScene":
				made += 1
				add_scene(d.sceneName)
				return {"sceneUuid": uuid(d.sceneName)}
			"RemoveScene":
				made += 1
				if named(d) == "":
					return null
				remove_scene(named(d))
			"CreateInput", "CreateSceneItem":
				if named(d) == "":
					return null
				made += 1
				var n: String = d.get("inputName", d.get("sourceName", ""))
				inputs[n] = true
				items[named(d)].append(n)
				_next += 1
				return {"sceneItemId": _next}
			"SetSceneItemTransform":
				pass
			"GetInputPropertiesListPropertyItems":
				return {"propertyItems": [{"itemValue": "5\r\nControl Window · The Relay Spectator\r\nGodot"}, {"itemValue": "6\r\nThe Relay Spectator\r\nGodot"}]}
			"SetInputSettings":
				settings.merge(d.inputSettings, true)
			"SetCurrentProgramScene":
				if not d.sceneName in items:
					return null
				pick(d.sceneName)
			_:
				return null
		return {}

	func _event(kind: String, data: Dictionary) -> void:
		_send(5, {"eventType": kind, "eventIntent": 1, "eventData": data})

	func _send(op: int, d: Dictionary) -> void:
		if _ws != null:
			_ws.send_text(JSON.stringify({"op": op, "d": d}))
