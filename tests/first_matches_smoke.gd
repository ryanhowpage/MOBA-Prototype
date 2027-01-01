extends Node
## Headless test for a new player's first matches plan (core/first_matches.gd):
##   python tools/ci/run_tests.py --only first_matches_smoke
## 1. Who sees it, how it moves from match to match, and what ends it.
## 2. The Play menu, both Voyager selects, the shop, the pickers, the match
##    guide and the results screen, in each match of the plan and without it.
## 3. Every talent choice has one recommended option and every item of the easy
##    Voyagers' builds has plain words.

const S := preload("res://core/settings_sync.gd")
const PROFILE := PlayerProfile.CONFIG_PATH
const TRACES := ["user://hud.cfg", "user://item_builds.cfg"]

var _failures := 0


func _ready() -> void:
	if not preload("res://tests/scratch_data.gd").require_temp(get_tree()):
		return
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_check(FirstMatches.stage() == 0, "the plan is off in headless runs")
	FirstMatches.enabled = true
	get_window().size = Vector2i(1600, 900)
	_plan()
	_data()
	await _menu()
	await _selects()
	for n in [1, 2, 3, 0]:
		await _match(n)
	await _elsewhere()
	_sync()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


## An empty profile, as on a new computer.
func _fresh() -> void:
	FirstMatches.current = 0
	for path: String in [PROFILE] + TRACES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _on_match(n: int) -> void:
	_fresh()
	FirstMatches._save({"first_match": n if n > 0 else FirstMatches.DONE})
	FirstMatches.begin()


func _plan() -> void:
	_fresh()
	_check(FirstMatches.stage() == 1, "a new player starts at match 1")
	FileAccess.open(TRACES[0], FileAccess.WRITE).store_string("[controls]\nexpanded=false\n")
	_check(FirstMatches.stage() == 1, "opening a match or The Basics later doesn't end it")
	for trace: String in TRACES:
		_fresh()
		FileAccess.open(trace, FileAccess.WRITE).store_string("[controls]\nexpanded=false\n")
		_check(FirstMatches.stage() == 0, "%s shows an earlier match: no plan" % trace)
	_fresh()
	PlayerProfile.save_reactor_pages([{"name": "Mine", "page": {}}])
	_check(FirstMatches.stage() == 0, "a saved Reactor page: no plan")
	_fresh()
	for n in [1, 2, 3, 4]:
		FirstMatches.begin()
		_check(FirstMatches.current == n and Game.picked_team_size == 5 and Game.picked_map == MatchSetup.MAP_PRIME, "match %d is 5v5 on Relay Prime" % n)
		var hidden: Array = FirstMatches.OPENS.keys().filter(FirstMatches.hides)
		var expect: Array = FirstMatches.OPENS.keys().filter(func(k): return FirstMatches.OPENS[k] > n)
		_check(hidden == expect, "match %d sets %s" % [n, expect])
		FirstMatches.finish("rime")
	_check(FirstMatches.stage() == 0 and FirstMatches.last_voyager() == "rime", "after match 4 it's the normal game")
	FirstMatches.current = 0
	FirstMatches.set_on(true)
	_check(FirstMatches.stage() == 1, "Settings starts it again")
	FirstMatches.finish("rime")
	_check(FirstMatches.stage() == 1, "turned on by hand, another kind of match doesn't end it")
	FirstMatches.set_on(false)
	_check(FirstMatches.stage() == 0, "Settings turns it off")
	_fresh()
	FirstMatches.stage()
	FirstMatches.finish("rime")
	_check(FirstMatches.stage() == 0, "any other finished match ends it")


func _data() -> void:
	var tied := 0
	var bad := []
	var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Recommended.TALENTS))
	var named := 0
	for id in marks:
		named += marks[id].size()
	for d: ChampionData in ChampionSelect.find_champions():
		for tier: TalentTier in d.talents:
			var weights: Array = tier.options.map(func(o: TalentOption) -> float: return o.bot_weight)
			var pick := Recommended.talent(d, tier)
			if weights.count(weights.max()) > 1:
				tied += 1
				var id := d.resource_path.get_file().get_basename()
				if tier.options[pick].display_name != str(marks.get(id, {}).get(str(tier.level), "")):
					bad.append("%s %d" % [id, tier.level])
			elif weights[pick] != weights.max():
				bad.append("%s %d" % [d.display_name, tier.level])
	_check(bad.is_empty(), "every talent choice has a recommended option %s" % [bad])
	_check(tied == named, "recommended_talents.json names the %d choices bots have no favorite in (%d)" % [tied, named])
	bad = []
	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SimpleShop.TEXTS))
	for id: String in FirstMatches.EASY:
		var d: ChampionData = load("res://data/%s.tres" % id)
		# The simple shop opens on the first build.
		for item in ChampionBuilds.path_items(Shop.recommended_paths(d)[0]):
			if not texts.has(item):
				bad.append(item)
	for item in texts:
		if Shop.get_item(item) == null:
			bad.append(item)
	_check(bad.is_empty(), "every item of the easy Voyagers' builds has plain words %s" % [bad])
	_check(FirstMatches.EASY.keys() == Tutorial.VOYAGERS, "the easy Voyagers are the tutorial's")


func _menu() -> void:
	_fresh()
	var menu := MainMenu.new()
	add_child(menu)
	await _frames()
	_check(menu._main_box.visible and not menu._start_here.is_visible_in_tree(), "nothing opens by itself")
	menu._show_list()
	await _frames()
	_check(menu._start_here.is_visible_in_tree() and menu._play_box.get_child(0) == menu._start_here, "Start Here is on top of Play")
	_check(menu._start_here._line.text == "The Basics, Then Your First Match", "Start Here says what it starts")
	_check(menu._tutorial_button.is_visible_in_tree() and menu._practice_button.is_visible_in_tree() and menu._play_back.is_visible_in_tree(), "Tutorial, Practice Range and Back stay")
	PlayerProfile.finish_lesson("basics", "rime")
	FirstMatches._save({"first_match": 3})
	menu._mark_tutorial()
	_check(menu._start_here._line.text == FirstMatches.LINES[3], "Start Here shows match 3")
	menu._played_before.pressed.emit()
	await _frames()
	_check(FirstMatches.stage() == 0 and menu._start_here.get_parent() == null, "I've Played Before ends the plan")
	_check(menu._play_box.visible and menu._practice_button.get_parent() == menu._play_box and menu._play_back.get_index() == menu._play_box.get_child_count() - 1, "the normal Play list is back")
	menu.queue_free()
	await _frames()


func _selects() -> void:
	_on_match(1)
	var short := FirstMatchSelect.new()
	short.marked = "rime"
	add_child(short)
	await _frames()
	_check(short._cards.size() == 8 and short.voyager_id() == "rime", "match 1: eight Voyagers, the lesson's marked")
	_check(short.find_children("*", "OptionButton", true, false).is_empty(), "match 1: no other choices")
	_check(short._abilities.get_child_count() == 5, "match 1: the passive and four abilities")
	var view := get_viewport().get_visible_rect()
	_check(view.encloses(short._start.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, short._start.size)), "match 1: Start Match is on the screen")
	var got := []
	short.confirmed.connect(func(d, size): got.append([d.display_name, size]))
	short.all_options_pressed.connect(func(v): got.append(v))
	short._select(0)
	short._confirm()
	short._all.pressed.emit()
	_check(got == [["Vesper", 5], "vesper"], "match 1: Start Match and Show All report the pick %s" % [got])
	short.queue_free()
	for n in [2, 3, 4, 0]:
		_on_match(n)
		var select := ChampionSelect.new()
		select.setup = load("res://data/match_setup.tres")
		select.setup.mode = MatchSetup.Mode.CLASSIC
		Game.picked_team_size = 5
		Game.picked_map = MatchSetup.MAP_PRIME
		select.marked = "vesper"
		add_child(select)
		await _frames(4)
		var full: bool = n in [4, 0]
		var name := "match %d" % n if n > 0 else "no plan"
		_check(select._voyagers.tiles.size() == ChampionSelect.find_champions().size() and select._champions[select._selected].display_name == "Vesper", name + ": every Voyager, the last one picked")
		_check(select._spell_picker.visible == (n != 2) and select._relic_row.visible == (n != 2) and select._jammer_applies() == (n != 2), name + ": spells, relics and the Jammer")
		_check(select._reactor_tile.visible == full and (select._bot_controls[0].size() == 5) == full and select._stage.teams[1].visible == full and select._mode_pick.is_visible_in_tree() == full, name + ": Reactor, bot seats and modes")
		_check((select._all_options != null) == not full, name + ": Show All Options")
		select.queue_free()
		await _frames()


func _find(type: String) -> Node:
	var found := get_tree().root.find_children("*", type, true, false)
	return found[0] if not found.is_empty() else null


func _match(n: int) -> void:
	var name := "match %d" % n if n > 0 else "no plan"
	_on_match(n)
	Game.picked_champion = load("res://data/vesper.tres")
	Game.picked_team_size = 5
	Game.picked_map = MatchSetup.MAP_PRIME
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	while _find("Hud") == null or Game.offline_loading:
		await _frames()
	await _frames(20)
	var hud: Hud = _find("Hud")
	var me: Champion = Game.player
	var guide: FirstMatchGuide = _find("FirstMatchGuide")
	_check((guide != null) == (n > 0) and (guide != null and guide.card != null) == (n == 1), name + ": Next Step card only in match 1")
	_check(hud._objectives.visible == (n not in [1, 2]) and (hud._buffs.visible and n in [1, 2]) == false, name + ": objective timers and Ordnance")
	hud._shop.show()
	await _frames(3)
	var simple: SimpleShop = _find("SimpleShop")
	_check((simple != null) == (n == 1), name + ": simple shop only in match 1")
	if n == 1:
		await _first(hud, me, guide, simple)
	hud._shop.hide()
	me.relic_choice_pending = true
	me.relic_choice_until = Game.match_time + 20.0
	while me.level < 10:
		me.gain_xp(200)
	for i in 30:
		if hud._talents.visible or me.talent_picks.has(10):
			break
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.3).timeout
	var tier: TalentTier = me.talent_tiers()[0]
	var best := Recommended.talent(me.data, tier)
	if n == 1:
		_check(me.talent_picks.get(10, -1) == best and not hud._talents.visible, name + ": the recommended talent is taken")
	else:
		_check(hud._talents.visible and not me.talent_picks.has(10), name + ": the player picks the talent")
		_check(hud._talents._cards[best].recommended and not hud._talents._cards[1 - best].recommended and hud._talents._cards[best].get_index() < hud._talents._cards[1 - best].get_index(), name + ": the recommended talent is marked and first")
		_check(hud._talents.scale == Vector2.ONE and hud._talents.size.y < 360.0, name + ": the talent choices are full size (%s)" % hud._talents.size)
		_check(hud._talents._cards[best].action == "talent_%d" % (best + 1), name + ": and keeps its key")
		Display.recommended_picks = false
		await _frames()
		_check(not hud._talents._cards[best].recommended and hud._talents._cards[0].get_index() < hud._talents._cards[1].get_index(), name + ": the marks can be turned off")
		Display.recommended_picks = true
		await _frames()
	if n in [1, 2]:
		_check(me.relic == me.relic_loadout[0] and not hud._relic_picker.visible, name + ": the first relic is taken")
	else:
		_check(me.relic == null and hud._relic_picker.visible and hud._relic_picker.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "Recommended").size() == 1, name + ": the player picks the relic, one is marked")
	if n == 0:
		FirstMatches._save({"first_match": 1})
		_check(FirstMatches.stage() == 1, "Start Here is available before a regular bot match ends")
	me.cs = 41
	Game.end_match(me.team)
	await _frames(3)
	var post: PostGameScreen = _find("PostGameScreen")
	var again := post.find_child("PostGamePlayAgain", true, false) as Button
	if n > 0:
		_check(FirstMatches.stage() == n + 1 and post._summary != null and again.text == "Play Match %d" % (n + 1), name + ": the results lead to the next one")
		_check(post._summary.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "41"), name + ": the results show the last hits")
		(post._summary.find_child("FullTable", true, false) as Button).pressed.emit()
		var back := post.find_child("PostGameSummary", true, false) as Button
		_check(not post._summary.visible and back.visible, name + ": the full table opens")
		back.pressed.emit()
		_check(post._summary.visible and not back.visible, name + ": and closes")
		var text := post._summary.get_combined_minimum_size()
		_check(text.x <= post._summary.size.x + 1.0 and text.y <= post._summary.size.y + 1.0, name + ": the summary fits %s in %s" % [text, post._summary.size])
	else:
		_check(post._summary == null and again.text == "Play Again" and FirstMatches.stage() == 0, name + ": normal results")
	main.queue_free()
	await _frames(4)
	Game.reset()


func _first(hud: Hud, me: Champion, guide: FirstMatchGuide, simple: SimpleShop) -> void:
	_check(guide.card.step == 0 and guide.card._count.text == "1 Of 7", "the first step is learning an ability")
	me.order_level_ability("Q")
	await get_tree().create_timer(0.3).timeout
	_check(guide.card.step == 1 and guide.card._after.text == "After This: Walk To The Top Lane" and guide._glow.visible, "then the first item, with Buy Next framed")
	_check(guide._lane_label.visible and hud._minimap.guide_path.size() > 2, "the lane is on the minimap")
	_check(simple._name.text == "Arc Cutter" and simple._buy.text == "Buy For 450" and simple._path.get_child_count() == 4, "the shop offers Arc Cutter and the next four items")
	_check(guide.card.modulate.a == 1.0, "a big window shows the shop and the Next Step card side by side")
	get_window().size = Vector2i(1280, 720)
	await _frames(3)
	_check(guide.card.modulate.a == 0.0, "a small window leaves the shop on top of the card")
	get_window().size = Vector2i(1600, 900)
	await _frames(3)
	simple._buy.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	_check(me.inventory.has_item("duelists_blade") and guide.card.step == 2 and not guide._glow.visible, "buying it moves on")
	_check(simple._buy.disabled and simple._tag.text == "Save Up For This", "the next item waits for gold")
	me.global_position = Game.lanes[0].team_point(me.team, Game.lanes[0].length() * 0.3)
	await get_tree().create_timer(0.3).timeout
	_check(guide.card.step == 3 and hud._minimap.guide_path.is_empty() and not guide._lane_label.visible, "the lane mark goes once they are there")
	me.cs = 3
	await get_tree().create_timer(0.3).timeout
	_check(guide.card.step == 4, "three last hits")
	me.gold = 5000
	me.global_position = me.spawn_point
	await get_tree().create_timer(0.1).timeout
	hud._shop.buy_next()
	await get_tree().create_timer(0.3).timeout
	_check(guide.card.step == 5, "going back to buy")
	for u in Game.units:
		if u is Tower and u.team != me.team:
			u.alive = false
			break
	await get_tree().create_timer(0.3).timeout
	_check(guide.card.step == 6 and not guide.card._after.visible, "a broken tower leaves the core")
	(simple.find_child("FullShop", true, false) as LinkButton).pressed.emit()
	await _frames(3)
	_check(_find("SimpleShop") == null and hud._shop._search.is_visible_in_tree(), "the full shop is one click away")


## A new player who leaves match 1 finds every choice everywhere else.
func _elsewhere() -> void:
	_on_match(1)
	var menu := MainMenu.new()
	add_child(menu)
	await _frames()
	_check(FirstMatches.current == 0 and FirstMatches.stage() == 1, "back on the main menu nothing is hidden, and match 1 still waits")
	menu.queue_free()
	await _frames()
	for scene: String in ["res://practice.tscn", "res://delta_tutorial.tscn", "res://online.tscn"]:
		_on_match(1)
		if scene.contains("online"):
			var world := ClientWorld.new()
			world._ready()
			_check(FirstMatches.current == 0, "online never uses the plan")
			world.free()
			FirstMatches.finish("rime")
			_check(FirstMatches.stage() == 0, "a finished online match ends the plan")
			continue
		Game.picked_champion = load("res://data/vesper.tres")
		var place: Node = load(scene).instantiate()
		add_child(place)
		for i in 600:
			await _frames(1)
			if _find("Hud") != null:
				break
		var hud: Hud = _find("Hud")
		_check(hud != null and FirstMatches.current == 0 and _find("SimpleShop") == null and _find("FirstMatchGuide") == null, "%s has the full shop and every choice" % scene.get_file())
		if place is DeltaTutorial:
			while Game.offline_loading or place.lesson == null:
				await _frames(1)
			place._play_on()
			Game.end_match(Game.player.team)
			await _frames(3)
			_check(FirstMatches.stage() == 1, "finishing the Delta lesson leaves Start Here available")
		place.queue_free()
		await _frames(4)
		Game.reset()


## The plan's place when two computers or two accounts meet (SettingsSync).
func _sync() -> void:
	var key := S.FIRST_MATCH
	var hand := key + "_picked"
	var at := func(n: int, by_hand := false) -> Dictionary: return {key: S.pack(n), hand: S.pack(by_hand)}
	var read := func(d: Dictionary) -> int: return S.unpack(d[key])
	_check(read.call(S.merge({}, {key: S.pack(1)}, at.call(3))) == 3, "a computer that never played doesn't restart the account's plan")
	_check(read.call(S.merge(at.call(2), at.call(4), at.call(3))) == 4, "the further computer counts")
	_check(read.call(S.merge(at.call(2), at.call(3), at.call(2))) == 3, "a finished match goes to the account")
	_check(read.call(S.merge(at.call(3), at.call(1, true), at.call(5))) == 1, "turned on again in Settings, it starts over")
	_check(read.call(S.link(at.call(3), {}, false)) == 1 and read.call(S.link(at.call(3), {"audio/volume/SFX": S.pack(0.5)}, false)) == FirstMatches.DONE, "another account on this computer doesn't get the first one's place")
