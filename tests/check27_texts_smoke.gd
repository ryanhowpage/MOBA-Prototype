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

	var ward: AbilityData = load("res://data/lodestar.tres").abilities[2].duplicate()
	ward.ally_radius = 3.0
	ward.splash_share = 0.5
	_check(AbilityText.effect(ward).contains("within 3 m of the target get 50%"), "D23 Wide Ward")
	# Bivouac's Patch has its own rules now; any plain ally shield says it.
	var patch: AbilityData = load("res://data/lumen.tres").abilities[2].duplicate()
	patch.also_caster = true
	patch.self_shield_share = 0.5
	_check(AbilityText.effect(patch).contains("another ally, you get 50%"), "D23 half shield for the caster")

	var white_out: AbilityData = load("res://data/albedo.tres").abilities[3]
	_check(AbilityText.effect(white_out).contains("can't see out of it and take"), "D24 White Out")

	var wick: AbilityData = load("res://data/zerus.tres").abilities[0].form_variant
	_check(AbilityText.effect(wick).contains("15% faster toward the tethered enemy"), "D33 Wick")

	var key := InputEventKey.new()
	key.physical_keycode = KEY_F11
	Keybinds.bind("center_camera", 0, key, false)
	var overlay := MatchLoading.new()
	add_child(overlay)
	_check(overlay.tip.text.begins_with("Hold F11 "), "D66 " + overlay.tip.text)
	for i in 3:
		overlay._process(4.0)
	_check(overlay.tip.text.begins_with("Hold F11 "), "D66 rotated tip")
	Keybinds.clear("center_camera", 1, false)
	Keybinds.clear("center_camera", 0, false)
	for i in 3:
		overlay._process(4.0)
	_check(overlay.tip.text.contains("Settings"), "D66 unbound camera")
	overlay.free()

	var feed := KillFeed.new()
	add_child(feed)
	var victim := Unit.new()
	victim.is_champion = true
	victim.unit_name = "Kite"
	var camp := Monster.new()
	for title in ["Scrap Mites", "Overclock Sentinel", "Drift Jellies"]:
		camp.unit_name = title
		feed._on_unit_died(victim, camp)
		var line: String = feed._lines.back().label.text
		_check(line == KillFeed.short_name(title) + " Killed Kite", "D74 " + line)
	var minion := Unit.new()
	minion.unit_name = "Minion"
	feed._on_unit_died(victim, minion)
	_check(feed._lines.back().label.text == "A Minion Killed Kite", "D74 minion article")
	minion.free()
	camp.free()
	victim.free()
	feed.free()

	print("Text regression failures: ", failures)
	get_tree().quit(1 if failures else 0)
