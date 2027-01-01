class_name VoyagerSkins
extends RefCounted
## Voyager skins: other looks for a Voyager's model. Presentation only: a skin
## never changes size, range, timing, hitboxes, team light or ability effects.
##
## The catalog is data/voyager_skins.json, one entry per skin:
##   "<voyager id>_<look>": {
##     "voyager": the data/<id>.tres file name,
##     "name", "line": what players read,
##     "tier": 0 for the basic set, 1 to 4 for Dock, Orbit, Deep Space and
##             Flagship. Those have a body of their own
##             (tools/voyager_meshes/skins/<skin id>.py), and what else they
##             change is in visuals/skins/<skin id>.gd (SkinKit),
##     "swap": {"RRGGBB": "RRGGBB"}: each main color of the default look and
##             what it becomes. Colors in between are blended, so shading,
##             gradients and small details follow along. "swap2" and "swap3"
##             are a Flagship's later forms,
##     "pattern": optional surface pattern of the body (ArtDirection.SURFACE_TILE),
##     "finish": optional [metallic, roughness] of the painted parts,
##     "features": reserved for later tiers; a name this build doesn't know
##             is ignored.
##   }
## An empty or unknown skin id, or another Voyager's, is the default look.
## Never rename an id once it is on DEV: accounts store it.
##
## Most Voyagers paint part of their mesh per vertex. Those colors are swapped
## ahead of time by tools/voyager_skins/bake.tscn into art/voyager_skins/<skin
## id>.res. Bake again after a swap or that Voyager's mesh changes;
## tests/voyager_skins_smoke fails until then.

const CATALOG := "res://data/voyager_skins.json"
const DIR := "res://art/voyager_skins/"
## Share of hull brightness the surface pattern takes away (see ArtDirection).
const MEAN := ArtDirection.DETAIL_MEAN

static var _catalog := {}
## Voyager id -> its skin ids, in catalog order.
static var _of := {}
## Skins on file that catalog() leaves out.
static var _unfinished := PackedStringArray()
static var _meshes := {}
static var _anchors := {}


static func catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog = every()
		# A higher tier skin is in the game once its model is.
		for id in _catalog.keys():
			if int(_catalog[id].get("tier", 0)) > 0 and not ResourceLoader.exists(SculptedBody.DIR + "skins/" + id + ".res"):
				_catalog.erase(id)
				_unfinished.append(id)
	return _catalog


## Skins on file that aren't in the game yet: catalog() leaves them out.
static func unfinished() -> PackedStringArray:
	catalog()
	return _unfinished


## Every skin on file, those still being built included.
static func every() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(CATALOG)) if FileAccess.file_exists(CATALOG) else null
	return d.get("skins", {}) if d is Dictionary else {}


## What is on file about `skin_id`, also for one still being built.
static func every_entry(skin_id: String) -> Dictionary:
	if catalog().has(skin_id):
		return _catalog[skin_id]
	return every().get(skin_id, {}) if skin_id in _unfinished else {}


## For the tools that build skins: lets unfinished ones into the catalog.
static func show_unfinished() -> void:
	_catalog = every()
	_of.clear()
	_unfinished.clear()


## The body Voyager `voyager_id` wears in skin `skin_id`, for SculptedBody: a
## higher tier skin has its own, one per form.
static func mesh_of(voyager_id: String, skin_id: String, form := 1) -> String:
	if int(entry(voyager_id, skin_id).get("tier", 0)) == 0:
		return voyager_id
	return "skins/" + skin_id + ("_%d" % form if form > 1 else "")


## The catalog entry of `skin_id` if it is a skin of Voyager `voyager_id`,
## else an empty dictionary (the default look).
static func entry(voyager_id: String, skin_id: String) -> Dictionary:
	if skin_id.is_empty():
		return {}
	var e = catalog().get(skin_id, {})
	return e if e is Dictionary and e.get("voyager", "") == voyager_id else {}


## Every skin id of Voyager `voyager_id`, in catalog order.
static func of(voyager_id: String) -> PackedStringArray:
	var skins := catalog()
	if _of.is_empty():
		for id: String in skins:
			_of.get_or_add(skins[id].get("voyager", ""), []).append(id)
	return PackedStringArray(_of.get(voyager_id, []))


## What players read: the skin's name and its line ("" for an unknown id).
static func skin_name(skin_id: String) -> String:
	return str(catalog().get(skin_id, {}).get("name", ""))


static func line(skin_id: String) -> String:
	return str(catalog().get(skin_id, {}).get("line", ""))


## The skin a unit wears, for ChampionModel.create ("" is the default look).
static func worn(unit) -> String:
	return str(unit.get_meta("skin", "")) if unit is Object and is_instance_valid(unit) else ""


## `c` as skin `skin_id` ("<skin id>#2" for its second form) paints it: moved with the main colors nearest to it.
static func recolor(skin_id: String, c: Color) -> Color:
	if not _anchors.has(skin_id):
		var rows := []
		var e: Dictionary = catalog().get(skin_id.get_slice("#", 0), {})
		var swap: Dictionary = e.get("swap" + skin_id.get_slice("#", 1), {}) if skin_id.contains("#") else e.get("swap", {})
		for from in swap:
			var a := Color(str(from))
			rows.append([_place(a), maxf(a.v, 0.02), Color(str(swap[from]))])
		_anchors[skin_id] = rows
	var total := 0.0
	var out := Vector3.ZERO
	var p := _place(c)
	for row in _anchors[skin_id]:
		var w := 1.0 / pow(p.distance_squared_to(row[0]) + 0.0004, 2.0)
		var to: Color = row[2]
		out += Vector3(to.r, to.g, to.b) * (w * clampf(c.v / row[1], 0.0, 1.5))
		total += w
	if total <= 0.0:
		return c
	out /= total
	return Color(minf(out.x, 1.0), minf(out.y, 1.0), minf(out.z, 1.0), c.a)


## Where a color sits for "nearest": its hue and strength, whatever its
## brightness, then how bright it is.
static func _place(c: Color) -> Vector4:
	var m := maxf(c.v, 0.02)
	return Vector4(c.r / m, c.g / m, c.b / m, pow(m, 0.8) * 0.75)


## Paints a finished model as `skin_id`. Glowing and see-through parts (team
## strips, visors, blades, ghosts) keep their colors. `parts` false leaves out
## what the model draws itself (a new body on a painted model).
static func wear(m: ChampionModel, skin_id: String, parts := true) -> void:
	var e := entry(m.voyager_id, skin_id)
	if e.is_empty() or m.sculpted == null:
		return
	var body := m.sculpted.body
	var mesh := _mesh(skin_id, body.mesh) if m.form == 1 else null
	if e.has("swap%d" % m.form):
		skin_id += "#%d" % m.form
	if mesh != null:
		body.mesh = mesh
	var roles: PackedStringArray = body.mesh.get_meta("roles", PackedStringArray())
	for s in roles.size():
		var white := roles[s].begins_with("rgb:FFFFFF")
		if white and mesh == null:
			continue
		var was := body.get_surface_override_material(s)
		var mat := _painted(was, roles[s].begins_with("hull"))
		if mat == null:
			continue
		if mat.emission_enabled:
			# The death fade finds glowing paint through the parts it came from.
			for part in m.sculpted.hidden_parts:
				if part is MeshInstance3D and part.material_override == was:
					part.material_override = mat
		if not white:
			_paint(mat, skin_id, e, roles[s].begins_with("hull") or roles[s].begins_with("paint2"))
		_finish(mat, e, roles[s].contains("metal"))
		body.set_surface_override_material(s, mat)
	if not parts:
		return
	# Parts the model still draws itself.
	var done := {}
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi == body or mi in m.sculpted.hidden_parts or mi.material_override == null:
			continue
		var old: Material = mi.material_override
		if not done.has(old):
			var mat := _painted(old)
			if mat != null:
				_paint(mat, skin_id, e, false)
				_finish(mat, e, false)
			done[old] = mat
		if done[old] != null:
			mi.material_override = done[old]


## A copy of `mat` to paint, or null when it glows or is see-through. A `hull`
## that glows faintly (Meridian's) is still paint.
static func _painted(mat: Material, hull := false) -> StandardMaterial3D:
	if not (mat is StandardMaterial3D) or (mat.emission_enabled and not hull) or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	return mat.duplicate()


static func _paint(mat: StandardMaterial3D, skin_id: String, e: Dictionary, body: bool) -> void:
	var k := MEAN if mat.albedo_texture != null else 1.0
	var c := mat.albedo_color
	c = recolor(skin_id, Color(c.r * k, c.g * k, c.b * k, c.a))
	if mat.emission_enabled:
		mat.emission = recolor(skin_id, mat.emission)
	var pattern := str(e.get("pattern", ""))
	if body and pattern != "":
		mat.albedo_color = c
		ArtDirection.add_detail(mat, pattern)
	else:
		mat.albedo_color = Color(minf(c.r / k, 1.0), minf(c.g / k, 1.0), minf(c.b / k, 1.0), c.a)


static func _finish(mat: StandardMaterial3D, e: Dictionary, metal: bool) -> void:
	var f = e.get("finish", [])
	if not metal and f is Array and f.size() == 2:
		mat.metallic = float(f[0])
		mat.roughness = float(f[1])


## The Voyager's mesh with this skin's vertex colors, shared by everyone who
## wears it. Null when there is no bake or it was made for another mesh.
static func _mesh(skin_id: String, base: ArrayMesh) -> ArrayMesh:
	if _meshes.has(skin_id):
		return _meshes[skin_id]
	var out: ArrayMesh = null
	var path := DIR + skin_id + ".res"
	if ResourceLoader.exists(path):
		var baked := load(path)
		var colors: Dictionary = baked.get_meta("colors", {})
		var surfaces: Array = base.get("_surfaces")
		var fits: bool = baked.get_meta("mesh", "") == mesh_key(base)
		for s in colors:
			fits = fits and s < surfaces.size() and surfaces[s]["attribute_data"].size() == colors[s].size()
		if fits:
			for s in colors:
				surfaces[s]["attribute_data"] = colors[s]
			out = ArrayMesh.new()
			out.set("_surfaces", surfaces)
			for k in base.get_meta_list():
				out.set_meta(k, base.get_meta(k))
		else:
			push_warning("VoyagerSkins: %s was baked for another mesh; run tools/voyager_skins/bake.tscn" % skin_id)
	_meshes[skin_id] = out
	return out


## Tells one build of a mesh from another by its shape and roles.
static func mesh_key(mesh: ArrayMesh) -> String:
	var bits := PackedStringArray([str(mesh.get_meta("signature", "")), "|".join(mesh.get_meta("roles", PackedStringArray()))])
	for s in mesh.get_surface_count():
		bits.append("%d %d" % [mesh.surface_get_array_len(s), mesh.surface_get_array_index_len(s)])
	return ",".join(bits).md5_text()


## A fingerprint of a skin's color swaps, kept in its bake.
static func swap_key(skin_id: String) -> String:
	return JSON.stringify(catalog().get(skin_id, {}).get("swap", {})).md5_text()
