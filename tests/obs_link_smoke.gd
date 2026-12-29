extends Node
## Smoke test for the Relay Spectator's link to OBS (core/obs_link.gd), against a
## stand-in for OBS Studio that speaks obs-websocket 5:
##   python tools/ci/run_tests.py --only obs_link_smoke
## It checks: off by default; the password handshake; Set Up Scenes makes its own
## collection, once, and never while live; each moment of a match gets its scene;
## a scene of the caster's own is left alone; a missing scene is skipped; it links
## again after OBS closes; what it says when OBS isn't there to talk to; the
## arguments the app starts the game with; catching up after the app hid the
## screen; and the looks of the scenes: the Waiting page, the casters' cameras in their boxes, an
## older collection that gets them, and changes of the caster's that stay.
## With --real-obs it links to the OBS running on this computer instead, sets up
## the scenes and goes through every moment. For an OBS without a screen or a
## webcam, --picture=FILE and --cameras=FILE,FILE stand pictures in for them, and
## --shots=FOLDER saves what OBS shows in each scene.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _obs := FakeObs.new()
var _link: ObsLink
var _net: DedicatedServer


func _ready() -> void:
	if not preload("res://tests/scratch_data.gd").require_temp(get_tree()):
		return
	_run.call_deferred()


func _run() -> void:
	get_tree().create_timer(90.0, true, false, true).timeout.connect(func() -> void:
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
	_check(not _link.on and _link.note == "Off", "off until the caster turns it on")
	_arguments(file)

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
	await _looks()
	_waiting_page()
	await _follows()
	_finish()


## What the app hands over when it starts the game.
func _arguments(file: String) -> void:
	_link._take(["--spectator", "--obs-remote=", "--obs-remote=config.json", "--caster=", "--caster= "])
	_check(ObsLink.remote_file == "" and _link.casters[0] == "" and not _link.on, "empty arguments change nothing")
	_link._take(["--link-obs", "--obs-remote=" + file, "--caster= Ana = Example "])
	_check(ObsLink.remote_file == file and _link.on and _link.casters[0] == "Ana = Example", "the app hands over its settings file and the caster's name (%s)" % [_link.casters])
	var again := ObsLink.new()
	_check(not again.on and again.casters[0] == "Ana = Example", "linking for one run is not saved")
	again.free()
	_link.set_caster(0, "Typed Here")
	again = ObsLink.new()
	again._take(["--link-obs", "--caster=Ana = Example"])
	_check(again.casters[0] == "Typed Here" and again.on, "a name typed in the game stays")
	again._take(["--caster=" + "B".repeat(50)])
	_check(again.casters[0] == "B".repeat(40), "until the app's own name changes")
	again.free()
	_link._take(["--caster2=Ben Example"])
	_check(_link.casters[1] == "Ben Example", "the second caster's name comes over too")
	_link.set_caster(1, "")
	_link._handed = ["", ""]
	_link.set_caster(0, "")
	_link.set_on(false)
	_check(not _link.on, "and it can still be turned off")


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
	_check(_obs.collection == ObsLink.COLLECTION and _obs.scenes() == ObsLink.SCENES, "Set Up Scenes makes a collection with the six scenes (%s)" % [_obs.scenes()])
	_check(_obs.items.values().all(func(list: Array) -> bool: return ObsLink.PICTURE in list and ObsLink.MIC in list), "each has the picture and the microphone")
	_check(_obs.settings.get("capture_window", _obs.settings.get("window", "")).contains("The Relay Spectator") and not _obs.settings.values().any(func(v) -> bool: return "Control" in str(v)), "it shows the Broadcast Window")
	var asked := _obs.made
	await _link.set_up()
	_check(_obs.made == asked and _obs.collections.size() == 2, "a second time changes nothing")


## Where OBS has `source` in `s`, in the 1920 x 1080 it stands for.
func _at(s: String, source: String) -> Rect2:
	return ObsLink._item_box(_obs.item(s, source))


func _box(s: String, i: int, count: int, three := false) -> Rect2:
	return ObsLooks.picture(ObsLooks.boxes(s, count, three)[i])


func _looks() -> void:
	var one: String = ObsLink.CAMERAS[0]
	var two: String = ObsLink.CAMERAS[1]
	_check(_obs.items.Waiting.back() == ObsLink.PAGE and _at("Waiting", ObsLink.PAGE) == Rect2(0, 0, 1920, 1080), "Waiting has its page over the picture")
	_check(_obs.items.keys().filter(func(s: String) -> bool: return one in _obs.items[s]) == ["Draft", "Match", "Standings"]
		and _obs.items.keys().filter(func(s: String) -> bool: return two in _obs.items[s]) == ["Draft", "Standings"], "the cameras are where the looks have them")
	_check(_link.has_cameras and _link.webcam_list == [["Desk Cam", "desk"], ["Side Cam", "side"]] and _link.webcams == ["", ""], "OBS's webcams are listed, and none is on")
	_check(ObsLink.cameras(get_tree(), "Draft").is_empty(), "so no board draws a frame")
	_obs._event("CustomEvent", {ObsLink.NAMES: ["From The App", "Ben"], "from": "app"})
	await _until(func() -> bool: return _link.casters == ["From The App", "Ben"], 3.0)
	_check(_link.casters == ["From The App", "Ben"] and _obs.told.is_empty(), "names typed in the app arrive, and aren't sent back (%s)" % [_link.casters])
	_link.set_caster(1, "")
	_link.set_caster(0, " Ana ")
	await _until(func() -> bool: return _obs.told.get(ObsLink.NAMES) == ["Ana", ""], 3.0)
	_check(_obs.told == {ObsLink.NAMES: ["Ana", ""], "from": "game"}, "the app hears names typed here (%s)" % [_obs.told])
	await _link.set_webcam(0, "desk")
	var cams := ObsLink.cameras(get_tree(), "Draft")
	_check(cams.size() == 1 and cams[0].name == "Ana" and cams[0].box == ObsLooks.boxes("Draft", 1)[0], "one webcam gets one frame with its caster's name (%s)" % [cams])
	_check(_at("Draft", one) == _box("Draft", 0, 1) and _at("Standings", one) == _box("Standings", 0, 1) and _at("Match", one) == _box("Match", 0, 1), "and stands in it")
	_link.set_caster(1, "Ben")
	_check(ObsLink.cameras(get_tree(), "Draft")[0].name == "Ana & Ben" and ObsLink.cameras(get_tree(), "Match")[0].name == "Ana & Ben", "one camera for two casters has both names")
	await _link.set_webcam(1, "side")
	_check(ObsLink.cameras(get_tree(), "Draft").map(func(cam: Dictionary) -> String: return cam.name) == ["Ana", "Ben"], "two cameras have one each")
	_link.set_caster(1, "")
	_check(_at("Draft", one) == _box("Draft", 0, 2) and _at("Draft", two) == _box("Draft", 1, 2) and _at("Standings", two) == _box("Standings", 1, 2), "a second one makes room")
	_check(ObsLink.cameras(get_tree(), "Match").size() == 1, "the match keeps to one")
	_obs.cameras[one] = {ObsLink.camera_field: ""}
	_obs._event("InputSettingsChanged", {"inputName": one, "inputSettings": {}})
	await _until(func() -> bool: return _link.webcams[0] == "" and _at("Draft", two) == _box("Draft", 0, 1), 3.0)
	_check(_link.webcams == ["", "side"] and _at("Draft", two) == _box("Draft", 0, 1), "a webcam changed in the app or in OBS is noticed (%s)" % [_link.webcams])
	await _link.set_webcam(0, "desk")
	# The app gives caster 2 a Discord call: its own source, over their webcam.
	var call: String = ObsLink.CALLS[1]
	for s in ["Draft", "Standings"]:
		_obs.items[s].append(call)
		_obs.move(s, call, _at(s, two))
	_obs.inputs[call] = true
	_obs.cameras[call] = {ObsLink.window_field: "Our Call:Chrome:Discord.exe"}
	_obs.cameras[two] = {ObsLink.camera_field: ""}
	_obs._event("InputSettingsChanged", {"inputName": two, "inputSettings": {}})
	await _until(func() -> bool: return _link.webcams[1].begins_with(ObsLink.CALL), 3.0)
	_check(_link.webcams == ["desk", "call:Our Call:Chrome:Discord.exe"] and _link.webcam_list.size() == 3, "a call counts as the caster's camera (%s)" % [_link.webcam_list])
	_check(ObsLink.cameras(get_tree(), "Draft").size() == 2 and _at("Draft", call) == _box("Draft", 1, 2), "and gets the frame")
	await _link.set_webcam(0, "")
	_check(_at("Draft", call) == _box("Draft", 0, 1), "and moves when it is alone")
	await _link.set_webcam(1, "side")
	_check(_link.webcams == ["", "side"] and _obs.cameras[call][ObsLink.window_field] == "", "a webcam picked here ends it")
	await _link.set_webcam(0, "desk")
	_net.lobby = {"phase": "draft", "map": "delta"}
	await _until(func() -> bool: return _obs.program == "Draft", 3.0)
	_check(_at("Draft", two) == _box("Draft", 1, 2, true), "The Delta's board has other boxes")
	_net.lobby = {}
	await _until(func() -> bool: return _obs.program == "Waiting", 3.0)

	# OBS sends events in bursts, also while a scene with a camera is on.
	_net.lobby = {"phase": "match"}
	await _until(func() -> bool: return _link.scene == "Match", 3.0)
	_obs._event("SceneNameChanged", {})
	_obs._event("SceneNameChanged", {})
	var gone := 0
	for i in 40:
		await get_tree().process_frame
		gone += int(ObsLink.cameras(get_tree(), "Match").is_empty())
	_check(gone == 0 and _link.webcam_list == [["Desk Cam", "desk"], ["Side Cam", "side"]], "a burst of events lists each webcam once and the frame stays (gone for %d frames)" % gone)
	await _link.set_webcam(1, "gone")
	_check(_link.webcam_list.size() == 3 and _link.webcam_list[2][1] == "gone", "an unplugged webcam stays on the list, so it can be taken off (%s)" % [_link.webcam_list])
	await _link.set_webcam(1, "side")
	_net.lobby = {}
	await _until(func() -> bool: return _obs.program == "Waiting", 3.0)
	for three in [false, true]:
		var both := ObsLooks.boxes("Draft", 2, three)
		_check(BroadcastDraft.free_boxes([{"box": both[1]}], three) == [both[0]] and BroadcastDraft.free_boxes([{"box": both[0]}, {"box": both[1]}], three).is_empty(),
			"the logo only goes where no camera is")
	_check(BroadcastDraft.free_boxes([{"box": ObsLooks.boxes("Draft", 1)[0]}], false).is_empty() and BroadcastDraft.free_boxes([], false) == ObsLooks.boxes("Draft", 1), "one camera fills the middle, and none leaves it to the logo")

	# The caster moves one camera and hides another.
	var mine := Rect2(100, 100, 300, 200)
	_obs.move("Match", one, mine)
	_obs.item("Standings", two).sceneItemEnabled = false
	await _link.set_webcam(1, "desk")
	_check(_at("Match", one) == mine and ObsLink.cameras(get_tree(), "Match").is_empty(), "a camera the caster moved stays, without a frame")
	_check(ObsLink.cameras(get_tree(), "Standings").size() == 1, "one they hid has none either")

	# A collection from before the looks, with one scene the caster changed.
	for s: String in _obs.items:
		_obs.items[s].assign(ObsLink.sources().map(func(l: Array) -> String: return l[0]))
	_obs.items.Draft.append("My Logo")
	_obs.move("Standings", ObsLink.PICTURE, mine)
	await _link.set_up()
	_check(ObsLink.PAGE in _obs.items.Waiting and one in _obs.items.Match, "Set Up Scenes gives an older collection its looks")
	_check(_obs.items.Draft.back() == "My Logo" and not one in _obs.items.Draft and not one in _obs.items.Standings and _at("Standings", ObsLink.PICTURE) == mine,
		"but not a scene the caster changed")
	_check("You changed Draft and Standings" in _link.note, "and says so (%s)" % _link.note)
	_obs.pick("My Stream")
	await _wait(0.7)
	_check(not ObsLink.on_our_scene(get_tree()), "on a scene of the caster's own the boards draw as before")
	_obs.pick("Waiting")
	await _wait(0.7)


func _waiting_page() -> void:
	var page := FileAccess.get_file_as_string(WaitingPage.DIR.path_join("index.html"))
	_check(page.contains('"null":"Null"') and WaitingPage.VOYAGERS.all(func(id: String) -> bool: return FileAccess.file_exists(WaitingPage.DIR.path_join(id + ".jpg"))), "the Waiting page is written with its pictures")
	_check(FileAccess.get_file_as_string(WaitingPage.DIR.path_join("state.js")).begins_with("show({"), "and is told what is next")
	_check(WaitingPage.state(null, {}) == {"teams": [], "line": "", "at": 0}, "without a tournament it is just Starting Soon")
	var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
	_check(WaitingPage.state(null, pages.start).line == "%s · Stage 1, Round 1" % pages.start.name and WaitingPage.state(null, pages.start).teams.is_empty(), "four matches at once are just the round")
	var event: Dictionary = pages.upper_final_done.duplicate(true)
	var next: Dictionary = CupPage.matches(event).filter(func(m: Dictionary) -> bool: return m.status != "done")[0]
	next.time = "2027-03-12T23:00:00Z"
	next.status = "ready"
	var state := WaitingPage.state(null, event)
	_check(state.at == 1804892400 and state.teams.size() == 2 and state.line.ends_with("Best Of 3"), "then the next match, with its planned start (%s)" % state)
	var before := _net.lobby
	_net.match_name = "Upper Final"
	_net.lobby = {"phase": "lobby", "comp": {"team_names": [next.teams[1], next.teams[0], ""], "series": 3, "games": 1}}
	state = WaitingPage.state(_net, event)
	_check(state.line == "Upper Final · Game 2 · Best Of 3" and state.teams[0] == [next.teams[1], Game.team_color(0).lightened(0.35).to_html(false)] and state.at == 1804892400,
		"in a lobby it is that match, in the teams' colors (%s)" % state)
	_net.lobby.comp.series_over = true
	next.status = "live"
	state = WaitingPage.state(_net, event)
	_check(not "Game" in state.line and state.teams.all(func(t: Array) -> bool: return not t[0] in next.teams), "once the series is over it is the tournament's next match (%s)" % state)
	_net.lobby.comp = {"team_names": ["", "Helix", "Pulse"], "series": 1}
	_check(WaitingPage.state(_net, {}).teams.map(func(t: Array) -> String: return t[1]) == [1, 2].map(func(t: int) -> String: return Game.team_color(t).lightened(0.35).to_html(false)), "teams keep their own colors next to one without a name")
	_net.lobby = before
	_net.match_name = ""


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
	await _hidden()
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


## The app covers the screen with a scene of its own, then goes back to the one before.
func _hidden() -> void:
	_obs.add_scene(ObsLink.HIDDEN)
	await _wait(0.3)
	_obs.pick(ObsLink.HIDDEN)
	await _wait(0.7)
	_check("hidden from the app" in _link.note and _link.short_state() == ObsLink.HIDDEN, "a hidden screen says so (%s)" % _link.note)
	_net.lobby = {"phase": "match"}
	await _wait(0.8)
	_check(_obs.program == ObsLink.HIDDEN, "a new moment doesn't uncover it")
	_obs.pick("Draft")
	_check(await _until(func() -> bool: return _obs.program == "Match", 3.0), "shown again, it catches up with the match")
	await _wait(0.7)
	_obs.pick("Results")
	await _wait(0.7)
	_obs.pick(ObsLink.HIDDEN)
	await _wait(0.7)
	_obs.pick("Results")
	await _wait(1.0)
	_check(_obs.program == "Results", "with no new moment the caster's pick is back")
	_obs.pick(ObsLink.HIDDEN)
	await _wait(0.7)
	_net.lobby = {"phase": "draft"}
	await _wait(0.3)
	_obs.pick("Waiting")
	await _wait(1.0)
	_check(_obs.program == "Waiting", "and one of our scenes they pick by hand stays")
	_net.lobby = {"phase": "results"}
	await _until(func() -> bool: return _obs.program == "Results", 3.0)
	await _wait(0.7)
	_net.lobby = {"phase": "draft"}
	await _until(func() -> bool: return _obs.program == "Draft", 3.0)
	await _wait(0.7)
	_obs.remove_scene(ObsLink.HIDDEN)


func _real() -> void:
	_link.set_on(true)
	var stand_in := ""
	var faces := PackedStringArray()
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--picture="):
			stand_in = a.get_slice("=", 1)
			ObsLink.picture_kind = "image_source"
		elif a.begins_with("--cameras="):
			faces = a.get_slice("=", 1).split(",")
			ObsLink.camera_kind = "image_source"
			ObsLink.camera_field = "file"
		elif a.begins_with("--shots="):
			shots = a.get_slice("=", 1)
	if not await _until(func() -> bool: return _link.ready_to_switch, 10.0):
		return _check(false, "links to the real OBS (%s)" % _link.note)
	await _link.set_up()
	print("SAID ", _link.note)
	_check(_link.collection == ObsLink.COLLECTION and ObsLink.SCENES.all(func(s: String) -> bool: return s in _link.scenes),
		"the real OBS has the six scenes (%s)" % [_link.scenes])
	for i in faces.size():
		_link.set_caster(i, ["Ana Example", "Ben Example"][i])
		await _link.set_webcam(i, faces[i])
	for step in [["draft", "Draft"], ["match", "Match"], ["results", "Results"], ["lobby", "Waiting"]]:
		_net.lobby = {"phase": step[0]}
		_check(await _until(func() -> bool: return _link.scene == step[1], 5.0), "the real OBS goes to %s" % step[1])
	if shots != "":
		var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
		var event: Dictionary = pages.upper_final_done
		for m: Dictionary in event.schedule:
			if m.status == "ready":
				m.time = Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + 400) + "Z"
		EventFeed.instance(get_tree()).data = event
		for s: String in ObsLink.SCENES:
			if stand_in != "":
				await _link._call("SetInputSettings", {"inputName": ObsLink.PICTURE, "inputSettings": {"file": stand_in.path_join(s + ".png")}})
			await _link._call("SetCurrentProgramScene", {"sceneName": s})
			await _wait(5.0 if s == "Waiting" else 1.5)
			var took := await _link._call("SaveSourceScreenshot", {"sourceName": s, "imageFormat": "png", "imageFilePath": shots.path_join("obs_%s.png" % s)})
			_check(took.ok, "a picture of %s (%s)" % [s, took.why])
	print("CAMERAS ", _link._shown)
	var items := await _link._call("GetSceneItemList", {"sceneName": "Match"})
	print("ITEMS ", items.data.get("sceneItems", []).map(func(i: Dictionary) -> String: return "%s %s" % [i.sourceName, i.sceneItemTransform.boundsWidth]))
	var had := _link.scenes
	await _link.set_up()
	_check(_link.scenes == had, "a second set up changes nothing")
	# As a collection made before the looks was.
	for s: String in ObsLink.SCENES:
		var had_items := await _link._call("GetSceneItemList", {"sceneName": s})
		for i: Dictionary in had_items.data.sceneItems:
			if i.sourceName in ObsLink.CAMERAS + [ObsLink.PAGE]:
				await _link._call("RemoveSceneItem", {"sceneName": s, "sceneItemId": i.sceneItemId})
	await _wait(1.0)
	await _link.set_up()
	print("SAID ", _link.note)
	for s: String in ObsLink.SCENES:
		var now := await _link._call("GetSceneItemList", {"sceneName": s})
		var names: Array = now.data.sceneItems.map(func(i: Dictionary) -> String: return i.sourceName)
		_check(ObsLink.looks(s).all(func(l: Array) -> bool: return names.count(l[0]) == 1) and names.count(ObsLink.PICTURE) == 1, "an older %s gets its look in the real OBS (%s)" % [s, names])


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
	var cameras := {}
	## The last event a program asked OBS to pass on.
	var told := {}
	## {collection/scene/source: what GetSceneItemList says of it}
	var _items := {}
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

	func item(s: String, source: String) -> Dictionary:
		var id := uuid(s) + "/" + source
		if not _items.has(id):
			_next += 1
			_items[id] = {"sourceName": source, "sceneItemId": _next, "sceneItemEnabled": true, "sceneItemTransform": {}}
		return _items[id]

	func move(s: String, source: String, to: Rect2) -> void:
		item(s, source).sceneItemTransform = {"positionX": to.position.x, "positionY": to.position.y, "boundsWidth": to.size.x, "boundsHeight": to.size.y}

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
				if named(d) == "":
					return null
				return {"sceneItems": items[named(d)].map(func(n: String) -> Dictionary: return item(named(d), n))}
			"GetStreamStatus", "GetRecordStatus":
				return {"outputActive": live}
			"GetVideoSettings":
				return {"baseWidth": 1920, "baseHeight": 1080}
			"GetInputKindList":
				return {"inputKinds": (ObsLink.sources() + ObsLink.looks("Waiting") + ObsLink.looks("Match")).map(func(s: Array) -> String: return s[1])}
			"GetInputList":
				return {"inputs": inputs.keys().map(func(s: String) -> Dictionary: return {"inputName": s})}
			"CreateSceneCollection":
				made += 1
				collections[d.sceneCollectionName] = {"Scene": []}
				inputs = {}
				_items = {}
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
				if not n in ObsLink.CAMERAS:
					settings.merge(d.get("inputSettings", {}), true)
				return {"sceneItemId": item(named(d), n).sceneItemId}
			"SetSceneItemTransform":
				for it: Dictionary in _items.values():
					if it.sceneItemId == int(d.sceneItemId):
						it.sceneItemTransform = d.sceneItemTransform
			"GetInputSettings":
				return {"inputSettings": cameras.get(d.inputName, {})} if inputs.has(d.inputName) else null
			"GetInputPropertiesListPropertyItems":
				if d.inputName in ObsLink.CAMERAS:
					return {"propertyItems": [{"itemName": "Desk Cam", "itemValue": "desk"}, {"itemName": "Side Cam", "itemValue": "side"}]}
				return {"propertyItems": [{"itemValue": "5\r\nControl Window · The Relay Spectator\r\nGodot"}, {"itemValue": "6\r\nThe Relay Spectator\r\nGodot"}]}
			"BroadcastCustomEvent":
				told = d.eventData
			"SetInputSettings" when d.inputName in ObsLink.CAMERAS + ObsLink.CALLS:
				cameras[d.inputName] = d.inputSettings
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
