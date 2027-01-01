extends Node
## Bakes the top-down capture behind the painted minimap art. Starts a match
## on one map, hides every unit (the minimap draws those as live marks),
## renders the ground straight down through an orthographic camera that
## covers exactly the minimap's area (Game.map_half + Minimap.MARGIN), and
## saves it as <out>/<map>_raw.png with <out>/<map>_raw.json (the area).
## tools/minimap_art/paint_minimap.py turns that into art/minimap/<map>.png.
## Needs a window (not --headless), e.g. under xvfb:
##   godot --path . res://tools/minimap_art/bake_minimap.tscn -- prime /tmp/minimap
## Maps: prime, spire, delta (one per run).

## Width of the raw capture in pixels (the height follows the map's shape).
const WIDTH := 1400

var _map := MatchSetup.MAP_PRIME
var _dir := "/tmp/minimap"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_map = args[0]
	if args.size() > 1:
		_dir = args[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_map = _map
	if _map == MatchSetup.MAP_DELTA:
		setup.mode = MatchSetup.Mode.THREE_TEAMS
		Game.picked_team_size = 3
	else:
		setup.mode = MatchSetup.Mode.CLASSIC
		Game.picked_team_size = 5 if _map == MatchSetup.MAP_PRIME else 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	print("map ", Game.map_id, " half ", Game.map_half)
	var half: Vector2 = Game.map_half + Minimap.MARGIN
	# Freeze the match so nothing (fog, spawns, the units' own visibility
	# updates) changes what was hidden, then hide every unit: units are live
	# marks on the minimap, never part of the art.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	# No fog of war in the art: the minimap shades unseen ground itself.
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if n is FogOverlay:
			n.visible = false
	for m in FogOverlay.tinted:
		if is_instance_valid(m):
			m.set_shader_parameter("fog_alpha", 0.0)
	for u in Game.units:
		if is_instance_valid(u) and u is Node3D:
			u.visible = false
	for g in ["tower_ruins", "no_minimap"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D:
				n.visible = false
	# The Spire's Beacon moves during the match: the minimap marks it live.
	var beacon := Game.reactor()
	if beacon != null and not beacon.sites.is_empty():
		beacon.visible = false
	# Calmer snow on the Spire, so the brush and cover stand out.
	var deck := get_tree().root.find_child("SpireDeck", true, false) as MeshInstance3D
	if deck != null:
		deck.material_override.set_shader_parameter("frost_col", SpireLook.DECK.lerp(SpireLook.FROST, 0.45))
		for b in get_tree().root.find_child("JungleBlocks", true, false).get_children():
			b.material_override.set_shader_parameter("snow", 0.0)
	var vp := SubViewport.new()
	var h := int(round(WIDTH * half.y / half.x))
	vp.size = Vector2i(WIDTH, h)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.world_3d = get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = half.x * 2.0
	cam.near = 1.0
	cam.far = 300.0
	vp.add_child(cam)
	get_tree().root.add_child(vp)
	# Straight down, +x to the right and +z down the image, like Minimap.to_map.
	cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, 80, 0))
	cam.current = true
	await _frames(12)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(_dir.path_join(_map + "_raw.png"))
	var f := FileAccess.open(_dir.path_join(_map + "_raw.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"map": _map, "half_x": half.x, "half_z": half.y, "w": WIDTH, "h": h}))
	f.close()
	print("saved ", _map, " ", img.get_size())
	get_tree().paused = false
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
