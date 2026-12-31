extends Node
## Writes The Delta's ground outlines (drawn jungle blocks, base walls,
## lanes, camps, map edge) as JSON for tools/map_look/bake_delta.py, which
## turns them into the distance picture the map's shaders read
## (art/map/delta_field.png). Run it again whenever the layout changes:
##   godot --headless --path . res://tools/map_look/dump_delta.tscn -- /tmp/delta.json
##   python3 -I tools/map_look/bake_delta.py /tmp/delta.json art/map


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "/tmp/delta.json"
	var layout: TriangleLayout = load("res://data/map/triangle.tres")
	Game.reset()
	Game.team_count = 3
	Game.map_id = MatchSetup.MAP_DELTA
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	TriangleMap.build(world, layout)
	var blocks := []
	for poly in Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half):
		blocks.append(_points(poly))
	var walls := []
	for w in Game.walls.segments:
		walls.append([w.x, w.y, w.z, w.w])
	var lanes := []
	for i in Game.lanes.size():
		var strip := BaseWalls.strip_points(Game.lanes[i], layout, i)
		lanes.append(_points(LaneRibbon.centerline(strip, layout.lane_width, layout.lane_width * 0.5)))
	var camps := []
	for c in Game.map_info["camps"]:
		camps.append([c.global_position.x, c.global_position.z])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"wide": DeltaLook.FIELD_SIZE.x, "deep": DeltaLook.FIELD_SIZE.y, "key": DeltaLook.layout_key(layout), "blocks": blocks, "walls": walls,
		"wall_half": Game.walls.half, "lanes": lanes, "lane_half": layout.lane_width * 0.5, "camps": camps,
	}))
	f.close()
	print("wrote ", path, " key ", DeltaLook.layout_key(layout))
	get_tree().quit()


func _points(poly: PackedVector2Array) -> Array:
	var out := []
	for p in poly:
		out.append([p.x, p.y])
	return out
