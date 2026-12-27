extends Node

var failures := 0


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", detail)


func _ready() -> void:
	for id in ["hull_mesh", "ion_mesh", "tempo_knife", "breach_knife", "coolant_loop", "focus_matrix", "flux_battery", "autoloader"]:
		var item: ItemData = load("res://data/items/%s.tres" % id)
		_check(not item.description.to_lower().contains("builds into"), "D14 " + id)

	print("Text regression failures: ", failures)
	get_tree().quit(1 if failures else 0)
