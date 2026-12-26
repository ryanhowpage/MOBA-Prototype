extends SkinKit
## Twin Blades (Flagship): one duelist, then their ink twin, then both in one
## body. Paper white and ink, with a little violet in the black.

## White fire on the bright blade, and what the ink gives off.
const FIRE := ["9C97C0", "F6F2FF", "FFFFFF"]
const INK := ["0A0814", "2C2450", "6A5CB830"]
const BLADE := {"kind": "blade", "on": "_blade_r", "dir": Vector3(0, 0, 1), "at": Vector3(0, 0, 0.12), "size": Vector3(0.30, 1.0, 1),
	"col": FIRE, "power": [0.7, 0.0, 0.3, 0.5, 0.5]}


func _init() -> void:
	glow = "F6F2E8"
	forms = 3
	colors = {
		"passive": ["F6F2E8", "4A4070"],
		"Q": ["F6F2E8", "4A4070"],
		"W": ["5A4E86", "F6F2E8"],
		"E": ["F6F2E8", "5A4E86"],
		"R": ["FFFFFF", "3E3560"],
	}
	moments = ["orbit", "blink", "dissolve"]
	stuff = ["void", "shard"]
	kill = "equinox_twin_blades"
	body_fx_forms = [
		{"fx": [BLADE]},
		# The twin is ink that has not dried.
		{"fx": [BLADE,
			{"kind": "gas", "on": "_twin", "at": Vector3(0, -0.5, 0), "dir": Vector3(0, -0.6, -0.4), "n": 6, "ring": 0.16, "size": Vector3(0.16, 0.5, 0.4), "up": 0.4, "trail": 0.3,
				"col": INK, "power": [0.7, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.3, "dense": 0.5, "glow": 0.25}},
		]},
		# One body: the right side burns white, the left side runs with ink.
		{"fx": [BLADE,
			{"kind": "flame", "on": "torso", "at": Vector3(-0.20, 0.22, -0.06), "n": 4, "ring": 0.10, "size": Vector3(0.16, 0.42, 0.3), "up": 0.5, "trail": 0.25,
				"col": FIRE, "power": [0.7, 0.0, 0.2, 0.5, 0.5]},
			{"kind": "gas", "on": "torso", "at": Vector3(0.20, 0.15, -0.08), "dir": Vector3(0.2, 0.2, -1), "n": 6, "ring": 0.12, "size": Vector3(0.17, 0.55, 0.45), "up": 0.5, "trail": 0.3,
				"col": INK, "power": [0.9, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.3, "dense": 0.55, "glow": 0.25}},
		]},
	]
