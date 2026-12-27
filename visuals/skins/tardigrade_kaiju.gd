extends SkinKit
## Kaiju (Flagship): a rubber suit, the real one, the king of monsters. His
## plates breathe amber light in the last form.


func _init() -> void:
	forms = 3
	glow = "FFC060"
	colors = {
		"Q": ["F0B43C", "FFF0CC"],
		"W": ["F2D8A0", "F0B848"],
		"E": ["D8B878", "FFDC90"],
		"R": ["F2AE30", "FFF0C0"],
		"passive": ["E0B050", "F6E4BC"],
	}
	moments = ["pulse", "sink", "crater"]
	stuff = ["rock", "slab"]
	kill = "tiny_skyline"
	body_fx_forms = [
		{},
		{"fx": [_breath(0.35, ["6E6A64", "B8B0A4", "E4DCCC00"])]},
		{"fx": [_breath(0.6, ["8A5A14", "FFC04A", "FFF2CC00"]),
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.35, -0.15), "dir": Vector3.UP, "n": 8, "size": Vector3(0.03, 0.7, 0.5), "up": 0.4,
				"col": ["E08A10", "FFC24A", "FFF0C0"], "power": [0.6, 0.6, 0.3, 0.5, 0.6], "set": {"life": 1.6}}]},
	]


func _breath(power: float, col: Array) -> Dictionary:
	return {"kind": "gas", "on": "head", "at": Vector3(0, -0.02, 0.3), "dir": Vector3(0, 0.2, 1), "n": 4, "size": Vector3(0.05, 0.4, 0.22), "up": 0.3,
		"col": col, "power": [power, 0.3, 0.3, 0.5, 0.6], "most": 1.2, "set": {"life": 1.5, "dense": 0.26, "glow": 0.5}}
