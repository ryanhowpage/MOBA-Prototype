extends SkinKit
## Broken Idol (Flagship): a marble statue of Null that comes apart as the
## match goes on, with the night sky under the stone.

## What rises off the night: dark, with a little violet, never smoke.
const NIGHT := ["080A24", "2B2A78", "8FA4FF30"]
const STARS := ["8C9CFF", "DDE6FF", "FFFFFF"]
const DUST := ["9A9082", "E8E0D2", "FFFFFF"]
## Null's own wisps are solid stand-ins that never draw.
const HIDE := ["_wisps[0]", "_wisps[1]", "_wisps[2]", "_wisps[3]", "_wisps[4]"]


func _init() -> void:
	glow = "6FE8FF"
	forms = 3
	# Marble white with gold leaf; the cuts are starlight.
	colors = {
		"passive": ["FFF4DC", "FFC85A"],
		"Q": ["F4EFE4", "FFC85A"],
		"W": ["DCE4FF", "9FB0FF"],
		"E": ["C9D3FF", "FFFFFF"],
		"R": ["EDEBFF", "FFC85A"],
	}
	moments = ["orbit", "pillar", "shatter"]
	stuff = ["glass", "shard"]
	kill = "null_broken_idol"
	body_fx_forms = [
		# Marble: a little stone dust sifts out of the joints.
		{"hide": HIDE, "fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.15, 0), "n": 6, "ring": 0.2, "size": Vector3(0.030, 0.55, 0.12), "up": -0.5, "col": DUST,
				"power": [0.35, 0.3, 0.2, 0.6, 0.6], "set": {"life": 1.1}},
		]},
		# Cracked: more dust, and the night leaks out of the open side.
		{"hide": HIDE, "fx": [
			{"kind": "gas", "on": "torso", "at": Vector3(-0.1, 0.25, -0.14), "dir": Vector3(-0.3, 0.3, -1), "n": 5, "ring": 0.12, "size": Vector3(0.14, 0.5, 0.4), "up": 0.6, "trail": 0.3,
				"col": NIGHT, "power": [0.6, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.3, "dense": 0.5, "glow": 0.3}},
			{"kind": "mote", "on": "torso", "at": Vector3(-0.1, 0.2, 0), "n": 8, "ring": 0.24, "size": Vector3(0.034, 0.5, 0.2), "up": 0.4, "col": STARS,
				"power": [0.6, 0.1, 0.3, 0.5, 0.7], "set": {"life": 1.4}},
		]},
		# Open Sky: he trails night and stars.
		{"hide": HIDE, "fx": [
			{"kind": "gas", "each": ["torso", "hips"], "at": Vector3(0, 0.1, -0.14), "dir": Vector3(0, 0.1, -1), "n": 6, "ring": 0.18, "size": Vector3(0.18, 0.6, 0.5), "up": 0.5, "trail": 0.3,
				"col": NIGHT, "power": [0.8, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.4, "dense": 0.55, "glow": 0.35}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, -0.1), "n": 14, "ring": 0.36, "size": Vector3(0.040, 0.7, 0.3), "up": 0.5, "col": STARS,
				"power": [0.9, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.6}},
		]},
	]
