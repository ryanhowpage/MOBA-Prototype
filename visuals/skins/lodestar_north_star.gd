extends SkinKit
## North Star (Flagship): a street lamp keeper, a lantern saint with candles
## for a crown, and a star child with eight long rays.

const CANDLE := ["C07A16", "FFC868", "FFF6DC"]
const STAR := ["B08A3C", "FFEFC2", "FFFFFA"]
const WICKS := ["_wicks[0]", "_wicks[1]", "_wicks[2]", "_wicks[3]", "_wicks[4]", "_wicks[5]", "_wicks[6]", "_wicks[7]"]


func _init() -> void:
	glow = "FFE0A0"
	forms = 3
	tones = ["FFD27A", "FFF3D6"]
	colors = {
		"passive": ["FFE3A0", "FFFFFF"],
		"Q": ["FFDC8C", "FFFFFF"],
		"W": ["FFC868", "FFF3D6"],
		"E": ["FFE9BC", "FFC868"],
		"R": ["FFD27A", "FFFFFF"],
	}
	moments = ["halo", "launch", "ascend"]
	stuff = ["light", "star"]
	kill = "north_star"
	body_fx_forms = [
		{"fx": [_star(1.2), _sparks(7, 0.3)]},
		{"fx": [
			_star(1.3), _sparks(9, 0.4),
			{"kind": "flame", "each": WICKS, "scaled": true, "at": Vector3(0, -0.012, 0), "n": 2, "ring": 0.004, "size": Vector3(0.036, 0.085, 1), "up": 1.0, "col": CANDLE, "power": [0.9, 0.0, 0.1, 0.3, 0.3]},
		]},
		{"fx": [
			_star(1.6), _sparks(8, 0.4),
			{"kind": "mote", "on": "_rays", "scaled": true, "n": 14, "ring": 0.2, "size": Vector3(0.036, 0.6, 0.5), "up": -0.3, "col": STAR, "power": [0.8, 0.1, 0.3, 0.4, 0.8], "keys": {"R": 1.4}, "set": {"life": 1.8}},
		]},
	]


## The light in her lantern, and in the third form behind her face.
func _star(extra: float) -> Dictionary:
	return {"kind": "orb", "on": "_star", "scaled": true, "size": Vector3(0.12, 0, 0), "extra": extra, "col": STAR, "power": [0.8, 0.0, 0.3, 0.3, 0.6]}


func _sparks(n: int, scatter: float) -> Dictionary:
	return {"kind": "mote", "on": "_star", "n": n, "size": Vector3(0.032, 0.35, scatter), "up": -0.4, "col": CANDLE, "power": [0.6, 0.0, 0.2, 0.3, 0.9], "set": {"life": 1.3}}
