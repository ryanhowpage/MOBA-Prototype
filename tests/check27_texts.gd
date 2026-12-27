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

	var crate: AbilityData = load("res://data/capcom.tres").abilities[3].duplicate()
	_check(AbilityText.effect(crate).count("+60% NRG") == 2, "D22 Resupply")
	crate.crate_power += 0.5
	_check(AbilityText.effect(crate).count("+75% NRG") == 2, "D22 Heavy Crates")

	print("Text regression failures: ", failures)
	get_tree().quit(1 if failures else 0)
