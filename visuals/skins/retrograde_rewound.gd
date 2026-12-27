extends SkinKit
## Rewound (Flagship): a wreck on his last day, whole and new on his first.
## Ability effects: visuals/fx_kits/skins/retrograde_rewound.gd.

const RUST := ["4A2E66", "B98CFF", "F4E8FF"]
const VIOLET := ["5B2FC4", "C3A2FF", "FFFFFF"]
const GOLD := ["B07A24", "FFD27A", "FFFBEA"]


func _init() -> void:
	glow = "E3B4FF"
	forms = 3
	colors = {
		"passive": ["B38CFF", "FFE2A6"],
		"Q": ["B79AFF", "FFD27A"],
		"W": ["CDB2FF", "FFF6E0"],
		"E": ["A37CFF", "FFE2A6"],
		"R": ["BE98FF", "FFCB66"],
	}
	moments = ["halo", "implode", "glitch"]
	stuff = ["glass", "cog"]
	kill = "retrograde_rewound"
	body_fx_forms = [
		# Flakes of glass fall up, back into the cracks.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.25, 0), "n": 7, "ring": 0.34, "size": Vector3(0.03, 0.45, 0.12), "up": 0.5, "col": RUST,
				"power": [0.6, 0.2, 0.3, 0.6, 0.7], "set": {"life": 1.2}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.25, 0), "n": 11, "ring": 0.4, "size": Vector3(0.032, 0.5, 0.15), "up": 0.55, "col": VIOLET,
				"power": [0.8, 0.2, 0.3, 0.6, 0.9], "set": {"life": 1.3}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.3, 0), "n": 10, "ring": 0.42, "size": Vector3(0.032, 0.55, 0.18), "up": 0.5, "col": GOLD,
				"power": [0.8, 0.2, 0.3, 0.5, 0.9], "set": {"life": 1.5}},
		]},
	]
