class_name VoyagerFinish
extends RefCounted
## What a sculpted Voyager's surfaces are made of, seen close: woven cloth,
## grained leather, rubber, scratched metal, chipped paint, mirror visors. The
## menus' 3D stages (VoyagerPedestal, MenuScene3D, ChampionPreview) call
## close_up() on their models and light them with studio(). A match never does:
## there a Voyager is about 100 pixels tall and keeps its cheap painted
## materials, with wear() as their only extra. Presentation only.
##
## Each painted surface of the mesh becomes a ShaderMaterial with one shared
## shader. What it is made of comes from, in order: the skin's metal finish,
## data/voyager_finishes.json (read from the model scripts' own names by
## tools/voyager_finish/roles.py), the Voyager's pattern (ArtDirection.SURFACE)
## for its two main paints, and else each corner's color: black is rubber,
## brown is leather, the rest is plain paint.
## Glowing and see-through surfaces keep their own materials, since the model
## script animates them.

## In the order of the shader's tables. "paint" chips to bare metal, "plain"
## doesn't.
const KINDS := ["canvas", "linen", "twill", "carbon", "leather", "rubber", "metal", "paint", "quilt", "hex", "scale", "frost", "plain", "glass"]
## ArtDirection.SURFACE pattern -> kind.
const OF_PATTERN := {
	"plates": "paint", "carbon": "carbon", "quilt": "quilt", "linen": "linen", "canvas": "canvas",
	"frost": "frost", "brushed": "metal", "hex": "hex", "scale": "scale",
}
## Patterns the close sheet doesn't draw itself: these are laid over it.
const WIDE := ["plates", "canvas", "brushed"]
const FINISHES := "res://data/voyager_finishes.json"
const SHEETS := "res://art/surfaces/finish.png"
const SHADER := "res://visuals/shaders/voyager_finish.gdshader"

## Off draws every Voyager with the match materials (comparisons, tests).
static var enabled := true
## Tests only: a headless run dresses Voyagers too.
static var when_headless := false
static var _finishes := {}
## Copies of meshes with more data per corner, by the original and what was
## added. Weak: a copy goes when the last Voyager wearing it does.
static var _copies := {}
static var _studio: Sky
## The match _worn_here() last answered for, and what it began with.
static var _match := 0
static var _match_on := true


## Dresses `m`'s sculpted body for a close view. Call it after the model is
## made, and again after its body changes (ChampionModel.set_form does).
static func close_up(m: ChampionModel) -> void:
	if not is_on() or m == null or m.sculpted == null or not _drawn():
		return
	m.close_view = true
	var body := m.sculpted.body
	var roles: PackedStringArray = body.mesh.get_meta("roles", PackedStringArray())
	var kinds: PackedInt32Array = []
	for s in roles.size():
		var mat := body.get_surface_override_material(s)
		kinds.append(kind_of(m, roles[s], mat) if _paintable(roles[s], mat) else -1)
	body.mesh = rested(body.mesh, kinds)
	for s in roles.size():
		if kinds[s] != -1:
			body.set_surface_override_material(s, _dressed(body.get_surface_override_material(s)))


## Whether Voyagers in this match wear their stains. A match keeps the choice it
## began with: a copy made after a change would look different from its Voyager.
static func _worn_here() -> bool:
	if not is_instance_valid(Game.world):
		return is_on()
	if Game.world.get_instance_id() != _match:
		_match = Game.world.get_instance_id()
		_match_on = Display.effect("voyager_materials")
	return enabled and _match_on


static func is_on() -> bool:
	return enabled and Display.effect("voyager_materials")


static func _drawn() -> bool:
	return when_headless or DisplayServer.get_name() != "headless"


## Whether a surface is still paint the model script never touches.
static func _paintable(role: String, mat: Material) -> bool:
	if not (mat is StandardMaterial3D) or mat.emission_enabled or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	return not role.begins_with("var:") or role.contains("+ao")


## The place in KINDS of surface `role` (a white one listed with a "!" is that
## through and through). KINDS.size() more: go by each
## corner's color, and this kind where the color says nothing.
static func kind_of(m: ChampionModel, role: String, mat: StandardMaterial3D) -> int:
	var named := _named(m, role)
	if named == "glass":
		return KINDS.find("glass")
	var main := role.begins_with("hull") or role.begins_with("paint2")
	if role.contains("+metal") or (mat.metallic >= 0.45 and not role.begins_with("trim") and not role.begins_with("accent")):
		return KINDS.find("metal")
	if named != "":
		return KINDS.find(named)
	if main:
		return KINDS.find(OF_PATTERN.get(_pattern(mat), "paint"))
	if role.begins_with("trim"):
		return KINDS.find("rubber")
	var white := _named(m, "white") if role.begins_with("rgb:FFFFFF") else ""
	if white.ends_with("!"):
		return KINDS.find(white.trim_suffix("!"))
	return KINDS.size() + KINDS.find(white if white != "" else "plain")


static func _named(m: ChampionModel, role: String) -> String:
	if _finishes.is_empty():
		_finishes = JSON.parse_string(FileAccess.get_file_as_string(FINISHES))
	var own: Dictionary = _finishes.get(m.skin_id, {})
	return own.get(role, _finishes.get(m.voyager_id, {}).get(role, ""))


## Which ArtDirection pattern a material wears ("" for none).
static func _pattern(mat: StandardMaterial3D) -> String:
	for kind in ArtDirection.SURFACE_TILE:
		if mat.albedo_texture == ArtDirection.detail_texture(kind):
			return kind
	return ""


## The kind of a corner painted `c` on a surface without a name (`other` when
## the color doesn't tell).
static func kind_by_color(c: Color, other: int) -> int:
	if c.v < 0.15:
		return KINDS.find("rubber")
	if c.v < 0.62 and c.s > 0.38 and c.h > 0.02 and c.h < 0.11:
		return KINDS.find("leather")
	return other


static func _dressed(from: StandardMaterial3D) -> ShaderMaterial:
	var to := ShaderMaterial.new()
	to.shader = load(SHADER)
	to.set_shader_parameter("sheets", load(SHEETS))
	var c := from.albedo_color
	var wide := _pattern(from)
	if wide in WIDE:
		to.set_shader_parameter("pattern", from.albedo_texture)
		to.set_shader_parameter("pattern_scale", from.uv1_scale.x)
	elif from.albedo_texture != null:
		# The close sheet draws this pattern, and averages the paint itself.
		var k := WEAR_MEAN if wide == "" else ArtDirection.DETAIL_MEAN
		c = Color(c.r * k, c.g * k, c.b * k, c.a)
	to.set_shader_parameter("paint", c)
	to.next_pass = from.next_pass
	return to


## A copy of `mesh` that carries each corner's rest position (CUSTOM0), rest
## normal and kind (CUSTOM1), with the same shape, bones and distance LODs.
## `kinds` has one entry per surface: what kind_of() says, or -1 to leave the
## surface as it is.
static func rested(mesh: ArrayMesh, kinds: PackedInt32Array) -> ArrayMesh:
	var key := "%d %s" % [mesh.get_instance_id(), kinds]
	var made := _made(key)
	if made != null:
		return made
	var surfaces: Array = mesh.get("_surfaces")
	for s in kinds.size():
		if kinds[s] == -1:
			continue
		var arr := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var colors = arr[Mesh.ARRAY_COLOR]
		var place := verts.to_byte_array().to_int32_array()
		var kind := kinds[s] % KINDS.size()
		var other := kind
		var by_color: bool = kinds[s] >= KINDS.size() and colors != null
		var more := PackedInt32Array()
		more.resize(verts.size() * 4)
		for i in verts.size():
			if by_color:
				kind = kind_by_color(colors[i], other)
			var d := norms[i]
			more[i * 4] = place[i * 3]
			more[i * 4 + 1] = place[i * 3 + 1]
			more[i * 4 + 2] = place[i * 3 + 2]
			more[i * 4 + 3] = int(d.x * 127.5 + 127.5) | int(d.y * 127.5 + 127.5) << 8 | int(d.z * 127.5 + 127.5) << 16 | kind << 24
		_append(surfaces[s], more, Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 \
				| Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return _make(key, mesh, surfaces)


## Adds `more` (whole 32-bit words per corner) behind what each corner of a
## surface already stores.
static func _append(surface: Dictionary, more: PackedInt32Array, format: int) -> void:
	var n: int = surface["vertex_count"]
	var was: PackedInt32Array = (surface.get("attribute_data", PackedByteArray()) as PackedByteArray).to_int32_array()
	var old := was.size() / n
	var extra := more.size() / n
	var out := PackedInt32Array()
	out.resize(n * (old + extra))
	var o := 0
	for i in n:
		for j in old:
			out[o] = was[i * old + j]
			o += 1
		for j in extra:
			out[o] = more[i * extra + j]
			o += 1
	surface["attribute_data"] = out.to_byte_array()
	surface["format"] = int(surface["format"]) | format


static func _made(key: String) -> ArrayMesh:
	var ref: WeakRef = _copies.get(key)
	return ref.get_ref() if ref != null else null


static func _make(key: String, mesh: ArrayMesh, surfaces: Array) -> ArrayMesh:
	var copy := ArrayMesh.new()
	copy.set("_surfaces", surfaces)
	for k in mesh.get_meta_list():
		copy.set_meta(k, mesh.get_meta(k))
	# Keeps the original loaded as long as the copy is worn, so the next one of
	# this Voyager (a decoy in the middle of a fight) finds both ready.
	copy.set_meta("copy_of", mesh)
	_copies[key] = weakref(copy)
	return copy


## The light a menu stage's metal and visors mirror: a tall warm window at the
## front left, a cool strip at the right and a violet glow behind, over a dark
## floor. Put it on an environment with reflect().
const STUDIO := """
vec3 studio(vec3 d) {
	vec3 col = mix(vec3(0.03, 0.035, 0.055), vec3(0.2, 0.22, 0.3), smoothstep(-0.25, 0.5, d.y));
	vec3 key = normalize(vec3(-0.62, 0.55, 0.62));
	vec3 side = normalize(cross(key, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, key);
	vec2 q = vec2(dot(d, side), dot(d, up)) / max(dot(d, key), 0.001);
	float box = smoothstep(0.42, 0.3, abs(q.x)) * smoothstep(0.62, 0.45, abs(q.y)) * step(0.0, dot(d, key));
	col += vec3(2.6, 2.4, 2.1) * box;
	float strip = smoothstep(0.16, 0.08, abs(atan(d.x, d.z) - 1.25)) * smoothstep(-0.2, 0.1, d.y) * smoothstep(0.95, 0.7, d.y);
	col += vec3(0.9, 1.25, 1.7) * strip;
	col += vec3(0.5, 0.35, 0.8) * smoothstep(-0.2, -0.9, d.z) * smoothstep(-0.3, 0.3, d.y) * 0.8;
	return col;
}
"""


## Lets metal and visors in `env`'s world mirror the studio. The background
## and the soft light stay as they are.
static func reflect(env: Environment) -> void:
	if not is_on():
		return
	if _studio == null:
		_studio = Sky.new()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type sky;\n" + STUDIO + "void sky() {\n\tCOLOR = studio(EYEDIR);\n}\n"
		_studio.sky_material = m
		_studio.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = _studio
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


## In a match: stains and streaks on the parts that are one flat color. Metal
## gets scratched streaks, everything else soft folds and dirt; the average
## color stays the same. The picture is laid out on the rest pose (UV), so it
## doesn't crawl over a swinging hammer, and costs one texture read. Glowing
## parts, visors and paint with a pattern of its own stay as they are.
static func wear(m: ChampionModel) -> void:
	if not _worn_here() or m.sculpted == null or not _drawn():
		return
	var body := m.sculpted.body
	var roles: PackedStringArray = body.mesh.get_meta("roles", PackedStringArray())
	# Past 1 on purpose for white, or it would turn gray.
	var k := 1.0 / WEAR_MEAN
	for s in roles.size():
		var mat := body.get_surface_override_material(s) as StandardMaterial3D
		if mat == null or not _paintable(roles[s], mat) or mat.albedo_texture != null or _named(m, roles[s]) == "glass":
			continue
		mat.albedo_texture = ArtDirection.detail_texture("worn" if roles[s].contains("+metal") else "soft")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.albedo_color = Color(mat.albedo_color.r * k, mat.albedo_color.g * k, mat.albedo_color.b * k, mat.albedo_color.a)
	body.mesh = unrolled(body.mesh)


## One repeat (m) of the match wear.
const WEAR_TILE := 0.9
## Average brightness of its pictures.
const WEAR_MEAN := 0.75
## The wear is projected from one corner of the room, so it has no seams.
const WEAR_U := Vector3(0.8, 0.0, -0.6)
const WEAR_V := Vector3(-0.36, -0.8, -0.48)


## A copy of `mesh` with the wear laid out in its UVs.
static func unrolled(mesh: ArrayMesh) -> ArrayMesh:
	var key := "%d uv" % mesh.get_instance_id()
	var made := _made(key)
	if made != null:
		return made
	var surfaces: Array = mesh.get("_surfaces")
	for s in surfaces.size():
		if int(surfaces[s]["format"]) & (Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES):
			continue
		var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		uv.resize(verts.size())
		for i in verts.size():
			uv[i] = Vector2(verts[i].dot(WEAR_U), verts[i].dot(WEAR_V)) / WEAR_TILE
		_append(surfaces[s], uv.to_byte_array().to_int32_array(), Mesh.ARRAY_FORMAT_TEX_UV)
	return _make(key, mesh, surfaces)
