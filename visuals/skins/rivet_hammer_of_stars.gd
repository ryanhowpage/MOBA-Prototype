extends SkinKit
## Hammer Of Stars (Flagship). The hammer grows with the ultimate: plain, runed, a
## small sun.

const SUN := ["E8A00A", "FFCF4A", "FFF8D8"]
const SPARKS := ["FFC23A", "FFE48A", "FFFFFF"]


func _init() -> void:
	glow = "FFE08A"
	forms = 3
	colors = {
		"Q": ["FFD166", "FFF6D8"],
		"W": ["FFDC8C", "FFFFFF"],
		"E": ["F5C65A", "FFF2C8"],
		"R": ["FFCE50", "FFF8DC"],
		"passive": ["FFD980", "FFFAE8"],
	}
	moments = ["halo", "launch", "crater"]
	stuff = ["light", "star"]
	kill = "square_runes"
	body_fx_forms = [_forge(0.0), _forge(0.45), _forge(1.0)]


## Sparks off the hammer"s head on every blow; with `sun` it never quite stops
## burning.
func _forge(sun: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "_hammer", "at": Vector3(0, -0.5, 0), "n": 7, "ring": 0.12, "size": Vector3(0.035, 0.5, 0.4), "up": -0.4, "col": SPARKS, "power": [0.35 * sun, 0.0, 0.3, 1.0, 1.0], "set": {"life": 0.8}},
	]
	if sun >= 1.0:
		fx.append({"kind": "orb", "on": "_sun", "at": Vector3.ZERO, "size": Vector3(0.34, 0.34, 1), "extra": 0.12, "col": SUN, "power": [0.7, 0.0, 0.3, 0.4, 0.5]})
	return {"fx": fx}
