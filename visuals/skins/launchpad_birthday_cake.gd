extends SkinKit
## Birthday Cake (Dock).

const CANDLE := ["FF9A3C", "FFD27A", "FFFBE8"]


func _init() -> void:
	glow = "FFE2A0"
	tones = ["FFE0A0", "FFF6E0"]
	body_fx = {
		"hide": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]", "_jet"],
		"fx": [
			{"kind": "jet", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN, "size": Vector3(0.42, 0.8, 1), "grow": 0.35, "of": "*", "col": CANDLE},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(1.0, 1.5, 1), "grow": 0.3, "of": "*", "col": CANDLE},
			{"kind": "flame", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 9, "ring": 0.34, "size": Vector3(0.3, 0.55, 1), "up": 0.5, "grow": 0.3, "col": CANDLE, "power": [0.0], "keys": {"Q": 2.0}},
			# Candle light, and a thread of smoke off the wick.
			{"kind": "mote", "on": "_deck", "at": Vector3(-0.58, 1.2, -0.48), "n": 5, "ring": 0.03, "size": Vector3(0.024, 0.35, 0.1), "up": 0.7, "col": CANDLE, "power": [0.7, 0.1, 0.2, 0.3, 0.8], "set": {"life": 1.4}},
		],
	}
