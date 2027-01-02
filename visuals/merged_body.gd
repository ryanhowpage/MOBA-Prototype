class_name MergedBody
extends RefCounted
## Draws a sculpted Voyager's painted and glowing surfaces in one go instead of
## one by one: a body has up to 22 of them, each with its own material, and every
## one costs the processor again for the picture, the ink outline, the shadow and
## the see-through silhouette. Made once the model is dressed (wear), for matches
## only. The picture stays the same: one shader does what StandardMaterial3D did,
## with the numbers of every material in tables (visuals/shaders/merged_body.gdshader).
##
## The materials themselves stay where they were (`paints`), so the model scripts
## go on animating them, and SculptedBody.sync() copies over what changed. See-
## through surfaces, and any with a setting the shader doesn't know, keep their
## own draw. Presentation only.

const SHADER := preload("res://visuals/shaders/merged_body.gdshader")
const INK_SHADER := preload("res://visuals/shaders/merged_ink.gdshader")
## Rows in the shader's tables. A corner's alpha is its row, plus INKED if its
## surface has an outline.
const ROWS := 32
const INKED := 64
## Most distance LODs the joined surface gets.
const LODS := 8
## What the shader knows about a material besides what fits() checks by hand.
const KNOWN := ["albedo_color", "albedo_texture", "metallic", "roughness", "emission_enabled", "emission",
	"emission_energy_multiplier", "uv1_scale", "uv1_triplanar", "vertex_color_use_as_albedo", "vertex_color_is_srgb",
	"texture_filter", "next_pass", "stencil_mode", "stencil_flags", "stencil_compare", "stencil_reference",
	"resource_local_to_scene", "resource_path", "resource_name", "script"]
const KNOWN_INK := ["albedo_color", "roughness", "cull_mode", "grow", "grow_amount", "next_pass", "stencil_mode",
	"stencil_flags", "stencil_compare", "stencil_reference", "resource_local_to_scene", "resource_path", "resource_name", "script"]

## On a merged body: the material its first surface had.
const FIRST := &"first_paint"

## Off draws every surface by itself again (comparisons, tests).
static var enabled := true
## Tests only: a headless run merges too.
static var when_headless := false
## Joined meshes by the mesh they came from and its rows. Weak: one goes when the
## last Voyager wearing it does.
static var _meshes := {}
static var _ink: ShaderMaterial
static var _sheets: Texture2DArray
## The pictures in _sheets, by the texture a material holds.
static var _sheet_of := {}
## Every stored setting of a new material, to compare others with.
static var _plain := {}

## The mesh as it was and the material of each of its surfaces.
var mesh: ArrayMesh
var paints: Array[Material] = []
var material: ShaderMaterial
## The joined ones, in the order of their rows, and which rows the model script
## may animate (everything but plain paint).
var _rows: Array[StandardMaterial3D] = []
var _live: PackedInt32Array = []
var _paint := PackedColorArray()
var _glow := PackedColorArray()
var _finish := PackedVector4Array()


## Joins the surfaces of `m`'s body. Call it when nothing will dress the model
## any more; ChampionModel.set_form() does it again for the new body.
static func wear(m: ChampionModel) -> void:
	if not enabled or m == null or m.sculpted == null or m.sculpted.merged != null or m.close_view \
			or not (when_headless or DisplayServer.get_name() != "headless"):
		return
	var body := m.sculpted.body
	var out := MergedBody.new()
	out.mesh = body.mesh
	var rows: PackedInt32Array = []
	var rest: PackedInt32Array = []
	var inked := 0
	var format := out.mesh.surface_get_format(0)
	for s in out.mesh.get_surface_count():
		var mat := body.get_surface_override_material(s)
		out.paints.append(mat)
		if rows.size() < ROWS and out.mesh.surface_get_format(s) == format and fits(mat):
			rows.append(s)
			out._rows.append(mat)
			if mat.next_pass != null:
				inked |= 1 << s
		else:
			rest.append(s)
	if rows.size() < 2:
		return
	var silhouette := body.material_overlay
	body.mesh = _joined(out.mesh, rows, rest, inked)
	out._dress(inked != 0)
	body.set_surface_override_material(0, out.material)
	for i in rest.size():
		body.set_surface_override_material(i + 1, out.paints[rest[i]])
	body.material_overlay = silhouette
	# HoverOutline and the see-through silhouette go by the body's first paint.
	body.set_meta(FIRST, out.paints[0])
	m.sculpted.merged = out


## Whether the shader draws `mat` exactly as it is.
static func fits(mat: Material) -> bool:
	if not (mat is StandardMaterial3D) or not _only(mat, KNOWN):
		return false
	var m: StandardMaterial3D = mat
	if m.albedo_texture != null:
		_load_sheets()
		if not _sheet_of.has(m.albedo_texture) or m.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
			return false
		# One that is laid out flat repeats once.
		if m.uv1_scale != Vector3.ONE * m.uv1_scale.x or (not m.uv1_triplanar and m.uv1_scale != Vector3.ONE):
			return false
	if m.vertex_color_use_as_albedo != m.vertex_color_is_srgb:
		return false
	var ink := m.next_pass
	if ink == null:
		return true
	return ink is StandardMaterial3D and _only(ink, KNOWN_INK) and ink.next_pass == null and ink.grow \
			and ink.cull_mode == BaseMaterial3D.CULL_FRONT and is_equal_approx(ink.grow_amount, ArtDirection.INK_WIDTH) \
			and ink.albedo_color.is_equal_approx(ArtDirection.INK) and ink.roughness == 1.0


## True when nothing but `known` differs from a new material.
static func _only(mat: StandardMaterial3D, known: Array) -> bool:
	if _plain.is_empty():
		var fresh := StandardMaterial3D.new()
		for p in fresh.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE:
				_plain[p.name] = fresh.get(p.name)
	for p in _plain:
		if not p in known and mat.get(p) != _plain[p]:
			return false
	return true


static func _load_sheets() -> void:
	if _sheets != null:
		return
	var images: Array[Image] = []
	for kind: String in ArtDirection.SURFACE_TILE.keys() + ArtDirection.WEAR:
		var tex := ArtDirection.detail_texture(kind)
		_sheet_of[tex] = images.size()
		var img: Image = load("res://art/surfaces/%s.png" % kind).get_image()
		img.generate_mipmaps()
		images.append(img)
	_sheets = Texture2DArray.new()
	_sheets.create_from_images(images)


func _dress(inked: bool) -> void:
	material = ShaderMaterial.new()
	material.shader = SHADER
	var picture := PackedVector4Array()
	_paint.resize(ROWS)
	_glow.resize(ROWS)
	_finish.resize(ROWS)
	picture.resize(ROWS)
	for i in _rows.size():
		var m := _rows[i]
		var sheet := -1.0
		if m.albedo_texture != null:
			sheet = _sheet_of[m.albedo_texture]
			material.set_shader_parameter("sheets", _sheets)
		picture[i] = Vector4(sheet, m.uv1_scale.x, 1.0 if m.uv1_triplanar else 0.0, 0.0)
		if m.emission_enabled or not m.vertex_color_use_as_albedo:
			_live.append(i)
		_read(i)
	material.set_shader_parameter("picture", picture)
	_send()
	if inked:
		if _ink == null:
			_ink = ShaderMaterial.new()
			_ink.shader = INK_SHADER
			_ink.set_shader_parameter("ink", ArtDirection.INK)
			_ink.set_shader_parameter("width", ArtDirection.INK_WIDTH)
		material.next_pass = _ink


func _read(i: int) -> void:
	var m := _rows[i]
	_paint[i] = m.albedo_color
	_glow[i] = m.emission
	_finish[i] = Vector4(m.metallic, m.roughness, m.emission_energy_multiplier if m.emission_enabled else 0.0,
			1.0 if m.vertex_color_use_as_albedo else 0.0)


func _send() -> void:
	material.set_shader_parameter("paint", _paint)
	material.set_shader_parameter("glow", _glow)
	material.set_shader_parameter("finish", _finish)


## Copies what the model script changed on its glowing materials.
func update() -> void:
	var changed := false
	var pulsed := false
	for i in _live:
		var m := _rows[i]
		if m.emission != _glow[i] or m.albedo_color != _paint[i]:
			_read(i)
			changed = true
		# Most only pulse: one number, in one table.
		elif m.emission_energy_multiplier != _finish[i].z and m.emission_enabled:
			_finish[i].z = m.emission_energy_multiplier
			pulsed = true
	if changed:
		_send()
	elif pulsed:
		material.set_shader_parameter("finish", _finish)


## Copies every color: for a script that repaints the body itself (`paints`).
func repaint() -> void:
	for i in _rows.size():
		_read(i)
	_send()


## `from` with the surfaces `rows` joined into the first one and `rest` behind it.
static func _joined(from: ArrayMesh, rows: PackedInt32Array, rest: PackedInt32Array, inked: int) -> ArrayMesh:
	var key := "%d %s %d" % [from.get_instance_id(), rows, inked]
	var ref: WeakRef = _meshes.get(key)
	if ref != null and ref.get_ref() != null:
		return ref.get_ref()
	var all: Array = from.get("_surfaces")
	var parts: Array[Dictionary] = []
	for s in rows:
		parts.append(all[s])
	var surfaces: Array = [_join(parts, rows, inked)]
	for s in rest:
		surfaces.append(all[s])
	var out := ArrayMesh.new()
	out.set("_surfaces", surfaces)
	# Keeps the mesh it came from loaded, so the next copy of this Voyager finds both.
	out.set_meta("copy_of", from)
	_meshes[key] = weakref(out)
	return out


## One surface from several of the same format. What the engine stores per
## corner is one run after another: places, then normals with tangents, the
## colors and the wear's place on them, and bones with weights.
static func _join(parts: Array[Dictionary], rows: PackedInt32Array, inked: int) -> Dictionary:
	var places := PackedByteArray()
	var turns := PackedByteArray()
	var looks := PackedByteArray()
	var bones := PackedByteArray()
	var starts: PackedInt32Array = []
	var count := 0
	var box: AABB = parts[0]["aabb"]
	var boxes: Array = []
	for i in parts.size():
		var p := parts[i]
		var n: int = p["vertex_count"]
		var data: PackedByteArray = p["vertex_data"]
		places.append_array(data.slice(0, n * 12))
		turns.append_array(data.slice(n * 12))
		var look: PackedByteArray = p["attribute_data"]
		var step := look.size() / n
		var mark := i | (INKED if inked & (1 << rows[i]) else 0)
		for at in range(3, look.size(), step):
			look[at] = mark
		looks.append_array(look)
		bones.append_array(p["skin_data"])
		starts.append(count)
		count += n
		box = box.merge(p["aabb"])
		var own: Array = p["bone_aabbs"]
		for b in own.size():
			if b >= boxes.size():
				boxes.append(own[b])
			# A box of minus one means that no corner follows this bone.
			elif own[b].size != -Vector3.ONE:
				boxes[b] = own[b] if boxes[b].size == -Vector3.ONE else boxes[b].merge(own[b])
	places.append_array(turns)
	var out := parts[0].duplicate()
	out["vertex_data"] = places
	out["attribute_data"] = looks
	out["skin_data"] = bones
	out["vertex_count"] = count
	out["aabb"] = box
	out["bone_aabbs"] = boxes
	var wide := count > 65535
	# Every level of every part, moved to where its corners are now.
	var levels: Array = []
	var steps: PackedFloat32Array = []
	for i in parts.size():
		var p := parts[i]
		var was_wide: bool = p["vertex_count"] > 65535
		var mine: Array = [[0.0, _moved(p["index_data"], was_wide, starts[i], wide)]]
		var lods: Array = p.get("lods", [])
		for l in range(0, lods.size(), 2):
			mine.append([lods[l], _moved(lods[l + 1], was_wide, starts[i], wide)])
			steps.append(lods[l])
		levels.append(mine)
	out["index_data"] = _level(levels, 0.0)
	out["index_count"] = out["index_data"].size() / (4 if wide else 2)
	# The renderer takes the coarsest level whose error is small enough on screen.
	# A joined level is at most as coarse as each part would have been by itself.
	var joined: Array = []
	steps.sort()
	var last := -1.0
	for k in mini(LODS, steps.size()):
		var error := steps[int((k + 1) * steps.size() / float(mini(LODS, steps.size()))) - 1]
		if error > last:
			joined.append_array([error, _level(levels, error)])
			last = error
	out["lods"] = joined
	return out


static func _level(levels: Array, error: float) -> PackedByteArray:
	var out := PackedByteArray()
	for mine: Array in levels:
		var pick: PackedByteArray = mine[0][1]
		for l in mine:
			if l[0] <= error:
				pick = l[1]
		out.append_array(pick)
	return out


static func _moved(data: PackedByteArray, was_wide: bool, by: int, wide: bool) -> PackedByteArray:
	var n := data.size() / (4 if was_wide else 2)
	var out := PackedByteArray()
	out.resize(n * (4 if wide else 2))
	if not was_wide and not wide:
		# Two at a time: neither half can run over into the other.
		if by == 0:
			return data
		var two := by | by << 16
		for at in range(0, n * 2 - 3, 4):
			out.encode_u32(at, data.decode_u32(at) + two)
		if n % 2 == 1:
			out.encode_u16(n * 2 - 2, data.decode_u16(n * 2 - 2) + by)
		return out
	for i in n:
		var v := (data.decode_u32(i * 4) if was_wide else data.decode_u16(i * 2)) + by
		if wide:
			out.encode_u32(i * 4, v)
		else:
			out.encode_u16(i * 2, v)
	return out
