extends SkinKit
## Still Point (Flagship): five beads, then five planets, then a solar system
## that has stopped. The further she gets, the less moves.

const DUST := ["B07A2E", "FFD98A", "FFF6E0"]
const LIGHT := ["C9A45A", "FFE9B0", "FFFFFF"]


func _init() -> void:
	glow = "FFE2A0"
	forms = 3
	colors = {
		"passive": ["FFE2A0", "C9D6FF"],
		"Q": ["FFD98A", "FFF6E0"],
		"W": ["C9D6FF", "FFE2A0"],
		"E": ["FFD98A", "D6E2FF"],
		"R": ["DCE4FF", "FFE9B0"],
	}
	moments = ["orbit", "fold", "dissolve"]
	stuff = ["light", "star"]
	kill = "lagrange_still_point"
	body_fx_forms = [
		{"fx": [{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "n": 5, "ring": 0.5, "size": Vector3(0.022, 0.5, 0.05), "up": 0.4, "col": DUST,
			"power": [0.45, 0.1, 0.2, 0.3, 0.6], "set": {"life": 2.4}}]},
		{"fx": [{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "n": 9, "ring": 0.55, "size": Vector3(0.024, 0.35, 0.05), "up": 0.3, "col": ["5A78D8", "C9D6FF", "FFFFFF"],
			"power": [0.6, 0.1, 0.2, 0.3, 0.6], "set": {"life": 3.2}}]},
		{"fx": [{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, 0), "n": 14, "ring": 0.62, "size": Vector3(0.028, 0.12, 0.03), "up": 0.1, "col": LIGHT,
			"power": [0.8, 0.1, 0.2, 0.3, 0.6], "set": {"life": 4.5}}]},
	]
