extends SceneTree
## Draws every ArtDirection surface pattern (except the default plates) to
## art/surfaces/<kind>.png, so Voyagers load them instead of drawing them on
## first use. Re-run after changing visuals/surface_art.gd:
##   godot --headless --path . --script res://tools/surface_art_bake/bake.gd
## then `godot --headless --path . --import`.


func _init() -> void:
	for kind in ArtDirection.SURFACE_TILE:
		if kind == "plates":
			continue
		var img: Image = Callable(SurfaceArt, kind).call()
		var err := img.save_png("res://art/surfaces/%s.png" % kind)
		print("surface ", kind, " err=", err)
	quit()
