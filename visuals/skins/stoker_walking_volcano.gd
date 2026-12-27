extends SkinKit
## Walking Volcano (Flagship): cold rock, first cracks, eruption. Ability
## effects: visuals/fx_kits/skins/stoker_walking_volcano.gd.

const FIRE := ["E0720E", "FFB02A", "FFF0B4"]
const SMOKE := ["3A3634", "8A827A", "C8C0B460"]
const ASH := ["6A645E", "B0A89C", "E8E0D4"]


func _init() -> void:
	glow = "FFB03A"
	forms = 3
	colors = {
		"Q": ["FFB02A", "FFF0B4"],
		"W": ["FFA41E", "FFE08A"],
		"E": ["FFC04A", "FFF2D0"],
		"R": ["FF9E1A", "FFE08A"],
		"passive": ["FFB02A", "FFE8A8"],
	}
	moments = ["sink", "pulse", "detonate"]
	stuff = ["stone", "fire"]
	# kill = "walking_volcano"
	body_fx_forms = [
		# Asleep: one thread of smoke past the lid.
		{"fx": [_smoke(3, 0.05, 0.4), _hearth(0.0), _steam()]},
		{"fx": [_smoke(5, 0.11, 0.7), _fire(3, 0.03, Vector3(0.14, 0.24, 1), 0.6), _hearth(0.35), _steam(),
			{"kind": "gas", "each": ["_palms"], "always": true, "at": Vector3(-0.05, 0.22, 0), "n": 3, "size": Vector3(0.05, 0.5, 0.3), "up": 0.7, "col": SMOKE, "power": [0.5, 0.1, 0.1, 0.1, 0.4], "set": {"life": 1.6, "dense": 0.3}}]},
		{"fx": [_smoke(6, 0.13, 0.7), _fire(5, 0.05, Vector3(0.24, 0.5, 1), 1.0), _hearth(0.6), _steam(),
			{"kind": "mote", "on": "_crater", "at": Vector3(0, 0.05, 0), "n": 12, "ring": 0.05, "size": Vector3(0.036, 0.9, 0.5), "up": -0.7, "col": FIRE, "power": [0.8, 0.3, 0.6, 0.8, 1.0], "keys": {"R": 2.0}, "set": {"life": 1.3}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 1.1, 0), "dir": Vector3.DOWN, "n": 7, "ring": 0.35, "size": Vector3(0.022, 0.7, 0.4), "up": 0.0, "col": ASH, "power": [0.6, 0.3, 0.2, 0.2, 0.5], "set": {"life": 2.2}}]},
	]


func _smoke(n: int, wide: float, dense: float) -> Dictionary:
	return {"kind": "gas", "on": "_crater", "at": Vector3(0, 0.02, 0.02), "n": n, "size": Vector3(wide, 0.9, 0.4), "up": 0.8, "col": SMOKE, "power": [dense, 0.2, 0.1, 0.2, dense], "set": {"life": 2.0, "dense": 0.4}}


func _fire(n: int, ring: float, size: Vector3, power: float) -> Dictionary:
	return {"kind": "flame", "on": "_crater", "at": Vector3(0, -0.04, 0.02), "n": n, "ring": ring, "size": size, "up": 0.8, "grow": 0.4, "col": FIRE,
		"power": [power, 0.15, 0.3, 0.3, 0.5], "keys": {"Q": 1.3, "E": 0.8, "R": 2.2}}


## The hearth in the cone's back: it blazes when he burns the pile.
func _hearth(power: float) -> Dictionary:
	return {"kind": "flame", "on": "_fire", "at": Vector3(0, -0.05, -0.1), "dir": Vector3(0, 1, -0.6), "n": 4, "ring": 0.06, "size": Vector3(0.16, 0.32, 1), "up": 0.7, "grow": 0.3, "col": FIRE,
		"power": [power, 0.0, 0.0, 0.0, 0.2], "keys": {"R": 2.0}}


func _steam() -> Dictionary:
	return {"kind": "gas", "on": "_crater", "at": Vector3(0, 0.02, 0.02), "n": 9, "size": Vector3(0.14, 1.4, 0.7), "up": 0.4, "col": ["B8AEA0", "F0E8DC", "FFFFFF60"], "power": [0.0], "keys": {"E": 1.6}, "set": {"life": 0.9, "dense": 0.7}}
