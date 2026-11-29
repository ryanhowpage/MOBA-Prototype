extends Node
## Headless check that every item has an icon and the UI shows it. Run from
## the project folder:
##   godot --headless --path . res://tests/item_icons_smoke.tscn
## 1. Every item resource in res://data/items/ has a square icon texture.
## 2. In a match, every shop tile shows its item's icon, and the details panel
##    shows the selected item's icon.
## 3. The item bar shows the icon of an item you hold, and the ward slot's.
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
	var items: Array[ItemData] = []
	for f in DirAccess.get_files_at("res://data/items/"):
		var res = load("res://data/items/" + f.trim_suffix(".remap"))
		if res is ItemData:
			items.append(res)
	_check(items.size() >= 60 and items.size() == Shop.all_items().size(), "found %d items, the same as the shop" % items.size())
	for it in items:
		var ok: bool = it.icon != null and it.icon.get_width() == it.icon.get_height() and it.icon.get_width() >= 64
		_check(ok, "%s (%s) has a square icon" % [it.display_name, it.id])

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
	var shown := 0
	for id in shop._tiles:
		var t: Dictionary = shop._tiles[id]
		var b: Button = t["button"]
		var rects := b.find_children("*", "TextureRect", true, false)
		if rects.size() == 1 and (rects[0] as TextureRect).texture == (t["item"] as ItemData).icon:
			shown += 1
	_check(shown == shop._tiles.size() and shown > 0, "shop tiles show icons (%d / %d)" % [shown, shop._tiles.size()])
	var pick: ItemData = shop._tiles.values()[0]["item"]
	shop._select(pick, -1)
	_check(shop._d_icon.visible and shop._d_icon.texture == pick.icon, "details panel shows %s's icon" % pick.display_name)

	# 3. Item bar.
	var p = Game.player
	var blade: ItemData = load("res://data/items/iron_edge.tres")
	p.inventory.add(blade)
	await _frames(3)
	var slot: int = p.inventory.find_slot_with("iron_edge", [])
	var s: Dictionary = hud._items._slots[slot]
	_check((s["icon"] as TextureRect).visible and (s["icon"] as TextureRect).texture == blade.icon, "item bar slot %d shows %s's icon" % [slot, blade.display_name])
	_check((s["label"] as Label).text == "", "item bar hides the name when the icon shows")
	var ward_s: Dictionary = hud._items._slots[-1]
	if p.inventory.ward != null:
		_check((ward_s["icon"] as TextureRect).texture == p.inventory.ward.icon, "ward slot shows %s's icon" % p.inventory.ward.display_name)
		_check((ward_s["label"] as Label).text.contains("/"), "ward slot still shows charges: %s" % (ward_s["label"] as Label).text)
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
