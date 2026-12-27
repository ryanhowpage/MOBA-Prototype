extends SceneTree
## Draws every ArtDirection surface pattern to art/surfaces/<kind>.png, which
## Voyagers load. Re-run after changing surface_art.gd here:
##   godot --headless --path . --script res://tools/surface_art_bake/bake.gd
## then `godot --headless --path . --import`.


const SurfaceArt := preload("res://tools/surface_art_bake/surface_art.gd")


func _init() -> void:
	for kind in ArtDirection.SURFACE_TILE:
		var img: Image = Callable(SurfaceArt, kind).call()
		var err := img.save_png("res://art/surfaces/%s.png" % kind)
		print("surface ", kind, " err=", err)
	quit()
