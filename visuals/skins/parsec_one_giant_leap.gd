extends SkinKit
## One Giant Leap (Flagship): a track athlete, then boots of folded space, then
## a leaper of stars who leaves small galaxies for footprints.

const DUST := ["B8641A", "FFB45A", "FFF0D8"]
const FOLD := ["4A3AC8", "8FA0FF", "EAF2FF"]
const STARS := ["6A4AE0", "B9A8FF", "FFFFFF"]
const HIDE := ["_jets[0]", "_jets[1]"]


func _init() -> void:
	glow = "FFB45A"
	forms = 3
	colors = {
		"passive": ["FFB45A", "BFD0FF"],
		"Q": ["9FB0FF", "FFE2A0"],
		"W": ["B9A8FF", "FFFFFF"],
		"E": ["8FA0FF", "FFD98A"],
		"R": ["A895FF", "FFF0C8"],
	}
	moments = ["pulse", "launch", "ascend"]
	stuff = ["light", "star"]
	kill = "parsec_one_giant_leap"
	body_fx_forms = [_drive(DUST, 0.16, 0), _drive(FOLD, 0.20, 10), _drive(STARS, 0.24, 22)]


## The pack's two small jets, and what trails off his boots.
func _drive(col: Array, wide: float, n: int) -> Dictionary:
	var fx := []
	for side in [1.0, -1.0]:
		fx.append({"kind": "jet", "on": "_pack", "at": Vector3(0.085 * side, -0.215, -0.05), "dir": Vector3.DOWN, "size": Vector3(wide, wide * 1.3, 1), "col": col, "power": [0.5, 0.45, 0.2, 0.2, 0.4]})
	fx.append({"kind": "jet", "each": ["_jets[0]", "_jets[1]"], "at": Vector3(0, 0.45, 0.07), "dir": Vector3.DOWN, "size": Vector3(wide, 0.7, 1), "grow": 0.4, "of": "*", "col": col})
	if n > 0:
		fx.append({"kind": "mote", "each": ["_fold_l", "_fold_r"], "at": Vector3(0, -0.05, 0), "n": n, "ring": 0.12, "size": Vector3(0.026, 0.5, 0.14), "up": 0.4, "col": col,
			"power": [0.6, 0.6, 0.2, 0.3, 0.6], "set": {"life": 1.1}})
	return {"hide": HIDE, "fx": fx}
