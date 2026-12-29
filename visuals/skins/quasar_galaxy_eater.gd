extends SkinKit
## Galaxy Eater (Flagship): a small hungry spark, then a ring of swallowed
## stars, then a whole galaxy with a dark mouth in the middle.

const GOLD := ["B8641A", "FFC24A", "FFF3D0"]
const ROSE := ["A83A78", "FF8FBF", "FFF0E0"]
const HIDE := ["_jets"]


func _init() -> void:
	glow = "FFC24A"
	forms = 3
	colors = {
		"passive": ["FFC24A", "FF8FBF"],
		"Q": ["FFC24A", "FF8FBF"],
		"W": ["FF7FB4", "FFE2A0"],
		"E": ["5FD8E8", "FFD98A"],
		"R": ["FFC24A", "FF7FB4"],
	}
	moments = ["vortex", "implode", "scatter"]
	stuff = ["light", "star"]
	kill = "quasar_galaxy_eater"
	body_fx_forms = [_hunger(GOLD, 5, 0.0, 0.16), _hunger(GOLD, 12, 0.7, 0.18), _hunger(ROSE, 22, 0.9, 0.20)]


## Bits of light that fall into the mouth, small flames in both hands and, when
## she lets go, the beam's own two jets.
func _hunger(col: Array, n: int, jets: float, hand: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "_core", "at": Vector3(0, 0, 0.05), "n": n, "size": Vector3(0.020 + 0.0004 * n, 0.5, 0.24 + 0.006 * n), "up": -0.7, "col": col,
			"power": [0.7, 0.1, 0.4, 0.7, 1.0], "set": {"life": 0.9, "streak": 0.5}},
		{"kind": "flame", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.08, 0), "n": 2, "ring": 0.02, "size": Vector3(hand * 0.8, hand * 1.4, 1), "up": 1.0, "col": col,
			"power": [0.6, 0.0, 0.5, 0.4, 0.6]},
	]
	if jets > 0.0:
		for up in [1.0, -1.0]:
			fx.append({"kind": "jet", "on": "_jets", "at": Vector3(0, 0.05 * up, 0), "dir": Vector3(0, up, 0), "size": Vector3(0.12, 0.45 if up > 0.0 else 0.30, 1), "of": "*", "grow": 0.3, "col": col,
				"power": [0.0, 0.0, 0.2, 0.9, 0.5]})
	return {"hide": HIDE, "fx": fx}
