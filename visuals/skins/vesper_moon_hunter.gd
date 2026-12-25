extends SkinKit
## Moon Hunter (Flagship). The moon behind her fills as the match goes on, and
## what falls off it with each form: motes of light, then more of them.

const MOONLIGHT := ["3A5FD0", "A8C0FF", "F6FAFF"]


func _init() -> void:
	glow = "9FC6FF"
	forms = 3
	tones = ["A8C0FF", "F4F8FF"]
	moments = ["beam", "launch", "ascend"]
	stuff = ["light", "arrow"]
	kill = "moonrise"
	body_fx_forms = [_moonlight(5, 0.45), _moonlight(9, 0.6), _moonlight(14, 0.72)]


## `n` motes that drift down from a moon `r` m wide.
func _moonlight(n: int, r: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "_moon", "n": n, "size": Vector3(0.045, 0.7, r), "up": -0.5, "col": MOONLIGHT,
			"power": [0.7, 0.1, 0.3, 0.4, 0.8], "keys": {"R": 1.4}, "set": {"life": 2.2}},
	]}
