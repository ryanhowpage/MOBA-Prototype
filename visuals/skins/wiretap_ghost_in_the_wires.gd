extends SkinKit
## Ghost In The Wires (Flagship): a telegraph, then a switchboard, then every
## line there ever was. The lights on it hop along in dots and dashes.

const AMBER := ["8A5A14", "FFD27A", "FFF8E4"]
const PLUM := ["5A2A8A", "C89AF0", "FFF4FF"]


func _init() -> void:
	glow = "FFD27A"
	forms = 3
	tones = ["FFD27A", "C89AF0"]
	moments = ["arcs", "fold", "dissolve"]
	stuff = ["volt", "link"]
	kill = "wiretap_ghost_in_the_wires"
	body_fx_forms = [
		{"fx": []},
		# Lights that come loose from the cords on its back.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.35, -0.2), "n": 7, "ring": 0.22, "size": Vector3(0.030, 0.4, 0.2), "up": 0.3, "col": AMBER, "power": [0.6, 0.1, 0.2, 0.5, 0.8], "set": {"life": 1.4}},
		]},
		# The empty coat gives off both kinds of light.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, 0), "n": 10, "ring": 0.32, "size": Vector3(0.032, 0.6, 0.24), "up": 0.5, "col": PLUM, "power": [0.7, 0.1, 0.3, 0.5, 0.8], "set": {"life": 1.6}},
			{"kind": "mote", "on": "head", "at": Vector3(0, 0.1, 0), "n": 7, "ring": 0.26, "size": Vector3(0.028, 0.4, 0.2), "up": 0.4, "col": AMBER, "power": [0.7, 0.2, 0.3, 0.5, 0.8], "set": {"life": 1.4}},
		]},
	]
