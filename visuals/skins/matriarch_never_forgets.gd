extends SkinKit
## Never Forgets (Flagship): old stone, gold in the cracks, every name. Stone
## dust runs off her at first; at the end the lamps on her seat burn.


func _init() -> void:
	forms = 3
	glow = "FFDC9A"
	colors = {
		"Q": ["E6BC6C", "FFF1D0"],
		"W": ["EBCF94", "FFFAE8"],
		"E": ["D9B070", "FFE6B0"],
		"R": ["E2B45C", "FFF0CC"],
		"passive": ["DDB878", "FFF0D0"],
	}
	moments = ["halo", "bloom", "crater"]
	stuff = ["light", "lamp"]
	kill = "mended_edges"
	body_fx_forms = [
		{"fx": [_motes(0.45, ["7A746A", "BDB4A4", "E6DECE"], Vector3.DOWN, 0.2)]},
		{"fx": [_motes(0.55, ["B07A24", "FFCB62", "FFF6DC"], Vector3.UP, 0.5)]},
		{"fx": [_motes(0.8, ["C08A34", "FFDC94", "FFFBEE"], Vector3.UP, 0.6), _lamp(0), _lamp(1)]},
	]


func _motes(power: float, col: Array, way: Vector3, up: float) -> Dictionary:
	return {"kind": "mote", "on": "_body", "at": Vector3(0, 0.25, 0), "dir": way, "n": 8, "size": Vector3(0.028, 0.8, 0.62), "up": up,
		"col": col, "power": [power, 0.6, 0.4, 0.7, 0.8], "set": {"life": 1.9}}


func _lamp(i: int) -> Dictionary:
	return {"kind": "flame", "on": "_flames[%d]" % i, "at": Vector3.ZERO, "n": 3, "ring": 0.01, "size": Vector3(0.1, 0.2, 1), "up": 0.8, "trail": 0.05,
		"col": ["FFFBEE", "FFC24A", "B87818"], "power": [0.8, 0.6, 0.3, 0.4, 0.3]}
