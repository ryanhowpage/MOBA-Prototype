extends Node
## Headless test: in-match ability tooltips name the damage type and show
## a "Right now" readout for every kind that damages enemies, and never for
## kinds that don't (Goobler's Docking Burn is a shield).
## Run from the project folder:
##   godot --headless --path . res://tests/ability_text_damage_smoke.tscn
## Exits 1 on any failure.

## A stand-in caster: just the fields AbilityText.describe and
## AbilityRunner.scaled_damage read.
class FakeCaster:
	var ability_haste := 0.0
	var abilities := {}
	var attack_damage := 60.0
	var ability_power := 40.0
	var max_hp := 1000.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var caster := FakeCaster.new()
	var by_name := {}
	for d in ChampionSelect.find_champions():
		by_name[d.display_name] = d
		for a in d.abilities:
			var forms: Array = [a]
			if a.alternate_form() != null:
				forms.append(a.alternate_form())
			for f in forms:
				# The tooltip and the kit stats agree on what deals damage.
				if f.deals_damage():
					_check(AbilityText._deals_damage(f), "%s %s %s (%s): the tooltip treats it as damage" % [d.display_name, f.key, f.display_name, f.kind])
				var text := AbilityText.describe(f, caster, 1)
				if not f.deals_damage():
					_check(not text.contains("Right now"), "%s %s %s (%s): no damage readout on a non-damaging ability" % [d.display_name, f.key, f.display_name, f.kind])
	print("\n== Spot checks from the bug report")
	for pair in [["Summit", "R"], ["Parsec", "R"], ["Perihelion", ""], ["Cadence", ""], ["Orrery", ""], ["Lagrange", ""], ["Null", "Q"]]:
		var d = by_name.get(pair[0])
		_check(d != null, "%s is on the roster" % pair[0])
		if d == null:
			continue
		for a in d.abilities:
			if pair[1] != "" and a.key != pair[1]:
				continue
			if not a.deals_damage():
				continue
			var text := AbilityText.describe(a, caster, 1)
			_check(text.contains("Right now:") and text.contains(a.damage_type_name() + " damage"), "%s %s %s: shows \"Right now\" with %s damage" % [d.display_name, a.key, a.display_name, a.damage_type_name()])
	var goob = by_name.get("Goobler")
	_check(goob != null, "Goobler is on the roster")
	if goob != null:
		for a in goob.abilities:
			if a.kind == "pet_heel":
				var text := AbilityText.describe(a, caster, 1)
				_check(not text.contains("damage"), "Goobler E %s (a shield) doesn't say damage: %s" % [a.display_name, text.replace("\n", " | ")])
