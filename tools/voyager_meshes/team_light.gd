extends "res://tools/voyager_meshes/skin_stage.gd"
## Can everyone tell which team a higher tier skin is on? Draws each skin in both
## team colors from the front, back, both sides and the game camera, and counts
## the points that turn from blue to red, in thousandths of the picture. A side
## under 1.5 is hard to read in a fight: give the skin a `light` there (skinkit.py).
## Saves the five views next to the default look, small, for a first check.
##   xvfb-run -a godot --path . res://tools/voyager_meshes/team_light.tscn -- ids=drydock_rubber_duck out=/tmp/skins

const SMALL := Vector2i(360, 360)
const VIEWS := {"front": 0.0, "back": 180.0, "left": 90.0, "right": -90.0, "game": 25.0}


func _run() -> void:
	_stage()
	get_window().size = SMALL
	for id in _ids:
		var forms := 1
		while ResourceLoader.exists(SculptedBody.DIR + "skins/%s_%d.res" % [id, forms + 1]):
			forms += 1
		for f in range(1, forms + 1):
			await _sides(id, f)
	get_tree().quit()


func _sides(id: String, form: int) -> void:
	var old := _make(VoyagerSkins.every()[id]["voyager"], true)
	var pair := [_dress(id, form), _dress(id, form, Game.TEAM_RED)]
	_settle([old] + pair, 30)
	var tall := clampf(_height(pair[0]), 2.0, 3.6)
	var sheet := Image.create(SMALL.x * (VIEWS.size() + 1), SMALL.y, false, Image.FORMAT_RGB8)
	for m in [old] + pair:
		m.get_child(m.get_child_count() - 1).visible = false
	var seen := {}
	for v in VIEWS:
		var shots: Array[Image] = []
		for m in pair:
			for other in [old] + pair:
				other.visible = other == m
			m.rotation_degrees.y = VIEWS[v]
			_look(Vector3(0, tall * 0.5, 0), tall, Vector3(0, 1.5, 1) if v == "game" else Vector3(0, 0.15, 1))
			shots.append(await _small())
		var n := 0
		for y in range(0, SMALL.y, 2):
			for x in range(0, SMALL.x, 2):
				var a := shots[0].get_pixel(x, y)
				var b := shots[1].get_pixel(x, y)
				if a.b - a.r > 0.15 and b.r - b.b > 0.15 and absf(a.r - b.r) + absf(a.b - b.b) > 0.4:
					n += 1
		seen[v] = snappedf(4000.0 * n / (SMALL.x * SMALL.y), 0.1)
		sheet.blit_rect(shots[0], Rect2i(Vector2i.ZERO, SMALL), Vector2i((seen.size()) * SMALL.x, 0))
	for m in [old] + pair:
		m.visible = m == old
	old.rotation_degrees.y = 25.0
	_look(Vector3(0, tall * 0.5, 0), tall, Vector3(0, 0.15, 1))
	sheet.blit_rect(await _small(), Rect2i(Vector2i.ZERO, SMALL), Vector2i.ZERO)
	sheet.save_jpg(_out.path_join(id + ("_%d" % form if form > 1 else "") + "_team.jpg"), 0.88)
	print("team light %s%s %s%s" % [id, " form %d" % form if form > 1 else "", seen, "  LOW" if seen.values().min() < 1.5 else ""])
	for m in [old] + pair:
		m.free()


func _small() -> Image:
	for f in 2:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != SMALL:
		img.resize(SMALL.x, SMALL.y)
	return img
