extends Node
## Headless test: ability tooltips list each scaling ratio once. The damage
## text already carries the ratios ("70 (+40% NRG +6% bonus health)"), so a
## kind's own sentence must not add a second group after it (Goobler's
## Docking Burn and Lagrange's Co-Orbit did).
## Run from the project folder:
##   godot --headless --path . res://tests/ability_text_ratio_smoke.tscn
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL  " + what)
		_failures += 1


## True when two ratio groups side by side name the same stat. A kit's own text
## may list different ones ("(+50% bonus KIN) (+35% NRG)").
func _repeats(text: String) -> bool:
	var groups := RegEx.create_from_string("\\(\\+[\\d.% /\\[\\]]*(?:of your )?([^)]*)\\)")
	var last: RegExMatch = null
	for m in groups.search_all(text):
		if last != null and m.get_start() == last.get_end() + 1 and m.get_string(1) == last.get_string(1):
			return true
		last = m
	return false


func _run() -> void:
	var checked := 0
	for d in ChampionSelect.find_champions():
		for a in d.abilities:
			var forms: Array = [a]
			if a.alternate_form() != null:
				forms.append(a.alternate_form())
			for f in forms:
				var text := AbilityText.effect(f, 1)
				# Two ratio groups back to back ("(+6% bonus health) (+6% of your
				# bonus health)") mean a kind's sentence repeats the damage text's.
				_check(not (_repeats(text) if f.is_kit() else text.contains(") (+")), "%s %s %s: a ratio is listed twice: %s" % [d.display_name, f.key, f.display_name, text])
				checked += 1
	print("PASS  checked %d abilities for repeated ratios" % checked)
	for name in [["Goobler", "pet_heel"], ["Lagrange", "co_orbit"]]:
		for d in ChampionSelect.find_champions():
			if d.display_name != name[0]:
				continue
			for a in d.abilities:
				if a.kind == name[1]:
					var text := AbilityText.effect(a, 1)
					var ok := text.count("bonus health") == 1
					print(("PASS  " if ok else "FAIL  ") + "%s %s %s names its bonus health ratio once: %s" % [d.display_name, a.key, a.display_name, text])
					if not ok:
						_failures += 1
