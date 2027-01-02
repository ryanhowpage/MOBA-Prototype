extends ServerMain
## Verify every map against a fresh build. To regenerate after a map edit:
## godot --headless --path . res://tests/wall_graph_smoke.tscn -- --bake
## Commit the new data/walls/*.res files and remove superseded hashes.

var _bake := false
var _failures := 0


func _ready() -> void:
	_check_maps.call_deferred()


func _check_maps() -> void:
	_bake = "--bake" in OS.get_cmdline_user_args()
	if _bake and DirAccess.make_dir_recursive_absolute(LaneWallGraph.DIR) != OK:
		push_error("Cannot create " + LaneWallGraph.DIR)
		get_tree().quit(1)
		return
	LaneWalls._rebuild_graphs = true
	_warm_up_maps()
	_check_holdout()
	LaneWalls._rebuild_graphs = false
	LaneWalls._graph_cache.clear()
	get_tree().quit(1 if _failures > 0 else 0)


func _build_map(size: int, systems := true, map := "") -> void:
	LaneWalls._graph_cache.clear()
	super(size, systems, map)
	if LaneWalls._graph_cache.is_empty():
		push_error("No wall graph built for " + map)
		_failures += 1
	_compare(map)


## Holdout's maps: each place their doors can be has walls of its own.
func _check_holdout() -> void:
	for m in HoldoutRules.get_rules().maps:
		if not m.built():
			continue
		LaneWalls._graph_cache.clear()
		Game.map_id = m.map_id()
		var world := Node3D.new()
		add_child(world)
		HoldoutMap.build(world, m, HoldoutRules.get_rules().reactor)
		_compare(m.map_id())
		world.queue_free()


func _compare(map: String) -> void:
	for key in LaneWalls._graph_cache:
		var fresh: LaneWallGraph = LaneWalls._graph_cache[key]
		var path := LaneWallGraph.path_for(key)
		if _bake and ResourceSaver.save(fresh, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not save " + path)
			_failures += 1
			continue
		var saved := LaneWallGraph.read(key)
		if saved == null or saved.nodes.to_byte_array() != fresh.nodes.to_byte_array() or saved.dist.to_byte_array() != fresh.dist.to_byte_array():
			push_error("%s: missing or stale %s. Run wall_graph_smoke.tscn -- --bake" % [map, path])
			_failures += 1
		else:
			print("PASS %s: %s matches all %d nodes and %d distances bit for bit" % [map, path, fresh.nodes.size(), fresh.dist.size()])
