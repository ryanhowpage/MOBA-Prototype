extends SkinKit
## Event Horizon (Flagship): a far-off diver in dust, the same diver nearer in
## a burning gold ring, and at last a black shape with one bright line round it.


func _init() -> void:
	glow = "FFF0C8"
	forms = 3
	colors = {
		"passive": ["FFE2A6", "FFFBEE"],
		"Q": ["FFDC96", "FFFFFF"],
		"W": ["E8C88A", "FFF6DC"],
		"E": ["FFD88C", "FFFBEE"],
		"R": ["FFE4AA", "FFFFFF"],
	}
	moments = ["vortex", "implode", "implode"]
	stuff = ["void", "star"]
	kill = "event_horizon"
	body_fx_forms = [_ring(["6E5630", "D0B482", "F8ECD0"], 6, 0.35), _ring(["9A6A12", "FFC862", "FFF4D2"], 14, 0.8), _ring(["8A6A2A", "FFE9B4", "FFFFFA"], 9, 0.9)]


## What drifts off the ring round her.
static func _ring(col: Array, n: int, power: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "_disc", "n": n, "ring": 0.62, "size": Vector3(0.034, 0.5, 0.4), "up": 0.15, "col": col, "power": [power, power * 0.4, power * 0.5, power, power], "keys": {"Q": 1.4, "R": 1.6}, "set": {"life": 1.6}},
	]}
