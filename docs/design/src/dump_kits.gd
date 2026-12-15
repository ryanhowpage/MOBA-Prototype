extends Node
## Dumps every Voyager's kit, every item and every relic as JSON, with ability text written by AbilityText
## (the same text the in-game tooltips show). Used by build_kit_reference.py:
##   godot --headless --path . res://docs/design/src/dump_kits.tscn -- <out.json>


func _ready() -> void:
	var out_path := "user://kits.json"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	var rows := []
	var dir := DirAccess.open("res://data")
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		var res = load("res://data/" + f)
		if not (res is ChampionData):
			continue
		var c: ChampionData = res
		var row := {
			"id": f.get_basename(),
			"name": c.display_name,
			"title": c.title,
			"class": c.champion_class,
			"secondary": c.get("secondary_class") if c.get("secondary_class") != null else "",
			"faction": c.get("faction") if c.get("faction") != null else "",
			"description": c.description,
			"stats": {"HP": c.max_hp, "Mana": c.max_mana, "KIN": c.attack_damage, "Attack speed": c.attack_speed,
				"Range": c.attack_range, "K.Res": c.armor, "E.Res": c.energy_resist, "Move": c.move_speed},
			"abilities": [],
			"talents": [],
		}
		if c.passive != null:
			row["passive"] = {"name": c.passive.display_name, "text": AbilityText.passive_text(c.passive, null)}
		for a in c.abilities:
			row["abilities"].append({
				"key": a.key,
				"name": a.display_name,
				"text": AbilityText.effect(a, 0, false),
				"mana": AbilityText._ranked(a, "mana_cost", "mana_cost_per_rank", 0),
				"cooldown": AbilityText._ranked(a, "cooldown", "cooldown_per_rank", 0),
			})
		# Alternate forms (Zerus's Condensed Form) and broods (The Drone Druid)
		# are separate AbilityData the tooltip text does not fold in.
		for a in c.abilities:
			if a.form_variant != null:
				var v: AbilityData = a.form_variant
				row["abilities"].append({"key": v.key, "name": v.display_name, "variant": "Alternate form of " + a.display_name,
					"text": AbilityText.effect(v, 0, false), "mana": AbilityText._ranked(v, "mana_cost", "mana_cost_per_rank", 0),
					"cooldown": AbilityText._ranked(v, "cooldown", "cooldown_per_rank", 0)})
		for v in c.brood_variants:
			row["abilities"].append({"key": v.key, "name": v.display_name, "variant": "Brood ability",
				"text": AbilityText.effect(v, 0, false), "mana": AbilityText._ranked(v, "mana_cost", "mana_cost_per_rank", 0),
				"cooldown": AbilityText._ranked(v, "cooldown", "cooldown_per_rank", 0)})
		var talents = c.get("talents")
		if talents is Array:
			for t in talents:
				var names := []
				for o in t.options:
					names.append({"name": o.display_name, "text": o.description})
				row["talents"].append({"level": t.level, "options": names})
		rows.append(row)
	var items := []
	var names := {}
	var idir := DirAccess.open("res://data/items")
	var loaded := []
	for f in idir.get_files():
		if f.ends_with(".tres"):
			var it = load("res://data/items/" + f)
			if it is ItemData:
				loaded.append(it)
				names[it.id] = it.display_name
	for it in loaded:
		var parts := []
		for r in it.recipe:
			parts.append(names.get(r, r))
		items.append({"id": it.id, "name": it.display_name, "tier": it.tier, "cost": it.cost,
			"recipe": parts, "stats": it.stat_text(), "identity": it.identity, "description": it.description,
			"category": it.shop_category, "purchasable": it.purchasable, "unique_group": it.unique_group})
	var relics := []
	var rdir := DirAccess.open("res://data/relics")
	for f in rdir.get_files():
		if f.ends_with(".tres"):
			var r = load("res://data/relics/" + f)
			if r is RelicData:
				relics.append({"id": r.id, "name": r.display_name, "class": r.champion_class,
					"tiers": [r.text_at(1), r.text_at(2), r.text_at(3)]})
	var fh := FileAccess.open(out_path, FileAccess.WRITE)
	fh.store_string(JSON.stringify({"voyagers": rows, "items": items, "relics": relics}, "\t"))
	fh.close()
	print("dumped %d Voyagers, %d items, %d relics to %s" % [rows.size(), items.size(), relics.size(), out_path])
	get_tree().quit()
