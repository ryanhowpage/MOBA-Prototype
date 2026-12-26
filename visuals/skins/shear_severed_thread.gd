extends SkinKit
## Severed Thread (Flagship): a tailor with silver scissors, then the threads
## gather and light up, then the spinner of fate with a loom of stars.

const THREAD := ["8A4BE0", "C99CFF", "FFFFFF"]
const STAR := ["E0A93E", "FFE49A", "FFFFFF"]


func _init() -> void:
	glow = "B067FF"
	forms = 3
	colors = {
		"Q": ["B886FF", "F0E2FF"],
		"W": ["D2A6FF", "FFE7A8"],
		"E": ["A878F5", "E9D8FF"],
		"R": ["C48CFF", "FFEDB8"],
		"passive": ["BE96F5", "FFF0C8"],
	}
	moments = ["beam", "launch", "spiral"]
	stuff = ["light", "star"]
	kill = "cut_threads"
	body_fx_forms = [
		# Bits of cut thread fall from the scissors.
		{"fx": [
			{"kind": "mote", "on": "_blade_a", "at": Vector3(0, 0.45, 0), "n": 4, "ring": 0.10, "size": Vector3(0.026, 0.5, 0.15), "up": -0.5, "col": ["B9B3C6", "F2EEFF", "FFFFFF"],
				"power": [0.4, 0.2, 0.4, 0.5, 0.8], "set": {"life": 0.9}},
		]},
		{"fx": [
			{"kind": "mote", "on": "_blade_a", "at": Vector3(0, 0.45, 0), "n": 7, "ring": 0.12, "size": Vector3(0.032, 0.6, 0.2), "up": -0.5, "col": THREAD,
				"power": [0.6, 0.3, 0.4, 0.5, 0.9], "set": {"life": 1.0}},
			{"kind": "mote", "each": ["_thread_l2", "_thread_r2"], "at": Vector3(0, -0.2, 0), "n": 3, "ring": 0.08, "size": Vector3(0.028, 0.4, 0.15), "up": 0.3, "col": THREAD,
				"power": [0.5, 0.2, 0.2, 0.3, 0.6], "set": {"life": 1.2}},
		]},
		{"fx": [
			{"kind": "mote", "on": "_blade_a", "at": Vector3(0, 0.45, 0), "n": 9, "ring": 0.14, "size": Vector3(0.036, 0.6, 0.25), "up": -0.4, "col": STAR,
				"power": [0.7, 0.3, 0.4, 0.5, 1.0], "set": {"life": 1.1}},
			{"kind": "mote", "on": "_loom", "at": Vector3(0, 0, -0.03), "n": 12, "ring": 0.34, "size": Vector3(0.036, 0.25, 0.1), "up": 0.1, "col": STAR,
				"power": [0.7, 0.3, 0.3, 0.4, 0.8], "set": {"life": 1.8}},
			{"kind": "gas", "on": "_loom", "at": Vector3(0, 0, -0.06), "n": 4, "ring": 0.20, "size": Vector3(0.22, 0.10, 0.3), "up": 0.1, "col": ["2A1460", "7A3FD0", "C99CFF"],
				"power": [0.35, 0.2, 0.2, 0.2, 0.4], "set": {"life": 2.0, "dense": 0.35, "glow": 0.7}},
		]},
	]
