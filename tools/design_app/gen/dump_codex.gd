extends SceneTree
## Run inside the checkout being documented, including for the LIVE snapshot.

var tooltip: GDScript
var builds: Resource
const BASE_STATS := ["max_hp", "hp_per_level", "hp_regen", "max_mana", "mana_per_level", "mana_regen",
	"mana_regen_per_level", "attack_damage", "ad_per_level", "attack_speed", "attack_range", "armor",
	"armor_per_level", "energy_resist", "energy_resist_per_level", "move_speed", "move_speed_per_level"]
## Raw item stats, for the Build Creator's totals.
const ITEM_STATS := ["attack_damage", "attack_speed_pct", "armor_pen", "flat_armor_pen", "lifesteal",
	"crit_chance", "crit_damage", "ability_power", "energy_pen", "flat_energy_pen", "spell_crit_chance",
	"spell_crit_damage", "spell_drain", "max_hp", "max_hp_pct", "armor", "energy_resist", "tenacity",
	"hp_regen", "heal_shield_power", "mana_regen", "max_mana", "ability_haste", "move_speed"]
## Class tags in the pages' order. Consumables show under every class, as in the shop.
const CLASSES := ["Tank", "Engage", "Warden", "Fighter", "Assassin", "Marksman", "Mage", "Enchanter"]
var browser: GDScript


func _initialize() -> void:
	_dump.call_deferred()


func _dump() -> void:
	var args := OS.get_cmdline_user_args()
	var sha := []
	if args.size() != 1 or OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--short=7", "HEAD"], sha) != 0:
		push_error("Expected an output path and a Git checkout.")
		quit(1)
		return
	browser = load("res://ui/champion_browser.gd")
	tooltip = load("res://abilities/ability_text.gd")
	builds = load("res://data/items/champion_builds.tres")
	var champion_type = load("res://data/champion_data.gd")
	var item_type = load("res://items/item_data.gd")
	var dump := {"commit": str(sha[0]).strip_edges(), "voyagers": {}, "items": {}}
	for folder in ["res://data", "res://data/items"]:
		for filename in DirAccess.get_files_at(folder):
			if filename.get_extension() != "tres":
				continue
			var resource = load(folder.path_join(filename))
			if resource == null:
				push_error("Could not load " + filename)
				quit(1)
				return
			if is_instance_of(resource, champion_type):
				dump.voyagers[filename.get_basename()] = _voyager(resource, filename.get_basename())
			elif is_instance_of(resource, item_type):
				dump.items[resource.id] = _item(resource)
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null or dump.voyagers.is_empty() or dump.items.is_empty():
		push_error("Could not export the codex to " + args[0])
		quit(1)
		return
	file.store_string(JSON.stringify(dump))
	quit(0 if file.get_error() == OK else 1)


func _growth(base: float, growth: float, unit := "") -> String:
	var value: String = tooltip._n(base) + unit
	return value if growth == 0 else value + " (+%s/lvl)" % tooltip._n(growth)


func _ability(a) -> Dictionary:
	return {"key": a.key, "name": a.display_name, "text": tooltip.effect(a),
		"cd": tooltip._ranked(a, "cooldown", "cooldown_per_rank", 0),
		"mana": tooltip._ranked(a, "mana_cost", "mana_cost_per_rank", 0),
		"dtype": a.damage_type_name() if a.deals_damage() else ""}


func _voyager(c, id: String) -> Dictionary:
	var stats := [
		["Health", _growth(c.max_hp, c.hp_per_level)], ["Health regen", tooltip._n(c.hp_regen) + "/s"],
		["Mana", _growth(c.max_mana, c.mana_per_level)], ["Mana regen", _growth(c.mana_regen, c.mana_regen_per_level, "/s")],
		["Kinetic (KIN)", _growth(c.attack_damage, c.ad_per_level)], ["Attack speed", tooltip._n(c.attack_speed)],
		["Attack range", "%s (%s m)" % [c.attack_style(), tooltip._n(c.attack_range)]],
		["Kinetic Resist", _growth(c.armor, c.armor_per_level)], ["Energy Resist", _growth(c.energy_resist, c.energy_resist_per_level)],
		["Move speed", _growth(c.move_speed, c.move_speed_per_level)], ["Sight", tooltip._n(c.sight_radius) + " m"]]
	var abilities := []
	for a in c.abilities:
		var row := _ability(a)
		if a.alternate_form() != null:
			row.alt = _ability(a.alternate_form())
		abilities.append(row)
	var talents := []
	var tiers = c.talents if not c.talents.is_empty() else load("res://data/leveling.tres").default_talents
	for tier in tiers:
		var options := []
		for option in tier.options:
			options.append([option.display_name, option.description])
		talents.append({"lvl": tier.level, "opts": options})
	var passive = c.passive
	var base := {}
	for key in BASE_STATS:
		base[key] = float(c.get(key))
	return {"b": base, "bl": _builds(id), "id": id, "n": c.display_name, "cls": c.champion_class, "fac": c.faction,
		"title": c.title, "desc": c.description, "lore": c.lore, "back": c.backstory,
		"role": c.story_role, "col": "#" + c.color_tint.to_html(false),
		"prof": browser.damage_profile(c),
		"st": stats, "ab": abilities, "tal": talents,
		"pas": {"name": passive.display_name, "text": passive.description, "cd": passive.cooldown,
			"dmg": tooltip.passive_damage_line(passive)} if passive != null else null}


## Recommended paths in the codex card shape: [slot, item id, item name, reason].
func _builds(id: String) -> Array:
	var out := []
	for path in builds.builds.get(id, []):
		var rows := []
		var start: Array = path.get("start", [])
		if not start.is_empty():
			for pick in (start if start[0] is Array else [start]):
				rows.append(_pick("Start", pick))
		if path.has("boots"):
			rows.append(_pick("Boots", path.boots))
		for pick in path.get("core", []):
			rows.append(_pick("Core", pick))
		for pick in path.get("flex", []):
			rows.append(_pick("Flex", pick))
		var row := {"name": path.get("name", ""), "tag": path.get("tag", ""), "items": rows}
		if path.has("relic"):
			var relic = load("res://data/relics/%s.tres" % path.relic[0])
			row.relic = [relic.display_name if relic != null else path.relic[0], path.relic[1]]
		out.append(row)
	return out


func _pick(slot: String, pick: Array) -> Array:
	var item = load("res://data/items/%s.tres" % pick[0])
	return [slot, pick[0], item.display_name if item != null else pick[0], pick[1] if pick.size() > 1 else ""]


func _item(i) -> Dictionary:
	var paragraphs: PackedStringArray = i.description.split("\n\n", false)
	var flavor := ""
	if paragraphs.size() > 1:
		flavor = paragraphs[0]
		paragraphs.remove_at(0)
	var stats := []
	for field in i.stat_text().split(", ", false):
		stats.append([field.get_slice(" ", 0), field.substr(field.find(" ") + 1)])
	var raw := {}
	for key in ITEM_STATS:
		if i.get(key):
			raw[key] = i.get(key)
	var classes := CLASSES.filter(func(cls): return i.tier == "consumable" or i.shop_classes.has(cls))
	return {"id": i.id, "n": i.display_name, "cost": i.cost, "st": stats, "s": raw, "cls": classes, "body": paragraphs,
		"fl": flavor, "buy": i.purchasable, "u": i.unique, "ug": i.unique_group,
		"ward": i.ward_slot, "stack": i.max_stack, "up": i.upgrades_to,
		"category": _category(i), "t": i.tier, "r": i.recipe, "eff": i.effect, "idn": i.identity,
		"act": {"cd": i.active.cooldown, "kind": i.active.kind} if i.active != null else null}


func _category(i) -> String:
	if i.tier != "completed":
		return i.tier
	if i.unique_group == "starless" or i.effect == "starless":
		return "nebula"
	if i.unique_group == "boots":
		return "boots"
	if i.heal_shield_power > 0:
		return "support"
	if i.ability_power > 0:
		return "energy"
	if i.attack_damage > 0:
		return "fighter" if i.max_hp > 0 else "kinetic"
	if i.attack_speed_pct > 0 or i.crit_chance > 0:
		return "kinetic"
	return "defense" if i.max_hp > 0 or i.armor + i.energy_resist > 0 else "support"
