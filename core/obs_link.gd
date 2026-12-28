class_name ObsLink
extends Node
## Lets the Relay Spectator switch the scenes of the OBS Studio on this computer:
## Waiting, Draft, Match, Replay, Results and Standings, as the match goes. Off until the
## caster turns it on (ui/spectator_home.gd, ui/control_window.gd).
##
## The caster stays in charge. The app only switches when the moment changes,
## and only away from one of its own six scenes: while OBS shows any other
## scene, such as a caster desk, it leaves OBS alone. Scenes are found by name,
## so a caster can use their own; set_up() makes a collection with all six.
##
## Talks obs-websocket 5, like the Relay Stream app (tools/stream_app/obs.go),
## with the port and password OBS keeps in its own settings file.

signal changed

const NODE_NAME := "ObsLink"
const SETTINGS := "user://obs_link.cfg"
const COLLECTION := "The Relay Broadcast"
const WAITING := "Waiting"
const DRAFT := "Draft"
const MATCH := "Match"
const REPLAY := "Replay"
const RESULTS := "Results"
const STANDINGS := "Standings"
const SCENES := [WAITING, DRAFT, MATCH, REPLAY, RESULTS, STANDINGS]
const PICTURE := "The Relay Broadcast Window"
const SOUND := "The Relay Sound"
const MIC := "Caster Microphone"
const LEFT := "Set up stopped, as OBS moved to another scene collection. Press Set Up Scenes to finish"
const RETRY_SECONDS := 3.0
const ANSWER_SECONDS := 10.0
## obs-websocket's numbers: a wrong password, "not ready" (it is switching
## collections), and the events for scenes, collections and OBS closing.
const WRONG_PASSWORD := 4009
const NOT_READY := 207
const EVENTS := 1 | 2 | 4

## OBS's settings for its remote control. Tests point it at their own.
static var remote_file := ""
## How OBS captures a window: its source type. Linux only matters for tests.
static var picture_kind := "window_capture" if OS.has_feature("windows") else "xcomposite_input"

var on := false
## Linked, and OBS said which scenes it has.
var ready_to_switch := false
## What to tell the caster.
var note := ""
## The scene viewers see, and every scene in the open collection.
var scene := ""
var scenes: Array = []
var collection := ""
var setting_up := false

var _ws: WebSocketPeer = null
var _retry_left := 0.0
var _password := ""
var _next_id := 0
var _waiting := {}
var _moment := ""
## The caster opened another collection while the scenes were being made.
var _left_ours := false


static func instance(tree: SceneTree) -> ObsLink:
	var link: ObsLink = tree.root.get_node_or_null(NODE_NAME)
	if link == null:
		link = ObsLink.new()
		link.name = NODE_NAME
		tree.root.add_child(link)
	return link


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	on = bool(cfg.get_value("obs", "on", false))
	note = "" if on else "Off"


func set_on(value: bool) -> void:
	on = value
	var cfg := ConfigFile.new()
	cfg.set_value("obs", "on", on)
	cfg.save(SETTINGS)
	_drop("" if on else "Off")
	_retry_left = 0.0


## What the broadcast shows now, as the name of its scene.
static func moment(net: DedicatedServer) -> String:
	if StandingsBoard.showing > 0:
		return STANDINGS
	if net == null:
		return WAITING
	if net.tape != null and net.tape.on_air:
		return REPLAY
	if not net.replaying:
		match net.lobby.get("phase", ""):
			DedicatedServer.PHASE_SELECTION, DedicatedServer.PHASE_DRAFT:
				return DRAFT
			DedicatedServer.PHASE_RESULTS:
				return RESULTS
			DedicatedServer.PHASE_MATCH:
				pass
			_:
				return WAITING
	return RESULTS if net.winner_team >= 0 else MATCH


func _process(delta: float) -> void:
	if not on:
		return
	if _ws == null:
		_retry_left -= delta / maxf(Engine.time_scale, 0.01)
		if _retry_left <= 0.0:
			_connect()
		return
	_ws.poll()
	while _ws != null and _ws.get_available_packet_count() > 0:
		_read(_ws.get_packet())
	if _ws == null:
		return
	if _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_drop("OBS didn't accept its own password. Close OBS and open it again" if _ws.get_close_code() == WRONG_PASSWORD
			else "OBS isn't open on this computer")
		return
	var now := moment(get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME))
	if now != _moment and ready_to_switch and not setting_up:
		_moment = now
		_switch()


func _exit_tree() -> void:
	_drop("")


## To the scene of this moment, unless the caster has OBS on one of their own.
## Asks OBS first: its scene events only come once a transition has ended.
func _switch() -> void:
	var ws := _ws
	var got := await _call("GetCurrentProgramScene")
	if _ws != ws or setting_up:
		return
	if not got.ok:
		_look_later()
		return
	scene = str(got.data.get("currentProgramSceneName", ""))
	# The moment may have changed again while OBS answered: go to the newest.
	# A collection made before the Standings scene shows it on the last one.
	if scene in SCENES and _moment in scenes and scene != _moment:
		_ask("SetCurrentProgramScene", {"sceneName": _moment})
	_tell()


# ---------------------------------------------------------- the connection

func _connect() -> void:
	_retry_left = RETRY_SECONDS
	var remote := _remote()
	if remote.has("problem"):
		_say(remote.problem)
		return
	_password = remote.password
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	if _ws.connect_to_url("ws://127.0.0.1:%d" % remote.port) != OK:
		_drop("OBS isn't open on this computer")


func _drop(why: String) -> void:
	if _ws != null:
		_ws.close()
	_ws = null
	_retry_left = RETRY_SECONDS
	ready_to_switch = false
	scene = ""
	scenes = []
	_moment = ""
	var asked := _waiting.values()
	_waiting = {}
	for reply: Reply in asked:
		reply.finish({}, 0, "OBS closed")
	_say(why)


## Where OBS listens: {port, password}, or {problem} to tell the caster.
static func _remote() -> Dictionary:
	var file := remote_file
	if file == "":
		var home := OS.get_environment("APPDATA") if OS.has_feature("windows") else OS.get_config_dir()
		file = home.path_join("obs-studio/plugin_config/obs-websocket/config.json")
	var data = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	if not data is Dictionary or not data.get("server_enabled", false):
		return {"problem": "In OBS, open Tools > WebSocket Server Settings and turn on Enable WebSocket server"}
	return {"port": int(data.get("server_port", 4455)), "password": str(data.get("server_password", ""))}


## The answer obs-websocket wants to its challenge.
static func answer(password: String, salt: String, challenge: String) -> String:
	return _hash(_hash(password + salt) + challenge)


static func _hash(text: String) -> String:
	return Marshalls.raw_to_base64(text.sha256_buffer())


func _read(packet: PackedByteArray) -> void:
	var m = JSON.parse_string(packet.get_string_from_utf8())
	if not m is Dictionary or not m.get("d") is Dictionary:
		return
	var d: Dictionary = m.d
	match int(m.get("op", -1)):
		0:
			var hello := {"rpcVersion": 1, "eventSubscriptions": EVENTS}
			var auth = d.get("authentication")
			if auth is Dictionary:
				hello["authentication"] = answer(_password, str(auth.get("salt", "")), str(auth.get("challenge", "")))
			_send(1, hello)
		2:
			_look()
		5:
			_on_event(str(d.get("eventType", "")), d.get("eventData", {}))
		7:
			var reply: Reply = _waiting.get(str(d.get("requestId", "")))
			if reply != null:
				_waiting.erase(str(d.requestId))
				var status: Dictionary = d.get("requestStatus", {})
				var data = d.get("responseData")
				reply.finish(data if data is Dictionary else {}, 0 if status.get("result", false) else int(status.get("code", 1)), str(status.get("comment", "")))


func _on_event(kind: String, data: Dictionary) -> void:
	match kind:
		"CurrentProgramSceneChanged":
			scene = str(data.get("sceneName", ""))
			_tell()
		"CurrentSceneCollectionChanging":
			# Names the collection OBS is leaving.
			if data.get("sceneCollectionName", "") == COLLECTION:
				_left_ours = true
		"SceneListChanged", "SceneNameChanged", "SceneCreated", "SceneRemoved", "CurrentSceneCollectionChanged":
			if not setting_up:
				_look()
		"ExitStarted":
			_drop("OBS isn't open on this computer")


## Asks OBS which scenes it has and which one is on.
func _look() -> void:
	var ws := _ws
	var list := await _call("GetSceneCollectionList")
	var got := await _call("GetSceneList")
	if _ws != ws:
		return
	if not list.ok or not got.ok:
		_look_later()
		return
	collection = str(list.data.get("currentSceneCollectionName", ""))
	scenes = got.data.get("scenes", []).map(func(s: Dictionary) -> String: return str(s.get("sceneName", "")))
	scene = str(got.data.get("currentProgramSceneName", ""))
	ready_to_switch = true
	_tell()


## OBS gave no proper answer: no switching until it does.
func _look_later() -> void:
	ready_to_switch = false
	_moment = ""
	var ws := _ws
	get_tree().create_timer(RETRY_SECONDS, true, false, true).timeout.connect(func() -> void:
		if _ws == ws and ws != null and not ready_to_switch:
			_look())


func _tell() -> void:
	if setting_up:
		return
	var missing := SCENES.filter(func(s: String) -> bool: return not s in scenes)
	if missing.size() == SCENES.size():
		_say("Linked. OBS has no Relay scenes open yet: press Set Up Scenes")
	elif not scene in SCENES:
		_say("Linked. OBS stays on your scene \"%s\" until you pick one of the Relay scenes" % scene)
	elif not missing.is_empty():
		_say("Linked. On %s. This collection has no scene named %s" % [scene, " or ".join(missing)])
	else:
		_say("Linked. On %s" % scene)


## A few words for the Control Window's button.
func short_state() -> String:
	if not on:
		return "Off"
	if not ready_to_switch:
		return "Not Linked"
	return scene if scene in SCENES else "Your Scene"


func _say(text: String) -> void:
	note = text
	changed.emit()


func _send(op: int, d: Dictionary) -> void:
	if _ws != null:
		_ws.send_text(JSON.stringify({"op": op, "d": d}))


func _ask(request: String, data := {}) -> Reply:
	var reply := Reply.new()
	if _ws == null:
		reply.finish.call_deferred({}, 0, "OBS closed")
		return reply
	_next_id += 1
	var id := str(_next_id)
	_waiting[id] = reply
	_send(6, {"requestType": request, "requestId": id, "requestData": data})
	get_tree().create_timer(ANSWER_SECONDS, true, false, true).timeout.connect(func() -> void:
		if _waiting.erase(id):
			reply.finish({}, 1, "OBS didn't answer"))
	return reply


## Sends one request and waits: {ok, data, code, why}. OBS says "not ready"
## while it switches collections, so that one is tried again.
func _call(request: String, data := {}) -> Dictionary:
	for i in 40:
		var reply := _ask(request, data)
		if not reply.over:
			await reply.done
		if reply.code != NOT_READY:
			return {"ok": reply.code == 0 and reply.why == "", "data": reply.data, "code": reply.code, "why": reply.why}
		await get_tree().create_timer(0.25, true, false, true).timeout
	return {"ok": false, "data": {}, "code": NOT_READY, "why": "OBS is busy"}


## One request on its way.
class Reply extends RefCounted:
	signal done
	var over := false
	var data := {}
	var code := 0
	var why := ""

	func finish(d: Dictionary, c: int, w: String) -> void:
		data = d
		code = c
		why = w if c != 0 or w == "OBS closed" else ""
		over = true
		done.emit()


# ---------------------------------------------------------- setting up OBS

## Makes the collection COLLECTION with the six scenes, or opens it and adds
## what is missing. Other collections are never changed, and nothing a caster
## moved or added in this one is.
func set_up() -> void:
	if not ready_to_switch or setting_up:
		return
	setting_up = true
	_say("Setting up the scenes in OBS…")
	var problem := await _set_up()
	setting_up = false
	_moment = ""
	if ready_to_switch:
		await _look()
	if problem != "":
		_say(problem)


func _set_up() -> String:
	var fresh := false
	var list := await _call("GetSceneCollectionList")
	if not list.ok:
		return list.why
	if list.data.get("currentSceneCollectionName", "") != COLLECTION:
		for output in ["GetStreamStatus", "GetRecordStatus"]:
			var status := await _call(output)
			if not status.ok:
				return "OBS didn't say whether it is live or recording. Press Set Up Scenes again"
			if status.data.get("outputActive", false):
				return "OBS is live or recording. Stop that first, then press Set Up Scenes"
		fresh = not COLLECTION in list.data.get("sceneCollections", [])
		var opened := await _call("CreateSceneCollection" if fresh else "SetCurrentSceneCollection", {"sceneCollectionName": COLLECTION})
		if not opened.ok:
			return opened.why
		# Its name changes once the new one is loaded.
		for i in 40:
			list = await _call("GetSceneCollectionList")
			if not list.ok or list.data.get("currentSceneCollectionName", "") == COLLECTION:
				break
			await get_tree().create_timer(0.25, true, false, true).timeout
		if not list.ok or list.data.get("currentSceneCollectionName", "") != COLLECTION:
			return "OBS didn't open the Relay scenes"
	_left_ours = false
	var got := await _call("GetSceneList")
	var video := await _call("GetVideoSettings")
	var kinds := await _call("GetInputKindList")
	var made := await _call("GetInputList")
	for reply in [got, video, kinds, made]:
		if not reply.ok:
			return reply.why
	var have := {}
	for s: Dictionary in got.data.scenes:
		have[s.sceneName] = _scene_key(s.sceneName, s)
	var inputs: Array = made.data.inputs.map(func(i: Dictionary) -> String: return i.inputName)
	var size := Vector2(video.data.baseWidth, video.data.baseHeight)
	for s: String in SCENES:
		if s in have:
			# An empty one is left from a set up that stopped halfway.
			var items := await _call("GetSceneItemList", have[s])
			if not items.ok:
				return items.why
			if not items.data.get("sceneItems", []).is_empty():
				continue
		var problem := await _make_scene(s, have.get(s, {}), inputs, kinds.data.inputKinds, size)
		if problem != "":
			return problem
	if not await _ours_open():
		return LEFT
	if fresh:
		await _call("SetCurrentProgramScene", {"sceneName": WAITING})
		# OBS starts a new collection with one empty scene. Removed by its ID
		# only: a caster's own collection can have a scene with the same name.
		for s: String in have:
			if not s in SCENES and have[s].has("sceneUuid"):
				await _call("RemoveScene", have[s])
	if not await _ours_open():
		return LEFT
	return await _pick_window()


## Whether COLLECTION is still the open one, and has been all along.
func _ours_open() -> bool:
	var list := await _call("GetSceneCollectionList")
	return list.ok and not _left_ours and list.data.get("currentSceneCollectionName", "") == COLLECTION


## How requests name a scene: by its ID, which no other collection shares, or by
## name in an OBS too old to give one.
static func _scene_key(s: String, told: Dictionary) -> Dictionary:
	return {"sceneUuid": told.sceneUuid} if told.has("sceneUuid") else {"sceneName": s}


## Makes the scene `s` and fills it, or fills the empty one that `key` names.
func _make_scene(s: String, key: Dictionary, inputs: Array, kinds: Array, size: Vector2) -> String:
	if not await _ours_open():
		return LEFT
	if key.is_empty():
		var created := await _call("CreateScene", {"sceneName": s})
		if not created.ok:
			return created.why
		key = _scene_key(s, created.data)
	for source: Array in sources():
		if not source[1] in kinds:
			if source[0] == PICTURE:
				return "This OBS can't capture windows. Install OBS Studio again from obsproject.com"
			continue
		if _left_ours:
			return LEFT
		var item: Dictionary
		if source[0] in inputs:
			item = await _call("CreateSceneItem", key.merged({"sourceName": source[0]}))
		else:
			item = await _call("CreateInput", key.merged({"inputName": source[0], "inputKind": source[1], "inputSettings": source[2]}))
			inputs.append(source[0])
		if not item.ok:
			return item.why
		if source[0] == PICTURE:
			await _call("SetSceneItemTransform", key.merged({"sceneItemId": int(item.data.sceneItemId), "sceneItemTransform": {
				"positionX": 0, "positionY": 0, "alignment": 5, "boundsType": "OBS_BOUNDS_SCALE_INNER", "boundsAlignment": 0,
				"boundsWidth": size.x, "boundsHeight": size.y}}))
	return ""


## [name, OBS source type, settings] of what every scene starts with. A new
## collection comes without OBS's own microphone, so it gets one.
static func sources() -> Array:
	if OS.has_feature("windows"):
		# Priority 1: the title has to match, as the Control Window belongs to
		# the same program.
		return [
			[PICTURE, picture_kind, {"method": 2, "priority": 1, "cursor": false, "client_area": true}],
			[SOUND, "wasapi_process_output_capture", {"priority": 2}],
			[MIC, "wasapi_input_capture", {"device_id": "default"}]]
	return [[PICTURE, picture_kind, {"show_cursor": false}], [MIC, "pulse_input_capture", {"device_id": "default"}]]


## Points the picture and the sound at the Broadcast Window.
func _pick_window() -> String:
	var field := "window" if OS.has_feature("windows") else "capture_window"
	var list := await _call("GetInputPropertiesListPropertyItems", {"inputName": PICTURE, "propertyName": field})
	var title := get_window().title
	for item in list.data.get("propertyItems", []):
		var value := str(item.get("itemValue", ""))
		if is_broadcast_window(value, title):
			await _call("SetInputSettings", {"inputName": PICTURE, "inputSettings": {field: value}})
			if OS.has_feature("windows"):
				await _call("SetInputSettings", {"inputName": SOUND, "inputSettings": {field: value}})
			return ""
	return "The scenes are ready, but OBS doesn't see this window. In OBS, open \"%s\" and pick %s" % [PICTURE, title]


## Whether OBS's name for a window ("title:class:program" on Windows, with ":"
## in a title written "#3A"; "number\r\ntitle\r\nclass" on Linux) is the one with
## `title`.
static func is_broadcast_window(value: String, title: String) -> bool:
	if "\r\n" in value:
		return value.get_slice("\r\n", 1) == title
	return value.get_slice(":", 0) == title.replace("#", "#22").replace(":", "#3A")
