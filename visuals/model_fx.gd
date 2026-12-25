class_name ModelFx
extends Node3D
## The fire, gas and plasma that belong to a Voyager's own body: a flame it
## holds, the jets on its back, steam from its vents, a caged sun, lightning
## between its hands. They run all match, follow the part they sit on (elbow
## bends, swings and falls included) and trail behind it when it moves.
##
## What each Voyager gives off is a row in ModelFxRows. Everything of one kind
## and size on one Voyager is a single draw of a few quads the shader animates
## (visuals/shaders/model_fx_*.gdshader): no particle nodes, no lights and
## nothing simulated, so ten Voyagers stay cheap. Presentation only: a headless
## server never builds it. Effects of abilities live in AbilityFx and FlameFx;
## a shot inside a gun's barrel is GunCharge's.

const SHADERS := {
	"flame": preload("res://visuals/shaders/model_fx_flame.gdshader"),
	"jet": preload("res://visuals/shaders/model_fx_jet.gdshader"),
	"blade": preload("res://visuals/shaders/model_fx_blade.gdshader"),
	"arc": preload("res://visuals/shaders/model_fx_arc.gdshader"),
	"orb": preload("res://visuals/shaders/model_fx_orb.gdshader"),
	"gas": preload("res://visuals/shaders/model_fx_gas.gdshader"),
	"mote": preload("res://visuals/shaders/model_fx_mote.gdshader"),
}
## How much of the way its part moves each kind is left behind, in seconds.
const TRAIL := {"flame": 0.05, "jet": 0.03, "blade": 0.0, "arc": 0.0, "orb": 0.0, "gas": 0.45, "mote": 0.35}
## Most a piece is left behind (m).
const MAX_TRAIL := 1.1
## Off builds none (comparisons, the cost bench).
static var on := true

## How many pieces -> a mesh of that many quads.
static var _meshes := {}
## One material per kind, colors and settings, shared by every Voyager.
static var _mats := {}

var model: ChampionModel
## The skin whose tones color a row that is the Voyager's own, or null.
var tones: SkinKit
var _emitters: Array[Emitter] = []
## Effects that take the color of one of the model's own materials, which its
## script changes: [the effect's material, the model's material, color shown].
var _painted: Array = []
## Hidden since the last update (fog, stealth): what it knew of its motion and
## strength is old news.
var _unseen := false


## One thing the body gives off: a row of ModelFxRows on one part.
class Emitter:
	var kind := ""
	var node: Node3D
	## An arc's other end, and the part whose showing and height scale it.
	var to: Node3D
	var of: Node3D
	var at := Vector3.ZERO
	var to_at := Vector3.ZERO
	var dir := Vector3.UP
	var size := Vector3.ONE
	var up := 0.0
	var extra := 0.0
	var grow := 0.0
	var trail := 0.0
	var dies := 0.6
	var most := 2.6
	var scaled := false
	var always := false
	var power: Array = [1.0, 0.0, 0.0, 0.0, 0.0]
	var keys := {}
	var seed_ := 0.0
	var draw: MultiMesh
	var slot := 0
	## Its strength now, where it was last frame and the wind it feels.
	var shown := 0.0
	var was := Vector3.INF
	var wind := Vector3.ZERO


## Builds what Voyager `id` gives off, or returns null if it has no row (or
## there is no screen to draw on).
static func attach(m: ChampionModel, id: String) -> ModelFx:
	var row: Dictionary = ModelFxRows.ROWS.get(id, {})
	var kit := SkinKit.of(m.skin_id)
	if kit != null and kit.body_fx != null:
		row = kit.body_fx
	var own: bool = kit != null and (kit.body_fx != null or m.form <= kit.body_fx_forms.size())
	if kit != null and m.form <= kit.body_fx_forms.size():
		row = kit.body_fx_forms[m.form - 1]
	if not on or not AbilityFx.enabled() or row.is_empty():
		return null
	var fx := ModelFx.new()
	fx.name = "ModelFx"
	fx.model = m
	# The Voyager's own fire or gas, in the skin's colors.
	if kit != null and not own and not kit.tones.is_empty():
		fx.tones = kit
	fx._build(row)
	m.add_child(fx)
	fx.update(0.0)
	return fx


## The node a row names: a variable of the model, or one entry of a list
## ("_flames[0]").
static func find(m: ChampionModel, path: String) -> Node3D:
	var v = m.get(path.get_slice("[", 0))
	if path.ends_with("]"):
		var i := int(path.get_slice("[", 1))
		v = v[i] if v is Array and i < v.size() else null
	# Some lists hold [part, its settings...].
	if v is Array and not v.is_empty():
		v = v[0]
	return v as Node3D


func _build(row: Dictionary) -> void:
	for path: String in row.get("hide", []):
		_hide(find(model, path))
	# Emitters that share a material and a piece count share a draw.
	var draws := {}
	for spec: Dictionary in row.get("fx", []):
		if spec.has("col") and tones != null:
			spec = spec.duplicate()
			spec.col = spec.col.map(func(c: String) -> String: return tones.tone(Color(c)).to_html())
		if spec.has("paint") and not model.get(spec.paint) is StandardMaterial3D:
			push_warning("ModelFx: %s has no material %s" % [model.voyager_id, spec.paint])
			continue
		var key := [_painted_material(spec) if spec.has("paint") else _material(spec), int(spec.get("n", 1))]
		# "each" repeats a spec on several nodes.
		for path: String in spec.get("each", [spec.get("on", "")]):
			var node := find(model, path)
			var to: Node3D = find(model, spec.to) if spec.has("to") else null
			var of: Node3D = find(model, (spec.of as String).replace("*", path)) if spec.has("of") else null
			if node == null or spec.has("to") and to == null or spec.has("of") and of == null:
				push_warning("ModelFx: %s has no part %s" % [model.voyager_id,
						path if node == null else spec.to if spec.has("to") and to == null else spec.of])
				continue
			var e := Emitter.new()
			e.kind = spec.kind
			e.node = node
			e.to = to
			e.of = of
			e.trail = TRAIL[e.kind]
			e.seed_ = fposmod(_emitters.size() * 0.37 + 0.13, 1.0)
			for k in ["at", "dir", "size", "up", "extra", "grow", "trail", "dies", "most", "scaled", "always", "keys", "to_at"]:
				if spec.has(k):
					e.set(k, spec[k])
			# Tongues, puffs and motes have no use for "extra", so it holds the ring.
			e.extra = spec.get("ring", e.extra)
			for i in (spec.get("power", []) as Array).size():
				e.power[i] = float(spec.power[i])
			if not draws.has(key):
				draws[key] = []
			e.slot = draws[key].size()
			draws[key].append(e)
			_emitters.append(e)
	for key: Array in draws:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = _pieces(key[1])
		mm.instance_count = draws[key].size()
		var draw := MultiMeshInstance3D.new()
		draw.multimesh = mm
		draw.material_override = key[0]
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4))
		add_child(draw)
		for e: Emitter in draws[key]:
			e.draw = mm


## A stand-in the effect replaces: stops drawing, but the model script can
## still move it, so an effect can follow it ("of").
func _hide(n: Node3D) -> void:
	if n == null:
		return
	if model.sculpted != null:
		model.sculpted.stop_drawing(n)
	var parts := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		parts.append(n)
	for p: MeshInstance3D in parts:
		p.layers = 0


static func _material(spec: Dictionary) -> ShaderMaterial:
	var key := "%s %s %s" % [spec.kind, spec.col, spec.get("set", {})]
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADERS[spec.kind]
		for i in 3:
			mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(spec.col[i]))
		var extra: Dictionary = spec.get("set", {})
		for k: String in extra:
			mat.set_shader_parameter(k, extra[k])
		_mats[key] = mat
	return _mats[key]


## A material of this Voyager's own, colored like the model material that
## "paint" names (a jet that turns red with an ability, a team's own core).
func _painted_material(spec: Dictionary) -> ShaderMaterial:
	var source := model.get(spec.paint) as StandardMaterial3D
	for p: Array in _painted:
		if p[1] == source and p[0].shader == SHADERS[spec.kind] and p[3] == spec.get("set", {}):
			return p[0]
	var mat := ShaderMaterial.new()
	mat.shader = SHADERS[spec.kind]
	var extra: Dictionary = spec.get("set", {})
	for k: String in extra:
		mat.set_shader_parameter(k, extra[k])
	_painted.append([mat, source, Color(0, 0, 0, 0), extra])
	return mat


func _paint() -> void:
	for p: Array in _painted:
		var col: Color = p[1].emission if p[1].emission_enabled else p[1].albedo_color
		if col == p[2]:
			continue
		p[2] = col
		p[0].set_shader_parameter("deep", Color.from_hsv(col.h, minf(col.s * 1.35 + 0.1, 1.0), col.v * 0.8))
		p[0].set_shader_parameter("mid", col)
		p[0].set_shader_parameter("hot", col.lerp(Color.WHITE, 0.75))


## `n` quads, each from its root (y 0) to its end (y 1) in five steps so it can
## bend. UV2 tells the shader which piece it is.
static func _pieces(n: int) -> ArrayMesh:
	if _meshes.has(n):
		return _meshes[n]
	const STEPS := 5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var which := PackedVector2Array()
	var idx := PackedInt32Array()
	for q in n:
		for i in STEPS + 1:
			var y := float(i) / STEPS
			for x in [0.0, 1.0]:
				verts.append(Vector3(x - 0.5, y, 0))
				uvs.append(Vector2(x, 1.0 - y))
				which.append(Vector2(float(q) / n, RiseFx.odd(q * 3 + 1)))
			if i < STEPS:
				var k := (q * (STEPS + 1) + i) * 2
				idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = which
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[n] = mesh
	return mesh


## Called by the model after it has posed its body for this frame.
func update(delta: float) -> void:
	if delta > 0.0 and not is_visible_in_tree():
		_unseen = true
		return
	var fresh := delta == 0.0 or _unseen
	_unseen = false
	_paint()
	var world := model.global_transform if model.is_inside_tree() else Transform3D.IDENTITY
	var follow := 1.0 - exp(-delta * 9.0)
	var ease := 1.0 - exp(-delta * 16.0)
	for e in _emitters:
		var power := _power(e)
		if fresh:
			e.was = Vector3.INF
			e.wind = Vector3.ZERO
		# Eases, so a jet lights and dies instead of popping.
		var before := e.shown
		e.shown = power if fresh else lerpf(before, power, ease)
		if e.shown < 0.02:
			if before >= 0.02 or fresh:
				e.draw.set_instance_transform(e.slot, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), e.at))
				e.draw.set_instance_custom_data(e.slot, Color(0, 0, 0, 0))
			e.was = Vector3.INF
			e.wind = Vector3.ZERO
			continue
		var part := _pose_of(e.node)
		var at := part * e.at
		if e.trail > 0.0 and delta > 0.0:
			var here := world * at
			if e.was != Vector3.INF:
				var v := (here - e.was) / delta
				# A teleport is not a gust.
				if v.length_squared() < 900.0:
					e.wind = e.wind.lerp(v, follow)
			e.was = here
		_place(e, part, at)


func _place(e: Emitter, part: Transform3D, at: Vector3) -> void:
	var size := e.size
	if e.grow > 0.0 and e.shown > 1.0:
		size *= 1.0 + e.grow * (e.shown - 1.0)
	if e.scaled:
		size *= part.basis.get_scale().x
	var basis: Basis
	var extra := e.extra
	if e.to != null:
		# Lightning: from one point to the other.
		var span := _pose_of(e.to) * e.to_at - at
		if span.length_squared() < 0.0001:
			span = Vector3(0, 0.01, 0)
		basis = Basis(Vector3(size.x, 0, 0), span, Vector3(0, 0, 1))
		extra = span.length() / size.x
	elif e.kind == "orb":
		basis = Basis.from_scale(Vector3(size.x, size.x, size.x))
	else:
		var way := part.basis * e.dir
		if way.length_squared() < 0.0001:
			# The script shrank its part away.
			e.draw.set_instance_transform(e.slot, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), at))
			return
		var turn := _across(way.normalized())
		basis = Basis(turn.x * size.x, turn.y * size.y, turn.z * size.z)
	var wind := (e.wind * -e.trail).limit_length(MAX_TRAIL)
	e.draw.set_instance_transform(e.slot, Transform3D(basis, at))
	e.draw.set_instance_custom_data(e.slot, Color(e.seed_, e.shown, e.up, extra))
	e.draw.set_instance_color(e.slot, Color(wind.x, wind.y, wind.z, 1.0))


## Axes with Y along `dir`.
static func _across(dir: Vector3) -> Basis:
	if dir.dot(Vector3.UP) < -0.999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, dir))


## Where a part of the body is drawn: its node, plus the bend the sculpted
## arm or leg it hangs from has.
func _pose_of(n: Node3D) -> Transform3D:
	if model.sculpted != null:
		return model.sculpted.drawn_xform(n)
	return BlendedBody.model_xform(model, n)


## How strongly an emitter burns now. `power` is [standing, + walking, + while
## an attack winds up, + as it releases, + while an ability is cast]; "keys"
## replaces the last for the abilities it lists. "of" follows a part of the
## model script instead: out while it is hidden, else as long as it is tall.
func _power(e: Emitter) -> float:
	var p := e.power
	var out: float = p[0] + p[1] * model.move_blend + p[2] * model.windup_blend + p[3] * model.attack_kick
	if model.cast_pulse > 0.0:
		out += float(e.keys.get(model.cast_key, p[4])) * model.cast_env()
	if model.dying:
		out *= 1.0 - ChampionModel.ease01(model.death_t / e.dies)
	if out <= 0.0 or not e.always and not BlendedBody.shown_in_model(model, e.node):
		return 0.0
	if e.of != null:
		out *= e.of.scale.y if e.of == e.node or BlendedBody.shown_in_model(model, e.of) else 0.0
	return minf(out, e.most)
