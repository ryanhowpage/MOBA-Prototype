extends SkinKit
## Iron Tide (Flagship): the harbor statue, then black filings climbing it,
## then a sea lord of liquid iron.

const FLAKE := ["5A3A26", "A8683C", "E0A870"]
const SAND := ["0C0E12", "2C323A", "8C98A440"]
const GRIT := ["4A545E", "A8B8C4", "FFFFFF"]


func _init() -> void:
	glow = "FFB45A"
	forms = 3
	colors = {
		"Q": ["B4C4CE", "FFD8A0"],
		"W": ["C8D6E0", "FFC878"],
		"E": ["A4B4BE", "E8F0F6"],
		"R": ["B4C4CE", "FFC878"],
		"passive": ["BCCAD4", "FFD8A0"],
		"passive/magnetized": ["B4C4CE", "FFFFFF"],
		"passive/repel": ["C8D6E0", "FFFFFF"],
	}
	moments = ["vortex", "implode", "scatter"]
	stuff = ["metal", "spike"]
	kill = "ferrite_iron_tide"
	body_fx_forms = [
		# Rust flakes off the statue whenever it moves.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN, "n": 7, "ring": 0.34, "size": Vector3(0.032, 0.5, 0.14), "up": 1.4, "col": FLAKE,
				"power": [0.3, 0.7, 0.4, 0.8, 1.0], "set": {"life": 1.1}},
		]},
		_tide(0.45, 0.4), _tide(0.65, 0.8),
	]


## Black sand that streams off him, and grit that catches the light in it.
func _tide(sand: float, grit: float) -> Dictionary:
	return {"fx": [
		{"kind": "gas", "on": "hips", "at": Vector3(0, -0.05, -0.22), "dir": Vector3(0, -0.1, -1), "n": 6, "ring": 0.18, "size": Vector3(0.17, 0.55, 0.45), "up": 0.1, "trail": 0.35, "col": SAND,
			"power": [sand, 0.0, 0.1, 0.2, 0.7], "set": {"life": 1.5, "dense": 0.5}},
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.10, 0), "n": 8, "ring": 0.38, "size": Vector3(0.026, 0.5, 0.2), "up": 0.5, "col": GRIT,
			"power": [grit, 0.2, 0.3, 0.6, 1.0], "set": {"life": 1.3, "streak": 0.4}},
	]}
