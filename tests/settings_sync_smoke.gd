extends Node
## Smoke test for settings saved with the player's account
## (core/settings_sync.gd), with a stand-in for the account service:
##   godot --headless --path . res://tests/settings_sync_smoke.tscn
## Two "computers" are two sets of user:// files swapped in and out.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Sync := preload("res://core/settings_sync.gd")

var _failures := 0
var _cloud := {}   ## account id -> {rev, data} like the account service.
var _down := false
var _code := 0     ## Forced reply code (0 = answer normally).
var _puts := 0


class TestSync extends Sync:
	var test: Node
	var menu := true
	var fail_path := ""

	func _write_config(cfg: ConfigFile, path: String) -> Error:
		return ERR_CANT_CREATE if path == fail_path else cfg.save(path)

	func _process(_delta: float) -> void:
		pass

	func _can_apply() -> bool:
		return menu

	func _request(method: HTTPClient.Method, body := "") -> Dictionary:
		await get_tree().process_frame
		return test.serve(method, body)

	## A tick with every wait over.
	func step() -> void:
		_next_save = 0.0
		await tick()

	## A tick that saves a change the files just got.
	func settle() -> void:
		_seen = {}
		_next_load = INF
		_next_save = 0.0
		if not await _save(merge(_base, collect(), _doc, _builds_read())):
			_next_load = 0.0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func serve(method: HTTPClient.Method, body: String) -> Dictionary:
	if _down:
		return {"code": 0, "data": null}
	if _code != 0:
		return {"code": _code, "data": {"error": "x"}}
	var row: Dictionary = _cloud.get(AccountSession.account_id(), {"rev": 0, "data": null})
	if method == HTTPClient.METHOD_GET:
		return {"code": 200, "data": JSON.parse_string(JSON.stringify(row))}
	_puts += 1
	var sent = JSON.parse_string(body)
	if int(sent.rev) != int(row.rev):
		return {"code": 409, "data": JSON.parse_string(JSON.stringify(row))}
	_cloud[AccountSession.account_id()] = {"rev": row.rev + 1, "data": sent.data}
	return {"code": 200, "data": {"rev": row.rev + 1}}


func _sign_in(id: String) -> void:
	AccountSession._loaded = true
	AccountSession._token = "x.y.z" if id != "" else ""
	AccountSession._claims = {"sub": id, "name": id, "exp": Time.get_unix_time_from_system() + 9999.0} if id != "" else {}


func _node() -> TestSync:
	var s := TestSync.new()
	s.test = self
	add_child(s)
	return s


func _files() -> Array:
	return Sync._paths() + [Sync.STATE_PATH]


## Puts this computer's files away under `name` and takes out `next`'s.
func _swap(from: String, next: String) -> void:
	for d in [from, next]:
		DirAccess.make_dir_recursive_absolute("user://pc_" + d)
	for path in _files():
		var kept: String = "user://pc_%s/%s" % [from, path.get_file()]
		DirAccess.remove_absolute(kept)
		if FileAccess.file_exists(path):
			DirAccess.rename_absolute(path, kept)
		var new: String = "user://pc_%s/%s" % [next, path.get_file()]
		if FileAccess.file_exists(new):
			DirAccess.copy_absolute(new, path)
	Audio.volumes = Audio.DEFAULT_VOLUME.duplicate()
	Audio.load_settings()
	Display.load_settings()
	Keybinds.reset_all(false)
	Keybinds.load_saved()
	SavedBuilds.reload_builds()
	GameCursor.enabled = true
	GameCursor.scale_pct = 100
	GameCursor.reload()


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	return ev


func _build(build_name: String) -> Dictionary:
	return {"name": build_name, "tag": "Your build", "start": [["pulse_blade", ""]], "core": [], "flex": [], "consumables": [], "custom": true}


func _volume(v: float) -> void:
	Audio.set_volume("SFX", v)
	Audio.save_settings()


func _names(id: String) -> Array:
	return SavedBuilds.paths_for_id(id).map(func(p): return p.name)


func _run() -> void:
	# Run by hand, this uses the player's own folder: their files wait in
	# pc_real (kept from an earlier run that stopped halfway) until the end.
	_swap("a" if DirAccess.dir_exists_absolute("user://pc_real") else "real", "none")
	_values()

	# Signed out: nothing is asked for.
	_sign_in("")
	var a := _node()
	await a.step()
	_check(a.status == Sync.Status.SIGNED_OUT and _cloud.is_empty(), "signed out, nothing leaves the computer")
	a.free()

	# Computer A fills an empty account.
	_sign_in("a_one")
	_volume(0.35)
	Display.set_cast_mode("Q", Display.CAST_NORMAL)
	Display.set_edge_pan_speed(1.1)
	Display.set_render_scale(63)
	Keybinds.bind("recall", 0, _key(KEY_Y))
	SavedBuilds.save_build("kite", _build("Fast Kite"))
	PlayerProfile.finish_lesson("basics", "kite")
	PlayerProfile.finish_lesson("delta", "kite")
	PlayerProfile.save_reactor_pages([{"name": "Page One", "page": {"points": 3, "strain": ""}}])
	PlayerProfile.set_reactor_page_for("kite", 0)
	var store := DraftToolStore.new()
	store.new_list("Mine")
	store.save_plan("Opener", "t5", ["kite", ""], "note")
	a = _node()
	await a.step()
	var doc: Dictionary = _cloud.a_one.data
	_check(a.status == Sync.Status.SAVED and _cloud.a_one.rev == 1, "an empty account takes this computer's settings")
	_check(not JSON.stringify(doc).contains("render_scale"), "graphics settings are not sent")
	_check(doc.keys().all(Sync.known), "every saved entry is a known one")
	await a.step()
	_check(_puts == 1, "nothing changed, nothing sent")
	a.free()

	# Computer B: new, with one build and one page of its own.
	_swap("a", "b")
	_check(Audio.get_volume("SFX") == 1.0 and not PlayerProfile.tutorial_done(), "computer B starts fresh")
	Display.set_render_scale(80)
	SavedBuilds.save_build("kite", _build("Slow Kite"))
	SavedBuilds.save_build("ion", _build("Ion Build"))
	PlayerProfile.save_reactor_pages([{"name": "B Page", "page": {"points": 1}}])
	PlayerProfile.set_reactor_page_for("ion", 0)
	var b := _node()
	var heard := [0]
	b.applied.connect(func() -> void: heard[0] += 1)
	_down = true
	await b.step()
	_check(b.status == Sync.Status.WAITING and Audio.get_volume("SFX") == 1.0 and _names("kite") == ["Slow Kite"], "account out of reach: files are left alone")
	_down = false
	b._next_load = 0.0
	b.menu = false
	await b.step()
	_check(heard[0] == 0, "nothing is replaced outside the main menu")
	b.menu = true
	await b.step()
	_check(heard[0] == 1 and is_equal_approx(Audio.get_volume("SFX"), 0.35) and Display.cast_mode("Q") == Display.CAST_NORMAL
		and is_equal_approx(Display.edge_pan_speed, 1.1), "sound and gameplay settings follow the player")
	_check(Display.render_scale == 80, "graphics settings stay on each computer")
	_check(Keybinds.label("recall") == "Y", "key bindings follow the player")
	_check(PlayerProfile.lesson_done("basics") and PlayerProfile.lesson_done("delta") and PlayerProfile.tutorial_done(), "the finished lessons follow the player")
	_check(_names("kite") == ["Fast Kite", "Slow Kite"] and _names("ion") == ["Ion Build"], "both computers' builds are kept")
	_check(PlayerProfile.reactor_pages().map(func(p): return p.name) == ["Page One", "B Page"]
		and PlayerProfile.reactor_page_for("kite") == 0 and PlayerProfile.reactor_page_for("ion") == 1, "both computers' Reactor pages are kept")
	_check(PlayerProfile.reactor_pages()[0].page.points is int, "whole numbers stay whole numbers")
	store = DraftToolStore.new()
	_check(not store.get_list("Mine").is_empty() and store.get_plan("Opener").get("notes") == "note", "tier lists and draft plans follow the player")
	_check(_backed_up().has("Slow Kite"), "the old files are kept aside")
	_check(_cloud.a_one.rev == 2, "computer B's own builds go up")

	# Offline changes on both computers; each changed something else.
	SavedBuilds.delete_build("ion", 0)
	_volume(0.5)
	await b.settle()
	_check(not _cloud.a_one.data.has("builds/ion") and Sync.unpack(_cloud.a_one.data["audio/volume/SFX"]) == 0.5, "a change and a deleted build are saved")
	b.free()
	_swap("b", "a")
	Display.set_minimap_side("left")
	_cloud.a_one.data["future/section/key"] = "kept"
	_cloud.a_one.data["builds/../x"] = Sync.pack([])
	a = _node()
	await a.step()
	_check(is_equal_approx(Audio.get_volume("SFX"), 0.5) and _names("ion").is_empty() and _names("kite").size() == 2
		and Display.minimap_side == "left", "changes made on both computers are merged")
	_check(Sync.unpack(_cloud.a_one.data["display/minimap/side"]) == "left" and _cloud.a_one.data.get("future/section/key") == "kept",
		"a newer game's settings are left alone on the account")

	# Another computer saves while this one is in a match.
	_cloud.a_one.rev += 1
	_cloud.a_one.data["audio/volume/UI"] = Sync.pack(0.2)
	a.menu = false
	_volume(0.9)
	await a.settle()
	_check(Sync.unpack(_cloud.a_one.data["audio/volume/SFX"]) == 0.5, "a newer copy on the account is not overwritten")
	var puts := _puts
	await a.step()
	await a.step()
	_check(_puts == puts, "no more tries until the main menu")
	a.menu = true
	await a.step()
	_check(is_equal_approx(Audio.get_volume("UI"), 0.2) and Sync.unpack(_cloud.a_one.data["audio/volume/SFX"]) == 0.9, "back on the menu, both changes are merged")

	# A lost builds file is not the player deleting every build.
	DirAccess.remove_absolute(Sync.BUILDS_PATH)
	SavedBuilds.reload_builds()
	a._next_load = 0.0
	await a.step()
	_check(_names("kite").size() == 2, "a lost builds file comes back from the account")

	_code = 413
	_volume(0.8)
	await a.settle()
	_check(a.status == Sync.Status.TOO_LARGE, "says when the account is full")
	_code = 0
	a.set_on(false)
	puts = _puts
	await a.step()
	_check(a.status == Sync.Status.OFF and _puts == puts, "switched off, nothing is sent")
	a.free()

	# Someone else signs in on this computer.
	_cloud["a_two"] = {"rev": 4, "data": {"audio/volume/SFX": Sync.pack(0.1), "builds/rime": Sync.pack([_build("Two's")])}}
	_sign_in("a_two")
	a = _node()
	_check(not a.is_on(), "the switch is remembered")
	a.set_on(true)
	await a.step()
	_check(is_equal_approx(Audio.get_volume("SFX"), 0.1) and _names("rime") == ["Two's"] and _names("kite").is_empty()
		and PlayerProfile.reactor_pages().is_empty(), "another account gets its own settings and builds")
	_check(not _cloud.a_two.data.has("builds/kite") and _cloud.a_one.data.has("builds/kite"), "accounts never mix builds")
	a.free()
	await _interrupted()
	await _both_changed()
	await _switching()
	await _failed_write()
	_joining()
	_sign_in("")
	_swap("a", "real")
	for d in ["a", "b", "none", "real"]:
		for f in DirAccess.get_files_at("user://pc_" + d):
			DirAccess.remove_absolute("user://pc_%s/%s" % [d, f])
		DirAccess.remove_absolute("user://pc_" + d)
	print("settings_sync_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(int(_failures > 0))


## Values survive the trip through JSON and the settings files unchanged.
func _values() -> void:
	var path := "user://settings_sync_values.cfg"
	var ok := true
	for v in [0.1 + 0.2, 1.1, 1.0 / 3.0, 7, -1, true, "text", 0.35, [1, 2.0, {"a": 3}]]:
		var cfg := ConfigFile.new()
		cfg.set_value("s", "k", Sync.unpack(JSON.parse_string(JSON.stringify(Sync.pack(v)))))
		cfg.save(path)
		cfg = ConfigFile.new()
		cfg.load(path)
		var got = cfg.get_value("s", "k")
		if typeof(got) != typeof(v) or not Sync.same(Sync.pack(got), Sync.pack(v)):
			ok = false
			print("  %s came back as %s" % [v, got])
	DirAccess.remove_absolute(path)
	_check(ok, "values come back unchanged")


## A fresh computer for account `id`.
func _fresh(id: String) -> void:
	_swap("a", "none")
	_sign_in(id)


## Every build name in the backup folders.
func _backed_up() -> Array:
	var out := []
	for d in DirAccess.get_directories_at(Sync.BACKUP_DIR):
		var cfg := ConfigFile.new()
		if cfg.load(Sync.BACKUP_DIR.path_join(d).path_join("item_builds.cfg")) == OK and cfg.has_section("builds"):
			for id in cfg.get_section_keys("builds"):
				out.append_array(cfg.get_value("builds", id).map(func(p): return p.name))
	return out


func _cloud_names(id: String, voyager: String) -> Array:
	var data: Dictionary = _cloud[id].data if _cloud.has(id) else {}
	return Sync.unpack(data["builds/" + voyager]).map(func(p): return p.name) if data.has("builds/" + voyager) else []


## A screen or match opens while the account's copy is on its way.
func _interrupted() -> void:
	_fresh("a_three")
	SavedBuilds.save_build("kite", _build("Here"))
	_volume(0.9)
	_cloud["a_three"] = {"rev": 5, "data": {"audio/volume/SFX": Sync.pack(0.3), "builds/kite": Sync.pack([_build("There"), _build("There Too")])}}
	var s := _node()
	s.tick()
	s.menu = false
	await get_tree().create_timer(3.2).timeout
	await s.step()
	_check(_cloud.a_three.rev == 5 and _names("kite") == ["Here"], "a first load cut short changes nothing on either side")
	s.menu = true
	await s.step()
	_check(_names("kite") == ["There", "There Too", "Here"] and _cloud_names("a_three", "kite") == _names("kite")
		and is_equal_approx(Audio.get_volume("SFX"), 0.3), "the next load on the menu merges as usual")
	# The same on a later load, with a change saved in between.
	_cloud.a_three.rev += 1
	_cloud.a_three.data["builds/kite"] = Sync.pack([_build("There"), _build("There Too"), _build("Here"), _build("New There")])
	s._next_load = 0.0
	s.tick()
	s.menu = false
	await get_tree().create_timer(0.2).timeout
	_volume(0.6)
	await s.settle()
	s.menu = true
	await s.step()
	_check(_cloud_names("a_three", "kite").has("New There") and _names("kite").has("New There")
		and Sync.unpack(_cloud.a_three.data["audio/volume/SFX"]) == 0.6, "a later load cut short loses nothing")
	# A change in the same second as a sync still goes up.
	_volume(0.7)
	s._next_load = 0.0
	await s.step()
	_volume(0.75)
	await get_tree().create_timer(3.2).timeout
	await s.step()
	_check(Sync.unpack(_cloud.a_three.data["audio/volume/SFX"]) == 0.75, "a change right after a sync is saved")
	s.free()


## Two computers changed the same Voyager's builds, pages, lists and plans.
func _both_changed() -> void:
	_fresh("a_four")
	for n in ["Old", "Gone Here", "Gone There"]:
		SavedBuilds.save_build("kite", _build(n))
	PlayerProfile.save_reactor_pages([{"name": "P1", "page": {"points": 1}}])
	PlayerProfile.set_reactor_page_for("kite", 0)
	var s := _node()
	await s.step()
	var data: Dictionary = _cloud.a_four.data
	_cloud.a_four.rev += 1
	data["builds/kite"] = Sync.pack([_build("Old"), _build("Gone Here"), _build("New There")])
	data["reactor"] = Sync.pack({"pages": [{"name": "P0", "page": {"points": 9}}, {"name": "P1", "page": {"points": 1}}], "slots": {"kite": 1, "ion": 0}})
	SavedBuilds.delete_build("kite", 1)
	SavedBuilds.save_build("kite", _build("New Here"))
	PlayerProfile.save_reactor_pages([{"name": "P1", "page": {"points": 1}}, {"name": "P2", "page": {"points": 2}}])
	PlayerProfile.set_reactor_page_for("rime", 1)
	s._next_load = 0.0
	await s.step()
	_check(_names("kite") == ["Old", "New There", "New Here"] and _cloud_names("a_four", "kite") == _names("kite"),
		"builds added and deleted on both computers are joined")
	var page := func(id: String) -> String: return PlayerProfile.reactor_pages()[PlayerProfile.reactor_page_for(id)].name
	_check(PlayerProfile.reactor_pages().size() == 3 and page.call("kite") == "P1" and page.call("ion") == "P0" and page.call("rime") == "P2",
		"Reactor pages are joined and every Voyager keeps its page")
	var puts := _puts
	s._next_load = 0.0
	await s.step()
	_check(_puts == puts, "a joined copy settles")
	s.free()


## A friend signs in on this computer, then the first player comes back.
func _switching() -> void:
	_fresh("a_five")
	PlayerProfile.finish_lesson("basics", "kite")
	PlayerProfile.finish_lesson("delta", "kite")
	SavedBuilds.save_build("kite", _build("Synced"))
	var s := _node()
	await s.step()
	_down = true
	SavedBuilds.save_build("kite", _build("Never Sent"))
	await s.settle()
	_down = false
	s.free()
	_sign_in("a_friend")
	s = _node()
	await s.step()
	_check(not PlayerProfile.lesson_done("basics") and not PlayerProfile.lesson_done("delta") and PlayerProfile.lesson_voyager() == "", "W20: a new player's lessons start empty")
	_check(not Sync.unpack(_cloud.a_friend.data["profile/profile/tutorial_done"]) and not Sync.unpack(_cloud.a_friend.data["profile/profile/tutorial_delta_done"]) and Sync.unpack(_cloud.a_friend.data["profile/profile/tutorial_last_voyager"]) == "", "W20: no other player's lessons uploaded")
	_check(_cloud_names("a_friend", "kite").is_empty() and _names("kite").is_empty(), "a friend's new account starts without the player's builds")
	s.free()
	_sign_in("a_five")
	s = _node()
	await s.step()
	s.free()
	_check(_names("kite") == ["Synced"] and _backed_up().has("Never Sent"), "a build that never went up is still in a backup")


func _failed_write() -> void:
	_fresh("a_disk")
	_volume(0.9)
	var s := _node()
	await s.step()
	var key := "audio/volume/SFX"
	_cloud.a_disk.data[key] = Sync.pack(0.3)
	_cloud.a_disk.rev += 1
	s.fail_path = Sync.FILES.audio[0]
	s._next_load = 0
	await s.step()
	_check(s.status != Sync.Status.SAVED and s._rev < 0 and Sync.same(s._base[key], Sync.pack(0.9)), "W18: failed local save blocks uploads and preserves baseline")
	Keybinds.bind("recall", 0, _key(KEY_Y))
	s.fail_path = ""
	s._next_load = 0
	await s.step()
	_check(is_equal_approx(Audio.get_volume("SFX"), 0.3) and Sync.same(_cloud.a_disk.data[key], Sync.pack(0.3)) and _cloud.a_disk.data.has("keybinds"), "W18: retry retains cloud sound and local key change")
	# Audio succeeds before a second file fails. A retry sees the new value
	# on disk and won't load audio again, so the running game must already agree.
	_cloud.a_disk.data[key] = Sync.pack(0.6)
	_cloud.a_disk.data["profile/profile/tutorial_done"] = Sync.pack(true)
	_cloud.a_disk.rev += 1
	s.fail_path = Sync.PROFILE_PATH
	s._next_load = 0
	await s.step()
	_check(s.status == Sync.Status.LOCAL_ERROR and Sync.same(Sync.collect()[key], Sync.pack(0.6))
		and is_equal_approx(Audio.get_volume("SFX"), 0.6), "W18: reload audio even when the next file fails")
	s.fail_path = ""
	s._next_load = 0
	await s.step()
	Audio.set_volume("UI", 0.25)
	Audio.save_settings()
	await s.settle()
	_check(s.status == Sync.Status.SAVED and Sync.same(_cloud.a_disk.data[key], Sync.pack(0.6)), "W18: editing another slider after retry keeps the newer SFX")
	s.free()


func _joining() -> void:
	var list := func(n: String, rows: int) -> Dictionary: return {"name": n, "rows": rows}
	var got: Array = Sync._join_lists([list.call("L", 1)], [list.call("L", 2)], [list.call("L", 3)], true)
	_check(got == [list.call("L", 3), list.call("L 2", 2)], "a tier list edited on both computers is kept twice, under two names")
	got = Sync._join_lists([list.call("L", 1)], [list.call("L", 2)], [list.call("L", 1), list.call("M", 1)], true)
	_check(got == [list.call("M", 1), list.call("L", 2)], "an edit here replaces the old version")
	var sync := Sync.new()
	var pages := range(10).map(func(i): return {"name": "T%d" % i, "page": {}})
	var full := {"reactor": Sync.pack({"pages": pages, "slots": {}})}
	var here := {"reactor": Sync.pack({"pages": [{"name": "H", "page": {}}], "slots": {"kite": 0}})}
	var out := Sync.merge({}, here, full)
	_check(Sync.unpack(out.reactor).pages.size() == 10 and sync._loses_page(here, out), "a page that doesn't fit is noticed, so it is backed up")
	sync.free()
	var menu: Node = load(Sync.MENU_SCENE).instantiate()
	add_child(menu)
	SettingsSync.applied.emit()
	menu.free()
	SettingsSync.applied.emit()
	_check(SettingsSync.applied.get_connections().is_empty(), "a closed menu stops listening")
	for path in ["res://ui/items_screen.gd", "res://ui/draft_tool.gd", "res://ui/reactor_panel.gd", "res://ui/keybind_menu.gd"]:
		var screen: Node = load(path).new()
		add_child(screen)
		_check(screen.is_in_group(Sync.EDITORS), "%s holds off a reload while open" % path.get_file())
		screen.free()
