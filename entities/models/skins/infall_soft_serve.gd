extends "res://entities/models/infall.gd"
## Soft Serve, a skin for Infall: her own moves, with a disc of caramel. The
## sprinkles ride on `_rocks` (tools/voyager_meshes/skins/infall_soft_serve.py).


func _build() -> void:
	super()
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], [Color("8a4a12"), Color("eaa040"), Color("fff0d0")][i])
