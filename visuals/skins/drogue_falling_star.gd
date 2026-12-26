extends SkinKit
## Falling Star (Flagship): Drogue as a burnt drop pod, a pod with black wings
## and a meteor knight. Ability effects: visuals/fx_kits/skins/drogue_falling_star.gd.

const FIRE := ["C2560E", "FF9A2E", "FFE6A8"]
const EMBER := ["FF8A1A", "FFB24A", "FFEFC0"]
const SMOKE := ["1E1A1A", "6A605A", "FF9A3A90"]


func _init() -> void:
	glow = "FF9A3A"
	forms = 3
	colors = {
		"passive": ["FF9A2E", "FFE2A0"],
		"Q": ["FFA030", "FFD890"],
		"W": ["FF9A2E", "FFE8B8"],
		"E": ["FFB04A", "FFF0CC"],
		"R": ["FF9A2A", "FFF2D0"],
	}
	moments = ["pulse", "launch", "crater"]
	stuff = ["fire", "plate"]
	kill = "heat_shield"
	body_fx_forms = [{"fx": _pod()}, {"fx": _wings(0.45, 0.8)}, {"fx": _wings(0.9, 1.0) + _crown()}]


## The heat shield is still hot along its lower lip.
func _pod() -> Array:
	var out := []
	for side in [1.0, -1.0]:
		var on: String = "_wing_l" if side > 0.0 else "_wing_r"
		for at: Vector3 in [Vector3(0.23, -0.88, 0.05), Vector3(0.13, -0.88, -0.09), Vector3(0.0, -0.88, -0.16)]:
			out.append({"kind": "flame", "on": on, "at": at * Vector3(side, 1, 1), "n": 2, "ring": 0.04, "size": Vector3(0.12, 0.24, 1), "up": 0.9, "col": FIRE,
				"power": [0.55, 0.6, 0.1, 0.2, 0.8]})
		out.append({"kind": "gas", "on": on, "at": Vector3(0.1 * side, -0.8, -0.1), "dir": Vector3(0, 1, -0.3), "n": 5, "size": Vector3(0.12, 0.8, 0.4), "up": 0.9, "col": SMOKE,
			"power": [0.7, 0.3, 0.0, 0.1, 0.6], "set": {"life": 1.7, "dense": 0.4}})
	return out


## Embers that fall off the wing plates, and a hot edge as he moves.
func _wings(power: float, motes: float) -> Array:
	var out := []
	for side in [1.0, -1.0]:
		var on: String = "_tip_l" if side > 0.0 else "_tip_r"
		out.append({"kind": "mote", "on": on, "at": Vector3(0.18 * side, -0.4, -0.08), "n": 9, "ring": 0.22, "size": Vector3(0.04, 0.7, 0.35), "up": -0.3, "col": EMBER,
			"power": [motes, 1.0, 0.3, 0.5, 1.0], "set": {"life": 1.3}})
		for at: Vector3 in [Vector3(0.42, -0.18, -0.06), Vector3(0.30, -0.45, -0.10), Vector3(0.12, -0.62, -0.12)]:
			out.append({"kind": "flame", "on": on, "at": at * Vector3(side, 1, 1), "dir": Vector3(0.2 * side, 0.7, -0.6), "n": 2, "ring": 0.03, "size": Vector3(0.13, 0.30, 1), "up": 0.6,
				"col": FIRE, "power": [0.55 * power, 0.9 * power, 0.2, 0.4, power]})
	return out


## The crown trails off behind him.
func _crown() -> Array:
	var out := []
	for x in [-0.13, 0.0, 0.13]:
		out.append({"kind": "flame", "on": "_crown", "at": Vector3(x, 0.12, -0.24), "dir": Vector3(x, 0.55, -0.85), "n": 3, "ring": 0.03, "size": Vector3(0.17, 0.42 - absf(x), 1), "up": 0.3,
			"col": FIRE, "power": [0.8, 1.0, 0.3, 0.5, 1.0]})
	out.append({"kind": "mote", "on": "_crown", "at": Vector3(0, 0.12, -0.3), "dir": Vector3(0, 0.4, -1), "n": 10, "ring": 0.12, "size": Vector3(0.045, 0.75, 0.3), "up": 0.2, "col": EMBER,
		"power": [0.9, 1.0, 0.4, 0.6, 1.0], "set": {"life": 1.2}})
	out.append({"kind": "mote", "on": "torso", "at": Vector3(0, 0.51, 0.22), "dir": Vector3(0, 0.6, 0.6), "n": 5, "size": Vector3(0.03, 0.4, 0.2), "up": 0.4, "col": EMBER, "power": [0.6, 0.6, 0.6, 1.0, 1.0]})
	return out
