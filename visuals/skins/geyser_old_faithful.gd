extends SkinKit
## Old Faithful (Flagship): a stone fountain, a fountain with four faces, then
## the river goddess herself. Ability effects: visuals/fx_kits/skins/geyser_old_faithful.gd.

const SPRAY := ["5CC8E8", "BFF2FA", "FFFFFF"]
## Geyser's steam, which is solid until its own effect hides it.
const PUFFS := ["_puffs[0]", "_puffs[1]", "_puffs[2]", "_puffs[3]", "_puffs[4]", "_puffs[5]", "_puffs[6]", "_puffs[7]", "_puffs[8]"]


func _init() -> void:
	glow = "8CEBFF"
	forms = 3
	tones = ["48BEEA", "BFF2FA"]
	colors = {
		"passive": ["5CC8EC", "F2D48A"],
		"Q": ["48BEEA", "E4FAFF"],
		"W": ["6CD2EE", "F6E2A8"],
		"E": ["3EAEE4", "D2F6FF"],
		"R": ["52C4F0", "FFE09A"],
	}
	moments = ["fountain", "launch", "dissolve"]
	stuff = ["water", "drop"]
	kill = "old_faithful"
	body_fx_forms = [
		# Stone: a drip now and then.
		{"hide": PUFFS, "fx": [
			{"kind": "mote", "on": "_body", "at": Vector3(0, 0.3, 0), "n": 5, "ring": 0.6, "size": Vector3(0.035, 0.4, 0.05), "up": -1.0, "col": SPRAY, "power": [0.5, 0.2, 0.2, 0.5, 0.6], "set": {"life": 0.8}},
		]},
		{"hide": PUFFS, "fx": [
			{"kind": "mote", "on": "_top", "at": Vector3(0, 0.2, 0), "n": 12, "ring": 0.16, "size": Vector3(0.034, 0.5, 0.2), "up": -0.8, "col": SPRAY, "power": [0.8, 0.2, 0.3, 0.6, 0.9], "set": {"life": 0.8}},
		]},
		{"hide": PUFFS, "fx": [
			{"kind": "mote", "on": "_crown", "at": Vector3(0, 0.1, 0), "n": 14, "ring": 0.2, "size": Vector3(0.036, 0.6, 0.25), "up": -0.7, "col": SPRAY, "power": [0.9, 0.2, 0.3, 0.6, 0.9], "set": {"life": 1.0}},
			{"kind": "mote", "on": "_body", "at": Vector3(0, 0.3, 0), "n": 10, "ring": 0.62, "size": Vector3(0.036, 0.4, 0.08), "up": -1.0, "col": SPRAY, "power": [0.7, 0.3, 0.2, 0.5, 0.7], "set": {"life": 0.8}},
		]},
	]
