extends SkinKit
## Center Of The World (Flagship). He digs deeper with the ultimate: a cart, a hot
## drill, the core.

const SMOKE := ["1C1A1C", "7A7066", "C8B8A000"]
const FIRE := ["D97E0C", "FFB03A", "FFEDB0"]
const ROCK := ["FF9E2C", "FFC45A", "FFF4C8"]


func _init() -> void:
	glow = "FFA632"
	forms = 3
	colors = {
		"Q": ["FFA632", "FFE6A0"],
		"W": ["F0A83C", "FFDFA0"],
		"E": ["FFB040", "FFEFC0"],
		"R": ["FFA22C", "FFF0B0"],
		"passive": ["F5AE46", "FFE8B4"],
	}
	moments = ["vortex", "sink", "freeze"]
	stuff = ["rock", "rock"]
	kill = "hot_crust"
	body_fx_forms = [_deep(0.7, 0.0), _deep(0.55, 0.6), _deep(0.4, 1.0)]


## Exhaust from the two pipes, flame in it on a spell, and with `heat` bright
## drops of rock off the drill and the wheel.
func _deep(smoke: float, heat: float) -> Dictionary:
	var fx := [
		{"kind": "gas", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0.01, 0.035), "n": 6, "size": Vector3(0.1, 0.8, 0.42), "up": 0.8, "col": SMOKE,
			"power": [smoke, 0.4, 0.2, 0.3, 0.8], "set": {"life": 1.5, "dense": 0.5}},
		{"kind": "flame", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0, 0.035), "n": 2, "ring": 0.015, "size": Vector3(0.12, 0.26, 1), "up": 0.6, "col": FIRE, "power": [0.3 * heat, 0.0, 0.3, 0.5, 0.9]},
	]
	if heat > 0.0:
		fx.append({"kind": "mote", "on": "_drill", "at": Vector3(0, 0.2, 0), "n": 6, "ring": 0.09, "size": Vector3(0.04, 0.4, 0.25), "up": -0.6, "col": ROCK, "power": [0.5 * heat, 0.0, 0.4, 0.8, 0.9], "set": {"life": 0.9}})
		fx.append({"kind": "gas", "on": "torso", "at": Vector3(0, 0.78, 0), "n": 5, "ring": 0.2, "size": Vector3(0.16, 0.45, 0.32), "up": 1.0, "col": ["7A4A10", "FFAE40", "FFE8A0B0"],
			"power": [0.45 * heat, 0.0, 0.1, 0.2, 0.7], "set": {"life": 1.1, "dense": 0.25, "glow": 0.85}})
	return {"fx": fx}
