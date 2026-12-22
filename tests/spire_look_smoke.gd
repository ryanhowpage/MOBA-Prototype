extends Node
## Checks The Spire's look (map/looks/spire.gd): the machinery stays on its
## cover block and low enough to hide nobody, the reeds stay inside the brush
## and below knee height, the fog of war covers the whole deck, and a server
## (Game.presentation off) builds none of it.
##   godot --headless --path . res://tests/spire_look_smoke.tscn

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	if not ok:
		_fails += 1


func _ready() -> void:
	var map := Node3D.new()
	add_child(map)
	var info := LaneMap.build(map)
	_machinery(map)
	_reeds(map)
	var deck := map.find_child("SpireDeck", true, false) as MeshInstance3D
	var fog: Vector2 = info["fog_size"]
	_check(deck != null and deck.mesh.size.is_equal_approx(fog), "the fog of war covers exactly the deck (%s)" % fog)
	var used := {}
	for n in map.find_children("*", "GeometryInstance3D", true, false):
		used[n.material_override] = true
	var idle := FogOverlay.tinted.filter(func(m: Material) -> bool: return not used.has(m)).size()
	_check(idle == 0, "no replaced material keeps getting fog updates (%d)" % idle)
	map.free()

	Game.presentation = false
	var bare := Node3D.new()
	add_child(bare)
	LaneMap.build(bare)
	var made := 0
	for nm in ["SpireDeck", "SpireSlab", "SpireLane", "SpireClouds", "SpireCover", "FrostReeds*", "SpireStruts", "SpireDishes"]:
		made += bare.find_children(nm, "", true, false).size()
	_check(made == 0, "a server builds none of the art (%d nodes)" % made)
	bare.free()
	Game.presentation = true

	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


## Every winch and vent sits inside the walking outline of one block.
## (Placements come from SpireLook: a headless MultiMesh keeps no transforms.)
func _machinery(map: Node3D) -> void:
	var blocks := LaneMap.cover_blocks()
	var spots := SpireLook.machine_spots(blocks, LaneMap.COVER_HEIGHT)
	var count := 0
	var inside := true
	var top := 0.0
	for nm: String in spots:
		var mmi := map.find_child(nm, true, false) as MultiMeshInstance3D
		_check(mmi != null and mmi.multimesh.instance_count == spots[nm].size(), "%s is built once for each of its spots" % nm)
		if mmi == null:
			continue
		var box := mmi.multimesh.mesh.get_aabb()
		for at: Transform3D in spots[nm]:
			count += 1
			var b := at * box
			top = maxf(top, b.end.y)
			var held := false
			for poly in blocks:
				held = held or _holds(poly, b)
			inside = inside and held
	_check(count == blocks.size(), "every cover block carries one machine (%d of %d)" % [count, blocks.size()])
	_check(inside, "no machine hangs over the edge of its block")
	_check(top <= LaneMap.COVER_HEIGHT + 1.4, "the machines stay low (top at %.2f m)" % top)


func _holds(poly: PackedVector2Array, b: AABB) -> bool:
	for c in [Vector2(b.position.x, b.position.z), Vector2(b.end.x, b.position.z), Vector2(b.end.x, b.end.z), Vector2(b.position.x, b.end.z)]:
		if not Geometry2D.is_point_in_polygon(c, poly):
			return false
	return true


func _reeds(map: Node3D) -> void:
	var beds := map.find_children("FrostReeds*", "MultiMeshInstance3D", true, false)
	_check(beds.size() == Game.clouds.size(), "every brush has reeds (%d of %d)" % [beds.size(), Game.clouds.size()])
	var box: AABB = beds[0].multimesh.mesh.get_aabb()
	var inside := true
	var top := 0.0
	for poly in Game.clouds:
		for at: Transform3D in SpireLook.reed_spots(poly):
			top = maxf(top, (at * box).end.y)
			inside = inside and Geometry2D.is_point_in_polygon(Vector2(at.origin.x, at.origin.z), poly)
	_check(inside, "every reed tuft grows inside its brush")
	_check(top > 0.0 and top < 1.0, "the reeds stay under 1 m (%.2f m)" % top)
