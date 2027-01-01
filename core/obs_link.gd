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
## Set Up Scenes also gives each scene its look: the page of core/waiting_page.gd
## on Waiting, and the casters' cameras where core/obs_looks.gd has them. A scene
## the caster changed is never touched, and a camera they moved stays.
##
## Talks obs-websocket 5, like the app around the game (launcher/stream/obs.go),
## with the port and password OBS keeps in its own settings file. That app can
## start the game with, after "--":
##   --link-obs           linked for this run
##   --obs-remote=<file>  the settings file of the app's own streaming engine
##   --caster=<name>      the first caster's name, when it changed in the app
##   --caster2=<name>     the second caster's
## While both are open they tell each other the names through OBS (NAMES).

signal changed
signal _cameras_read

const NODE_NAME := "ObsLink"
const SETTINGS := "user://obs_link.cfg"
const COLLECTION := "The Relay Broadcast"
const WAITING := "Waiting"
const DRAFT := "Draft"
const MATCH := "Match"
const REPLAY := "Replay"
const RESULTS := "Results"
const STANDINGS := "Standings"
## The app's cover over everything (launcher/stream), in the same collection.
const HIDDEN := "Screen Hidden"
const SCENES := [WAITING, DRAFT, MATCH, REPLAY, RESULTS, STANDINGS]
const PICTURE := "The Relay Broadcast Window"
const SOUND := "The Relay Sound"
const MIC := "Caster Microphone"
const PAGE := "Waiting Page"
## What the app and this call the casters' names in the events they send.
const NAMES := "relay_casters"
const CAMERAS := ["Caster 1 Camera", "Caster 2 Camera"]
## A Discord call's window in place of a caster's webcam. The app makes these
## (launcher/stream/calls.go), and `webcams` has them as CALL + the window.
const CALLS := ["Caster 1 Call", "Caster 2 Call"]
const CALL := "call:"
const CALL_SOUND := "Caster Call Sound"
const LEFT := "Set up stopped, as OBS moved to another scene collection. Press Set Up Scenes to finish"
const RETRY_SECONDS := 3.0
const ANSWER_SECONDS := 10.0
## obs-websocket's numbers: a wrong password, "not ready" (it is switching
## collections), and the events for scenes, collections, sources and OBS closing.
const WRONG_PASSWORD := 4009
const NOT_READY := 207
const EVENTS := 1 | 2 | 4 | 8

## OBS's settings for its remote control. Tests point it at their own.
static var remote_file := ""
## How OBS captures a window: its source type. Linux only matters for tests.
static var picture_kind := "window_capture" if OS.has_feature("windows") else "xcomposite_input"

## The same for a webcam, and the setting that says which one.
static var camera_kind := "dshow_input" if OS.has_feature("windows") else "v4l2_input"
static var camera_field := "video_device_id" if OS.has_feature("windows") else "device_id"
static var window_field := "window" if OS.has_feature("windows") else "capture_window"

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
## Each caster's name for the stream.
var casters := ["", ""]
## Each caster's webcam in OBS as OBS calls it, "" for none, and the webcams it
## knows: [[name, value]].
var webcams := ["", ""]
var webcam_list: Array = []
## Whether OBS has the sources for them, made by Set Up Scenes.
var has_cameras := false

var _ws: WebSocketPeer = null
var _retry_left := 0.0
var _password := ""
var _next_id := 0
var _waiting := {}
var _moment := ""
## The last of our scenes that was on, and whether the moment changed since OBS
## left it for a scene that isn't ours.
var _ours := ""
var _missed := false
## The caster's own choice, which --link-obs leaves alone, and the last name the
## app handed over.
var _chosen := false
var _handed := ["", ""]
## {scene: [{box, name}]}: the cameras standing where the app put them.
var _shown := {}
var _reading := false
var _read_again := false
var _three := false
var _page_left := 0.0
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
	_chosen = bool(cfg.get_value("obs", "on", false))
	on = _chosen
	for i in casters.size():
		casters[i] = str(cfg.get_value("casters", str(i), ""))
		_handed[i] = str(cfg.get_value("app", ["caster", "caster2"][i], ""))
	_take(OS.get_cmdline_user_args())
	note = "" if on else "Off"


## Does what the app asks for on the command line.
func _take(args: PackedStringArray) -> void:
	for arg in args:
		var value := arg.substr(arg.find("=") + 1)
		if arg == "--link-obs":
			on = true
		elif arg.begins_with("--obs-remote=") and value.is_absolute_path():
			remote_file = value
		elif arg.begins_with("--caster=") or arg.begins_with("--caster2="):
			var i := 1 if arg.begins_with("--caster2=") else 0
			value = value.strip_edges().left(40)
			if value != "" and value != _handed[i]:
				_handed[i] = value
				casters[i] = value
				_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("obs", "on", _chosen)
	for i in casters.size():
		cfg.set_value("app", ["caster", "caster2"][i], _handed[i])
		cfg.set_value("casters", str(i), casters[i])
	cfg.save(SETTINGS)


func set_on(value: bool) -> void:
	on = value
	_chosen = value
	_save()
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
				return RESULTS if MatchEnding.playing == null else MATCH
			DedicatedServer.PHASE_MATCH:
				pass
			_:
				return WAITING
	return RESULTS if net.winner_team >= 0 and MatchEnding.playing == null else MATCH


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
	var net: DedicatedServer = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	_page_left -= delta / maxf(Engine.time_scale, 0.01)
	if _page_left <= 0.0 and has_looks():
		_page_left = 1.0
		var feed: EventFeed = get_tree().root.get_node_or_null(EventFeed.NODE_NAME)
		WaitingPage.update(net, feed.data if feed != null else {})
	var now := moment(net)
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
	if _moment == DRAFT and _three != _three_teams():
		await _place_cameras()
		if _ws != ws or setting_up:
			return
	scene = str(got.data.get("currentProgramSceneName", ""))
	_missed = not scene in SCENES
	if not _missed:
		_ours = scene
	# The moment may have changed again while OBS answered: go to the newest.
	# A collection made before the Standings scene shows it on the last one.
	if scene in SCENES and _moment in scenes and scene != _moment:
		_ask("SetCurrentProgramScene", {"sceneName": _moment})
		_ours = _moment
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
	collection = ""
	_shown = {}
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
			if scene in SCENES:
				# Back where OBS left off, as when the app shows the screen again:
				# catch up. Another of our scenes is the caster's pick, and stays.
				if _missed and scene == _ours:
					_moment = ""
				_missed = false
				_ours = scene
			_tell()
		"CurrentSceneCollectionChanging":
			# Names the collection OBS is leaving.
			if data.get("sceneCollectionName", "") == COLLECTION:
				_left_ours = true
		"SceneListChanged", "SceneNameChanged", "SceneCreated", "SceneRemoved", "CurrentSceneCollectionChanged":
			if not setting_up:
				_look()
		"InputSettingsChanged":
			# A webcam picked in the app, or in OBS.
			if data.get("inputName", "") in CAMERAS + CALLS and ready_to_switch and not setting_up:
				_cameras_changed()
		"CustomEvent":
			var names = data.get(NAMES)
			if data.get("from", "") == "app" and names is Array and names.size() == 2:
				for i in casters.size():
					_handed[i] = str(names[i]).strip_edges().left(40)
					_name_caster(i, _handed[i])
				_tell()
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
	await _read_cameras()
	if _ws != ws:
		return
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
	elif scene == HIDDEN:
		_say("Linked. The screen is hidden from the app. Press Show Screen there to bring it back")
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
	return scene if scene in SCENES or scene == HIDDEN else "Your Scene"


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


# -------------------------------------------------------------- the cameras

## Whether the collection the app made is open, so its looks are on the air.
func has_looks() -> bool:
	return _ws != null and collection == COLLECTION


## Whether OBS shows one of the scenes the app made.
static func on_our_scene(tree: SceneTree) -> bool:
	var link: ObsLink = tree.root.get_node_or_null(NODE_NAME)
	return link != null and link.has_looks() and link.scene in SCENES


## The cameras OBS lays over the app's picture in `s`, as [{box, name}] with the
## boxes of core/obs_looks.gd, for whoever draws that picture.
static func cameras(tree: SceneTree, s: String) -> Array:
	return tree.root.get_node(NODE_NAME)._shown.get(s, []) if on_our_scene(tree) else []


func set_caster(i: int, text: String) -> void:
	_name_caster(i, text)
	if _ws != null and ready_to_switch:
		_call("BroadcastCustomEvent", {"eventData": {NAMES: casters, "from": "game"}})


func _name_caster(i: int, text: String) -> void:
	casters[i] = text.strip_edges().left(40)
	_save()
	for list: Array in _shown.values():
		for cam: Dictionary in list:
			cam.name = _name_of(cam.who)


## What goes under caster `i`'s camera. With only one camera on, the casters
## sit together in front of it, so it has both names.
func _name_of(i: int) -> String:
	if webcams[1 - i] != "":
		return casters[i]
	return " & ".join(casters.filter(func(n: String) -> bool: return n != ""))


## Gives caster `i` the webcam `value`, or none.
func set_webcam(i: int, value: String) -> void:
	if value.begins_with(CALL):
		return _tell() # picked in the app, which makes its source
	var called: bool = webcams[i].begins_with(CALL)
	await _call("SetInputSettings", {"inputName": CAMERAS[i], "inputSettings": {camera_field: value}})
	if called:
		await _call("SetInputSettings", {"inputName": CALLS[i], "inputSettings": {window_field: ""}})
	await _read_cameras()
	_tell()


func _cameras_changed() -> void:
	await _read_cameras()
	_tell()


## Reads which webcams are picked, in OBS or here, and stands them in their boxes.
## One reading at a time: a call during another has it read once more, and
## waits for that. What shows on air only changes once a reading is complete.
func _read_cameras() -> void:
	_read_again = true
	if _reading:
		await _cameras_read
		return
	_reading = true
	while _read_again:
		_read_again = false
		await _read_once()
	_reading = false
	_cameras_read.emit()


func _read_once() -> void:
	var ws := _ws
	var picked := ["", ""]
	var list := []
	var calls := []
	var found := false
	if collection == COLLECTION:
		for i in CAMERAS.size():
			var got := await _call("GetInputSettings", {"inputName": CAMERAS[i]})
			if not got.ok:
				continue
			found = true
			picked[i] = str(got.data.get("inputSettings", {}).get(camera_field, ""))
			if picked[i] == "":
				var call := await _call("GetInputSettings", {"inputName": CALLS[i]})
				var shown := str(call.data.get("inputSettings", {}).get(window_field, ""))
				if shown != "":
					picked[i] = CALL + shown
					calls.append(["Discord Call", picked[i]])
			var listed := func(value: String) -> bool: return list.any(func(cam: Array) -> bool: return cam[1] == value)
			# A webcam that is unplugged is only on the list of its own source.
			if not list.is_empty() and (picked[i] == "" or picked[i].begins_with(CALL) or listed.call(picked[i])):
				continue
			var items := await _call("GetInputPropertiesListPropertyItems", {"inputName": CAMERAS[i], "propertyName": camera_field})
			for item: Dictionary in items.data.get("propertyItems", []):
				var value := str(item.get("itemValue", ""))
				if value != "" and not listed.call(value):
					list.append([str(item.get("itemName", "")), value])
			if picked[i] != "" and not picked[i].begins_with(CALL) and not listed.call(picked[i]):
				list.append([picked[i], picked[i]])
	if _ws != ws:
		return
	webcams = picked
	webcam_list = list + calls
	has_cameras = found
	if found:
		await _place_cameras()
	else:
		_shown = {}


static func _on_delta(net: DedicatedServer) -> bool:
	return net != null and MatchSetup.teams_on(str(net.lobby.get("map", ""))) > 2


func _three_teams() -> bool:
	return _on_delta(get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME))


## Moves the cameras to the boxes for how many there are. One the caster moved
## or hid is left alone, and gets no frame.
func _place_cameras() -> void:
	var ws := _ws
	_three = _three_teams()
	var three := _three
	var picked := webcams
	# The map or a webcam may change while OBS answers; that call then places them.
	var stale := func() -> bool: return _ws != ws or _three != three or webcams != picked
	var used := range(CAMERAS.size()).filter(func(i: int) -> bool: return webcams[i] != "")
	var video := await _call("GetVideoSettings")
	if not video.ok:
		return
	var k := Vector2(video.data.baseWidth, video.data.baseHeight) / ObsLooks.DESIGN
	var shown := {}
	for s: String in [DRAFT, MATCH, STANDINGS]:
		var got := await _call("GetSceneItemList", {"sceneName": s})
		if not got.ok:
			continue
		shown[s] = []
		var boxes := ObsLooks.boxes(s, used.size(), three)
		for item: Dictionary in got.data.get("sceneItems", []):
			var n := str(item.get("sourceName", ""))
			var i := maxi(CAMERAS.find(n), CALLS.find(n))
			var order := used.find(i)
			if i < 0 or order < 0 or order >= boxes.size() or (n in CALLS) != webcams[i].begins_with(CALL) or not item.get("sceneItemEnabled", true):
				continue
			var now := _item_box(item)
			if not ObsLooks.every_box(s).any(func(b: Rect2) -> bool: return _same(now, _scaled(ObsLooks.picture(b), k))):
				continue
			var want := _scaled(ObsLooks.picture(boxes[order]), k)
			if stale.call():
				return
			if not _same(now, want):
				await _put({"sceneName": s}, int(item.sceneItemId), want, true)
			shown[s].append({"box": boxes[order], "name": _name_of(i), "who": i})
	if stale.call():
		return
	for list: Array in shown.values():
		for cam: Dictionary in list:
			cam.name = _name_of(cam.who)
	_shown = shown


static func _scaled(r: Rect2, k: Vector2) -> Rect2:
	return Rect2(r.position * k, r.size * k)


static func _same(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 1.5 and a.size.distance_to(b.size) < 1.5


static func _item_box(item: Dictionary) -> Rect2:
	var t: Dictionary = item.get("sceneItemTransform", {})
	return Rect2(t.get("positionX", 0.0), t.get("positionY", 0.0), t.get("boundsWidth", 0.0), t.get("boundsHeight", 0.0))


## Stands an item in `box`: all of it, or filling the box with its edges cut off.
func _put(key: Dictionary, item: int, box: Rect2, fill: bool) -> void:
	await _call("SetSceneItemTransform", key.merged({"sceneItemId": item, "sceneItemTransform": {
		"positionX": box.position.x, "positionY": box.position.y, "alignment": 5,
		"boundsType": "OBS_BOUNDS_SCALE_OUTER" if fill else "OBS_BOUNDS_SCALE_INNER", "boundsAlignment": 0,
		"boundsWidth": box.size.x, "boundsHeight": box.size.y, "cropToBounds": fill}}))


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
	WaitingPage.make()
	var kept := PackedStringArray()
	for s: String in SCENES:
		var add := sources() + looks(s)
		if s in have:
			# An empty one is left from a set up that stopped halfway, and one
			# without its look from an older version of this app.
			var items := await _call("GetSceneItemList", have[s])
			if not items.ok:
				return items.why
			var there: Array = items.data.get("sceneItems", [])
			if not there.is_empty():
				var names := there.map(func(i: Dictionary) -> String: return str(i.sourceName))
				add = looks(s).filter(func(l: Array) -> bool: return not l[0] in names and l[1] in kinds.data.inputKinds)
				if add.is_empty():
					continue
				if not _untouched(s, there, size):
					kept.append(s)
					continue
		var problem := await _make_scene(s, have.get(s, {}), add, inputs, kinds.data.inputKinds, size)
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
	var unseen := await _pick_window()
	if unseen == "" and not kept.is_empty():
		return "The scenes are ready. You changed %s, so it stays as you made it" % " and ".join(kept)
	return unseen


## Whether the scene `s` still holds only what the app put there, its picture
## where it was.
static func _untouched(s: String, items: Array, size: Vector2) -> bool:
	var ours := (sources() + looks(s)).map(func(l: Array) -> String: return l[0]) + CALLS + [CALL_SOUND]
	var seen := []
	for item: Dictionary in items:
		var n := str(item.get("sourceName", ""))
		if not n in ours or n in seen or not item.get("sceneItemEnabled", true):
			return false
		if n == PICTURE and not _same(_item_box(item), Rect2(Vector2.ZERO, size)):
			return false
		seen.append(n)
	return PICTURE in seen


## Whether COLLECTION is still the open one, and has been all along.
func _ours_open() -> bool:
	var list := await _call("GetSceneCollectionList")
	return list.ok and not _left_ours and list.data.get("currentSceneCollectionName", "") == COLLECTION


## How requests name a scene: by its ID, which no other collection shares, or by
## name in an OBS too old to give one.
static func _scene_key(s: String, told: Dictionary) -> Dictionary:
	return {"sceneUuid": told.sceneUuid} if told.has("sceneUuid") else {"sceneName": s}


## Makes the scene `s`, or takes the one that `key` names, and puts `add` in it.
func _make_scene(s: String, key: Dictionary, add: Array, inputs: Array, kinds: Array, size: Vector2) -> String:
	if not await _ours_open():
		return LEFT
	if key.is_empty():
		var created := await _call("CreateScene", {"sceneName": s})
		if not created.ok:
			return created.why
		key = _scene_key(s, created.data)
	for source: Array in add:
		if not source[1] in kinds:
			if source[0] == PICTURE:
				return "This OBS can't capture windows. Install OBS Studio again from obsproject.com"
			continue
		if _left_ours:
			return LEFT
		var item := {"ok": false}
		if source[0] in inputs:
			item = await _call("CreateSceneItem", key.merged({"sourceName": source[0]}))
		# OBS still lists a source for a while after the caster removed it.
		if not item.ok:
			item = await _call("CreateInput", key.merged({"inputName": source[0], "inputKind": source[1], "inputSettings": source[2]}))
		if not item.ok:
			return "OBS is still clearing away the old %s. Close OBS, open it again and press Set Up Scenes" % source[0] if source[0] in inputs else item.why
		inputs.append(source[0])
		if source[0] in [PICTURE, PAGE]:
			await _put(key, int(item.data.sceneItemId), Rect2(Vector2.ZERO, size), false)
		elif source[0] in CAMERAS:
			var boxes := ObsLooks.boxes(s, CAMERAS.size())
			await _put(key, int(item.data.sceneItemId), _scaled(ObsLooks.picture(boxes[CAMERAS.find(source[0])]), size / ObsLooks.DESIGN), true)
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


## What the scene `s` has on top of that, in the same form. A camera shows
## nothing until the caster picks a webcam for it.
static func looks(s: String) -> Array:
	match s:
		WAITING:
			return [[PAGE, "browser_source", {"is_local_file": true, "local_file": WaitingPage.file(), "width": 1920, "height": 1080, "css": ""}]]
		MATCH:
			return [[CAMERAS[0], camera_kind, {}]]
		DRAFT, STANDINGS:
			return CAMERAS.map(func(n: String) -> Array: return [n, camera_kind, {}])
	return []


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
