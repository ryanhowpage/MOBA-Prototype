extends SkinKit
## Mother Lode (Flagship). The rock opens with the ultimate: one stone, crystal arms,
## a walking geode.

const DUST := ["4A3A2C", "9A8468", "CDB89A00"]
const VIOLET := ["7A2FC0", "C48AFF", "FFFFFF"]


func _init() -> void:
	glow = "C080FF"
	forms = 3
	colors = {
		"Q": ["B060F0", "F2D6FF"],
		"W": ["A84CEC", "E8C8FF"],
		"E": ["BC78F5", "F8E8FF"],
		"R": ["AA50F0", "F4DCFF"],
		"passive": ["B870F2", "F6E4FF"],
	}
	moments = ["stack", "fold", "shatter"]
	stuff = ["rock", "crystal"]
	kill = "crystal_growth"
	body_fx_forms = [_dust(true, 0.3), _dust(false, 0.6), _dust(false, 1.0)]


## Plain dust from the coat (`plain`), and glints off the stone, the rifle"s
## round and, more with each form, the crystal on his back.
func _dust(plain: bool, shine: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "_gun", "of": "_crystal", "at": Vector3(0, 0, 1.64), "n": 7, "ring": 0.04, "size": Vector3(0.04, 0.32, 0.22), "up": 0.5, "col": VIOLET, "power": [0.8, 0.0, 0.5, 0.6, 0.6], "set": {"life": 1.1}},
	]
	if plain:
		fx.append({"kind": "gas", "on": "hips", "at": Vector3(0, -0.45, -0.05), "n": 4, "ring": 0.12, "size": Vector3(0.05, 0.3, 0.26), "up": 0.3, "col": DUST, "power": [0.1, 0.5, 0.0, 0.2, 0.4], "set": {"life": 1.4, "dense": 0.35}})
	else:
		fx.append({"kind": "mote", "on": "_gems_back", "at": Vector3(0, 0.05, -0.12), "dir": Vector3(0, 0.6, -0.8), "n": 7, "ring": 0.12, "size": Vector3(0.035, 0.45, 0.3), "up": 0.4, "col": VIOLET, "power": [shine * 0.7, 0.1, 0.1, 0.5, 0.8], "set": {"life": 1.8}})
	return {"hide": ["_dust[0]", "_dust[1]", "_dust[2]", "_dust[3]", "_dust[4]"], "fx": fx}
