extends Node
## Reactor pages (core/reactor_page.gd, data/reactor_page.tres): the data
## loads, every Recommended page is legal, the page rules hold, and plain
## stats add up. Effects are checked in their own tests.

var failures := 0


class FakeVoyager extends Node:
	var reactor_page := {}
	var data = null
	var favors_energy := true
	func adaptive_is_energy(_b: Dictionary) -> bool:
		return favors_energy


func _ready() -> void:
	run()
	print("reactor_page_smoke: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func run() -> void:
	var r := ReactorPage.rules()
	check(r.options.size() > 0, "data/reactor_page.tres loads (%d options)" % r.options.size())
	var ids := {}
	for o in r.options:
		check(o.id != "" and not ids.has(o.id), "option id %s is set and unique" % o.id)
		ids[o.id] = true
		check(o.display_name != "" and o.description != "", "%s has a name and text" % o.id)
	# Shape: 3 trees x rows [4,1,4,1]; 8 groups x 3 Modules = 24.
	for t in ReactorPageRules.TREES:
		for row in r.row_caps.size():
			var nodes := r.row_nodes(t, row)
			check(nodes.size() >= 2, "%s row %d has a choice (%d nodes)" % [t, row, nodes.size()])
			for o in nodes:
				check(o.max_points == r.row_caps[row], "%s takes up to %d points" % [o.id, r.row_caps[row]])
	var groups := r.groups()
	check(groups.size() == 8, "8 Module groups (%d)" % groups.size())
	var modules := 0
	for g in groups:
		check(r.modules_in(g).size() == 3, "%s has 3 Modules" % g)
		modules += r.modules_in(g).size()
	check(modules == 24, "24 Modules in all")
	# Recommended pages: one per class, legal, full.
	for cls in ["Assassin", "Fighter", "Mage", "Marksman", "Tank", "Engage", "Warden", "Enchanter"]:
		var p := ReactorPage.recommended(cls)
		check(ReactorPage.problem(p) == "", "%s Recommended page is legal (%s)" % [cls, ReactorPage.problem(p)])
		check(ReactorPage.spent(p) == r.base_points, "%s Recommended page spends all %d points" % [cls, r.base_points])
		check(p.module != "", "%s Recommended page has a Module" % cls)
	# Rules.
	var p := ReactorPage.empty_page()
	p.nodes = {"power_coil": 5}
	check(ReactorPage.problem(p) != "", "a node can't go past its max points")
	p.nodes = {"power_coil": 2, "fire_control": 3}
	check(ReactorPage.problem(p) != "", "a 4-point row can't hold 5")
	p.nodes = {"power_coil": 2, "fire_control": 2}
	check(ReactorPage.problem(p) == "", "a 4-point row may be split 2 and 2")
	p.nodes = {"power_coil": 3, "brawler": 1}
	check(ReactorPage.problem(p) != "", "row 2 stays shut until row 1 is full")
	p.nodes = {"power_coil": 4, "brawler": 1, "tracer": 1}
	check(ReactorPage.problem(p) != "", "a pick row takes one node")
	p.nodes = {"power_coil": 4, "brawler": 1, "finisher": 4}
	p.module = "afterburner"
	check(ReactorPage.problem(p) != "", "a Module needs a full tree (10 points)")
	p.nodes["hot_barrel"] = 1
	check(ReactorPage.problem(p) == "", "a full tree opens the Module")
	p.module = "plating"
	check(ReactorPage.problem(p) != "", "a node can't sit in the Module slot")
	p.module = "afterburner"
	p.nodes.merge({"plating": 4, "tenacity_brace": 1, "reinforced_frame": 4, "second_wind": 1, "tempo_chip": 1})
	check(ReactorPage.spent(p) == 22 and ReactorPage.problem(p) != "", "22 points is over budget without a Strain")
	p.strain = "thin_hull"
	check(ReactorPage.problem(p) == "", "a Strain adds 2 points")
	p.strain = "afterburner"
	check(ReactorPage.problem(p) != "", "a Module can't be a Strain")
	check(ReactorPage.problem({"nodes": {"nope": 1}}) != "", "unknown ids are refused")
	# Mana-only picks.
	var shark: ChampionData = load("res://data/sharkbite.tres")
	if shark != null and shark.resource_kind != "mana":
		var mp := ReactorPage.recommended("Mage")
		mp.module = "mana_furnace"
		check(ReactorPage.problem(mp) == "" and ReactorPage.problem(mp, shark) != "", "Mana Furnace is refused for a Voyager without mana")
		check(ReactorPage.legal_or_recommended(mp, shark).module == ReactorPage.recommended(shark.champion_class).module, "an illegal page falls back to Recommended")
	# Stats.
	var v := FakeVoyager.new()
	v.reactor_page = ReactorPage.normalized({"nodes": {"power_coil": 4, "brawler": 1, "finisher": 4, "hot_barrel": 1, "plating": 4, "tenacity_brace": 1, "reinforced_frame": 2}, "module": "afterburner", "strain": "thin_hull"})
	var b := ReactorPage.stat_bonuses(v, {})
	check(is_equal_approx(float(b.get("ability_power", 0.0)), 8.0), "4 Power Coil points give 8 NRG to an NRG build (%s)" % b.get("ability_power"))
	check(is_equal_approx(float(b.get("max_hp", 0.0)), 80.0), "4 Plating points give 80 health")
	check(is_equal_approx(float(b.get("tenacity", 0.0)), 0.12), "Tenacity Brace gives 12% tenacity")
	check(is_equal_approx(float(b.get("max_hp_pct", 0.0)), 0.02 - 0.05), "Reinforced Frame and Thin Hull stack on max health percent")
	v.favors_energy = false
	b = ReactorPage.stat_bonuses(v, {})
	check(is_equal_approx(float(b.get("attack_damage", 0.0)), 8.0 * RelicData.ADAPTIVE_KIN) and not b.has("ability_power"), "a KIN build gets 60% as KIN")
	check(ReactorPage.points(v, "plating") == 4 and ReactorPage.has(v, "afterburner") and not ReactorPage.has(v, "overload"), "points and has read the page")
	check(is_equal_approx(ReactorPage.value(v, "finisher", "bonus_pct"), 0.06), "value multiplies tree numbers by points")
	check(ReactorPage.summary(v.reactor_page).begins_with("Afterburner"), "summary names the Module: %s" % ReactorPage.summary(v.reactor_page))
	v.free()
