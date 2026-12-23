extends Node
## Smoke test for the Voyager mana budget (the mana rebalance):
##   godot --headless --path . res://tests/mana_budget_smoke.tscn
## For every Voyager in data/: a full Q+W+E+R costs at most 55% of the
## level 6 pool, regen grows with level, and a level-up raises the live
## champion's mana regen by mana_regen_per_level.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const MAX_ROTATION_SHARE := 0.55
## Voyagers with no mana regen growth by Ryan's decision (Zerus, 2 Dec 2026).
const REGEN_EXEMPT := ["zerus"]

var _failures := 0


func _ready() -> void:
	var dir := DirAccess.open("res://data")
	var names: Array = []
	for f in dir.get_files():
		var fn := f.trim_suffix(".remap")
		if fn.ends_with(".tres"):
			names.append(fn)
	var count := 0
	for fn in names:
		var d = load("res://data/" + fn)
		if not (d is ChampionData):
			continue
		count += 1
		if d.max_mana <= 0.0:
			continue  # pays with something else (Infall: health)
		var pool6: float = d.max_mana + d.mana_per_level * 5.0
		var rotation := 0.0
		for a in d.abilities:
			rotation += a.mana_cost
		var share := rotation / pool6
		_check(share <= MAX_ROTATION_SHARE, "%s: full rotation %d is %d%% of the level 6 pool %d" % [d.display_name, int(rotation), int(round(share * 100.0)), int(pool6)])
		# Shark Bar Voyagers have no mana to regenerate (resource_kind).
		if not REGEN_EXEMPT.has(fn.get_basename()) and d.resource_kind == "mana":
			_check(d.mana_regen_per_level > 0.0, "%s: mana regen grows with level (+%.2f per level)" % [d.display_name, d.mana_regen_per_level])
	_check(count >= 24, "checked every Voyager (%d)" % count)
	# Live stat recompute: a level 11 Monolith regenerates base + 10 levels' worth.
	var mono = load("res://data/monolith.tres")
	var c := Champion.new()
	c.data = mono
	c.level = 11
	add_child(c)
	c.recalculate_stats()
	var want: float = mono.mana_regen + mono.mana_regen_per_level * 10.0
	_check(absf(c.mana_regen - want) < 0.01, "level 11 Monolith regenerates %.2f mana/s (want %.2f)" % [c.mana_regen, want])
	c.queue_free()
	print("mana_budget_smoke: %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
