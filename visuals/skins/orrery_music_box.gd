extends SkinKit
## Music Box Ballerina (Deep Space).

const SUN := ["E0607E", "FFC79A", "FFF8EC"]
const PEARLY := ["F08FC0", "FFD9EA", "FFFFFF"]


func _init() -> void:
	glow = "FFD0E4"
	tones = ["FFA8DC", "FFE0A0"]
	moments = ["halo", "fold", "short"]
	stuff = ["light", "cog"]
	body_fx = {
		"fx": [
			{"kind": "orb", "on": "torso", "at": Vector3(0, 0.48, 0.165), "size": Vector3(0.125, 0, 0), "extra": 0.7, "col": SUN, "power": [0.8, 0.0, 0.2, 0.3, 0.5]},
			# Glitter shaken off the lid as she turns.
			{"kind": "mote", "on": "_box", "at": Vector3(0, 0.08, 0), "n": 8, "ring": 0.34, "size": Vector3(0.03, 0.5, 0.12), "up": 1.0, "col": PEARLY,
				"power": [0.45, 0.2, 0.1, 0.2, 0.6], "set": {"life": 2.0}},
		],
	}
