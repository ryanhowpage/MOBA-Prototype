extends SkinKit
## Deep King (Flagship): a reef shark and his crew, the war shark, then the old
## one with a crown of wrecks. Ability effects: visuals/fx_kits/skins/sharkbite_deep_king.gd.

const BUBBLE := ["4C9CC4", "B4E4F0", "FFFFFF"]


func _init() -> void:
	glow = "FFC24A"
	forms = 3
	tones = ["3E94D8", "FFC860"]
	colors = {
		"passive": ["3E94C8", "F0D28A"],
		"Q": ["3288C4", "DCF2FA"],
		"W": ["4AA0D0", "F2C860"],
		"E": ["2C7CBC", "C8ECF8"],
		"R": ["3A8CCC", "FFD070"],
	}
	moments = ["vortex", "sink", "scatter"]
	stuff = ["water", "slab"]
	kill = "deep_king"
	body_fx_forms = [
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.3, 0), "n": 5, "ring": 0.25, "size": Vector3(0.034, 0.5, 0.1), "up": 0.6, "col": BUBBLE, "power": [0.5, 0.4, 0.3, 0.5, 0.7], "set": {"life": 1.1}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.3, 0), "n": 8, "ring": 0.3, "size": Vector3(0.036, 0.5, 0.15), "up": 0.6, "col": BUBBLE, "power": [0.6, 0.5, 0.3, 0.5, 0.8], "set": {"life": 1.1}},
		]},
		{"fx": [
			{"kind": "mote", "on": "_crown", "at": Vector3(0, 0.1, 0), "n": 12, "ring": 0.18, "size": Vector3(0.038, 0.6, 0.2), "up": 0.6, "col": BUBBLE, "power": [0.8, 0.4, 0.3, 0.5, 0.8], "set": {"life": 1.3}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, 0), "n": 8, "ring": 0.3, "size": Vector3(0.036, 0.5, 0.15), "up": 0.6, "col": BUBBLE, "power": [0.6, 0.5, 0.3, 0.5, 0.8], "set": {"life": 1.1}},
		]},
	]
