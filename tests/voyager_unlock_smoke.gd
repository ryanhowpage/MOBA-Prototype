extends Node
## Voyager unlocks, account levels and badges on the game's side:
##   godot --headless --path . res://tests/voyager_unlock_smoke.tscn
## The join ticket's progress claims, which Voyagers a server locks, the
## draft's rules for a locked Voyager, what the client works out from the
## account service's answer, and that tools/accounts/progression.json knows
## every Voyager. Exits with code 1 if anything failed.

const Signer := preload("res://tests/fixtures/accounts/test_signer.gd")

var _failures := 0
var _pool: Array


func _ready() -> void:
	_pool = ChampionSelect.find_champions()
	_test_ticket()
	_test_locks()
	_test_draft()
	_test_access()
	_test_catalog()
	_test_skins()
	_test_mastery()
	_test_badges()
	await _test_chip()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _path(id: String) -> String:
	return "res://data/%s.tres" % id


func _test_ticket() -> void:
	var signer := Signer.new()
	var tickets := AccountTickets.new()
	tickets.port = 7787
	tickets.audiences.append("127.0.0.1")
	tickets.channel = "dev"
	tickets.add_keys(signer.public_keys())
	var now := int(Time.get_unix_time_from_system())
	var claims := {"ch": "dev", "lvl": 7, "voy": ["comet", 5], "badge": "contributor", "badge_note": "Sound", "skins": {"keel": "keel_dock", "vesper": "keel_dock", "rime": 4}, "title": "night_shift", "banner": 5}
	var progress: Dictionary = tickets.verify(signer.make_ticket(7787, claims), now).get("progress", {})
	_check(progress == {"level": 7, "everything": false, "owned": {"comet": true}, "badge": "contributor", "note": "Sound", "skins": {"keel": "keel_dock"}, "title": "night_shift", "banner": "", "ward": ""}, "a ticket carries level, unlocked Voyagers, badge, title and skins, and only a Voyager's own skin")
	claims.ch = "main"
	_check(tickets.verify(signer.make_ticket(7787, claims), now).get("progress") == {}, "LIVE progress doesn't count on DEV")
	_check(tickets.verify(signer.make_ticket(7787), now).get("progress") == {}, "an older ticket without progress still joins")
	claims = {"ch": "dev", "lvl": "x", "all": "true", "voy": "comet", "badge": 3, "badge_note": [], "skins": "x"}
	_check(tickets.verify(signer.make_ticket(7787, claims), now).get("progress") == {"level": 0, "everything": false, "owned": {}, "badge": "", "note": "", "skins": {}, "title": "", "banner": "", "ward": ""}, "malformed progress unlocks nothing and breaks nothing")


func _test_locks() -> void:
	var service := GameAccountService.new()
	service.mode = "required"
	_check(service.locks_for({}).is_empty(), "everything is open until the account service has answered")
	service.update_locked({"locked": ["comet", "zerus", 4]})
	_check(service.locks_for({}).keys() == [_path("comet"), _path("zerus")], "a guest has the open Voyagers only")
	_check(service.locks_for({"owned": {"comet": true}}).keys() == [_path("zerus")], "an unlocked Voyager is open")
	_check(service.locks_for({"everything": true}).is_empty(), "founders, developers and testers have every Voyager")
	service.update_locked({"message": "busy"})
	_check(service.locks_for({}).size() == 2, "a bad answer keeps the last list")
	service.mode = "off"
	_check(service.locks_for({}).is_empty(), "a server without accounts locks nothing")
	service.free()


func _new_draft(locked: Array) -> Draft:
	var d := Draft.new()
	d.setup(load("res://data/draft_rules.tres"), 2, 5, _pool, 0, 77)
	d.set_human(0, 0, true, 5, "Player")
	var paths := {}
	for c in locked:
		paths[c.resource_path] = true
	d.set_locked(0, 0, paths)
	d.start()
	return d


## Runs the draft until it's seat 0's turn in `phase`.
func _until_mine(d: Draft, phase: String) -> bool:
	for i in 4000:
		if d.phase == phase and d.active_slots().any(func(s: Dictionary) -> bool: return s.team == 0 and s.seat <= 0):
			return true
		if d.is_done():
			return false
		d.tick(0.25)
	return false


func _test_draft() -> void:
	var open: ChampionData = _pool[3]
	var locked := _pool.filter(func(c) -> bool: return c != open)
	var d := _new_draft(locked)
	_check(_until_mine(d, Draft.PHASE_BAN), "reached our ban")
	var ban: ChampionData = locked.filter(func(c) -> bool: return d.is_free(c))[0]
	_check(d.hover(0, 0, ban) == "" and d.lock(0, 0, ban) == "", "a locked Voyager can still be banned")
	var reached := _until_mine(d, Draft.PHASE_PICK)
	_check(reached, "reached our pick")
	var want: ChampionData = locked.filter(func(c) -> bool: return d.is_free(c))[0]
	var why := "You haven't unlocked %s yet." % want.display_name
	_check(d.hover(0, 0, want) == why and d.lock(0, 0, want) == why and d.seats[0][0].pick == null, "a locked Voyager can't be picked")
	# A Key opens it mid-draft.
	var left := {}
	for c in locked:
		if c != want:
			left[c.resource_path] = true
	d.set_locked(0, 0, left)
	_check(d.lock(0, 0, want) == "" and d.seats[0][0].pick == want, "it can be picked right after a Key opens it")

	d = _new_draft(locked)
	_until_mine(d, Draft.PHASE_PICK)
	if d.is_free(open):
		for i in 400:
			if d.seats[0][0].pick != null:
				break
			d.tick(0.25)
		_check(d.seats[0][0].pick == open, "running out of time picks a Voyager the player has")
	d = _new_draft(_pool)
	for i in 8000:
		if d.is_done():
			break
		d.tick(0.25)
	_check(d.is_done() and d.seats[0][0].pick != null, "a player with nothing open still gets a Voyager when time runs out")
	_check(not JSON.stringify(d.state_for(1)).contains("\"locked\""), "other players don't see what someone hasn't unlocked")


func _test_access() -> void:
	OS.set_environment("RELAY_SESSION_TOKEN", "")
	AccountProgress.state = {}
	_check(AccountProgress.access("comet") == "owned", "nothing reads as locked before the first answer")
	var state := {"level": 3, "into": 10, "need": 170, "keys": 1, "credits": 0, "unlocks": true, "everything": false,
		"open": {"starters": ["vesper"], "rotation": ["comet"], "new": ["klaxon"], "rotation_ends": 0},
		"locked": ["zerus", "keel"], "owned": ["vesper", "zerus"], "badges": [], "badge": {"id": "", "note": ""}, "as_new": false, "last": null}
	_check(AccountProgress._valid(state) and not AccountProgress._valid({"level": 3}) and not AccountProgress._valid(null), "only a whole answer is used")
	_check(["vesper", "zerus", "comet", "klaxon", "keel"].map(func(id: String) -> String: return AccountProgress.access_in(state, id)) == ["owned", "owned", "rotation", "new", "locked"], "owned, free this week, new and locked Voyagers")
	_check(AccountProgress.access_in(state, "brand_new") == "owned", "a Voyager the service doesn't know yet is open")
	state.everything = true
	_check(AccountProgress.access_in(state, "keel") == "owned", "nothing is locked for someone with everything")


func _test_catalog() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/accounts/progression.json"))
	var known := {}
	for v in catalog.voyagers:
		known[v.id] = v["class"]
	var wrong := []
	for c: ChampionData in _pool:
		var id := AccountProgress.voyager_id(c)
		if known.get(id, "") != c.champion_class.to_lower():
			wrong.append(id)
		known.erase(id)
	_check(wrong.is_empty(), "progression.json lists every Voyager with its class (wrong or missing: %s)" % ", ".join(wrong))
	_check(known.is_empty(), "progression.json lists no Voyager that is gone (%s)" % ", ".join(known.keys()))


func _test_skins() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/accounts/progression.json"))
	var wrong := []
	var known := VoyagerSkins.catalog().duplicate()
	for skin in catalog.skins:
		var here: Dictionary = known.get(skin.id, {})
		if here.get("voyager", "") != skin.voyager or here.get("tier", -1) != skin.tier or not skin.id.begins_with(skin.voyager + "_"):
			wrong.append(skin.id)
		known.erase(skin.id)
	wrong.append_array(known.keys())
	_check(wrong.is_empty(), "progression.json and voyager_skins.json list the same skins (%s)" % ", ".join(wrong))
	for kind: String in Cosmetics.KINDS:
		_check(catalog.styles[kind] == Cosmetics.catalog()[kind].keys(), "progression.json and cosmetics.json list the same %ss" % kind)
		for style_id: String in catalog.styles[kind]:
			_check(Cosmetics.item_name(kind, style_id) != "" and (kind != "banner" or Cosmetics.banner(style_id) != null), "%s %s has a name and its art" % [kind, style_id])
	_check(Cosmetics.item_name("title", "later") == "" and Cosmetics.banner("later") == null and Cosmetics.ward_colors("later").is_empty(), "an unknown title, banner or ward look shows nothing")
	var id: String = VoyagerSkins.of("vesper")[0]
	_check(AccountProgress.skins_of({"skins": {"all": [id, "vesper_later"]}}, "vesper") == [id], "a skin this build doesn't have is not offered")
	# A Voyager, Mirage's decoy and Redshift's afterimage are all sent in their skin.
	var c := Champion.new()
	c.apply_data(_pool[0], Game.TEAM_BLUE)
	c.set_meta("skin", id)
	c.set_meta("net_id", 1)
	add_child(c)
	var copy := Decoy.new()
	copy.setup(c, Game.TEAM_BLUE, 5.0)
	copy.set_meta("net_id", 2)
	add_child(copy)
	var ward := Ward.new()
	c.set_meta("ward_look", "lighthouse")
	ward.configure(Game.TEAM_BLUE, c, ItemData.new())
	ward.set_meta("net_id", 3)
	add_child(ward)
	var server := DedicatedServer.new()
	_check(server._describe(ward).get("skin", "") == "lighthouse", "a ward is sent in its owner's look")
	_check(_ward_head(ward) != _ward_head(null), "the ward look changes the ward's paint")
	ward.free()
	_check(server._describe(c).get("skin", "") == id and server._describe(copy).get("skin", "") == id, "a skin travels with a Voyager and its decoy")
	c.set_meta("skin", "")
	_check(not server._describe(c).has("skin"), "the default look is not sent")
	server.free()
	copy.free()
	c.free()


func _ward_head(ward: Ward) -> Color:
	var model := ward._model if ward != null else SharedGear.vision_ward(Color.BLUE)
	for mi: MeshInstance3D in model.get_node("Head").find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as StandardMaterial3D
		if mi.mesh != null and m != null and m.vertex_color_use_as_albedo and not m.emission_enabled:
			var color := m.albedo_color
			if ward == null:
				model.free()
			return color
	return Color.BLACK


func _test_mastery() -> void:
	var state := {"mastery": {"xp": {"vesper": 1900.0}, "ranks": [200.0, 800.0, 1800.0, 4000.0, 8000.0], "skin_rank": 3.0}}
	_check(ProfileScreen.mastery_text(state, "vesper") == "Mastery 3 of 5  ·  1,900 / 4,000 XP" and ProfileScreen.mastery_text(state, "rime").begins_with("Mastery 0"), "mastery line")
	_check(ProfileScreen.mastery_text({}, "vesper") == "" and ProfileScreen.time_left(90000) == "1 day" and ProfileScreen.time_left(7300) == "2 hours" and ProfileScreen.time_left(5) == "1 minute", "no mastery without an answer, and time left")


## The account chip never covers the logo, down to small windows at 200% UI scale.
func _test_chip() -> void:
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	menu._chip.show_state({"level": 7, "into": 175, "need": 310, "keys": 2, "badge": {"id": "creator", "note": ""}})
	for view: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1024, 768)]:
		for factor: float in [1.0, 1.5, 2.0]:
			get_window().size = view
			get_window().content_scale_factor = factor
			for i in 6:
				await get_tree().process_frame
			var chip := menu._chip.get_global_rect()
			var logo := menu._title.get_global_rect()
			_check(not chip.intersects(logo) and get_viewport().get_visible_rect().encloses(chip), "account chip clears the logo at %s, scale %s (%s, %s)" % [view, factor, chip, logo])
	get_window().content_scale_factor = 1.0
	menu.free()


func _test_badges() -> void:
	for id: String in BadgeIcon.TITLES:
		_check(BadgeIcon.texture(id) != null and (not BadgeIcon.has_glow(id) or BadgeIcon.texture(id + "_glow") != null), "%s badge art loads" % BadgeIcon.title(id))
	_check(BadgeIcon.title("contributor", "Sound") == "Contributor: Sound" and BadgeIcon.title("nope", "x") == "", "badge titles")
