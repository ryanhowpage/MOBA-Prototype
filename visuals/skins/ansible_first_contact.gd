extends SkinKit
## First Contact (Flagship): Ansible as a listening dish, two voices, one
## signal. Her own voice glows amber; the answer is rose.

const ROSE := ["C22A9A", "FF6AD2", "FFE0F6"]
const AMBER := ["D9822A", "FFC46A", "FFF2D6"]


func _init() -> void:
	glow = "FFB45A"
	forms = 3
	colors = {
		"passive": ["FF6AD2", "FFC46A"],
		"Q": ["FFC46A", "FF6AD2"],
		"W": ["FF6AD2", "FFD9A0"],
		"E": ["D88CFF", "FFC46A"],
		"R": ["FF6AD2", "FFF0C8"],
	}
	moments = ["halo", "fold", "glitch"]
	stuff = ["volt", "link"]
	kill = "ansible_first_contact"
	body_fx_forms = [
		{"fx": []},
		# The answer hangs in the air round the lens.
		{"fx": [
			{"kind": "mote", "on": "_voice", "n": 8, "size": Vector3(0.034, 0.4, 0.26), "up": 0.3, "col": ROSE, "power": [0.7, 0.0, 0.2, 0.5, 0.8], "set": {"life": 1.5}},
		]},
		# One signal: both colors drift off the ring.
		{"fx": [
			{"kind": "mote", "on": "_ring", "n": 12, "ring": 0.4, "size": Vector3(0.040, 0.5, 0.2), "up": 0.4, "col": ROSE, "power": [0.8, 0.1, 0.3, 0.5, 0.9], "set": {"life": 1.6}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.3, -0.1), "n": 8, "ring": 0.3, "size": Vector3(0.030, 0.6, 0.3), "up": 0.5, "col": AMBER, "power": [0.7, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.6}},
		]},
	]
