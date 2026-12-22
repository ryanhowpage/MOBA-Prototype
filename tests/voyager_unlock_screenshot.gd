extends Node
## Pictures of the account screens from a made-up account, no service needed:
## the main menu's chip, the Profile screen, a locked Voyager in Voyager
## select, the loading cards, the scoreboard row and the post-game XP strip.
## Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/voyager_unlock_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

class TestLobby extends LobbyScreen:
	func _boot() -> void:
		pass


class TestProfile extends ProfileScreen:
	func _load() -> void:
		pass


const Fixture := preload("res://tests/fixtures/accounts/test_signer.gd")

var _dir := "user://"
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _shot(file: String, frames := 6) -> void:
	for f in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, sz.x, sz.y]))


func _path(id: String) -> String:
	return "res://data/%s.tres" % id


static func _rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/accounts/progression.json"))


## The season as the service answers it: ten days in, chapter one done.
static func _season() -> Dictionary:
	var now := Time.get_unix_time_from_system()
	var out: Dictionary = _rules().season.merged({"ends": now + 32 * 86400.0, "xp": 5220.0, "tier": 17.0}, true)
	out.bonus.earned = 0.0
	for i in out.chapters.size():
		var c: Dictionary = out.chapters[i]
		c.opens = now + (i * 7 - 10) * 86400.0
		c.done = i == 0
		for j in c.missions.size():
			var m: Dictionary = c.missions[j]
			m.progress = m.goal if i == 0 or i == 1 and j == 0 else float(int(m.goal * 0.4)) if i == 1 else 0.0
			m.done = m.progress == m.goal
	return out


## Signs in a made-up player and gives them this progress.
static func sign_in(changes := {}) -> void:
	var claims := {"exp": int(Time.get_unix_time_from_system()) + 6000, "sub": "a_testaccount", "name": "Ryan"}
	OS.set_environment("RELAY_SESSION_TOKEN", "e30." + Fixture.encode(JSON.stringify(claims).to_utf8_buffer()) + ".test")
	AccountSession._loaded = false
	AccountSession._claims = {}
	var starters := ["vesper", "corona", "rivet", "glass", "rime", "cordon", "lumen", "regolith"]
	var rotation := ["comet", "torque", "bloom", "ion", "kite", "zerus", "keel", "umbra"]
	var locked := []
	for c in ChampionSelect.find_champions():
		var id := AccountProgress.voyager_id(c)
		if id not in starters and id not in rotation and id != "klaxon":
			locked.append(id)
	AccountProgress.state = {"level": 7.0, "into": 175.0, "need": 310.0, "keys": 2.0, "credits": 300.0, "unlocks": true, "everything": false,
		"open": {"starters": starters, "rotation": rotation, "new": ["klaxon"], "rotation_ends": 0}, "locked": locked,
		"owned": starters + ["photon", "breach"], "as_new": false,
		"badges": [{"id": "creator", "note": ""}, {"id": "developer", "note": ""}, {"id": "contributor", "note": "Sound"}, {"id": "tester", "note": ""}, {"id": "founder", "note": ""}],
		"badge": {"id": "creator", "note": ""},
		"mastery": {"xp": {"photon": 1900.0, "epoch": 420.0}, "ranks": [200.0, 800.0, 1800.0, 4000.0, 8000.0], "skin_rank": 3.0, "rewards": _rules().mastery.rewards},
		"skins": {"all": VoyagerSkins.catalog().keys(), "season_only": _rules().season.rewards.filter(func(r: Dictionary) -> bool: return r.kind == "skin").map(func(r: Dictionary) -> String: return r.id), "owned": Array(VoyagerSkins.of("photon")) + ["rivet_first_light", "glass_first_light", "rime_first_light"], "worn": {"photon": VoyagerSkins.of("photon")[0], "rivet": "rivet_first_light"}, "credits": 500.0},
		"styles": {"title": {"all": Cosmetics.catalog().title.keys(), "owned": ["early_signal", "space_cadet", "night_shift", "loose_cannon", "void_walker", "adept:photon"], "worn": "night_shift"},
			"banner": {"all": Cosmetics.catalog().banner.keys(), "owned": ["long_haul", "drone_swarm", "comet_run"], "worn": "comet_run"},
			"ward": {"all": Cosmetics.catalog().ward.keys(), "owned": ["hazard_tape", "rose_gold"], "worn": "hazard_tape"}, "map": {"all": Cosmetics.catalog().map.keys(), "owned": ["sunrise"], "worn": ""}},
		"season": _season(),
		"missions": {"daily_xp": 60.0, "swaps": 1.0, "weekly_keys": 1.0, "day_ends": Time.get_unix_time_from_system() + 40000, "week_ends": Time.get_unix_time_from_system() + 400000,
			"daily": [{"id": "a", "text": "Place 10 Wards", "goal": 10.0, "progress": 6.0, "done": false}, {"id": "b", "text": "Win A Match", "goal": 1.0, "progress": 1.0, "done": true},
				{"id": "c", "text": "Finish A Match With A Voyager From This Week's Rotation", "goal": 1.0, "progress": 0.0, "done": false}, {"id": "g", "text": "Get 12 Assists", "goal": 12.0, "progress": 3.0, "done": false},
				{"id": "h", "text": "Help Destroy 3 Towers", "goal": 3.0, "progress": 2.0, "done": false}, {"id": "i", "text": "Finish 2 Matches", "goal": 2.0, "progress": 1.0, "done": false}],
			"weekly": [{"id": "d", "text": "Win With 2 Different Classes", "goal": 2.0, "progress": 1.0, "done": false}, {"id": "e", "text": "Get 60 Assists", "goal": 60.0, "progress": 38.0, "done": false}, {"id": "f", "text": "Win 5 Matches", "goal": 5.0, "progress": 5.0, "done": true}]},
		"last": {"missions": ["Win A Match"], "weekly_keys": 0, "mastery": {"xp": 1900.0, "rank": 3.0, "rank_before": 2.0}, "match_id": "m1", "at": 0, "xp": 310.0, "xp_before": 1000, "level_before": 6.0, "level": 7.0, "keys": 1.0, "credits": 0.0,
			"parts": [{"what": "time", "xp": 160.0}, {"what": "win", "xp": 50.0}, {"what": "first_win", "xp": 100.0}, {"what": "missions", "xp": 60.0}]}}
	AccountProgress.state.merge(changes, true)
	AccountProgress._owner = "a_testaccount"


func _run() -> void:
	sign_in()
	var bounds := get_viewport().get_visible_rect()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _shot("menu", 40)
	_check(menu._chip.visible and bounds.encloses(menu._chip.get_global_rect()), "menu: the account chip is inside the window")
	sign_in({"no_level": true})
	menu._chip.show_state(AccountProgress.current())
	await _shot("menu_creator")
	_check(not menu._chip._level.text.contains("Level"), "menu: the Creator's chip shows no level")
	sign_in()
	menu._show_list(menu._collection_box)
	await _shot("menu_collection")
	_check(bounds.encloses(menu._collection_box.get_child(-1).get_global_rect()), "menu: Collection fits the window")
	menu.queue_free()
	await get_tree().process_frame

	var profile := TestProfile.new()
	add_child(profile)
	await _shot("profile")
	profile.select(profile._champions.find_custom(func(c) -> bool: return AccountProgress.voyager_id(c) == "epoch"))
	await _shot("profile_locked")
	profile._look_at(VoyagerSkins.of("epoch")[0])
	await _shot("profile_skin")
	_check(profile._open.visible and not profile._open.disabled and bounds.encloses(profile._open.get_global_rect()), "profile: a locked Voyager shows the Key button")
	profile._on_open()
	_check(profile._asked and profile._open.text == "Spend 1 Key On Epoch?", "profile: the first press asks before it spends")
	profile.show_page(1)
	await _shot("profile_missions")
	profile.show_page(2)
	await _shot("profile_season")
	for part in [0, 2, 3]:
		profile._tier_page = part
		profile._show_state()
		await _shot("profile_season_%d" % (part + 1))
	profile._chapter = 4
	profile.show_page(1)
	profile._show_state()
	await _shot("profile_chapter_shut")
	profile.show_page(3)
	await _shot("profile_style")
	(profile._pages[3] as ScrollContainer).scroll_vertical = 2000
	await _shot("profile_style_2")
	profile.show_page(0)
	profile._dev_box.show()
	await _shot("profile_dev")
	_check(bounds.encloses(profile._dev_box.get_global_rect()), "profile: the DEV switch fits with every badge")
	sign_in({"no_level": true, "everything": true})
	profile._dev_box.hide()
	profile._show_state()
	await _shot("profile_creator")
	_check(not profile._level_row.visible and not profile._bar.visible, "profile: the Creator sees no level")
	sign_in()
	profile.queue_free()
	await get_tree().process_frame
	await _lobby(bounds)
	await _loading()
	await _post_game(bounds)
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))


func _lobby(bounds: Rect2) -> void:
	var lobby := TestLobby.new()
	add_child(lobby)
	var net := DedicatedServer.new()
	lobby.net = net
	for id in AccountProgress.state.locked:
		net.voyager_locks[_path(id)] = true
	var names := [["Ryan", "NovaPilot", "", "", ""], ["Driftwood", "Kestrel77", "", "", ""]]
	var cards := [[["creator", "", 0], ["contributor", "Sound", 31, "void_walker", "ice_ring"]], [["tester", "", 4], []]]
	var team_seats := []
	var draft_seats := []
	for t in 2:
		var seats := []
		var draft := []
		for s in 5:
			var human: bool = names[t][s] != ""
			seats.append({"name": names[t][s] if human else "Bot", "peer": t * 5 + s + 1 if human else 0, "ready": human, "card": cards[t][s] if human else []})
			draft.append({"pick": "", "hover": "", "spells": [], "human": human, "name": names[t][s] if human else "Bot"})
		team_seats.append(seats)
		draft_seats.append(draft)
	net.lobby = {"first_team": 0, "comp": {"draft": "standard", "series": 1}, "phase": DedicatedServer.PHASE_DRAFT,
		"map": MatchSetup.MAP_PRIME, "team_size": 5, "team_count": 2, "seats": team_seats, "you": 1, "leader": 1, "team": 0, "seat": 0}
	net.draft_state = {"phase": Draft.PHASE_PICK, "teams": draft_seats, "bans": [[_path("flashpoint")], [_path("solstice")]], "active": [[0, 0, -1]],
		"picking_team": 0, "banning_team": -1, "reserve": [], "team_locks": [[], []], "turn": 3, "turns": 10}
	lobby._time_left = 25
	lobby._selected = _path("epoch")
	lobby._refresh()
	await _shot("select_locked")
	_check(not lobby._lock_btn.visible and lobby._key_btn.visible and bounds.encloses(lobby._key_btn.get_global_rect()), "Voyager select: a locked Voyager shows the Key button, not Lock In (%s)" % lobby._key_btn.get_global_rect())
	lobby._open_with_key()
	_check(lobby._key_btn.text == "Spend 1 Key On Epoch?", "Voyager select: the first press asks before it spends")
	lobby._selected = _path("comet")
	lobby._refresh()
	_check(lobby._lock_btn.visible and not lobby._lock_btn.disabled and not lobby._key_btn.visible, "Voyager select: an open Voyager locks in as before")
	_check(not lobby._skin_drop.visible, "Voyager select: no skin list without a skin")
	lobby._selected = _path("rivet")
	net.draft_state.teams[0][0].hover = _path("rivet")
	lobby._refresh()
	await _shot("select_skin")
	_check(lobby._skin_drop.visible and lobby._skin_drop.item_count == 2 and bounds.encloses(lobby._skin_drop.get_global_rect()), "Voyager select: the skins you have for your Voyager")
	net.lobby.phase = DedicatedServer.PHASE_LOBBY
	lobby._refresh()
	await _shot("lobby_badges")
	lobby.queue_free()
	net.free()
	await get_tree().process_frame


func _loading() -> void:
	var cards := LoadingCards.new()
	cards.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cards)
	var net := DedicatedServer.new()
	var rows := []
	var badges := [["creator", "", 0, "night_shift", "first_light", 0], ["developer", "", 12, "ace:rivet", "wormhole", 5], ["contributor", "Sound", 31, "void_walker", "ice_ring", 3], ["tester", "", 4, "", "drone_swarm", 1], ["founder", "", 22, "stargazer", "solar_flare", 2]]
	var picks := ["corona", "rivet", "cordon", "beepis", "vesper", "photon", "keel", "bloom", "comet", "flashpoint"]
	for t in 2:
		var row := []
		for i in 5:
			var d: ChampionData = load(_path(picks[t * 5 + i]))
			var skins := VoyagerSkins.of(picks[t * 5 + i])
			row.append(d)
			net.last_roster.append([t * 5 + i, t, d.resource_path, 1, 0, 0, 0, 0, [], Vector2.ZERO, [], [], 0, 0, "Player %d" % (t * 5 + i), [], {}, badges[i] if t == 0 else [], skins[-1] if t == 0 else ""])
		rows.append(row)
	cards.populate(rows, MatchSetup.MAP_PRIME, net)
	await _shot("loading")
	_check(cards.seats[0][2].account == ["contributor", "Sound", 31, "void_walker", "ice_ring", 3], "loading cards carry the badge")
	cards.queue_free()
	net.free()
	await get_tree().process_frame


func _post_game(bounds: Rect2) -> void:
	var screen := PostGameScreen.new()
	screen.online = true
	screen.winner_team = 0
	screen.map_name = "Prime"
	screen.match_seconds = 1930
	screen.me_id = 0
	add_child(screen)
	var champs := ChampionSelect.find_champions()
	var rows := []
	for i in 10:
		rows.append({"id": i, "team": i / 5, "name": champs[i].display_name if i else "Ryan", "champion": champs[i].resource_path, "class": champs[i].champion_class,
			"card": [["creator", "", 7, "night_shift", "first_light"], ["contributor", "Sound", 31, "void_walker", "ice_ring"], [], [], ["tester", "", 3, "", "long_haul"], [], ["founder", "", 9], [], [], ["developer", "", 12]][i],
			"level": 16, "kills": 9 - i, "deaths": i, "assists": 6, "cs": 180, "monsters": 20, "gold_earned": 12000.0 - i * 500, "damage_total": 90000.0, "damage_to_structures": 4000.0,
			"damage_to_champions": [12000.0, 5000.0, 800.0], "damage_taken": [9000.0, 7000.0, 100.0], "damage_mitigated": 8000.0, "healing": 3000.0, "healing_allies": 0.0,
			"shielding": 1000.0, "shielding_allies": 0.0, "cc_seconds": 21.0, "towers": 2, "objectives": 1, "wards_placed": 9, "wards_destroyed": 2, "largest_spree": 4,
			"largest_multi_kill": 2, "time_dead": 60.0, "first_blood": i == 0, "score": 9.0 - i, "parts": {}, "mvp": i == 0, "ace": i == 5})
	screen.set_rows(rows)
	screen._xp_phase = "wait"
	await _shot("post_game_wait")
	screen._xp = AccountProgress.last_match()
	screen._xp_phase = "done"
	screen._xp_time = 5.0
	await _shot("post_game")
	_check(bounds.encloses(screen.get_global_rect()), "post-game: the table and XP strip fit the window")
	screen.queue_free()
