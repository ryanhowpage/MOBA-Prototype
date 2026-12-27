extends Node
## Run the lane fixtures (lore_bonds_a, _b and _c_smoke.gd) once for each shipped
## lore bond.
const Held := preload("res://tests/held.gd")
const LANES := {
	"a": ["The Star Command", "The Scions of Time", "The Solar Tribe", "Halcyon"],
	"b": ["Castellan", "Kestrel", "Ouros", "Nivalis"],
	"c": ["The Lattice", "Corsa", "Aylum", "Vael"]
}


var observed := {}


func record(kind: String, _unit, _pos, info: Dictionary) -> void:
	if kind == "bond":
		observed[info.bond] = info.template


func wrong_team_rejected(s: SynergyData) -> bool:
	Game.reset()
	Game.presentation = false
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	var pair := [s.champion_a, s.champion_b] if s.trigger != "squad" else [
			load("res://data/astronaut.tres"), load("res://data/capcom.tres"), load("res://data/rover.tres")]
	var first: Champion
	for i in pair.size():
		var c := Champion.new()
		var team := 1 if s.trigger != "rival" and i == pair.size() - 1 else 0
		c.apply_data(pair[i], team)
		world.add_child(c)
		if i == 0:
			first = c
	var syn := Synergies.new()
	world.add_child(syn)
	var rejected := syn.find_bond(first, s.bond_id).is_empty()
	world.free()
	Game.reset()
	return rejected


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.fx.connect(record)
	var fixtures := {}
	var failures := []
	for kind in ["crew", "echo"]:
		var label := "Crossfire" if kind == "crew" else "Ult Echo"
		var tip := BondBar.tooltip_for(["Test", kind, true, 0, "Description", "Partner", {}])
		if not tip.get_slice("\n", 1).begins_with(label + " "):
			failures.append("Incorrect tooltip label for " + kind)
	var seen := {}
	for lane in LANES:
		var path := "res://tests/lore_bonds_%s_smoke.gd" % lane
		if not ResourceLoader.exists(path):
			failures.append("Missing fixture: " + path)
			continue
		var node = load(path).new()
		add_child(node)
		fixtures[lane] = node
	for s in Synergies.load_all():
		if s.bond_id == "":
			continue
		if seen.has(s.bond_id):
			failures.append("Duplicate bond: " + s.bond_id)
			continue
		seen[s.bond_id] = true
		var lane := ""
		for k in LANES:
			if s.faction in LANES[k]:
				lane = k
				break
		if not fixtures.has(lane) or not fixtures[lane].has_method("run_case"):
			failures.append("No runnable case for " + s.bond_id)
			continue
		if not wrong_team_rejected(s):
			failures.append(s.bond_id + " formed on wrong teams")
		observed.clear()
		if not await fixtures[lane].run_case(s.bond_id):
			failures.append(s.bond_id)
		if observed.get(s.bond_id) != s.trigger:
			failures.append(s.bond_id + " missing matching feedback")
	for lane in fixtures:
		for id in fixtures[lane].IDS:
			if not seen.has(id) and not Held.bond_out(id):
				failures.append("Missing bond: " + id)
	var files := 0
	for f in DirAccess.get_files_at("res://data/synergies"):
		if f.ends_with(".tres"):
			files += 1
	if seen.size() != files:
		failures.append("Expected %d unique bonds (one per data/synergies file), loaded %d" % [files, seen.size()])
	for failure in failures:
		printerr("FAIL ", failure)
	print("Lore bond sweep: %d bonds, %d failures" % [seen.size(), failures.size()])
	get_tree().quit(int(not failures.is_empty()))
