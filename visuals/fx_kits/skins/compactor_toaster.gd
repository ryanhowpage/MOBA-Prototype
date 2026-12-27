extends "res://visuals/fx_kits/compactor.gd"
## Toaster: the tones do most of it. Scrap cubes are toast, and what flies off
## them is crumbs.

const Presses := preload("res://visuals/fx_kits/skins/presses.gd")


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.toast(), Presses.PLAIN, 0.78) if thing == "cube" else super(thing, team_col, rec)


func _scrap(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.2, aim := Vector3.ZERO) -> void:
	TossFx.fling(root, RiseFx.rock(), Color("B9702C"), Color("FFD08A"), n + ceili(n * 0.5), at, {"out": out, "up": up, "size": 0.14, "life": 0.6, "heat": 0.25, "metal": 0.0, "rough": 0.9, "aim": aim})
