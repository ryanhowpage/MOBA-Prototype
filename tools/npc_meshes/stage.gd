extends "res://tools/voyager_meshes/stage.gd"
## Renders sculpted NPC meshes for review: for each id the old parts and the
## new sculpt side by side (front three-quarter and back), and the pair at
## the game camera's height and angle.
##   xvfb-run -a godot --path . res://tools/npc_meshes/stage.tscn -- ids=minion_melee,tower out=/tmp/npc_renders
## (needs a display: run under xvfb-run with a Vulkan driver such as lavapipe)

const Catalog := preload("res://tools/npc_meshes/catalog.gd")
## How big each model is drawn in game (unit radius), so the pair is framed
## at its real size.
const SCALE := {"minion_melee": 0.45, "minion_caster": 0.4, "minion_cannon": 0.6, "minor_a": 0.55,
	"minor_a_leader": 0.8, "minor_b": 0.55, "minor_b_leader": 0.8, "minor_c": 0.55, "minor_c_leader": 0.8,
	"major": 1.2, "raider": 0.7, "raider_leader": 0.9, "sentinel": 1.1, "scrap_scout": 0.6,
	"scrap_scout_leader": 0.8, "prism_koi": 0.9, "salvage_hauler": 1.4, "salvage_drone": 0.7,
	"salvage_drone_last": 0.8, "relay_beast": 2.5}


func _ready() -> void:
	_out = "/tmp/npc_renders"
	_ids = Catalog.IDS
	super()


func _shot(name: String) -> void:
	for f in 4:
		await RenderingServer.frame_post_draw
	var path := _out.path_join(name + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _bounds(m: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	get_window().size = Vector2i(1200, 700)
	_stage()
	await get_tree().process_frame
	for id in _ids:
		var s: float = SCALE.get(id, 1.0)
		var old: Node3D = Catalog.build(id, false)[0]
		var new: Node3D = Catalog.build(id, true)[0]
		add_child(old)
		add_child(new)
		for m in [old, new]:
			m.scale = Vector3.ONE * s
			m.set_process(false)
			m.rotation_degrees.y = 30.0
		await get_tree().process_frame
		var bo := _bounds(new)
		var gap := maxf(bo.size.x, bo.size.z) * 0.62 + 0.2
		old.position.x = -gap
		new.position.x = gap
		await get_tree().process_frame
		var all := _bounds(old).merge(_bounds(new))
		var center := all.get_center()
		var span := maxf(all.size.x * 0.62, all.size.y * 1.05)
		_cam.fov = 30.0
		var d := span * 0.5 / tan(deg_to_rad(15.0)) * 1.2
		_cam.position = center + Vector3(0, 0.35, 1).normalized() * d
		_cam.look_at(center)
		await _shot(id + "_front")
		for m in [old, new]:
			m.rotation_degrees.y = 210.0
		await _shot(id + "_back")
		# Game camera: CameraRig.BASE_OFFSET (0, 17, 11) at zoom 0.6, fov 50,
		# cropped round the pair.
		for m in [old, new]:
			m.rotation_degrees.y = 20.0
		get_window().size = Vector2i(1920, 1080)
		_cam.fov = 50.0
		_cam.position = center * Vector3(1, 0, 1) + Vector3(0, 17, 11) * 0.6
		_cam.look_at(center * Vector3(1, 0, 1))
		for f in 4:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var w := clampi(int(all.size.x * 70.0) + 160, 300, 1900)
		var h := clampi(int(w * 0.6), 200, 1070)
		img = img.get_region(Rect2i(960 - w / 2, 540 - h / 2 - 30, w, h))
		img.save_png(_out.path_join("%s_game.png" % id))
		get_window().size = Vector2i(1200, 700)
		old.queue_free()
		new.queue_free()
		await get_tree().process_frame
	get_tree().quit()
