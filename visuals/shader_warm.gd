class_name ShaderWarm
extends RefCounted
## Prepares the effect shaders a match can need while the loading screen is up.
##
## The graphics card needs a prepared pipeline for each shader together with
## the vertex data of the mesh it is drawn on, and the renderer waits for a new
## one: 40 ms for one and up to 0.2 s for a few at once on the first launch
## (PC3, Dec 31). MatchLoading.warm draws most effects once, but not every
## piece of every cast, hit and passive. This list names all of them, so each
## is drawn once on a triangle, far above the map. What a skin draws of its
## own is prepared for the skins worn in the match (skin).
##
## tests/ability_fx_smoke.gd plays every ability and fails when one draws a
## shader on a mesh that isn't covered here: add its row to SHARED or KIT.

const DIR := "res://visuals/shaders/"
const KITS := "res://visuals/fx_kits/"
const SKINS := "res://visuals/fx_kits/skins/"

const _V := Mesh.ARRAY_FORMAT_VERTEX
const _UV := Mesh.ARRAY_FORMAT_TEX_UV
const _COLOR := Mesh.ARRAY_FORMAT_COLOR
const _SOLID := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT
const _FULL := _SOLID | _UV
const _BOTH := _FULL | Mesh.ARRAY_FORMAT_TEX_UV2
const _BODY := _SOLID | _COLOR | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS
const _BEAST := _SOLID | _COLOR | Mesh.ARRAY_FORMAT_TEX_UV2
## A sculpted body as a match wears it (VoyagerFinish.wear).
const _WORN := _BODY | _UV
const _MODEL := _V | _UV | Mesh.ARRAY_FORMAT_TEX_UV2
## Added to a row's vertex data: the mesh is a triangle strip.
const STRIP := 1 << 40

## Shaders any Voyager's effects may use, with the vertex data of each kind of
## mesh they are drawn on.
const SHARED := {
	"epoch_clock": [_FULL], "fx_after_image": [_BODY], "fx_arc": [_FULL], "fx_beam": [_FULL], "fx_belt": [_FULL, _SOLID, _SOLID | _COLOR],
	"fx_bubble": [_FULL], "fx_flame": [_FULL], "fx_flock": [_SOLID | _COLOR], "fx_flock_trail": [_FULL], "fx_floor_mark": [_FULL], "fx_ground": [_FULL],
	"fx_grow": [_SOLID, _SOLID | _COLOR], "fx_grow_soft": [_SOLID | _COLOR], "fx_gun_beam": [_BOTH], "fx_gun_flare": [_FULL],
	"fx_hole": [_FULL], "fx_hole_ball": [_FULL], "fx_ice_sheet": [_FULL], "fx_jet": [_FULL], "fx_lane": [_FULL],
	"fx_mark": [_SOLID | _COLOR], "fx_molten": [_FULL], "fx_mote": [_FULL], "fx_orb": [_FULL], "fx_orbit": [_FULL, _SOLID],
	"fx_pad_post": [_FULL], "fx_pane": [_BOTH], "fx_progress_ring": [_FULL], "fx_prop": [_SOLID | _COLOR, _BEAST], "fx_puff": [_FULL], "fx_quasar_core": [_FULL],
	"fx_ray": [_FULL], "fx_ribbon": [_FULL, _FULL | _COLOR], "fx_rift": [_FULL], "fx_ring": [_FULL], "fx_scan": [_MODEL], "fx_shot": [_FULL, _V | _UV],
	"fx_slash": [_V | _UV], "fx_solid": [_FULL, _SOLID, _SOLID | _COLOR], "fx_spray": [_FULL], "fx_strand": [_BOTH], "fx_strip": [_FULL],
	"fx_stroke": [_V | _UV], "fx_swarm": [_SOLID | _COLOR], "fx_swing": [_V | _UV, _V | _UV | STRIP], "fx_tide": [_V | _UV],
	"fx_toss": [_FULL, _SOLID, _SOLID | _COLOR], "fx_tower_cracks": [_SOLID | _COLOR],
	"fx_veil": [_V], "fx_wave": [_FULL],
	"status_body": [_WORN, _BODY],
	"model_fx_arc": [_MODEL], "model_fx_blade": [_MODEL], "model_fx_flame": [_MODEL], "model_fx_gas": [_MODEL],
	"model_fx_jet": [_MODEL], "model_fx_mote": [_MODEL], "model_fx_orb": [_MODEL],
	"snow_print": [_FULL],
}
## A Voyager's own shaders (visuals/fx_kits/<id>.gdshader and <id>_*.gdshader)
## and its skins' (visuals/fx_kits/skins/) are drawn on Godot's flat and round
## meshes, except these.
const KIT := {
	"cadence_static": [_V | _UV | STRIP], "vela_sail": [_V | _UV],
	"loud_ribbon": [_FULL | STRIP], "sea_ghost": [_SOLID | _COLOR], "weather_rain": [_V | _COLOR | _UV],
	"spirit_light": [_SOLID | _COLOR], "light_beast": [_BEAST],
	# Voyager Test
	"airlock_door": [_FULL | _COLOR], "gemini_pilot_depth": [_SOLID | _COLOR], "maser_wave": [_MODEL],
	"matriarch_herd": [_SOLID | _COLOR], "torpor_moth": [_FULL | _COLOR], "torpor_swarm": [_FULL | _COLOR],
}

## Godot's own materials (MatchLoading.mix_material rows) on meshes other than
## the sphere MatchLoading draws MAT_MIXES on, with their vertex data: gate and
## skillshot parts, pickups, bars, probes, see-through bodies, lane arcs and a
## destroyed tower's rubble.
const BUILT_IN := [
	[{}, [_SOLID, _FULL, _FULL | _COLOR]],
	[{"alpha": true}, [_SOLID | _COLOR]],
	[{"alpha_prepass": true}, [_SOLID]],
	[{"emission": true}, [_SOLID, _SOLID | _COLOR, _FULL | _COLOR]],
	[{"alpha": true, "emission": true}, [_SOLID | _COLOR, _BODY]],
	[{"alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "emission": true}, [_BODY]],
	[{"vcol": true}, [_FULL]],
	[{"cull": BaseMaterial3D.CULL_FRONT, "grow": true}, [_FULL, _FULL | _COLOR]],
	[{"alpha": true, "cull": BaseMaterial3D.CULL_FRONT, "grow": true}, [_BODY]],
	[{"unshaded": true, "alpha": true, "no_depth": true}, [_SOLID]],
	[{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED}, [_V]],
	[{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "no_depth": true}, [_V]],
	[{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "vcol": true}, [_V | _COLOR]],
	[{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_DISABLED, "vcol": true}, [_V | _COLOR]],
]

## Shaders prepared so far, kept for the session: freeing one frees its
## pipelines with it.
static var _kept := {}
## Shared shaders still to be asked for by `ahead`. Null: not started yet.
static var _ahead = null


## Starts compiling the shared effect shaders while the player is still in the
## menus, one a frame (1 to 2 ms each; the rest runs on the renderer's own
## threads). Done once per session. The pipelines are still made while the
## match loads (`shared`): the renderer waits for those, which would make the
## menu jerk. `headless` is for the smoke test.
static func ahead(tree: SceneTree, headless := false) -> void:
	if _ahead != null or (DisplayServer.get_name() == "headless" and not headless):
		return
	_ahead = SHARED.keys().map(func(id: String) -> String: return DIR + id + ".gdshader")
	_ahead.append(KITS + "item.gdshader")
	tree.process_frame.connect(_ask_next.bind(tree))


static func _ask_next(tree: SceneTree) -> void:
	if _ahead.is_empty():
		tree.process_frame.disconnect(_ask_next)
		return
	ask(_ahead.pop_back())


## Loads the shader at `path`, keeps it, and has the renderer start compiling
## it in the background.
static func ask(path: String) -> Shader:
	if not _kept.has(path):
		_kept[path] = load(path)
		(_kept[path] as Shader).get_rid()
	return _kept[path]


## Draws every shared effect shader and built-in material once under `root`.
static func shared(root: Node3D) -> void:
	for id: String in SHARED:
		_draw(root, DIR + id + ".gdshader", SHARED[id])
	_draw(root, KITS + "item.gdshader", [_FULL])
	for row: Array in BUILT_IN:
		var mat := MatchLoading.mix_material(row[0])
		_place(root, mat, row[1])
		ShaderKeep.hold(mat)


## Draws every shader of Voyager `id`'s own once under `root`.
static func voyager(root: Node3D, id: String) -> void:
	for path in own(id):
		_draw(root, path, KIT.get(path.get_file().get_basename(), [_FULL]))


## Draws every shader skin `skin_id`'s effects have of their own once under `root`.
static func skin(root: Node3D, skin_id: String) -> void:
	for path in skin_own(skin_id):
		_draw(root, path, KIT.get(path.get_file().get_basename(), [_FULL]))


## The paths of Voyager `id`'s own shaders.
static func own(id: String) -> PackedStringArray:
	return _named(KITS, id)


## The paths of the shaders skin `skin_id`'s effects have of their own: the
## files named after it, the ground its kit paints, and what the kit's scripts
## and the ones they share with other skins name in a constant.
static func skin_own(skin_id: String) -> PackedStringArray:
	var kit := SkinKit.effects(skin_id)
	if kit == null:
		return PackedStringArray()
	if kit is ToneKit:
		kit = kit.kit
	var out := _named(SKINS, skin_id)
	# A few skins call up its animals of light by class name.
	_add(out, LightBeasts.SHADER)
	if kit.shader != null:
		_add(out, kit.shader)
	var scripts: Array[Script] = [kit.get_script()]
	var at := 0
	while at < scripts.size():
		var script := scripts[at]
		at += 1
		var linked := script.get_script_constant_map().values()
		linked.append(script.get_base_script())
		for value in linked:
			if value is Shader:
				_add(out, value)
			elif value is Script and not scripts.has(value) and value.resource_path.begins_with(SKINS):
				scripts.append(value)
	return out


## Adds a shader's path, unless `shared` or `voyager` prepares it already.
static func _add(out: PackedStringArray, shader: Shader) -> void:
	var path := shader.resource_path
	if path.get_base_dir() + "/" in [DIR, KITS] or path.is_empty() or out.has(path):
		return
	out.append(path)


static func _named(dir: String, id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in ResourceLoader.list_directory(dir):
		if file.get_extension() == "gdshader" and (file.get_basename() == id or file.begins_with(id + "_")):
			out.append(dir + file)
	return out


## Whether the loading screen prepares the effect shader at `path` for a mesh
## surface with this vertex data (public for the smoke test).
static func covers(path: String, format: int, strip := false) -> bool:
	var id := path.get_file().get_basename()
	var rows: Array = SHARED.get(id, []) if path.begins_with(DIR) else KIT.get(id, [_FULL])
	return rows.has(vertex_data(format) | (STRIP if strip else 0))


## The part of a surface format that decides the pipeline: which vertex data
## it has. Whether it has indices doesn't matter.
static func vertex_data(format: int) -> int:
	return format & (_BOTH | _BODY)


static func _draw(root: Node3D, path: String, rows: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = ask(path)
	_place(root, mat, rows)


static func _place(root: Node3D, mat: Material, rows: Array) -> void:
	for row: int in rows:
		var mi := MeshInstance3D.new()
		mi.mesh = triangle(row)
		mi.material_override = mat
		root.add_child(mi)


## A small mesh with exactly the vertex data of `row`.
static func triangle(row: int) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT])
	if row & Mesh.ARRAY_FORMAT_NORMAL:
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	if row & Mesh.ARRAY_FORMAT_TANGENT:
		arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	if row & Mesh.ARRAY_FORMAT_COLOR:
		arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	if row & Mesh.ARRAY_FORMAT_TEX_UV:
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT])
	if row & Mesh.ARRAY_FORMAT_TEX_UV2:
		arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT])
	if row & Mesh.ARRAY_FORMAT_BONES:
		arrays[Mesh.ARRAY_BONES] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP if row & STRIP else Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
