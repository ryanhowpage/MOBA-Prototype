extends "res://tests/minion_anim_capture.gd"
## Films every minion death (MinionDeath), for a look (needs a display):
##   godot --path . --fixed-fps 30 res://tests/minion_death_stage.tscn -- /tmp/shots
## Columns: plain, thrown, burned, burned and thrown, shattered. Rows: melee,
## caster, cannon. Saves frames/NNN.png 15 to a second.

const WAYS := [{}, {"push": Vector2(0.8, 0.6)}, {"way": 1}, {"way": 1, "push": Vector2(0.8, 0.6)}, {"way": 2}]
const FRAMES := 30


func _run() -> void:
	get_window().size = Vector2i(1120, 630)
	AbilityFx.force = true
	Game.world = self
	var anims := []
	for row in KINDS.size():
		for col in WAYS.size():
			var m := _model(KINDS[row], BLUE if row != 1 else RED, Vector3(col * 3.4 - 7.4, 0, row * 3.0 - 3.6))
			m.rotation_degrees.y = -70.0
			anims.append([_anim(m), WAYS[col]])
	_look(Vector3(0, 0, -0.4), 15.5, 52.0)
	_cam.fov = 45
	await _frames(3)
	DirAccess.make_dir_recursive_absolute(_dir.path_join("frames"))
	for f in FRAMES:
		if f == 2:
			for e in anims:
				NpcFx.death(self, e[0]._rig.global_position, e[0].kind, e[0].team_color, RADIUS[e[0].kind])
				e[0].die_in(self, e[1])
				e[0].set_process(true)
		for k in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir.path_join("frames/%03d.png" % f))
	get_tree().quit()
