extends SkinKit
## City That Walks (Flagship): a brick house, a street of row houses, a skyline
## at night. The chimneys smoke while there is a hearth under them, and the
## skyline glitters.


func _init() -> void:
	forms = 3
	colors = {
		"Q": ["E8B05A", "FFF0C8"],
		"W": ["D8A860", "FFE2A0"],
		"E": ["F0C060", "FFFFFF"],
		"R": ["FFC85A", "FFF2C4"],
		"passive": ["E0B468", "FFE9B8"],
	}
	moments = ["stack", "fold", "beacon"]
	stuff = ["metal", "tile"]
	kill = "night_skyline"
	body_fx_forms = [
		{"fx": [_smoke(0.7, Vector3(-0.15, 0.24, -0.04))]},
		{"fx": [_smoke(0.9, Vector3(-0.08, 0.1, -0.08))]},
		{"fx": [{"kind": "mote", "on": "_slab", "at": Vector3(0, 0.6, 0), "dir": Vector3.UP, "n": 8, "size": Vector3(0.03, 0.9, 0.55), "up": 0.6, "col": ["FFC85A", "FFE9A8", "FFFFFF"],
			"power": [0.7, 0.1, 0.2, 0.5, 0.6], "set": {"life": 2.2}}]},
	]


## From the chimney pots, wherever they sit on their joint in this form.
func _smoke(power: float, at: Vector3) -> Dictionary:
	return {"kind": "gas", "on": "_corner", "at": at, "n": 6, "size": Vector3(0.07, 0.7, 0.3), "up": 0.8, "col": ["7A7480", "CCC4C8", "F0ECE800"],
		"power": [power, 0.2, 0.0, 0.2, 0.4], "set": {"life": 2.4, "dense": 0.42}}
