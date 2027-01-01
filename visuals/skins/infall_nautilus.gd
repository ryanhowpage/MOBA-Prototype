extends SkinKit
## Nautilus (Deep Space): a diver in brass who lives in a shell with one more
## room every year.

const PEARL := ["A8783A", "F6E2B8", "FFFDF4"]


func _init() -> void:
	glow = "F0D8B0"
	colors = {
		"passive": ["F0D8A8", "FFF8E8"],
		"Q": ["F6E2B8", "FFFFFF"],
		"W": ["E8CFA0", "FFF8E8"],
		"E": ["F3DCAE", "FFFDF4"],
		"R": ["F6DFA8", "FFFDF4"],
	}
	moments = ["halo", "sink", "scatter"]
	stuff = ["water", "drop"]
	# Sea dust that drifts off the ring round her.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_disc", "n": 10, "ring": 0.62, "size": Vector3(0.034, 0.4, 0.5), "up": 0.3, "col": PEARL, "power": [0.7, 0.3, 0.4, 0.6, 0.6], "keys": {"Q": 1.4, "R": 1.5}, "set": {"life": 2.0}},
	]}
