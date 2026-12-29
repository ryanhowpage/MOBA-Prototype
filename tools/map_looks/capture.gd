extends Node
## Renders the pictures of the map looks (art/map_looks/<id>.jpg) that the
## Profile shows. Needs a display, not --headless:
##   godot --path . --resolution 1280x720 res://tools/map_looks/capture.tscn -- /tmp/shots [prime|delta|spire]
## Loads one map (Relay Prime unless told), then saves it, without fog, in its own light
## (default.png) and in every look. For the game, keep Relay Prime's as
## 640 x 360 JPG files; the others are there to check a new look on.

var _dir := "/tmp"
var _map := MatchSetup.MAP_PRIME


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a in MatchSetup.MAPS:
			_map = a
		else:
			_dir = a
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	seed(7)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _map == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 3 if _map == MatchSetup.MAP_SPIRE else 5
	get_tree().change_scene_to_file("res://main.tscn")
	while Game.player == null or Game.offline_loading:
		await get_tree().process_frame
	var lane: Lane = Game.lanes[mini(2, Game.lanes.size() - 1)] if _map == MatchSetup.MAP_PRIME else Game.lanes[0]
	Game.player.global_position = lane.point_at(lane.length() * 0.3)
	Game.player._last_pos = Game.player.global_position
	await _frames(12)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	# Hiding the plane alone leaves walls and rocks shaded by the sight texture.
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if n is FogOverlay:
			n.visible = false
			n.fog_alpha = 0.0  # Also keep newly registered materials clear.
	for m in FogOverlay.tinted:
		if is_instance_valid(m):
			m.set_shader_parameter("fog_alpha", 0.0)
	get_viewport().get_camera_3d().zoom = 1.5
	var main := get_tree().current_scene
	for id: String in ["default"] + Cosmetics.catalog().map.keys():
		MapSkin.apply(main, id)
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%s.png" % [_map, id]))
		print("saved ", id)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
