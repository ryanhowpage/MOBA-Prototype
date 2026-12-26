extends SkinKit
## Four Seasons (Flagship): spring blossom, high summer fruit, autumn gold
## under the first frost.
## Ability effects: visuals/fx_kits/skins/bloom_four_seasons.gd.

const POLLEN := ["C060B0", "FFC4F0", "FFFFFF"]
const SUMMER := ["A89018", "FFEC7A", "FFFFE8"]
const FROST := ["C8862A", "FFD890", "FFFFFF"]


func _init() -> void:
	glow = "FFC890"
	forms = 3
	colors = {
		"passive": ["FFE0A0", "FFFFFF"],
		"Q": ["FFC8F0", "FFF0C0"],
		"W": ["F4E48A", "FFFFE8"],
		"E": ["FFCF7A", "FFF4D8"],
		"R": ["FFC870", "FFFFFF"],
	}
	moments = ["helix", "bloom", "scatter"]
	stuff = ["life", "leaf"]
	kill = "year_branch"
	body_fx_forms = [_air(POLLEN, 9, -0.3), _air(SUMMER, 13, -0.4), _air(FROST, 16, 0.5)]


## What hangs in the air round the hat: blossom dust and pollen drift up, the
## last form's gold comes down.
func _air(col: Array, count: int, up: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "_dome", "at": Vector3(0, 0.1, 0), "n": count, "ring": 0.16, "size": Vector3(0.055, 0.55, 0.55), "up": up, "col": col, "power": [0.7, 0.0, 0.1, 0.2, 0.8], "set": {"life": 2.6}},
	]}
