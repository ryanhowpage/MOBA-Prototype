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
## 5. Every completed item from the item pool update is finished on at least
##    one path.
## Exits 1 on any failure.

const ONCE_UNFINISHED := ["armor_breaker", "blazing_codex", "burst_capacitor", "fracture_emitter",
		"hardlight_cocoon", "ion_lance", "nebula_veil", "pulsar_focus", "signal_jammer"]

## The completed items the item pool update added (PR 293). Each one is on
## some Voyager's path, so bots buy all of them.
const POOL_UPDATE_COMPLETED := ["anchor_bond", "arc_cartridge", "bailout_harness", "bloodglass_edge",
		"charge_beacon", "clarity_relay", "colossus_frame", "coup_blade", "couriers_halo", "crimson_scope",
		"cutthroat_edge", "deadeye_scope", "drain_prism", "frostbound_hull", "ghost_vane", "gravlock_bulwark",
		"grinder_rounds", "harmonic_conduit", "hullbreaker_lance", "inertia_plating", "lattice_bastion",
		"leech_core", "leech_furnace", "lifeline_tracer", "mender_pylon", "nightfall_shard", "overflow_vessel",
		"phase_blinker", "primer_gauntlet", "pursuit_servos", "pyre_matrix", "ravager_gauntlet",
		"reactive_ablative", "reaper_coil", "recovery_matrix", "resonant_chime", "ricochet_coilgun",
		"sanctum_lens", "scorch_mantle", "slipstream_mantle", "spin_up_barrel", "starlight_censer",
		"static_primer", "strider_optics", "thermite_codex", "ultralight_thrusters", "unyielding_core",
		"void_siphon", "wake_coil"]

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
	_check(bad.is_empty(), "every path item is a real item %s" % (str(bad) if not bad.is_empty() else ""))
	var no_data := []
	for key in builds.builds:
		if not ResourceLoader.exists("res://data/%s.tres" % key):
			no_data.append(key)
	_check(no_data.is_empty(), "every path belongs to a Voyager data file %s" % (str(no_data) if not no_data.is_empty() else ""))

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var brains := get_tree().root.find_children("*", "BotAI", true, false)
	_check(not brains.is_empty(), "the match has bots")
	if brains.is_empty():
		return
	# A bot picks its path when it first shops, a moment into the match, and not
	# all in the same frame. One that never picks fails the check below.
	for i in 300:
		if brains.all(func(b) -> bool: return b._build_picked):
			break
		await get_tree().physics_frame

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
	var astro_paths := Shop.recommended_paths(load("res://data/astronaut.tres"))
	for i in 40:
		var ids := Shop.bot_build_path(load("res://data/astronaut.tres"), rng)
		# A path longer than six slots drops random flex picks, so match each
		# build to the path it came from instead of counting distinct builds.
		for pi in astro_paths.size():
			if _on_path(ids, astro_paths[pi]):
				seen[pi] = true
				break
	_check(seen.size() == astro_paths.size(),
			"bots spread over all of a Voyager's paths (%d seen)" % seen.size())
	var plain := ChampionData.new()
	_check(Shop.bot_build_path(plain, rng).is_empty(), "a Voyager without paths keeps its class build")
	var weighted := [{"name": "A", "bot_weight": 0}, {"name": "B"}, {"name": "C", "bot_weight": 3.0}]
	var counts := [0, 0, 0]
	for i in 400:
		counts[Shop._bot_path_index(weighted, rng)] += 1
	_check(counts[0] == 0 and counts[1] > 40 and counts[2] > counts[1] * 2,
			"bot_weight 0 keeps bots off a path; higher weights are picked more (%s)" % str(counts))
	_check(Shop._bot_path_index([{"bot_weight": 0}, {"bot_weight": 0}], rng) in [0, 1], "all-zero weights still pick a path")
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 7
	r2.seed = 7
	_check(Shop._bot_path_index([{}, {}, {}], r1) == r2.randi() % 3, "unweighted paths use the same draw as before")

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
					elif bot.inventory.slots.any(func(held): return held != null and Shop._includes_component(held, id)):
						finished[id] = true  # bought, then built into another item
					elif room > 0 and not (Shop.active_limit_reached(bot.inventory, it) or Shop.group_conflict(bot.inventory, it)):
						missing.append(id)
				if not missing.is_empty():
					failed.append("%s/%s misses %s" % [key, path.get("name", "?"), missing])
					if failed.size() <= 3:
						print("  path %s, build %s, inventory %s, gold %d" % [ids, Shop.recommended_build(bot), bot.inventory.slots.map(func(x): return x.id if x else "-"), bot.gold])
	_check(failed.is_empty(), "bots fill their slots along every path %s" % ("" if failed.is_empty() else str(failed)))
	for id in ONCE_UNFINISHED:
		_check(finished.has(id), "a bot finishes %s" % Shop.get_item(id).display_name)
	var never := []
	for id in POOL_UPDATE_COMPLETED:
		if not finished.has(id):
			never.append(id)
	_check(never.is_empty(), "bots finish every completed item from the item pool update %s" % [str(never) if not never.is_empty() else ""])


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
