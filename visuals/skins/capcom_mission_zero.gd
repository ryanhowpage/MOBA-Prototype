extends SkinKit
## Mission Zero (Flagship): Capcom at his desk, in his control room, and
## conducting the satellites. Every lamp is phosphor green.

const MINT := ["1C9C78", "4DF5B8", "E4FFF6"]
const GOLD := ["C98A1E", "FFD26A", "FFF6DC"]


func _init() -> void:
	glow = "5CF5BE"
	forms = 3
	colors = {
		"passive": ["4DF5B8", "F0B840"],
		"Q": ["4DF5B8", "F4EEDC"],
		"W": ["6FF0D8", "F0B840"],
		"E": ["4DF5B8", "F0B840"],
		"R": ["4DF5B8", "FFE9A8"],
	}
	moments = ["stack", "launch", "short"]
	stuff = ["light", "arrow"]
	kill = "capcom_mission_zero"
	body_fx_forms = [
		{"fx": []},
		{"fx": [
			{"kind": "mote", "on": "_desk_b", "at": Vector3(0, 0, 0.08), "n": 6, "ring": 0.16, "size": Vector3(0.022, 0.3, 0.12), "up": 0.4, "col": MINT, "power": [0.5, 0.0, 0.2, 0.4, 0.8], "set": {"life": 1.2}},
		]},
		# The planets on his cape shed a little light as he moves.
		{"fx": [
			{"kind": "mote", "on": "_cape", "at": Vector3(0, -0.5, -0.2), "n": 10, "ring": 0.26, "size": Vector3(0.032, 0.5, 0.24), "up": 0.4, "col": GOLD, "power": [0.7, 0.3, 0.2, 0.4, 0.7], "set": {"life": 1.6}},
			{"kind": "mote", "on": "hand_r", "at": Vector3(0, -0.08, 0.40), "n": 5, "size": Vector3(0.026, 0.24, 0.08), "up": 0.2, "col": MINT, "power": [0.7, 0.0, 0.4, 0.8, 1.2], "set": {"life": 0.7}},
		]},
	]
