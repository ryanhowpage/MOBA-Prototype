extends Node
## Checks that nothing in an item bar slot overlaps (ui/inventory_bar.gd): the
## key, count, picture and progress strip of every filled slot stay apart and
## inside the slot, with the shipped keys and with the longest ones. Headless:
##   godot --headless --path . res://tests/item_bar_numbers_smoke.tscn
## With a display it can also save a picture:
##   godot --path . res://tests/item_bar_numbers_smoke.tscn -- /tmp/item_bar.png
## Exits 1 on any failure.

## Only what the item bar and Inventory read from a Voyager.
class BarOwner extends Node:
	signal inventory_changed(c)
	var inventory: Inventory
	var relic: RelicData
	var relic_tier := 3
	var relic_ready_at := 0.0
	var relic_choice_pending := false
	var relic_loadout: Array = []

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var me := BarOwner.new()
	add_child(me)
	me.inventory = Inventory.new(me)
	var inv := me.inventory
	var ids := ["pathfinders_pouch", "nanogel_injector", "null_buoy", "burst_capacitor", "colossus_frame"]
	for i in ids.size():
		inv.slots[i] = Shop.get_item(ids[i])
		_check(inv.slots[i] != null, "%s exists" % ids[i])
	inv.counts[1] = 5
	inv.counts[2] = 2
	inv.quest_gold = 320.0
	inv.restores.append({"id": "nanogel_injector", "left": 6.0, "hp_rate": 0.0, "mana_rate": 0.0})
	inv.active_cooldowns["burst_capacitor"] = 47.0
	inv.ward = Shop.get_item("scout_ward")
	_check(inv.ward != null, "the ward exists")
	inv.ward_charges = 1
	inv.ward_recharge_left = 40.0
	me.relic = Relics.by_id("gravity_anchor")
	me.relic_ready_at = Game.match_time + 23.0

	var bar := InventoryBar.new()
	bar.champ = me
	bar.position = Vector2(20, 20)
	add_child(bar)
	await _frames(4)
	_check(bar.size == InventoryBar.GRID_SIZE, "the bar keeps its size (%s)" % bar.size)
	_check(bar._slots[0]["quest_bg"].visible, "the quest item shows its progress strip")
	_check(bar._slots[1]["count"].text == "5", "a stack shows its count")
	_check(bar._slots[Inventory.WARD_SLOT]["count"].text == "1/2", "the ward shows its charges")
	_check(bar._relic_slot["count"].text == "III", "the relic shows its tier")
	_check(bar._slots[3]["cd_shade"].visible, "a recharging active counts down")
	_check_slots(bar, "shipped keys")
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0])

	bar.set_process(false)
	for s in bar._slots + [bar._relic_slot]:
		s["key"].text = "^⇧PageDown"
	await _frames(2)
	_check_slots(bar, "long keys")
	print("item_bar_numbers_smoke: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _check_slots(bar: InventoryBar, what: String) -> void:
	for i in bar._slots.size() + 1:
		var s: Dictionary = bar._slots[i] if i < bar._slots.size() else bar._relic_slot
		var slot_box := (s["button"] as Control).get_global_rect()
		var boxes := {}
		for part in ["key", "count", "icon", "quest_bg"]:
			var c: Control = s[part]
			if c.is_visible_in_tree() and not (c is Label and c.text == ""):
				boxes[part] = c.get_global_rect()
				_check(slot_box.encloses(boxes[part]), "%s, slot %d: %s inside the slot (%s in %s)" % [what, i + 1, part, boxes[part], slot_box])
		if s["cd_shade"].visible:
			for part in ["key", "count", "quest_bg"]:
				_check(not boxes.has(part) or not boxes[part].intersects(s["cd_shade"].get_global_rect()),
						"%s, slot %d: the countdown is clear of %s" % [what, i + 1, part])
		var names := boxes.keys()
		for a in names.size():
			for b in range(a + 1, names.size()):
				_check(not boxes[names[a]].intersects(boxes[names[b]]),
						"%s, slot %d: %s clear of %s (%s, %s)" % [what, i + 1, names[a], names[b], boxes[names[a]], boxes[names[b]]])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		_failures += 1
