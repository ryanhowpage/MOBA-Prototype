extends SkinKit
## Spiral Arm (Deep Space).

const STARLIGHT := ["2A4FD8", "9CC0FF", "FFFFFF"]
const ROSE := ["5A6CF0", "FFC4F0", "FFFFFF"]


func _init() -> void:
	glow = "8FB4FF"
	tones = ["8AA8FF", "FFD0F8"]
	moments = ["vortex", "bloom", "spiral"]
	stuff = ["light", "star"]
	body_fx = {
		"hide": ["_jets", "_core"],
		"fx": [
			{"kind": "orb", "on": "_core", "at": Vector3(0, 0, 0.1), "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.0, "col": STARLIGHT, "power": [1.0, 0.0, 0.3, 0.3, 0.4]},
			{"kind": "flame", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.08, 0), "n": 2, "ring": 0.02, "size": Vector3(0.14, 0.24, 1), "up": 1.0, "col": STARLIGHT,
				"power": [0.55, 0.0, 0.5, 0.4, 0.6]},
			# Stars slip off the hem of the cape as she moves.
			{"kind": "mote", "on": "_cape", "at": Vector3(0, -1.0, -0.16), "n": 8, "ring": 0.36, "size": Vector3(0.035, 0.45, 0.3), "up": 0.7, "trail": 0.5, "col": ROSE,
				"power": [0.45, 0.4, 0.1, 0.2, 0.5], "set": {"life": 1.6}},
		],
	}
