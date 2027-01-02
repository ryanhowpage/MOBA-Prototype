extends Node
## Headless test for MergedBody: a Voyager's painted and glowing surfaces drawn
## in one go in a match. Run from the project folder:
##   godot --headless --path . --fixed-fps 60 res://tests/merged_body_smoke.tscn
## Joins the body of every Voyager and every skin with a model script of its own,
## and checks that nothing of the mesh is lost, that the shader's tables hold what
## the materials say through every cast, recall, death and return, and that what
## else reads a body's paint still finds it. The picture itself was compared, before and
## after, for every body (PR notes): this keeps what that rests on.

const STEP := 1.0 / 30.0
var _failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _ready() -> void:
	MergedBody.when_headless = true
	VoyagerFinish.when_headless = true
	AbilityFx.force = true
	var bodies := 0
	var wrong := PackedStringArray()
	var apart := PackedStringArray()
	for file in DirAccess.get_files_at("res://data"):
		if not file.ends_with(".tres") or not ResourceLoader.exists("res://entities/models/" + file.get_basename() + ".gd"):
			continue
		var d = load("res://data/" + file)
		if not d is ChampionData:
			continue
		var id := file.get_basename()
		for skin: String in [""] + Array(VoyagerSkins.of(id)):
			if skin != "" and not ResourceLoader.exists(ChampionModel.SKIN_DIR + skin + ".gd"):
				continue
			var m := ChampionModel.create(d, Color(0.3, 0.55, 1.0), skin)
			if m == null or m.sculpted == null:
				continue
			add_child(m)
			var kit := SkinKit.of(skin)
			for form in range(1, (kit.forms if kit != null else 1) + 1):
				var who := (skin if skin != "" else id) + (" form %d" % form if form > 1 else "")
				m.set_form(form)
				MergedBody.wear(m)
				if m.sculpted.merged == null:
					apart.append(who)
					continue
				bodies += 1
				var bad := _same_mesh(m.sculpted)
				if bad == "":
					bad = _plays(m)
				if bad != "":
					wrong.append("%s: %s" % [who, bad])
			m.free()
	for w in wrong:
		print("      ", w)
	_check(bodies > 150 and wrong.is_empty(), "%d bodies join whole, and their colors and glow follow the model (%d don't)" % [bodies, wrong.size()])
	_check(apart.is_empty(), "every body has surfaces to join (not: %s)" % ", ".join(apart))
	_shared()
	_grown()
	_readers()
	_menus()
	print("RESULT: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## Every corner and triangle is still there, with its row and its outline.
func _same_mesh(sb: SculptedBody) -> String:
	var g := sb.merged
	var was := g.mesh
	var now := sb.body.mesh as ArrayMesh
	var joined := was.get_surface_count() - now.get_surface_count() + 1
	if joined != g._rows.size():
		return "%d rows for %d surfaces" % [g._rows.size(), joined]
	var corners := 0
	var indices := 0
	var mine: Array = g._rows
	var all: Array = now.get("_surfaces")
	var one: Dictionary = all[0]
	var looks: PackedByteArray = one["attribute_data"]
	var step := looks.size() / int(one["vertex_count"])
	var row := 0
	var faces := now.surface_get_arrays(0)
	for s in was.get_surface_count():
		if not (g.paints[s] is StandardMaterial3D and g.paints[s] in mine):
			continue
		var n := was.surface_get_array_len(s)
		var mark := looks[corners * step + 3]
		if mark & 31 != row or looks[(corners + n - 1) * step + 3] != mark or (mark & MergedBody.INKED != 0) != (g.paints[s].next_pass != null):
			return "surface %d has the wrong mark" % s
		var own: PackedInt32Array = was.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
		if faces[Mesh.ARRAY_INDEX][indices] != own[0] + corners or faces[Mesh.ARRAY_INDEX][indices + own.size() - 1] != own[-1] + corners:
			return "surface %d has other triangles" % s
		corners += n
		indices += own.size()
		row += 1
	if corners != now.surface_get_array_len(0) or indices != now.surface_get_array_index_len(0):
		return "%d corners, %d indices of %d, %d" % [now.surface_get_array_len(0), now.surface_get_array_index_len(0), corners, indices]
	var last := INF
	var lods: Array = one["lods"]
	for i in range(1, lods.size(), 2):
		if lods[i].size() > last:
			return "a farther level has more triangles"
		last = lods[i].size()
	return ""


## Plays casts, a recall, a death and the return.
func _plays(m: ChampionModel) -> String:
	for act in ["walk", "Q", "W", "E", "R", "attack", "recall", "death", "back"]:
		match act:
			"attack":
				m.on_attack()
			"recall":
				m.set_recall(true, 4.0, 4.0)
			"death":
				m.on_death()
			"back":
				m.on_revive()
			"walk":
				pass
			_:
				m.on_cast(act)
		for i in 12:
			if act == "recall":
				m.set_recall(true, maxf(0.05, 4.0 - i * 0.35), 4.0)
			m.update_state(STEP, 3.0, 5.0, act == "attack" and i < 3, false)
			var bad := _follows(m.sculpted)
			if bad != "":
				return "%s, frame %d: %s" % [act, i, bad]
		if act == "recall":
			m.set_recall(false, 0.0, 4.0)
	return ""


func _follows(sb: SculptedBody) -> String:
	var g := sb.merged
	if g == null:
		return "fell apart"
	for i in g._rows.size():
		var p := g._rows[i]
		if not MergedBody.fits(p):
			return "row %d has a setting the shader doesn't know" % i
		var glow := p.emission_energy_multiplier if p.emission_enabled else 0.0
		if p.albedo_color != g._paint[i] or (p.emission_enabled and p.emission != g._glow[i]) \
				or not g._finish[i].is_equal_approx(Vector4(p.metallic, p.roughness, glow, 1.0 if p.vertex_color_use_as_albedo else 0.0)):
			return "row %d shows an old color, glow or finish" % i
	return ""


## Two of a Voyager share the joined mesh, and it goes with the last of them.
func _shared() -> void:
	var d: ChampionData = load("res://data/keel.tres")
	var one := _merged(d, "")
	var two := _merged(d, "")
	_check(one.sculpted.body.mesh == two.sculpted.body.mesh and one.sculpted.merged.material != two.sculpted.merged.material,
		"two of a Voyager share one joined mesh, each with its own colors")
	var mesh: WeakRef = weakref(one.sculpted.body.mesh)
	one.free()
	two.free()
	_check(mesh.get_ref() == null, "the joined mesh goes with the last of them")


## A Flagship skin's later bodies are joined on the loading screen, not as it grows.
func _grown() -> void:
	SkinKit.clear_match()
	var late: PackedStringArray = []
	var grown := 0
	for skin: String in VoyagerSkins.catalog():
		var kit := SkinKit.of(skin)
		if kit == null or kit.forms < 2:
			continue
		SkinKit.join_forms(skin)
		var m := _merged(load("res://data/%s.tres" % kit.voyager()), skin)
		var known := MergedBody._meshes.size()
		for form in range(2, kit.forms + 1):
			m.set_form(form)
			grown += 1
			if m.sculpted.merged == null or MergedBody._meshes.size() != known:
				late.append("%s form %d" % [skin, form])
		m.free()
	_check(grown > 10 and late.is_empty(), "%d later bodies are joined before the match (not: %s)" % [grown, ", ".join(late)])
	SkinKit.clear_match()


func _merged(d: ChampionData, skin: String) -> ChampionModel:
	var m := ChampionModel.create(d, Color(0.3, 0.55, 1.0), skin)
	add_child(m)
	MergedBody.wear(m)
	return m


## The outline, the frost and a copy's shimmer go by the body's own paint.
func _readers() -> void:
	var d: ChampionData = load("res://data/keel.tres")
	var m := _merged(d, "")
	_check(m.sculpted.body in HoverOutline.body_meshes(m), "the hover outline and the silhouette take a joined body for a body")
	var plain := ChampionModel.create(d, Color(0.3, 0.55, 1.0))
	add_child(plain)
	_check(m.sculpted.painted_mesh() == plain.sculpted.body.mesh and m.sculpted.paint(0) is StandardMaterial3D,
		"painted_mesh() and paint() give the surfaces of each role")
	var copy := Decoy.new()
	copy._tint_ghostly(plain)
	MergedBody.wear(plain)
	_check(plain.sculpted.merged == null, "a copy its own team sees through keeps its see-through surfaces")
	copy.free()
	plain.free()
	m.free()


## The menus' close view has its own materials.
func _menus() -> void:
	var m := ChampionModel.create(load("res://data/keel.tres"), Color(0.3, 0.55, 1.0))
	add_child(m)
	VoyagerFinish.close_up(m)
	MergedBody.wear(m)
	_check(m.sculpted.merged == null, "a menu's Voyager stays as it was")
	m.free()
