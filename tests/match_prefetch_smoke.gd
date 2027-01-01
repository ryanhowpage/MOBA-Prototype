extends Node
## Headless test: what the loading screen works on in the background
## (MatchPrefetch, late mesh LODs, the map grade) comes out the same as when
## it is done on the spot.
## Run with: godot --headless --path . res://tests/match_prefetch_smoke.tscn

var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _ready() -> void:
	var rows := [[load("res://data/astronaut.tres"), load("res://data/keel.tres")], [load("res://data/rivet.tres")]]
	for map_id in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		var missing := []
		for path in MatchPrefetch.paths(rows, map_id):
			if not ResourceLoader.exists(path):
				missing.append(path)
		check(missing.is_empty(), "every file asked for on %s exists %s" % [map_id, missing])

	var before := {}
	for id in PostFx.GRADES:
		before[id] = _layers(PostFx.lut(id))
	PostFx._luts.clear()
	MatchPrefetch.start(rows, MatchSetup.MAP_DELTA)
	MatchPrefetch.start(rows, MatchSetup.MAP_DELTA)
	for id in PostFx.GRADES:
		PostFx.prepare(id)
	var same := true
	for id in PostFx.GRADES:
		same = same and _layers(PostFx.lut(id)) == before[id]
	check(same, "a map grade worked out ahead is the same table")
	var plates: Image = preload("res://tools/surface_art_bake/surface_art.gd").plates()
	plates.generate_mipmaps()
	# Godot 4.8 rounds colors to bytes where 4.7 cut them off, and the picture was drawn on 4.7: one shade of 255 is the same.
	check(_most_apart(ArtDirection.detail_texture().get_image().get_data(), plates.get_data()) <= 1, "the hull surface drawn ahead is the same image")
	var kit := FxKit.of("keel:Q")
	check(kit != null and kit.shader != null, "a kit read ahead loads as usual")
	MatchPrefetch.collect()
	check(MatchPrefetch._asked.is_empty() and MatchPrefetch._kept.size() > 0 and ResourceLoader.has_cached(SculptedBody.DIR + "rivet.res"),
		"the files read ahead stay ready")
	check(MatchPrefetch._kept.all(func(r): return r != null), "every one of them was read")

	ArtDirection.lods_when_headless = true
	var ball := SphereMesh.new()
	ball.radial_segments = 32
	ball.rings = 16
	var arrays := ball.get_mesh_arrays()
	arrays[Mesh.ARRAY_TANGENT] = null
	var now := ArtDirection.lod_mesh(arrays)
	ArtDirection.lods_later()
	var late := ArtDirection.lod_mesh(arrays)
	var paint := StandardMaterial3D.new()
	late.surface_set_material(0, paint)
	var full := _surface(late)
	ArtDirection.finish_lods()
	check(_surface(now).get("lods", []).size() > 0, "the test ball has distance levels")
	check(full.get("lods", []).is_empty() and late.get_surface_count() == 1, "a late mesh first draws at full detail")
	check(_surface(late).lods == _surface(now).lods and late.surface_get_arrays(0) == now.surface_get_arrays(0),
		"and ends up with the same shape and levels")
	check(late.surface_get_material(0) == paint and late.get_aabb() == now.get_aabb(), "keeping its material and size")
	check(ArtDirection._late_lods.is_empty() and not ArtDirection._lods_later, "nothing is left waiting")
	ArtDirection.lods_when_headless = false

	print("MATCH PREFETCH SMOKE %s" % ("PASSED" if failed == 0 else "FAILED: %d" % failed))
	get_tree().quit(failed)


func _layers(tex: ImageTexture3D) -> Array:
	return tex.get_data().map(func(img: Image) -> PackedByteArray: return img.get_data())


func _surface(mesh: ArrayMesh) -> Dictionary:
	return RenderingServer.mesh_get_surface(mesh.get_rid(), 0)


## The largest difference between two pictures' bytes; 255 when their sizes differ.
func _most_apart(a: PackedByteArray, b: PackedByteArray) -> int:
	if a.size() != b.size():
		return 255
	var most := 0
	for i in a.size():
		most = maxi(most, absi(a[i] - b[i]))
	return most
