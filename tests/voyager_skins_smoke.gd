extends Node
## Headless test: the Voyager skins in data/voyager_skins.json are complete
## and only change paint. Checks that every Voyager has a skin with a name, a
## line and a tier, that its baked colors (art/voyager_skins) match the
## catalog and the Voyager's current mesh, that a skinned model has the same
## parts, size and glowing lights as the default one but other paint, that an
## empty, unknown or borrowed skin id gives the default look, and that decoys
## and afterimages copy the skin. A higher tier skin has a body of its own
## instead of a bake: that it fits the model, stays in budget, shows team light
## and goes dark on death, in every form, and that its kit names real things.
##   godot --headless --path . res://tests/voyager_skins_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPLASH_DIR := "res://art/splash/skins/"
const TEAM := Color(0.3, 0.55, 1.0)
const MAX_TRIANGLES := 25500
const MAX_SURFACES := 24
## Effects keep this far (degrees of hue) from red 3 and green 127, or nearly gray.
const TEAM_HUES := [3.0, 127.0]
const HUE_ROOM := 25.0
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
	for id in skins:
		var kit := SkinKit.of(id)
		if kit != null and kit.forms > 1:
			_copy_grows(id, kit.forms)
	_old_guns()
	_fallbacks()
	_gemini_twin()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wearing(d: ChampionData, id: String, plain: ChampionModel) -> void:
	if int(VoyagerSkins.catalog()[id]["tier"]) > 0:
		_higher_tier(d, id)
		return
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


func _higher_tier(d: ChampionData, id: String) -> void:
	var kit := SkinKit.of(id)
	_check(kit != null, "%s: has a kit (visuals/skins/%s.gd)" % [id, id])
	if kit == null:
		return
	_check(kit.forms == (3 if int(VoyagerSkins.catalog()[id]["tier"]) == 4 else 1), "%s: %d form(s)" % [id, kit.forms])
	_check(kit.kill == "" or ResourceLoader.exists(KillFlash.path(kit.kill)), "%s: its kill effect is there" % id)
	var fancy := int(VoyagerSkins.catalog()[id]["tier"]) >= 2
	_check(not fancy or SkinKit.effects(id) != null, "%s: its effects are its own (tones, or a kit in visuals/fx_kits/skins)" % id)
	_check(not fancy and kit.moments.is_empty() or kit.moments.size() == 3 and kit.moments[0] in VoyagerMoments.CHANNELS
			and kit.moments[1] in VoyagerMoments.DEPARTS and kit.moments[2] in VoyagerMoments.DEATHS and kit.stuff.size() == 2, "%s: recall and death of its own" % id)
	for i in kit.tones.size():
		var c := Color(str(kit.tones[i]))
		_check(kit.tone(c).is_equal_approx(c), "%s: tone %s can't be taken for a team's" % [id, kit.tones[i]])
	for key in kit.colors:
		for i in mini(2, kit.colors[key].size()):
			var c := Color(str(kit.colors[key][i]))
			var clear := c.s < 0.35
			if not clear:
				clear = TEAM_HUES.all(func(h: float) -> bool: return absf(wrapf(c.h * 360.0 - h, -180.0, 180.0)) >= HUE_ROOM)
			_check(clear, "%s: %s color %s can't be taken for a team's" % [id, key, kit.colors[key][i]])
	for f in range(1, kit.forms + 1):
		var m := ChampionModel.create(d, TEAM, id)
		add_child(m)
		var first := m.sculpted.body.mesh if m.sculpted != null else null
		# In the middle of a stride, as it happens in a match.
		for i in 20:
			m.update_state(1.0 / 60.0, 3.0, 3.75, false, false)
		if id == "vesper_moon_hunter" and f > 1 and m.gun_aim != null:
			var before := m.torso.transform
			m.gun_aim._keep(m.torso)
			m.torso.rotate_y(0.2)
			m.set_form(f)
			_check(m.torso.transform.is_equal_approx(before), "%s form %d drops the old aim adjustment" % [id, f])
		else:
			m.set_form(f)
		m.update_state(1.0 / 60.0, 3.0, 3.75, false, false)
		var what := id if f == 1 else "%s form %d" % [id, f]
		if id in ["sharkbite_deep_king", "sharkbite_bone_shark"]:
			for prop in ["_shark", "_javelin", "_sling"]:
				_check(not m.get(prop).has_meta("npc_sculpt"), "%s: no default sculpt on %s" % [what, prop])
			_check(m.get("_wake").mesh != null and m.get("_fin_ring").get_meta("npc_sculpt", "") == "shark_fin",
					"%s: keeps the wake and warning fin" % what)
		_check(m.sculpted != null and m.form == f and (f == 1 or m.sculpted.body.mesh != first), "%s: its mesh is there and fits the model (tools/voyager_meshes/skin.sh)" % what)
		if m.sculpted != null:
			var mesh := m.sculpted.body.mesh as ArrayMesh
			var triangles := 0
			for s in mesh.get_surface_count():
				triangles += mesh.surface_get_array_index_len(s) / 3
			_check(triangles <= MAX_TRIANGLES and mesh.get_surface_count() <= MAX_SURFACES,
					"%s: %d triangles, %d surfaces" % [what, triangles, mesh.get_surface_count()])
			_check(Array(mesh.get_meta("roles")).any(func(r: String) -> bool: return r.begins_with("team")), "%s: shows its team" % what)
			_check(_glow_after_death(m), "%s: every glow fades on death" % what)
		var given: Dictionary = kit.body_fx_forms[f - 1] if f <= kit.body_fx_forms.size() else kit.body_fx if kit.body_fx != null else {}
		for spec: Dictionary in given.get("fx", []):
			for path: String in spec.get("each", [spec.get("on", "")]):
				_check(ModelFx.find(m, path) != null, "%s: gives something off from %s, which it has" % [what, path])
		# A hum of its own (audio/sfx/skins/<skin>_loop, _loop_2, _loop_3) follows its form.
		var hum := "skins/%s_loop%s" % [id, "" if f == 1 else "_%d" % f]
		if Audio._sfx(hum) != null:
			_check(BodySounds._hum_of_model(m) == hum and (Audio._sfx(hum) as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s: hums its own loop" % what)
		m.free()


## An ally's decoy stays see-through when its Voyager's new form gives it a new body.
func _copy_grows(id: String, forms: int) -> void:
	var c := Champion.new()
	c.data = load("res://data/%s.tres" % VoyagerSkins.catalog()[id]["voyager"])
	c.set_meta("skin", id)
	c.team = Game.TEAM_BLUE
	var was = Game.player
	Game.player = c
	var decoy := Decoy.new()
	decoy.setup(c, c.team, 1.0)
	decoy._build_visual()
	var solid := _solid(decoy.model)
	for f in range(2, forms + 1):
		SkinKit._forms[[decoy.model.voyager_id, c.team]] = f
		decoy._process(0.0)
		_check(decoy.model.form == f and _solid(decoy.model) <= solid, "%s: an ally's decoy is see-through in form %d" % [id, f])
	SkinKit.clear_match()
	Game.player = was
	decoy.free()
	c.free()


## How many surfaces of the drawn body aren't see-through.
func _solid(m: ChampionModel) -> int:
	var n := 0
	for s in m.sculpted.body.mesh.get_surface_count():
		var x := m.sculpted.body.get_surface_override_material(s) as BaseMaterial3D
		n += int(x != null and x.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
	return n


## A shot charging in Vesper's gun goes out with the old body, and the parts it
## hung from with it.
func _old_guns() -> void:
	var id := "vesper_moon_hunter"
	if not VoyagerSkins.catalog().has(id):
		return
	var forced := GunCharge.force
	GunCharge.force = true
	var m := ChampionModel.create(load("res://data/vesper.tres"), TEAM, id)
	add_child(m)
	for f in [2, 3]:
		for i in 10:
			m.update_state(1.0 / 60.0, 0.0, 3.75, true, false)
		m.on_attack()
		m.update_state(1.0 / 60.0, 0.0, 3.75, false, false)
		m.set_form(f)
		var mounts := m.find_children("GunMount*", "", false, false).size()
		_check(mounts == 0, "%s: form %d starts with a clean gun (%d old mounts)" % [id, f, mounts])
	m.free()
	GunCharge.force = forced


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


## Gemini's Far half (Undock) wears the skin of the Gemini it left: the same
## mesh, the skin's own moves and the form the Gemini shows.
func _gemini_twin() -> void:
	var plain: Mesh = _twin_model("", 1).sculpted.body.mesh
	for id in VoyagerSkins.of("gemini"):
		var m := _twin_model(id, 1)
		_check(m.sculpted != null and m.sculpted.body.mesh != plain and m.get_script() == ChampionModel.script_of("gemini", id),
				"Gemini's Far half wears %s, with its own moves" % id)
		var kit := SkinKit.of(id)
		for f in range(2, kit.forms + 1 if kit != null else 0):
			_check(_twin_model(id, f).form == f, "Gemini's Far half shows form %d of %s" % [f, id])
	SkinKit.clear_match()


## The model of a Far half whose Gemini wears `skin` in form `f`. Freed with the frame.
func _twin_model(skin: String, f: int) -> ChampionModel:
	var pilot := Champion.new()
	pilot.set_meta("skin", skin)
	var twin := GeminiTwin.new()
	twin.pilot = pilot
	SkinKit._forms[["gemini", twin.team]] = f
	twin._build_visual()
	twin.queue_free()
	pilot.queue_free()
	return twin.model
