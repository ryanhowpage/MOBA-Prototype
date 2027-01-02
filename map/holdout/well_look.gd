class_name WellLook
extends Node3D
## The Well's look: a round station of worn blue steel and ivory plating, ringed
## with brass, hanging above a black hole whose disc of light winds round it.
## draw() makes what stands still; the node itself is what moves: the folding
## bridges, the switches' lamps, the slings, and whoever falls in. Presentation
## only (BridgeDrop runs the map).

const IVORY := Color("A39C8C")
const DECK := Color("4B5560")
const SEAM := Color("171B21")
const HULL := Color("3A424D")
const CAP := Color("8A8C86")
const BRASS := Color("B08A4A")
const GLOW := Color("FFD79A")
const ROOF := Color("5E6770")
const SLING := Color("8FE8FF")
const ALERT := Color("FF7A3C")
const BLOCK_HEIGHT := 2.4
const CRATE_HEIGHT := 1.9
## How far down the black hole lies.
const DEPTH := -26.0
## The folding half hangs a little past straight down.
const FOLDED := 1.75
const PROMPT_REACH := 6.0

## Rings of plates round the Core; paler in the plaza, with brass inlays.
const FLOOR := """
uniform float plaza = 13.0;
uniform vec3 brass : source_color;
vec3 floor_paint(vec2 p, vec2 dx, vec2 dy) {
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float row = floor(r / 3.4);
	float n = max(floor(row * 3.4 * 6.2831853 / 5.2), 6.0);
	float ca = a * n + mod(row, 2.0) * 0.5;
	float id = h1(vec2(row, floor(ca)));
	float er = abs(fract(r / 3.4 + 0.5) - 0.5) * 3.4;
	float ea = abs(fract(ca + 0.5) - 0.5) / n * 6.2831853 * r;
	float inner = 1.0 - aa_step(plaza, r);
	vec3 col = mix(deck, pale, 0.55 * inner) * (0.86 + 0.24 * id);
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_PLATE, p, 6.0, id, dx, dy), 1.0, vec3(0.15, 0.12, 0.08), 0.45);
	col = mix(col, seam, max(aa_soft_line(0.03, 0.07, er), aa_soft_line(0.03, 0.07, ea)) * 0.75);
	col = mix(col, brass, aa_line(abs(r - 4.6), 0.16));
	return mix(col, brass, aa_line(abs(r - plaza + 1.0), 0.22));
}
"""
## The black hole: streams of light wound round it, with no seam.
const HOLE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 wp;
varying vec3 wn;
#COMMON
#WORLD_VERTEX
void fragment() {
	vec2 p = wp.xz;
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = a - log(max(r, 1.0)) * 2.75 - TIME * 0.05;
	float s = log(max(r, 1.0)) * 5.0;
	vec2 c = vec2(cos(w), sin(w));
	float n = n2(c * 3.0 + vec2(s * 1.5, 3.0)) * 0.5 + n2(c * 8.0 + vec2(r * 0.16, 9.0)) * 0.3 + n2(c * 15.0 + vec2(r * 0.42, 1.0)) * 0.2;
	float streams = smoothstep(47.0, 54.0, r) * exp(-max(r - 54.0, 0.0) / 34.0);
	float ring = exp(-pow((r - 49.5) / 0.9, 2.0)) + 0.5 * exp(-pow((r - 53.0) / 3.0, 2.0));
	float lit = 0.72 + 0.4 * cos(a + 2.4);
	vec3 hot = vec3(1.0, 0.86, 0.66);
	vec3 warm = mix(vec3(0.78, 0.36, 0.16), hot, smoothstep(0.55, 1.0, streams));
	vec3 col = vec3(0.004, 0.005, 0.009);
	col += mix(vec3(0.16, 0.07, 0.12), warm, smoothstep(0.05, 0.6, streams)) * streams * (0.08 + smoothstep(0.36, 0.78, n) * 0.5) * lit;
	col += hot * ring * 0.6 * lit;
	vec2 g = floor(p * 0.55);
	vec2 at = fract(p * 0.55) - 0.5 - (vec2(h1(g + 3.0), h1(g + 7.0)) - 0.5) * 0.7;
	col += vec3(0.8, 0.85, 1.0) * step(0.965, h1(g)) * (1.0 - smoothstep(0.03, 0.11, length(at))) * smoothstep(60.0, 110.0, r) * 0.8;
	ALBEDO = col;
}
"""
## The warning on a bridge about to fold: slanted bars that run to its middle.
const WARNING := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec3 col : source_color;
uniform float heat = 0.0;
uniform vec2 size = vec2(7.5, 13.0);
void fragment() {
	vec2 at = UV * size;
	float bar = abs(fract((at.x - abs(at.y - size.y * 0.5) * 0.6 - TIME * 3.0) / 2.2) - 0.5) * 2.0;
	float w = fwidth(bar);
	float edge = 1.0 - smoothstep(0.25, 0.35, min(at.y, size.y - at.y));
	ALBEDO = col;
	ALPHA = heat * clamp(0.16 + 0.5 * smoothstep(0.55 - w, 0.55 + w, bar) + edge * 0.5, 0.0, 0.85);
}
"""

var trick: BridgeDrop = null
var _leaves := []
var _warnings: Array[ShaderMaterial] = []
var _lamps: Array[StandardMaterial3D] = []
var _folded := PackedFloat32Array()
var _prompts: Array[Label3D] = []
var _names: Array[Label3D] = []


# ------------------------------------------------------- what stands still

static func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	HoldoutLook.light(parent, Color("05060A"), Color(0.62, 0.68, 0.78), Color(1.0, 0.95, 0.86))
	var sky := PlaneMesh.new()
	sky.size = Vector2(900, 900)
	HoldoutLook.add(root, sky, HoldoutLook.mat(HOLE)).position.y = DEPTH
	var pieces := HoldoutMap.polys(layout.pieces)
	HoldoutLook.floor_of(root, pieces, _floor(layout))
	var lane := _road(layout)
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in layout.angles:
		var out := Vector2.from_angle(deg_to_rad(a))
		for stretch in [[layout.plaza, layout.span[0]], [layout.span[1], layout.pads[0][0] - 5.0]]:
			HoldoutLook.add(root, HoldoutLook.road(PackedVector2Array([out * stretch[0], out * stretch[1]]), layout.lane_w), lane).position.y = 0.012
	for p in layout.pads:
		HoldoutLook.pad(root, Vector2(p[0], p[1]), Vector2(p[2], p[3]), DECK, BRASS, true)
	for p in layout.reactors:
		HoldoutLook.pad(root, HoldoutMap.v2(p), Vector2.ZERO, DECK.lerp(IVORY, 0.3), BRASS, false)
	for ring in pieces:
		var out := HoldoutLook.outward(ring)
		HoldoutLook.hull(solid, ring, out, HULL, CAP, GLOW, 1.1)
		HoldoutLook.along_edge(ring, out, 4.6, _post.bind(solid, layout))
		for i in ring.size():
			_rail(solid, ring, out, i, layout)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var shapes := HoldoutMap.polys(layout.blocks)
	for i in shapes.size():
		var big: bool = layout.kinds[i] == "hull"
		HoldoutLook.block(root, shapes[i], BLOCK_HEIGHT if big else CRATE_HEIGHT, {"side": HULL, "top": ROOF, "trim": BRASS, "glow": GLOW})
		if big:
			var one: Array[PackedVector2Array] = [shapes[i]]
			for top in MapSculpt.block_meshes(one, BLOCK_HEIGHT, 0.7)[1]:
				PrimeLook._roof(solid, top[0], top[1], rng)
	for i in layout.angles.size():
		_switch(solid, HoldoutMap.v3(layout.switches[i]), layout.angles[i])
		_arms(solid, layout, layout.angles[i])
	for s in layout.slings:
		_sling(solid, Vector3(s[0], 0, s[1]), Vector3(s[2], 0, s[3]))
	HoldoutLook.add(root, PrimeLook._solid_mesh(solid), HoldoutLook.mat(HoldoutLook.SOLID), true)


static func _floor(layout: Dictionary) -> ShaderMaterial:
	return HoldoutLook.mat(HoldoutLook.GROUND, {"deck": DECK, "seam": SEAM, "pale": IVORY, "brass": BRASS, "plaza": float(layout.plaza)}, FLOOR)


static func _road(layout: Dictionary) -> ShaderMaterial:
	return HoldoutLook.mat(HoldoutLook.ROAD, {"lane": IVORY, "seam": SEAM, "edge_col": BRASS, "lane_w": layout.lane_w, "cell": 2.5, "bow": 0.0, "rows": 3.0})


## Whether the edge at `p` is where a bridge joins on.
static func _joint(p: Vector2, layout: Dictionary) -> bool:
	for a in layout.angles:
		var q := p.rotated(-deg_to_rad(a))
		if absf(q.y) < layout.bridge_w * 0.5 + 0.6 and q.x > layout.span[0] - 0.3 and q.x < layout.span[1] + 0.3:
			return true
	return false


## A rail post with its lamp, and a rib down the hull.
static func _post(at: Vector2, along: Vector2, out: Vector2, st: SurfaceTool, layout: Dictionary) -> void:
	if _joint(at, layout):
		return
	var t := Transform3D(Basis(Vector3.UP, -along.angle()), Vector3(at.x - out.x * 0.35, 0, at.y - out.y * 0.35))
	_post_at(st, t)
	PrimeLook._box(st, t.translated(Vector3(out.x, 0, out.y) * 0.8), Vector3(0, -2.0, 0), Vector3(0.7, 3.4, 0.9), HULL.lightened(0.06))


static func _post_at(st: SurfaceTool, t: Transform3D) -> void:
	PrimeLook._box(st, t, Vector3(0, 0.45, 0), Vector3(0.45, 0.9, 0.45), CAP)
	PrimeLook._box(st, t, Vector3(0, 0.96, 0), Vector3(0.26, 0.14, 0.26), GLOW, 0.8)


static func _rail(st: SurfaceTool, ring: PackedVector2Array, out: PackedVector2Array, i: int, layout: Dictionary) -> void:
	var j := (i + 1) % ring.size()
	if _joint((ring[i] + ring[j]) * 0.5, layout):
		return
	var mid := (ring[i] + ring[j]) * 0.5 - (out[i] + out[j]) * 0.175
	var way := ring[j] - ring[i]
	_rails_at(st, Transform3D(Basis(Vector3.UP, -way.angle()), Vector3(mid.x, 0, mid.y)), way.length() + 0.08)


static func _rails_at(st: SurfaceTool, t: Transform3D, length: float) -> void:
	for y in [0.22, 0.66]:
		PrimeLook._box(st, t, Vector3(0, y, 0), Vector3(length, 0.12, 0.16), HULL.lightened(0.18))


## The stand of a bridge's switch; its lamp is lit by the node.
static func _switch(st: SurfaceTool, at: Vector3, angle: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, -deg_to_rad(angle)), at)
	PrimeLook._drum(st, t.translated_local(Vector3(0, 0.2, 0)), 1.0, 0.4, HULL.lightened(0.1))
	PrimeLook._box(st, t, Vector3(0, 0.9, 0), Vector3(0.55, 1.4, 0.55), BRASS)
	PrimeLook._box(st, t, Vector3(0.0, 1.0, 0.36), Vector3(0.16, 0.9, 0.18), CAP)


## The docking arms on either side of a landing.
static func _arms(st: SurfaceTool, layout: Dictionary, angle: float) -> void:
	for side in [-1.0, 1.0]:
		var t := Transform3D(Basis(Vector3.UP, -deg_to_rad(angle)), Vector3.ZERO).translated_local(Vector3(Vector2(layout.pads[0][0], 0).x + 3.0, 0, side * 11.2))
		PrimeLook._box(st, t, Vector3(0, -1.2, 0), Vector3(9.0, 1.6, 2.0), HULL)
		PrimeLook._box(st, t, Vector3(3.6, 1.2, 0), Vector3(1.6, 4.0, 1.4), HULL.lightened(0.1))
		PrimeLook._box(st, t, Vector3(3.6, 3.3, 0), Vector3(1.0, 0.25, 0.9), GLOW, 0.7)


## A sling: a low pad with lit arrows toward where it throws.
static func _sling(st: SurfaceTool, at: Vector3, to: Vector3) -> void:
	var t := Transform3D(Basis(Vector3.UP, -Vector2(to.x - at.x, to.z - at.z).angle()), at)
	PrimeLook._drum(st, t.translated_local(Vector3(0, 0.03, 0)), 1.6, 0.1, BRASS)
	PrimeLook._drum(st, t.translated_local(Vector3(0, 0.06, 0)), 1.3, 0.1, SLING.darkened(0.5))
	for x in [-0.5, 0.1, 0.7]:
		for z in [-1.0, 1.0]:
			var arm := t.translated_local(Vector3(x, 0.13, z * 0.32)) * Transform3D(Basis(Vector3.UP, z * 0.9), Vector3.ZERO)
			PrimeLook._box(st, arm, Vector3.ZERO, Vector3(0.16, 0.05, 0.85), SLING, 0.9)


# -------------------------------------------------------------- what moves

func build(layout: Dictionary) -> void:
	var half: float = (layout.span[1] - layout.span[0]) * 0.5
	var size := Vector2(half, layout.bridge_w)
	var mesh := _leaf(half, layout.bridge_w)
	var solid := HoldoutLook.mat(HoldoutLook.SOLID)
	var road := _road(layout)
	var lane := HoldoutLook.road(PackedVector2Array([Vector2.ZERO, Vector2(half, 0)]), layout.lane_w)
	var over := PlaneMesh.new()
	over.size = size
	for i in layout.angles.size():
		var turn := -deg_to_rad(layout.angles[i])
		var warn := HoldoutLook.mat(WARNING, {"col": ALERT, "size": size})
		_warnings.append(warn)
		var pair := []
		for end in 2:
			var leaf := Node3D.new()
			leaf.position = Vector3(layout.span[end], 0, 0).rotated(Vector3.UP, turn)
			leaf.rotation = Vector3(0, turn + PI * end, 0)
			add_child(leaf)
			HoldoutLook.add(leaf, mesh, solid, true)
			HoldoutLook.add(leaf, lane, road).position.y = 0.012
			var w := HoldoutLook.add(leaf, over, warn)
			w.position = Vector3(half * 0.5, 0.04, 0)
			w.visible = false
			pair.append([leaf, w, turn + PI * end])
		_leaves.append(pair)
		_folded.append(0.0)
		var lamp := StandardMaterial3D.new()
		lamp.emission_enabled = true
		_lamps.append(lamp)
		var cap := BoxMesh.new()
		cap.size = Vector3(0.75, 0.32, 0.75)
		var b := HoldoutLook.add(self, cap, lamp, true)
		b.position = HoldoutMap.v3(layout.switches[i]) + Vector3(0, 1.76, 0)
		b.rotation.y = turn
		_prompts.append(_label(HoldoutMap.v3(layout.switches[i]) + Vector3(0, 0.6, 2.4)))
	for s in trick.slings:
		var l := _label(s.at + Vector3(0, 1.5, 0))
		l.text = "To The %s" % trick.map.landing_names[s.bridge]
		_names.append(l)


## Half a bridge, out along x from its hinge: planks, beams under them, rails.
static func _leaf(length: float, width: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var under := Basis(Vector3.RIGHT, PI)
	var planks := 6
	var step := length / planks
	for k in planks:
		var x := (k + 0.5) * step
		var paint := DECK.darkened(0.12 if k % 2 else 0.0)
		PrimeLook._box(st, Transform3D.IDENTITY, Vector3(x, -0.13, 0), Vector3(step - 0.04, 0.26, width), paint)
		PrimeLook._box(st, Transform3D(under, Vector3.ZERO), Vector3(x, 0.38, 0), Vector3(step - 0.04, 0.24, width), HULL.darkened(0.2))
	for z in [-0.42, 0.0, 0.42]:
		PrimeLook._box(st, Transform3D(under, Vector3.ZERO), Vector3(length * 0.5, 0.8, z * width), Vector3(length, 0.7, 0.5), HULL.lightened(0.08))
	for z in [-1.0, 1.0]:
		PrimeLook._box(st, Transform3D.IDENTITY, Vector3(length * 0.5, -0.5, z * (width * 0.5 + 0.1)), Vector3(length, 0.7, 0.24), HULL)
		PrimeLook._box(st, Transform3D.IDENTITY, Vector3(length * 0.5, -0.42, z * (width * 0.5 + 0.24)), Vector3(length - 0.2, 0.14, 0.05), GLOW, 0.6)
		_rails_at(st, Transform3D(Basis.IDENTITY, Vector3(length * 0.5, 0, z * (width * 0.5 - 0.35))), length)
		for x in [0.28, length * 0.5, length - 0.28]:
			_post_at(st, Transform3D(Basis.IDENTITY, Vector3(x, 0, z * (width * 0.5 - 0.35))))
	return PrimeLook._solid_mesh(st)


func _label(at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.01
	l.outline_size = 8
	l.modulate = Color(0.92, 0.92, 0.96, 0.92)
	l.position = at
	l.visible = false
	add_child(l)
	return l


func _process(delta: float) -> void:
	for b in trick.bridges:
		_show_bridge(b, delta)
		_show_switch(b)
	for i in _names.size():
		_names[i].visible = _near(trick.slings[i].at, 4.0)


func _near(at: Vector3, reach: float) -> bool:
	var me = Game.player
	return is_instance_valid(me) and me.alive and Game.flat_dist(me.global_position, at) <= reach


func _show_bridge(b: BridgeDrop.Bridge, delta: float) -> void:
	var i := b.index
	var want := 0.0
	var pace := BridgeDrop.RISE_TIME
	if b.state == BridgeDrop.DOWN and b.left > BridgeDrop.RISE_TIME:
		want = 1.0
		pace = BridgeDrop.FOLD_TIME
	var warned := b.state == BridgeDrop.WARNED
	for row in _leaves[i]:
		row[1].visible = warned
	if warned:
		_warnings[i].set_shader_parameter("heat", minf(1.0, (trick.warning - b.left) * 6.0))
	if _folded[i] == want:
		return
	_folded[i] = move_toward(_folded[i], want, delta / pace)
	var f := ease(_folded[i], 2.0) * FOLDED
	for row in _leaves[i]:
		row[0].basis = Basis(Vector3.UP, row[2]) * Basis(Vector3.BACK, -f)


func _show_switch(b: BridgeDrop.Bridge) -> void:
	var col := ALERT if b.state != BridgeDrop.UP else GLOW if trick.is_ready(b) else Color("2A2E36")
	var m := _lamps[b.index]
	if m.emission != col:
		m.albedo_color = col
		m.emission = col
		m.emission_energy_multiplier = 1.6 if col != Color("2A2E36") else 0.2
	var l := _prompts[b.index]
	l.visible = b.state == BridgeDrop.UP and _near(b.switch_at, PROMPT_REACH)
	if l.visible:
		var text := "Opens On Wave %d" % trick.map.landing_from_wave[b.index] if not trick.is_open(b) \
			else "Ready After The Next Boss" if b.used else "Drop The Bridge  [%s]\n%s" % [Keybinds.labels("interact"), _count(trick.would_fall(b).size())]
		if l.text != text:
			l.text = text


## The bridge itself can be off the screen from its switch.
func _count(n: int) -> String:
	return "Nobody On It" if n == 0 else "1 Enemy On It" if n == 1 else "%d Enemies On It" % n


## `u` is about to go: its model leaves it, tumbles off and is pulled toward the
## hole, smaller and smaller.
func fall(u: Unit, out: Vector3) -> void:
	if u is Minion:
		u.unpark()
	var model = u.get("walker_model")
	if not is_instance_valid(model):
		var anim: Node = CreepAnim.of(u) if u is Minion else MonsterAnim.of(u)
		model = anim.get_parent() if anim != null else null
	if model == null:
		return
	if u is Minion or u is Monster:
		u.set("_death_shown", true)
	var from: Transform3D = model.global_transform
	model.get_parent().remove_child(model)
	add_child(model)
	model.global_transform = from
	model.process_mode = Node.PROCESS_MODE_DISABLED
	for p in model.find_children("*", "CPUParticles3D", true, false):
		p.emitting = false
	var ring: Node = model.get_node_or_null("TeamRing")
	if ring != null:
		ring.visible = false
	var spin := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized() * randf_range(2.0, 4.0)
	var late := randf_range(0.0, 0.12)
	var tw: Tween = model.create_tween().bind_node(self)
	tw.tween_interval(0.05 + late)
	tw.tween_method(func(t: float) -> void:
		var at := from.origin - out * (from.origin.dot(out) * 0.35 * t * t) + Vector3(0, -20.0 * t * t, 0)
		model.global_transform = Transform3D(Basis(spin.normalized(), spin.length() * t) * from.basis * lerpf(1.0, 0.25, t * t), at)
	, 0.0, 1.0, 1.5)
	tw.tween_callback(model.queue_free)


func thrown(s: BridgeDrop.Sling) -> void:
	Audio.play_at("cast_engage_dash", s.at)
	_ring(s.at, 2.4)


func landed(at: Vector3) -> void:
	Audio.play_at("area_land", at, -6.0)
	_ring(at, 1.8)


func _ring(at: Vector3, radius: float) -> void:
	var fx := AbilityFx.spawn_root(at, 0.8)
	if fx != null:
		AbilityFx.shock_ring(fx, Vector3.ZERO, SLING, radius, 0.45, 0.12)
