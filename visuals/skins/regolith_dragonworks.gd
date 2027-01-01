extends SkinKit
## Dragonworks (Flagship). It grows with the ultimate: smoke at first, a cough
## of flame as a drake, and a burning throat and stacks as an ember dragon,
## whose wing edges light with Core Drill's third rank.

const SMOKE := ["1C1A1C", "6E6864", "C8B8A000"]
const FIRE := ["D9620C", "FF9A3A", "FFE9A8"]


func _init() -> void:
	glow = "FFC24A"
	forms = 3
	colors = {
		"Q": ["FF9A3A", "FFE0A0"],
		"W": ["F2A23A", "FFE273"],
		"E": ["35C8C0", "FFD98A"],
		"R": ["FF9632", "FFEC90"],
		"passive": ["FFB84A", "FFF0C8"],
	}
	moments = ["pulse", "launch", "crater"]
	stuff = ["fire", "plate"]
	kill = "dragon_claws"
	body_fx_forms = [_breath(0.7, 0.42, 0.0), _breath(0.9, 0.5, 0.0), _breath(1.0, 0.6, 1.0)]


## What it gives off: `smoke` strong from the stacks, puffs `snort` long from
## the nostrils, and with `fire` a throat and stacks that burn all match.
func _breath(smoke: float, snort: float, fire: float) -> Dictionary:
	var fx := [
		{"kind": "gas", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0.02, 0.05), "n": 6, "size": Vector3(0.12, 0.85, 0.48), "up": 0.8, "col": SMOKE,
			"power": [smoke, 0.2, 0.0, 0.2, 0.6], "set": {"life": 1.8, "dense": 0.45}},
	]
	for side in [1.0, -1.0]:
		fx.append({"kind": "gas", "on": "_snout", "at": Vector3(0.1 * side, 0.13, 0.53 + 0.15 * smoke), "dir": Vector3(0.4 * side, 0.35, 0.85), "n": 6, "size": Vector3(0.05, snort, 0.2),
			"up": 0.55, "col": SMOKE, "power": [0.45, 0.0, 0.5, 0.6, 0.6], "set": {"life": 1.8, "dense": 0.45}})
	if fire <= 0.0:
		# Only a cough of flame, when it bites or casts (not the hatchling's).
		if smoke > 0.8:
			fx.append(_flame("_jaw", Vector3(0, 0.02, 0.5), Vector3(0, -0.15, 1), Vector3(0.24, 0.55, 1), 0.12, [0.0, 0.0, 0.25, 0.9, 0.8]))
		return {"fx": fx}
	fx.append(_flame("_jaw", Vector3(0, 0.02, 0.5), Vector3(0, -0.15, 1), Vector3(0.28, 0.6, 1), 0.12, [0.85, 0.0, 0.3, 0.8, 0.9]))
	for cap in ["_cap_l", "_cap_r"]:
		fx.append(_flame(cap, Vector3(0, -0.03, 0.05), Vector3.UP, Vector3(0.2, 0.44, 1), 0.7, [0.8, 0.0, 0.2, 0.3, 0.7]))
	# The wing edges, for Core Drill's third rank.
	for hand in ["_hand_l", "_hand_r"]:
		var side := 1.0 if hand == "_hand_l" else -1.0
		for at: Vector3 in [Vector3(0.58, 0.03, -0.1), Vector3(0.6, -0.31, -0.15), Vector3(0.39, -0.61, -0.15)]:
			var row := _flame(hand, at * Vector3(side, 1, 1), Vector3(0.55 * side, 0.5, -0.3), Vector3(0.24, 0.42, 1), 0.75, [0.85, 0.3, 0.2, 0.2, 0.4])
			row["of"] = "_embers"
			fx.append(row)
	fx.append({"kind": "mote", "on": "_jaw", "at": Vector3(0, 0.05, 0.4), "dir": Vector3(0, 0.3, 1), "n": 6, "size": Vector3(0.04, 0.55, 0.3), "up": 0.7, "col": ["FF7A1A", "FFB03A", "FFF0B0"],
		"power": [0.5, 0.0, 0.4, 0.8, 1.0], "set": {"life": 0.9}})
	return {"fx": fx}


func _flame(on: String, at: Vector3, dir: Vector3, size: Vector3, up: float, power: Array) -> Dictionary:
	return {"kind": "flame", "on": on, "at": at, "dir": dir, "n": 3, "ring": 0.035, "size": size, "up": up, "grow": 0.35, "col": FIRE, "power": power}
