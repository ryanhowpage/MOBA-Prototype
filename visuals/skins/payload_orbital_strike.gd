extends SkinKit
## Orbital Strike (Flagship): Payload as a field spotter, with a ring of
## satellites, and under the cannon itself. Every lamp is a warm aiming gold.

const GOLD := ["E08A10", "FFC64A", "FFF6DC"]


func _init() -> void:
	glow = "FFB636"
	forms = 3
	colors = {
		"passive": ["FFC23A", "FFF0C0"],
		"Q": ["FFB636", "FFF6DC"],
		"W": ["FFD27A", "F4F6FA"],
		"E": ["FFC23A", "FFF0C0"],
		"R": ["FFC23A", "FFFFFF"],
	}
	moments = ["beam", "launch", "beacon"]
	stuff = ["light", "casing"]
	kill = "payload_orbital_strike"
	body_fx_forms = [
		{"fx": []},
		{"fx": []},
		# The cannon breathes light at its muzzle, more as it is called on.
		{"fx": [
			{"kind": "orb", "on": "_coils", "size": Vector3(0.09, 0, 0), "extra": 0.8, "col": GOLD, "power": [0.7, 0.0, 0.5, 0.7, 1.2]},
			{"kind": "jet", "on": "_cannon", "at": Vector3(0, 0, -0.40), "dir": Vector3(0, 0, -1), "size": Vector3(0.09, 0.20, 1), "grow": 0.5, "col": GOLD, "power": [0.7, 0.4, 0.2, 0.5, 0.6]},
		]},
	]
