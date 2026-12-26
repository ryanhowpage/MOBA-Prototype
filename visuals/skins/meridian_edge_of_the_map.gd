extends SkinKit
## Edge Of The Map (Flagship): Meridian at the drawing desk, with the monsters
## that swam out of the page, and as the map itself. Lamps burn like a candle.

const INK := ["1A2A78", "4C6CE0", "AFC4FF"]
const SPRAY := ["3F8FE0", "A8DCFF", "FFFFFF"]
const GOLD := ["C98A1E", "FFD27A", "FFF6DC"]


func _init() -> void:
	glow = "FFD27A"
	forms = 3
	colors = {
		"passive": ["5A86FF", "F3DFA6"],
		"Q": ["5A86FF", "F3DFA6"],
		"W": ["F3DFA6", "5A86FF"],
		"E": ["6FA0FF", "F3DFA6"],
		"R": ["4C7CFF", "FFE0A0"],
	}
	moments = ["beam", "fold", "dissolve"]
	stuff = ["water", "leaf"]
	kill = "meridian_edge_of_the_map"
	body_fx_forms = [
		# A drop now and then from the nib.
		{"fx": [
			{"kind": "mote", "on": "_lamp", "at": Vector3(0, 0.26, 0.05), "n": 3, "size": Vector3(0.034, 0.5, 0.03), "up": -1.0, "col": INK, "power": [0.8, 0.0, 0.3, 0.6, 0.8], "set": {"life": 1.0}},
		]},
		{"fx": [
			{"kind": "mote", "on": "_lamp", "at": Vector3(0, 0.26, 0.05), "n": 5, "size": Vector3(0.040, 0.6, 0.05), "up": -1.0, "col": INK, "power": [0.9, 0.0, 0.3, 0.6, 0.8], "set": {"life": 1.0}},
			{"kind": "mote", "on": "_serpent", "n": 10, "ring": 0.46, "size": Vector3(0.034, 0.35, 0.10), "up": -0.8, "col": INK, "power": [0.8, 0.2, 0.2, 0.4, 0.8], "set": {"life": 0.9}},
		]},
		# Sea spray at the waist, gold off the rose.
		{"fx": [
			{"kind": "mote", "on": "_serpent", "n": 12, "ring": 0.52, "size": Vector3(0.034, 0.35, 0.14), "up": -0.6, "col": SPRAY, "power": [0.8, 0.2, 0.2, 0.4, 0.8], "set": {"life": 0.9}},
			{"kind": "mote", "on": "_rose", "n": 9, "ring": 0.34, "size": Vector3(0.034, 0.5, 0.16), "up": 0.4, "col": GOLD, "power": [0.8, 0.0, 0.3, 0.5, 0.8], "set": {"life": 1.6}},
		]},
	]
