extends SkinKit
## Sky Whale (Flagship): paper kites, then silk birds, then the whale itself.

## Kite's boot jets never draw: the birds and the whale carry her.
const HIDE := ["_streaks[0]", "_streaks[1]"]
const PAPER := ["FFB53A", "FFE7A8", "FFFFFF"]
const SILK := ["E07AB4", "FFD0E4", "FFFFFF"]
const LIGHT := ["5C9CFF", "BFE4FF", "FFFFFF"]


func _init() -> void:
	glow = "BFEAFF"
	forms = 3
	body_fx_forms = [
		{"hide": HIDE, "fx": []},
		{"hide": HIDE, "fx": [
			{"kind": "mote", "each": ["_wing_l", "_wing_r"], "at": Vector3(0, -0.25, -0.1), "n": 4, "ring": 0.16, "size": Vector3(0.03, 0.5, 0.2), "up": -0.35, "col": SILK,
				"power": [0.5, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.4}},
		]},
		{"hide": HIDE, "fx": [
			{"kind": "mote", "on": "_whale", "n": 14, "ring": 0.3, "size": Vector3(0.036, 0.6, 0.4), "up": -0.2, "dir": Vector3(0, 0, -1), "col": LIGHT,
				"power": [0.8, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.6}},
		]},
	]
