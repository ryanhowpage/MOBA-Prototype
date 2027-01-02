extends Node
## Takes the pictures of Holdout's enemies that the break window shows
## (ui/holdout_break.gd), from the game's own models in red, and saves them as
## art/holdout/foes/<id>.png. Run it again when a model changes:
##   godot --path . res://tools/holdout_maps/foe_pictures.tscn

const SIDE := 224


func _ready() -> void:
	var red := Game.team_color(Game.TEAM_RED)
	for id: String in HoldoutRules.FOE_NAMES:
		var shot := ModelPicture.new()
		shot._model = _model(id, red)
		shot._cam.set_meta("view", Vector3(0.6, 0.5, 1.0))
		add_child(shot)
		shot.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := shot.get_texture().get_image()
		img.fix_alpha_edges()
		img.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://art/holdout/foes/%s.png" % id)
		print("saved ", id)
		shot.queue_free()
	get_tree().quit()


func _model(id: String, red: Color) -> Node3D:
	match id:
		"grunt":
			return NpcModels.lane_creep("melee", red)
		"gunner":
			return NpcModels.lane_creep("caster", red)
		"cannon":
			return NpcModels.lane_creep("cannon", red)
		"super":
			return NpcModels.lane_creep("melee", red, Minion.SUPER_LOOK)
		"walker":
			return CalldownFx.walker_model(red)
		"salvage_drone":
			return NpcModels.salvage_drone()
		"mite":
			return NpcModels.jungle("minor_a")
	return NpcModels.jungle(id)
