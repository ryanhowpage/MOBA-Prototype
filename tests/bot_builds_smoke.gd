extends Node
## Headless test that bots finish the item builds their Voyagers suggest. Run
## from the project folder:
##   godot --headless --path . res://tests/bot_builds_smoke.tscn
## 1. Every item id in data/items/champion_builds.tres is a real item, so a
##    rename can't leave a path pointing at nothing.
## 2. A bot picks one of its Voyager's recommended paths (Champion.build_path)
##    and shops along it, falling back to its class build without one.
## 3. Given the gold, a bot fills its six slots along every path, selling
##    its starter for room when the slots run out. A path with more picks
##    than slots drops random flex picks (4 seeds per path here). It skips a flex pick that
##    is the resist twin of an item already on the path ("instead of" picks),
##    and items the shop would refuse anyway (a third active item, or a
##    second item of the same unique group).
## 4. Each item that bots never finished before this fix (Armor Breaker,
##    Blazing Codex and friends) is completed on at least one path.
## Exits 1 on any failure.

const ONCE_UNFINISHED := ["armor_breaker", "blazing_codex", "burst_capacitor", "fracture_emitter",
		"hardlight_cocoon", "ion_lance", "nebula_veil", "pulsar_focus", "signal_jammer"]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var builds: ChampionBuilds = load(Shop.CHAMPION_BUILDS_PATH)
	print("\n== Path data")
	var bad := []
	for key in builds.builds:
		for path in builds.builds[key]:
			for id in ChampionBuilds.path_items(path):
				if Shop.get_item(str(id)) == null:
					bad.append("%s/%s: %s" % [key, path.get("name", "?"), id])
	_check(bad.is_empty(), "every path item is a real item %s" % (bad if not bad.is_empty() else ""))
	var no_data := []
	for key in builds.builds:
		if not ResourceLoader.exists("res://data/%s.tres" % key):
			no_data.append(key)
	_check(no_data.is_empty(), "every path belongs to a Voyager data file %s" % (no_data if not no_data.is_empty() else ""))

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var brains := get_tree().root.find_children("*", "BotAI", true, false)
	_check(not brains.is_empty(), "the match has bots")
	if brains.is_empty():
		return
	await _frames(3)

	print("\n== Picking a path")
	var on_path := 0
	var with_paths := 0
	for b in brains:
		var c: Champion = b.champ
		var paths := Shop.recommended_paths(c.data)
		if paths.is_empty():
			continue
		with_paths += 1
		for p in paths:
			if _on_path(c.build_path, p):
				on_path += 1
				break
	_check(with_paths > 0 and on_path == with_paths, "%d of %d bots with paths shop along one of them" % [on_path, with_paths])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := {}
	for i in 40:
		seen[str(Shop.bot_build_path(load("res://data/astronaut.tres"), rng))] = true
	_check(seen.size() == Shop.recommended_paths(load("res://data/astronaut.tres")).size(),
			"bots spread over all of a Voyager's paths (%d seen)" % seen.size())
	var plain := ChampionData.new()
	_check(Shop.bot_build_path(plain, rng).is_empty(), "a Voyager without paths keeps its class build")

	print("\n== Finishing every path")
	var brain: BotAI = brains[0]
	for b in brains:
		b.set_physics_process(false)
		b.set_process(false)
	var bot: Champion = brain.champ
	var finished := {}
	var failed := []
	var rng2 := RandomNumberGenerator.new()
	for key in builds.builds:
		var data: Resource = load("res://data/%s.tres" % key)
		for pi in builds.builds[key].size():
			var path: Dictionary = builds.builds[key][pi]
			for run in 4:
				rng2.seed = run
				var ids := Shop.bot_build_path(data, rng2, pi)
				_reset(bot)
				bot.build_path = ids
				for step in 12:
					bot.gold += 2500
					brain._shop()
				# The build after resist swaps; what fits in the six slots once the
				# starter is sold must all be bought.
				var missing := []
				var room := Inventory.ITEM_SLOTS
				for id in Shop.recommended_build(bot):
					var it := Shop.get_item(id)
					if it.tier == "starter" or it.is_consumable() or it.ward_slot:
						continue
					if bot.inventory.has_item(id):
						finished[id] = true
						room -= 1
					elif room > 0 and not (Shop.active_limit_reached(bot.inventory, it) or Shop.group_conflict(bot.inventory, it)):
						missing.append(id)
				if not missing.is_empty():
					failed.append("%s/%s misses %s" % [key, path.get("name", "?"), missing])
					if failed.size() <= 3:
						print("  path %s, build %s, inventory %s, gold %d" % [ids, Shop.recommended_build(bot), bot.inventory.slots.map(func(x): return x.id if x else "-"), bot.gold])
	_check(failed.is_empty(), "bots fill their slots along every path %s" % ("" if failed.is_empty() else str(failed)))
	for id in ONCE_UNFINISHED:
		_check(finished.has(id), "a bot finishes %s" % Shop.get_item(id).display_name)


## True if `ids` holds the path's starter, boots and core items and nothing
## that is not on the path (flex picks may be dropped to fit the slots).
func _on_path(ids: Array, path: Dictionary) -> bool:
	var all := ChampionBuilds.path_items(path)
	for id in ids:
		if not all.has(id):
			return false
	var fixed: Array = [path["start"][0], path["boots"][0]] + path.get("core", []).map(func(pick): return pick[0])
	for id in fixed:
		if Shop.get_item(id) != null and not ids.has(id):
			return false
	return ids.size() > 0


func _reset(c: Champion) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	c.inventory.counts.fill(0)
	c.inventory._undo = []
	c.inventory.notify_changed()
	c.gold = 0
	c.global_position = c.spawn_point
	c._last_pos = c.spawn_point
	c.stop()
