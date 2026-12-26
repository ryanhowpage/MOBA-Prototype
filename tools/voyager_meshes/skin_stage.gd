extends "res://tools/voyager_meshes/stage.gd"
## One review sheet per higher tier skin: the default look and the skin side by
## side from the front and back, a close-up, seven poses, and the pair (plus
## each later form) from the game camera with both team colors.
##   xvfb-run -a godot --path . res://tools/voyager_meshes/skin_stage.tscn -- ids=drydock_rubber_duck out=/tmp/skins
## `fast=1` stops after the first three pictures.

const CELL := Vector2i(640, 640)
var _fast := false


func _ready() -> void:
	_fast = "fast=1" in OS.get_cmdline_user_args()
	VoyagerSkins.show_unfinished()
	super()


func _take(size := CELL) -> Image:
	for f in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != size:
		img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return img


func _run() -> void:
	_stage()
	for id in _ids:
		var forms := 1
		while ResourceLoader.exists(SculptedBody.DIR + "skins/%s_%d.res" % [id, forms + 1]):
			forms += 1
		for f in range(1, forms + 1):
			await _sheet(id, f)
	get_tree().quit()


func _dress(id: String, form: int, team := Game.TEAM_BLUE) -> ChampionModel:
	var m := _make("skins/" + id, true, team)
	if form > 1:
		m.set_form(form)
	if m.sculpted == null:
		push_error("%s: the mesh does not fit the model" % id)
	return m


func _sheet(id: String, form: int) -> void:
	get_window().size = CELL * 2
	var old := _make(VoyagerSkins.every()[id]["voyager"], true)
	var new := _dress(id, form)
	var cells: Array[Image] = []
	var tall := clampf(_height(new), 2.0, 3.6)
	var mid := Vector3(0, tall * 0.5, 0)
	for view in [[old, 28.0], [new, 28.0], [new, 208.0], [new, -62.0]]:
		for m in [old, new]:
			m.visible = m == view[0]
			m.rotation_degrees.y = view[1]
		_settle([old, new], 30)
		_look(mid, tall, Vector3(0, 0.2, 1))
		cells.append(await _take())
		if _fast and cells.size() == 3:
			break
	if not _fast:
		var top: float = new.head.global_position.y if new.head != null else 1.5
		new.rotation_degrees.y = 20.0
		_settle([new], 4)
		_look(Vector3(0, top - 0.15, 0), 1.1, Vector3(0.0, 0.15, 1))
		cells.append(await _take())
		# What a player sees at the closest zoom, in both team colors.
		var red := _dress(id, form, Game.TEAM_RED)
		old.visible = true
		old.position.x = -1.7
		red.position.x = 1.7
		for m in [old, new, red]:
			m.rotation_degrees.y = 20.0
		_settle([old, new, red], 2)
		get_window().size = Vector2i(1920, 1080)
		_cam.fov = 50.0
		_cam.position = Vector3(0, 17, 11) * 0.6
		_cam.look_at(Vector3.ZERO)
		var img := await _take(Vector2i(1920, 1080))
		img = img.get_region(Rect2i(960 - 270, 540 - 310, 540, 540))
		img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		cells.append(img)
		get_window().size = CELL * 2
		red.free()
		old.visible = false
		new.rotation_degrees.y = 35.0
		for p in [["walk", "", 13, 3.8, false], ["attack", "attack", 4, 0.0, false], ["Q", "Q", 7, 0.0, false], ["W", "W", 7, 0.0, false],
				["E", "E", 7, 0.0, false], ["R", "R", 12, 0.0, false]]:
			if p[1] == "attack":
				new.on_attack()
			elif p[1] != "":
				new.cast_key = p[1]
				new.on_cast("area")
			for t in p[2]:
				new.update_state(DT, p[3], 3.75, p[4], false)
			_look(mid, tall * 1.2, Vector3(0, 0.2, 1))
			cells.append(await _take())
			_settle([new], 60)
	var wide := 3 if _fast else 4
	var sheet := Image.create(CELL.x * wide, CELL.y * ceili(cells.size() / float(wide)), false, Image.FORMAT_RGB8)
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % wide, i / wide) * CELL)
	var path := _out.path_join(id + ("_%d" % form if form > 1 else "") + ".jpg")
	sheet.save_jpg(path, 0.88)
	print("wrote ", path)
	old.free()
	new.free()


func _height(m: ChampionModel) -> float:
	_settle([m], 2)
	var top := 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.layers != 0 and mi.mesh != null:
			top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y)
	return top
