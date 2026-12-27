extends "res://visuals/fx_kits/compactor.gd"
## Toaster: the tones do most of it. Scrap cubes are toast, and what flies off
## them is crumbs.

const Presses := preload("res://visuals/fx_kits/skins/presses.gd")


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.toast(), Presses.PLAIN, 0.78) if thing == "cube" else super(thing, team_col, rec)


func _scrap(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.2, aim := Vector3.ZERO) -> void:
	TossFx.fling(root, RiseFx.rock(), Color("B9702C"), Color("FFD08A"), n + ceili(n * 0.5), at, {"out": out, "up": up, "size": 0.14, "life": 0.6, "heat": 0.25, "metal": 0.0, "rough": 0.9, "aim": aim})


## Chrome doors with red-hot teeth, and the crumbs they knock loose.
func cone(at_cone, root: Node3D, _rec: Dictionary) -> bool:
	Presses.snap(root, at_cone, Presses.jaw("toaster", "C9D2DC", "3A3436", "FFB24A", 0.7), Presses.SHINE)
	var far: float = at_cone.length
	for i in 4:
		_scrap(root, Vector3(0, 0.6, far * (0.25 + 0.2 * i)), 3, 2.2, 3.2)
	_steam(root, [[Vector3(0.5, 0.3, far * 0.8), Vector3(0, 0.3, -2.4), 0.9, 0.03], [Vector3(-0.5, 0.3, far * 0.8), Vector3(0, 0.3, -2.4), 0.9, 0.04], [Vector3(0, 0.3, far * 0.5), Vector3(0, 0.4, -1.5), 0.8, 0.06]], 0.5, 0.35)
	return true
