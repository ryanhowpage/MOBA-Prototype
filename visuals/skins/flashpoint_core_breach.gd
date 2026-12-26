extends SkinKit
## Core Breach (Flagship): Flashpoint's reactor with one warning light, cracked,
## and wide open. Ability effects: visuals/fx_kits/skins/flashpoint_core_breach.gd.

const CORE := ["1E8FC8", "8FE8FF", "FFFFFF"]
const STEAM := ["8CB8C8", "D8F2FA", "FFFFFF60"]


func _init() -> void:
	glow = "8FE8FF"
	forms = 3
	colors = {
		"passive": ["7FE4FF", "F0FCFF"],
		"Q": ["6EDCFF", "E6FAFF"],
		"W": ["8AE6FF", "FFFFFF"],
		"E": ["7AE0FF", "FFD25A"],
		"R": ["6ADAFF", "FFFFFF"],
	}
	moments = ["pulse", "implode", "detonate"]
	stuff = ["plasma", "plate"]
	kill = "core_breach"
	var quiet := ["_ball", "_flames[0]", "_flames[1]"]
	body_fx_forms = [
		{"hide": quiet, "fx": [_orb("_ball", 0.24, 0.5), _stacks(0.45)]},
		{"hide": quiet, "fx": [_orb("_ball", 0.29, 1.1), _stacks(0.9), _sparks("torso", Vector3(0, 0.45, 0.2), 0.8),
			{"kind": "arc", "on": "torso", "at": Vector3(0.18, 0.62, 0.2), "to": "torso", "to_at": Vector3(-0.12, 0.28, 0.24), "size": Vector3(0.05, 0.1, 1), "n": 2, "col": CORE, "power": [0.6, 0.2, 0.8, 0.8, 1.0]}]},
		{"hide": quiet, "fx": [_orb("_heart", 0.23, 1.6), _sparks("_heart", Vector3.ZERO, 1.0),
			{"kind": "flame", "on": "_heart", "n": 5, "ring": 0.05, "size": Vector3(0.24, 0.40, 1), "up": 0.7, "col": CORE, "power": [0.5, 0.2, 0.5, 0.7, 0.9]}]},
	]


func _orb(on: String, r: float, extra: float) -> Dictionary:
	return {"kind": "orb", "on": on, "scaled": on == "_ball", "size": Vector3(r, 0, 0), "extra": extra, "col": CORE, "power": [1.0, 0.0, 0.5, 0.6, 0.4]}


func _sparks(on: String, at: Vector3, power: float) -> Dictionary:
	return {"kind": "mote", "on": on, "at": at, "n": 9, "ring": 0.08, "size": Vector3(0.04, 0.6, 0.3), "up": 0.2, "col": CORE, "power": [power, 0.3, 0.6, 0.8, 1.0], "set": {"life": 1.0}}


func _stacks(power: float) -> Dictionary:
	return {"kind": "gas", "each": ["_flames[0]", "_flames[1]"], "always": true, "at": Vector3(0, 0.02, 0), "n": 5, "size": Vector3(0.10, 0.8, 0.4), "up": 0.8, "col": STEAM,
		"power": [power, 0.1, 0.1, 0.2, 0.8], "set": {"life": 1.6, "dense": 0.4}}
