extends SkinKit
## Chain Reaction (Flagship): one satellite, then a cloud of bright scrap, then
## a ruined ring city, and always the same loose bolt.

const SPARKS := ["C86A1E", "FFC24A", "FFF3D0"]


func _init() -> void:
	glow = "FFC860"
	forms = 3
	colors = {
		"passive": ["FFC24A", "BFE9F4"],
		"Q": ["FFB43C", "FFF0C8"],
		"W": ["E8A04A", "BFE9F4"],
		"E": ["7FDCF0", "FFE2A0"],
		"R": ["FFB43C", "FFF6DC"],
	}
	moments = ["orbit", "launch", "scatter"]
	stuff = ["metal", "scrap"]
	kill = "kessler_chain_reaction"
	body_fx_forms = [
		{"fx": [_palm(["0C7FA8", "7FE3FF", "F0FFFF"], 0.8, 5)]},
		{"fx": [
			_palm(SPARKS, 1.0, 8),
			{"kind": "mote", "on": "_ring", "n": 14, "ring": 0.52, "size": Vector3(0.022, 0.4, 0.12), "up": -0.5, "col": SPARKS,
				"power": [0.7, 0.2, 0.4, 0.8, 1.0], "set": {"life": 0.7, "streak": 0.8}},
		]},
		{"fx": [
			_palm(SPARKS, 1.2, 10),
			{"kind": "mote", "on": "_ring", "n": 20, "ring": 0.6, "size": Vector3(0.024, 0.55, 0.14), "up": -0.6, "col": SPARKS,
				"power": [0.8, 0.2, 0.4, 0.8, 1.0], "set": {"life": 1.0, "streak": 0.8}},
		]},
	]


## The light in her magnetic glove.
func _palm(col: Array, extra: float, n: int) -> Dictionary:
	return {"kind": "orb", "on": "hand_r", "at": Vector3(0, -0.12, 0), "size": Vector3(0.07 + 0.002 * n, 0, 0), "extra": extra, "col": col, "power": [0.6, 0.0, 0.5, 0.5, 0.6]}
