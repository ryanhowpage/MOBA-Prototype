extends Node
## Headless test for the resist stat names. Run from the project folder:
##   godot --headless --path . res://tests/resist_names_smoke.tscn
## Players see "Kinetic Resist" (short K.Res) and "Energy Resist" (E.Res),
## never "armor", "magic resist" or a lowercase "energy resist", and "kinetic
## pen" instead of "armor pen". Code keeps `armor` and `energy_resist`.
## 1. Item tooltips (stat_text) use the new names.
## 2. Every prose string in data/ (.tres and patch notes), README.md and the docs/ guides avoid
##    the old names. Item names (Hullplate Armor, Armored Thrusters), physical
##    "armor plate" flavor and the rename's own patch note are allowed.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const ALLOWED := ["Hullplate Armor", "Armored Thrusters", "Armored and Insulated", "Armored to Insulated", "armor plate", "late Armor to"]

## docs/ folders checked like README.md.
const DOC_DIRS := ["res://docs/guides", "res://docs/ops", "res://docs/design", "res://docs/art-audio"]

var _failures := 0


func _ready() -> void:
	_check_tooltips()
	_check_text()
	print("\nresist_names_smoke: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _check_tooltips() -> void:
	print("\n== Tooltips")
	var vest := Shop.get_item("cloth_vest")
	_check(vest.stat_text().contains("+20 Kinetic Resist"), "Flak Vest reads +20 Kinetic Resist (%s)" % vest.stat_text())
	var weave := Shop.get_item("faraday_weave")
	_check(weave.stat_text().contains("Energy Resist"), "Faraday Weave reads Energy Resist (%s)" % weave.stat_text())
	_check(Shop.get_item("tungsten_slug").stat_text().contains("kinetic pen"), "Tungsten Slug reads kinetic pen")
	for it in Shop.all_items():
		var s: String = it.stat_text()
		_check(_old_names(s).is_empty(), "%s tooltip has no old resist names" % it.display_name)


## The old names left in `s` once the allowed phrases are taken out.
func _old_names(s: String) -> Array:
	for a in ALLOWED:
		s = s.replace(a, "")
	var out: Array = []
	var re := RegEx.create_from_string("(?i)(?<![_a-z])armou?rs?(?![_a-z])|magic ?resist|(?<![_a-z])energy resist")
	for m in re.search_all(s):
		var w := m.get_string()
		if w == "Energy Resist":
			continue
		out.append(w)
	return out


func _check_text() -> void:
	print("\n== Data and docs")
	var files: Array = ["res://README.md", "res://data/patch_notes.json"]
	_collect("res://data", files)
	# The player-facing guides that used to live in README.md (lore, the
	# Unreal handoff and the archive quote code names, so they are left out).
	for d in DOC_DIRS:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".md"):
				files.append(d.path_join(f))
	var str_re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var bad := 0
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var chunks: Array = []
		if path.ends_with(".md"):
			chunks = [text]
		else:
			for m in str_re.search_all(text):
				var v := m.get_string(1)
				if v.contains(" "):
					chunks.append(v)
		for c in chunks:
			if c.contains("is now Kinetic Resist") or c.contains("is renamed Kinetic Resist") or c.contains("Armor pen is renamed"):
				continue
			var old := _old_names(c)
			if not old.is_empty():
				bad += 1
				_check(false, "%s still says %s: %s" % [path, str(old), c.left(120)])
	_check(bad == 0, "no old resist names in %d data and doc files" % files.size())


func _collect(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres") or f.ends_with(".json"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)
