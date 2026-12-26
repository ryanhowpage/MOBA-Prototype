extends SkinKit
## Forge God (Flagship). She grows with the ultimate: a smith, an anvil, a mountain
## with a river of gold.

const FIRE := ["D97A0C", "FFB03A", "FFEFB8"]
const SPARKS := ["FFA82E", "FFD87A", "FFF8E0"]
const HEAT := ["7A4A10", "FFB84A", "FFE8A0B0"]


func _init() -> void:
	glow = "FFAE34"
	forms = 3
	colors = {
		"Q": ["FFB43A", "FFF0C0"],
		"W": ["F2B04A", "FFE6A8"],
		"E": ["FFBE4A", "FFF2CC"],
		"R": ["FFAE34", "FFEFB4"],
		"passive": ["F0B43C", "FFE9B0"],
	}
	moments = ["stack", "fold", "crater"]
	stuff = ["metal", "plate"]
	kill = "gold_run"
	body_fx_forms = [_forge(0.7, 0.0), _forge(0.8, 0.4), _forge(0.95, 0.8)]


## Molten gold in the ladle, sparks off it, and heat from the seams of the
## later forms (`heat`).
func _forge(ladle: float, heat: float) -> Dictionary:
	var fx := [
		{"kind": "flame", "on": "hand_l", "at": Vector3(0, -0.12, 0.04), "n": 3, "ring": 0.07, "size": Vector3(0.2, 0.32, 1), "up": 1.0, "col": FIRE, "power": [ladle, 0.0, 0.5, 0.4, 0.5]},
		{"kind": "mote", "on": "hand_l", "at": Vector3(0, -0.12, 0.04), "n": 4, "ring": 0.06, "size": Vector3(0.035, 0.5, 0.2), "up": -0.5, "col": SPARKS, "power": [0.4, 0.1, 0.5, 0.8, 1.0], "set": {"life": 0.9}},
		{"kind": "mote", "on": "_hammer", "at": Vector3(0, 0.66, 0), "n": 6, "ring": 0.1, "size": Vector3(0.035, 0.45, 0.35), "up": -0.4, "col": SPARKS, "power": [0.0, 0.0, 0.4, 1.0, 1.0], "set": {"life": 0.7}},
	]
	if heat > 0.0:
		fx.append({"kind": "gas", "on": "_chest", "at": Vector3(0, 0.05, 0.1), "dir": Vector3(0, 0.8, 0.3), "n": 5, "ring": 0.12, "size": Vector3(0.14, 0.5, 0.28), "up": 0.9, "col": HEAT,
			"power": [heat * 0.6, 0.0, 0.1, 0.2, 0.8], "set": {"life": 1.0, "dense": 0.25, "glow": 0.85}})
	return {"fx": fx}
