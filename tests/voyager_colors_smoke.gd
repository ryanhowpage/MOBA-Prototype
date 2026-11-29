extends Node
## Headless test: every Voyager's identity (ChampionData.color_tint plus
## color_mark) can be told apart from every other one by eye, not just by
## value. Run from the project folder:
##   godot --headless --path . res://tests/voyager_colors_smoke.tscn
## Two Voyagers with the same mark need clearly different colors (perceptual
## hue at least MIN_HUE_DEG apart while both are colorful, or a big lightness
## gap); the card color must also sit near the Voyager's spell colors in
## visuals/fx_catalog.gd, so cards and effects agree. Prints PASS/FAIL lines;
## exits 1 on any failure.

const MIN_HUE_DEG := 18.0
const MIN_LIGHT_GAP := 0.14
const MAX_FX_HUE_GAP := 40.0

var _failures := 0


func _ready() -> void:
	var all: Array = ChampionSelect.find_champions()
	_check(all.size() >= 2, "found %d Voyagers" % all.size())
	for i in all.size():
		var a: ChampionData = all[i]
		_check(a.color_mark in VoyagerSwatch.MARKS, "%s has a known mark (%s)" % [a.display_name, a.color_mark])
		for j in range(i + 1, all.size()):
			var b: ChampionData = all[j]
			if a.color_mark != b.color_mark:
				continue
			_check(_apart(a.color_tint, b.color_tint), "%s and %s (both %s) look different: hue %.0f deg apart, lightness %.2f apart" % [
				a.display_name, b.display_name, a.color_mark, _hue_gap(a.color_tint, b.color_tint), absf(a.color_tint.ok_hsl_l - b.color_tint.ok_hsl_l)])
		var id := a.resource_path.get_file().get_basename()
		var fx := FxCatalog.recipe(id + ":Q")
		if a.color_tint.ok_hsl_s > 0.35 and fx.color.ok_hsl_s > 0.35:
			_check(_hue_gap(a.color_tint, fx.color) <= MAX_FX_HUE_GAP, "%s's card color matches its spell colors (%.0f deg apart)" % [a.display_name, _hue_gap(a.color_tint, fx.color)])
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _hue_gap(a: Color, b: Color) -> float:
	var d := absf(a.ok_hsl_h - b.ok_hsl_h) * 360.0
	return minf(d, 360.0 - d)


func _apart(a: Color, b: Color) -> bool:
	if absf(a.ok_hsl_l - b.ok_hsl_l) >= MIN_LIGHT_GAP:
		return true
	if a.ok_hsl_s < 0.25 or b.ok_hsl_s < 0.25:
		return absf(a.ok_hsl_s - b.ok_hsl_s) >= 0.25
	return _hue_gap(a, b) >= MIN_HUE_DEG


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
