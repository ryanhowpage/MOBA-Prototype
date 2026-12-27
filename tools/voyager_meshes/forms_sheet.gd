extends "res://tools/voyager_meshes/skin_stage.gd"
## A Flagship's three forms side by side: from the front, the back and the
## camera players use. `size=360` for a small first look, `view=` one row only
## (front, back or game).
##   xvfb-run -a godot --path . res://tools/voyager_meshes/forms_sheet.tscn -- ids=corona_sun_king out=/tmp/skins

const VIEWS := {"front": [28.0, Vector3(0, 0.2, 1)], "back": [208.0, Vector3(0, 0.2, 1)], "game": [25.0, Vector3(0, 1.5, 1)]}


func _run() -> void:
	var px := 640
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			px = int(a.trim_prefix("size="))
		elif a.begins_with("view="):
			only = a.trim_prefix("view=")
	var views := VIEWS.keys() if only == "" else [only]
	var cell := Vector2i(px, px)
	_stage()
	get_window().size = cell
	for id in _ids:
		var forms: Array[ChampionModel] = []
		for f in range(1, 4):
			forms.append(_dress(id, f))
		for m in forms:
			_settle([m], 30)
		var tall := 0.0
		for m in forms:
			tall = clampf(maxf(tall, _height(m)), 2.0, 3.6)
		var sheet := Image.create(px * 3, px * views.size(), false, Image.FORMAT_RGB8)
		for i in 3:
			for m in forms:
				m.visible = m == forms[i]
			for v in views.size():
				forms[i].rotation_degrees.y = VIEWS[views[v]][0]
				_look(Vector3(0, tall * 0.5, 0), tall, VIEWS[views[v]][1])
				sheet.blit_rect(await _take(cell), Rect2i(Vector2i.ZERO, cell), Vector2i(i, v) * px)
		sheet.save_jpg(_out.path_join(id + "_forms.jpg"), 0.9)
		print("wrote ", id)
		for m in forms:
			m.free()
	get_tree().quit()
