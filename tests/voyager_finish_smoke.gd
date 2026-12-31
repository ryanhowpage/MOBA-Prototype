extends Node
## Headless test for what Voyagers' surfaces are made of
## (visuals/voyager_finish.gd). Run from the project folder:
##   godot --headless --path . res://tests/voyager_finish_smoke.tscn
## 1. The sheets have a layer per kind the shader names, and its tables fit.
## 2. data/voyager_finishes.json only names real kinds.
## 3. In a match a body keeps its shape, bones and distance LODs, its flat
##    paint wears stains at the same average color, and glow is left alone.
## 4. Dressed for a menu, every painted surface has the close shader with the
##    rest pose, and glow and glass are left alone, skins too.
## 5. A second Voyager shares the first one's meshes, and they go when both do.
## Prints PASS/FAIL lines; exits 1 on any failure.

const LOOKS := [["keel", ""], ["rivet", ""], ["mirage", ""], ["albedo", "albedo_mirror_queen"], ["accretor", "accretor_marble_run"]]

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	VoyagerFinish.when_headless = true
	var code: String = (load(VoyagerFinish.SHADER) as Shader).code
	_check(code.count("[%d] = {" % VoyagerFinish.KINDS.size()) == 8, "the shader's tables have a row per kind")
	var sheets: Image = Image.load_from_file(ProjectSettings.globalize_path("res://art/surfaces/finish.png"))
	_check(sheets.get_size() == Vector2i(512, 512 * 12), "twelve sheets of 512 pixels")
	var known := true
	var finishes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VoyagerFinish.FINISHES))
	for id in finishes:
		for role in finishes[id]:
			if not str(finishes[id][role]).trim_suffix("!") in VoyagerFinish.KINDS:
				known = false
				print("      ", id, " ", role, " ", finishes[id][role])
	_check(known and finishes.size() > 50, "every named finish is a kind")
	for look in LOOKS:
		_look(look[0], look[1])
	_shared()
	await get_tree().process_frame
	print("ALL PASS" if _failures == 0 else "%d FAILED" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _look(id: String, skin: String) -> void:
	var what := skin if skin != "" else id
	var data: ChampionData = load("res://data/%s.tres" % id)
	VoyagerFinish.enabled = false
	var plain := ChampionModel.create(data, Color.BLUE, skin)
	VoyagerFinish.enabled = true
	var m := ChampionModel.create(data, Color.BLUE, skin)
	var a := plain.sculpted.body
	var b := m.sculpted.body
	var roles: PackedStringArray = b.mesh.get_meta("roles")
	_same_shape(a.mesh, b.mesh, what + " in a match")
	var stained := 0
	var ok := true
	for s in roles.size():
		var x := a.get_surface_override_material(s) as StandardMaterial3D
		var y := b.get_surface_override_material(s) as StandardMaterial3D
		if x == null or y == null:
			continue
		if x.albedo_texture == null and y.albedo_texture != null:
			stained += 1
			ok = ok and not y.emission_enabled and y.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			ok = ok and absf(y.albedo_color.g * VoyagerFinish.WEAR_MEAN - x.albedo_color.g) < 0.01
		else:
			ok = ok and x.albedo_color.is_equal_approx(y.albedo_color) and x.albedo_texture == y.albedo_texture
	_check(ok and stained > 0, "%s: %d flat paints wear stains at the same average color" % [what, stained])
	var glow := {}
	for s in roles.size():
		var y := b.get_surface_override_material(s) as StandardMaterial3D
		if y != null and (y.emission_enabled or y.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			glow[s] = y
	VoyagerFinish.close_up(m)
	_same_shape(a.mesh, b.mesh, what + " in a menu")
	var close := 0
	ok = true
	for s in roles.size():
		var y := b.get_surface_override_material(s)
		if glow.has(s):
			ok = ok and y == glow[s]
		elif y is ShaderMaterial and y.shader.resource_path == VoyagerFinish.SHADER:
			close += 1
			var arr := (b.mesh as ArrayMesh).surface_get_arrays(s)
			var rest: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
			var v: Vector3 = arr[Mesh.ARRAY_VERTEX][7]
			ok = ok and Vector3(rest[21], rest[22], rest[23]).is_equal_approx(v)
			ok = ok and (arr[Mesh.ARRAY_CUSTOM1] as PackedByteArray)[31] < VoyagerFinish.KINDS.size()
	_check(ok and close > 2, "%s: %d painted surfaces are dressed for a close view, %d lights untouched" % [what, close, glow.size()])
	plain.free()
	m.free()


func _same_shape(a: ArrayMesh, b: ArrayMesh, what: String) -> void:
	var ok := a.get_surface_count() == b.get_surface_count() and a != b
	for s in a.get_surface_count():
		var x: Dictionary = a.get("_surfaces")[s]
		var y: Dictionary = b.get("_surfaces")[s]
		for part in ["vertex_data", "index_data", "skin_data", "lods", "bone_aabbs", "aabb"]:
			ok = ok and x.get(part) == y.get(part)
		ok = ok and a.surface_get_arrays(s)[Mesh.ARRAY_COLOR] == b.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
	_check(ok, "%s: same shape, bones, distance LODs and vertex colors" % what)


func _shared() -> void:
	var data: ChampionData = load("res://data/keel.tres")
	var one := ChampionModel.create(data, Color.BLUE)
	var two := ChampionModel.create(data, Color.RED)
	_check(one.sculpted.body.mesh == two.sculpted.body.mesh, "two of a Voyager share one mesh")
	var mesh: WeakRef = weakref(one.sculpted.body.mesh)
	one.free()
	two.free()
	_check(mesh.get_ref() == null, "the mesh goes with the last of them")
