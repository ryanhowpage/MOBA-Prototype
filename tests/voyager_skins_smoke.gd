extends Node
## Headless test: the Voyager skins in data/voyager_skins.json are complete
## and only change paint. Checks that every Voyager has a skin with a name, a
## line and a tier, that its baked colors (art/voyager_skins) match the
## catalog and the Voyager's current mesh, that a skinned model has the same
## parts, size and glowing lights as the default one but other paint, that an
## empty, unknown or borrowed skin id gives the default look, and that decoys
## and afterimages copy the skin.
##   godot --headless --path . res://tests/voyager_skins_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPLASH_DIR := "res://art/splash/skins/"
const TEAM := Color(0.3, 0.55, 1.0)
var _failures := 0


func _ready() -> void:
	var skins := VoyagerSkins.catalog()
	_check(not skins.is_empty(), "the catalog lists %d skins" % skins.size())
	for id in skins:
		var e: Dictionary = skins[id]
		var v := str(e.get("voyager", ""))
		var ok: bool = str(id).begins_with(v + "_") and str(id) == str(id).to_lower() and ResourceLoader.exists("res://data/%s.tres" % v)
		ok = ok and str(e.get("name", "")) != "" and str(e.get("line", "")) != "" and int(e.get("tier", -1)) in [0, 1, 2, 3, 4]
		for from in e.get("swap", {}):
			ok = ok and str(from).is_valid_html_color() and str(e["swap"][from]).is_valid_html_color()
		if e.has("pattern"):
			ok = ok and ArtDirection.SURFACE_TILE.has(e["pattern"])
		_check(ok, "%s: complete catalog entry" % id)
		var art := load(SPLASH_DIR + id + ".jpg") as Texture2D if ResourceLoader.exists(SPLASH_DIR + id + ".jpg") else null
		_check(art != null and Vector2i(art.get_size()) == Vector2i(1024, 576),
			"%s: has splash art (tools/champion_portraits: -- skins splash only=%s)" % [id, id])
	for f in DirAccess.get_files_at(VoyagerSkins.DIR):
		if f.ends_with(".res"):
			_check(skins.has(f.get_basename()), "%s has a catalog entry" % f)
	for d in ChampionSelect.find_champions():
		var v: String = d.resource_path.get_file().get_basename()
		var mine := VoyagerSkins.of(v)
		_check(not mine.is_empty(), "%s has a skin" % d.display_name)
		var plain := ChampionModel.create(d, TEAM)
		add_child(plain)
		for id in mine:
			_wearing(d, id, plain)
		plain.free()
	_fallbacks()
	_gemini_twin()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wearing(d: ChampionData, id: String, plain: ChampionModel) -> void:
	var path := VoyagerSkins.DIR + id + ".res"
	if not ResourceLoader.exists(path):
		_check(false, "%s has baked colors (run tools/voyager_skins/bake.tscn)" % id)
		return
	var baked := load(path)
	_check(baked.get_meta("mesh", "") == VoyagerSkins.mesh_key(plain.sculpted.body.mesh)
			and baked.get_meta("swap", "") == VoyagerSkins.swap_key(id), "%s: baked colors are up to date" % id)
	var m := ChampionModel.create(d, TEAM, id)
	add_child(m)
	var a := plain.sculpted.body
	var b := m.sculpted.body
	_check(plain.find_children("*", "", true, false).size() == m.find_children("*", "", true, false).size()
			and a.mesh.get_aabb().is_equal_approx(b.mesh.get_aabb()) and a.mesh.get_surface_count() == b.mesh.get_surface_count(),
			"%s: same parts and size" % id)
	var painted := 0
	var glow_same := true
	# "glow": the skin recolors its own lights; team light still stays.
	var own_glow: bool = VoyagerSkins.entry(d.resource_path.get_file().get_basename(), id).get("features", {}).get("glow", false)
	var ink_kept := true
	for s in a.mesh.get_surface_count():
		var x := a.get_surface_override_material(s) as StandardMaterial3D
		var y := b.get_surface_override_material(s) as StandardMaterial3D
		if x == null or y == null:
			continue
		ink_kept = ink_kept and (x.next_pass == null) == (y.next_pass == null)
		var role := str(b.mesh.get_meta("roles")[s])
		if x.emission_enabled and not role.begins_with("hull") and (role == "core" or not own_glow):
			glow_same = glow_same and x.emission.is_equal_approx(y.emission) and x.albedo_color.is_equal_approx(y.albedo_color)
		elif not x.albedo_color.is_equal_approx(y.albedo_color):
			painted += 1
	if not baked.get_meta("colors", {}).is_empty():
		_check(b.mesh != a.mesh, "%s: wears its baked colors" % id)
		painted += 1
	_check(painted > 0, "%s: paint changes" % id)
	_check(glow_same, "%s: team light and other glowing parts keep their colors" % id)
	_check(ink_kept, "%s: outlines stay" % id)
	_check(_glow_after_death(m), "%s: every glow fades on death" % id)
	m.free()


## Whether every glowing paint of the drawn body goes dark when it dies.
func _glow_after_death(m: ChampionModel) -> bool:
	m.on_death()
	for s in m.sculpted.body.mesh.get_surface_count():
		var x := m.sculpted.body.get_surface_override_material(s) as StandardMaterial3D
		if x != null and x.emission_enabled and x.emission_energy_multiplier > 0.0 and not m._death_glow.has(x):
			print("      surface %d (%s) keeps its glow" % [s, m.sculpted.body.mesh.get_meta("roles")[s]])
			return false
	return true


func _fallbacks() -> void:
	var d: ChampionData = load("res://data/keel.tres")
	var plain := ChampionModel.create(d, TEAM)
	var other: String = VoyagerSkins.of("null")[0]
	for id in ["", "keel_no_such_skin", other]:
		var m := ChampionModel.create(d, TEAM, id)
		var same := m.sculpted.body.mesh == plain.sculpted.body.mesh
		for s in m.sculpted.body.mesh.get_surface_count():
			var x := plain.sculpted.body.get_surface_override_material(s) as StandardMaterial3D
			var y := m.sculpted.body.get_surface_override_material(s) as StandardMaterial3D
			same = same and (x == null or x.albedo_color.is_equal_approx(y.albedo_color))
		_check(same, "Keel with skin \"%s\" has the default look" % id)
		m.free()
	plain.free()
	var c := Champion.new()
	c.data = d
	c.set_meta("skin", "keel_dress_whites")
	var decoy := Decoy.new()
	decoy.setup(c, 0, 1.0)
	_check(VoyagerSkins.worn(decoy) == "keel_dress_whites", "a decoy copies the skin")
	var image := Afterimage.new()
	image.configure(c, 1.0)
	_check(VoyagerSkins.worn(image) == "keel_dress_whites", "an afterimage copies the skin")
	image.free()
	decoy.free()
	c.free()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


## Gemini's Far half (Undock) wears the skin of the Gemini it left.
func _gemini_twin() -> void:
	var id: String = VoyagerSkins.of("gemini")[0]
	var meshes := []
	for skin in ["", id]:
		var pilot := Champion.new()
		pilot.set_meta("skin", skin)
		var twin := GeminiTwin.new()
		twin.pilot = pilot
		twin._build_visual()
		meshes.append(twin.model.sculpted.body.mesh)
		twin.free()
		pilot.free()
	_check(meshes[0] != meshes[1], "Gemini's Far half wears the skin of the half that left")
