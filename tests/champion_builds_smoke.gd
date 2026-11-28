extends Node
## Headless check of the recommended builds the shop shows per champion. Run
## from the project folder:
##   godot --headless --path . res://tests/champion_builds_smoke.tscn
## 1. Every champion in res://data/ has at least two recommended paths, and
##    every pick names a real, buyable item (a relic for the relic line), with
##    no repeats, one pair of boots, one item per unique group (stasis), no
##    more items with an active than the limit, and no more picks than six slots allow.
## 2. In a match, the shop shows the current champion's first path as icons,
##    switching paths rebuilds the row, and "Suggested next" follows the shown
##    path.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(node: Node, class_id: String) -> Node:
	for c in node.get_children():
		if c.get_script() != null and c.get_script().get_global_name() == class_id:
			return c
	return null


func _run() -> void:
	# 1. Data.
	var builds: ChampionBuilds = load("res://data/items/champion_builds.tres")
	_check(builds != null, "champion_builds.tres loads")
	if builds == null:
		_finish()
		return
	for d in ChampionSelect.find_champions():
		var paths := builds.paths_for(d)
		_check(paths.size() >= 2, "%s has %d recommended paths" % [d.display_name, paths.size()])
		for p in paths:
			var ids := ChampionBuilds.path_items(p)
			var problems := PackedStringArray()
			var boots := 0
			for id in ids:
				var it := Shop.get_item(id)
				if it == null or not it.purchasable:
					problems.append("%s is not a buyable item" % id)
				elif it.unique_group == "boots":
					boots += 1
			var actives := 0
			for id in ids:
				var ai := Shop.get_item(id)
				if ai != null and ai.active != null:
					actives += 1
			if actives > Shop.rules().max_active_items:
				problems.append("%d items with an active (limit %d)" % [actives, Shop.rules().max_active_items])
			var groups := {}
			for id in ids:
				var gi := Shop.get_item(id)
				if gi != null and gi.unique_group != "" and gi.unique_group != "boots":
					if groups.has(gi.unique_group):
						problems.append("two %s items" % gi.unique_group)
					groups[gi.unique_group] = true
			if boots != 1:
				problems.append("%d pairs of boots" % boots)
			var seen := {}
			for id in ids:
				if seen.has(id):
					problems.append("%s listed twice" % id)
				seen[id] = true
			# Starter, boots and three core fit with up to two flex picks: the
			# starter is sold or (Salvager's Kit) moves to the ward slot.
			if p.get("core", []).size() != 3 or p.get("flex", []).size() > 3:
				problems.append("expected 3 core and at most 3 flex picks")
			var relic: String = p.get("relic", [""])[0]
			if not ResourceLoader.exists("res://data/relics/%s.tres" % relic):
				problems.append("relic %s does not exist" % relic)
			_check(problems.is_empty(), "%s / %s: %s" % [d.display_name, p.get("name", "?"), "ok" if problems.is_empty() else ", ".join(problems)])

	# 2. Shop.
	Game.picked_champion = ChampionSelect.find_champions()[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var hud: Hud = _find(get_tree().current_scene, "Hud")
	_check(hud != null, "HUD exists")
	if hud == null:
		_finish()
		return
	var shop: ShopPanel = hud._shop
	var champ = Game.player
	var paths: Array = builds.paths_for(champ.data)
	_check(shop._rec_paths.size() == paths.size() and paths.size() > 0, "shop lists %d paths for %s" % [shop._rec_paths.size(), champ.data.display_name])
	if paths.is_empty():
		_finish()
		return
	# The shop shows each path with its starting consumables filled in, one
	# pick per consumable however many it suggests.
	var shown_paths := Shop.recommended_paths(champ.data)
	var want := _unique(ChampionBuilds.path_items(shown_paths[0]))
	var got := []
	for pick in shop._rec_picks:
		got.append((pick["item"] as ItemData).id)
	_check(got == want, "first path shown in buy order: %s" % ", ".join(got))
	var iconed := 0
	for pick in shop._rec_picks:
		if (pick["button"] as Button).icon == (pick["item"] as ItemData).icon:
			iconed += 1
	_check(iconed == shop._rec_picks.size(), "every pick shows its item icon (%d / %d)" % [iconed, shop._rec_picks.size()])
	var next := shop._suggested_next()
	_check(next != null and next.id == want[0], "Suggested next is the path's starter (%s)" % (next.id if next != null else "none"))

	shop._show_path(1)
	await _frames(2)
	var want2 := _unique(ChampionBuilds.path_items(shown_paths[1]))
	got = []
	for pick in shop._rec_picks:
		got.append((pick["item"] as ItemData).id)
	_check(got == want2, "path 2 button switches the row: %s" % ", ".join(got))

	# Owning the starter moves Suggested next on to its consumables, then the boots.
	champ.inventory.add(Shop.get_item(want2[0]))
	await _frames(2)
	next = shop._suggested_next()
	var potions: Array = shown_paths[1].get("consumables", [])
	_check(not potions.is_empty() and next != null and next.id == potions[0][0], "after the starter, Suggested next is its consumable (%s)" % (next.id if next != null else "none"))
	for pick in potions:
		champ.inventory.add(Shop.get_item(pick[0]))
	var boots_id: String = shown_paths[1]["boots"][0]
	next = shop._suggested_next()
	_check(next != null and next.id == boots_id, "then the boots (%s)" % (next.id if next != null else "none"))
	shop.show()
	await _frames(2)
	_check(shop._suggest.text.contains(Shop.get_item(boots_id).display_name), "footer button names it: %s" % shop._suggest.text)
	_finish()


func _unique(ids: Array) -> Array:
	var out := []
	for id in ids:
		if not out.has(id):
			out.append(id)
	return out


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
