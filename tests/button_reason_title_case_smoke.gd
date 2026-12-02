extends Node
## Headless test: button labels that the code scan in button_title_case_smoke
## can't see, because they come from a constant or a helper's return value,
## are Title Case too: the key bindings capture prompt and every reason the
## Items & Builds "Add To Build" button shows instead of its label.
## Run from the project folder:
##   godot --headless --path . res://tests/button_reason_title_case_smoke.tscn
## Exits 1 on any failure.

const TitleCase := preload("res://tests/button_title_case_smoke.gd")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check_label(text: String, what: String) -> void:
	var bad := TitleCase.lowercase_words(text)
	var ok := text != "" and bad.is_empty()
	print(("PASS  " if ok else "FAIL  ") + "%s: \"%s\"%s" % [what, text, "" if ok else " (lowercase: %s)" % ", ".join(bad)])
	if not ok:
		_failures += 1


func _item(purchasable: bool, tier: String, id: String) -> ItemData:
	var it := ItemData.new()
	it.id = id
	it.purchasable = purchasable
	it.tier = tier
	return it


func _run() -> void:
	_check_label(KeybindMenu.CAPTURE_TEXT, "key bindings: a binding waiting for a key")
	var screen := ItemsScreen.new()
	_check_label(screen._why_cannot_add(_item(false, "legendary", "test_unsold")), "Items & Builds: an item the shop doesn't sell")
	_check_label(screen._why_cannot_add(_item(true, "consumable", "test_gel")), "Items & Builds: a consumable")
	screen.build_ids = ["test_dupe"]
	_check_label(screen._why_cannot_add(_item(true, "legendary", "test_dupe")), "Items & Builds: an item already in the build")
	screen.build_ids = []
	for i in SavedBuilds.MAX_ITEMS:
		screen.build_ids.append("test_full_%d" % i)
	_check_label(screen._why_cannot_add(_item(true, "legendary", "test_extra")), "Items & Builds: a full build")
	screen.free()
