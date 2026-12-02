extends Node
## QA sweep 2026-12-02 (N77): the bottom inventory bar's tooltips said
## "drink one" for every consumable (Null Buoy, Sweep Flare) and printed 7
## for the ward key even after it was rebound.

var failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()
	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	var verbs := {"nanogel_injector": "drink one", "plasma_ampoule": "drink one",
			"null_buoy": "place one", "sweep_flare": "fire one"}
	for id in verbs:
		var it: ItemData = Shop.get_item(id)
		_check(it != null and InventoryBar.consumable_verb(it) == verbs[id],
				"%s says \"%s\" (%s)" % [id, verbs[id], InventoryBar.consumable_verb(it) if it != null else "missing"])
	for it: ItemData in Shop.all_items():
		if it.is_consumable() and it.effect != "restore":
			_check(InventoryBar.consumable_verb(it) != "drink one", "%s isn't drunk" % it.display_name)
	var src := FileAccess.get_file_as_string("res://ui/inventory_bar.gd")
	_check(not src.contains("(7 ") and src.contains("Hud._k(\"place_ward\")"),
			"the ward slot tooltip shows the live ward key, not a hardcoded 7")
	# An unbound key reads "(unbound)", never an empty gap like "( places a ward".
	_check(not src.contains("Keybinds.label("), "inventory tooltips name keys through Hud._k, which says (unbound)")

