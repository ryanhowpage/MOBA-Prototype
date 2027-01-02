class_name GardenLook
extends Node3D
## The Garden's look: a greenhouse deck over the cloud tops of a planet at
## dusk, with lawns, flagstones and planters, and a breach torn through its
## middle. draw() paints what stands still; the node itself draws the seed beds
## and the lifts (SeedBeds owns it). Presentation only.

const LANE := Color("B5A98F")
const DECK := Color("5F6454")
const SEAM := Color("23261C")
const EDGE := Color("D8C48A")
const HULL := Color("6A6A5C")
const CAP := Color("A5A38E")
const POST := Color("C7C3AC")
const GLOW := Color("FFE3A0")
const SOIL := Color("4A3A2A")
const SCAR := Color("FF5C8A")
## Autumn leaves and shrubs.
const SHRUBS: Array[Color] = [Color("5E6B30"), Color("7D8A3E"), Color("8C7F3C"), Color("B5705A")]
const CROWNS: Array[Color] = [Color("7D8A3E"), Color("A39A45"), Color("C08A3E")]
## The two plants.
const LEAF := Color("8FE8A0")
const BLOSSOM := Color("E8FFF0")
const THORN := Color("D65A7A")
const BRIAR := Color("4A2E3C")
## How each kind of block stands: [sides, top, height].
const BLOCKS := {"bed": [Color("7C745F"), SOIL, 1.5], "wall": [Color("6F7265"), Color("B9B69C"), 2.2], "seed": [Color("8A8168"), SOIL, 0.7]}
## How far the breach's pit lies under the deck.
const PIT_DEPTH := 4.4

## Flagstones with moss between them in the middle, lawns toward the edge.
const FLOOR := """
vec3 floor_paint(vec2 p, vec2 dx, vec2 dy) {
	vec2 size = vec2(3.2, 2.4);
	float row = floor(p.y / size.y);
	vec2 q = vec2(p.x + mod(row, 2.0) * size.x * 0.5, p.y) / size;
	float id = h1(floor(q));
	vec2 e = abs(fract(q + 0.5) - 0.5) * size;
	vec3 stone = deck * (0.9 + 0.22 * id);
	vec2 t = vec2(0.0);
	lay(stone, t, surf(SURF_BROKEN, p, 7.0, id, dx, dy), 0.9, vec3(0.16, 0.2, 0.08), 0.6);
	float gap = max(aa_soft_line(0.05, 0.14, e.x), aa_soft_line(0.05, 0.14, e.y)) * 0.75;
	stone = mix(stone, vec3(0.05, 0.06, 0.025), gap);
	vec3 grass = vec3(0.07, 0.125, 0.045) * (0.7 + 0.7 * texture(grain, p * 0.5).r);
	lay(grass, t, surf(SURF_GROWTH, p, 5.0, 0.4, dx, dy), 0.9, vec3(0.11, 0.17, 0.055), 0.6);
	float patchy = texture(grain, p * 0.021).r * 0.6 + texture(grain, p * 0.06 + 0.3).g * 0.4;
	vec3 col = mix(stone, grass, smoothstep(0.46, 0.6, patchy + 0.13 * smoothstep(12.0, 24.0, abs(p.y))));
	// Scorched round the breach.
	return mix(col, seam * 0.5, (1.0 - smoothstep(6.5, 11.5, length(p) + patchy * 3.0)) * 0.75);
}
"""
## What glows at the bottom of the breach.
const PIT := """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
varying vec3 wn;
#COMMON
#WORLD_VERTEX
void fragment() {
	vec2 p = wp.xz;
	float a = n2(p * 0.9 + TIME * 0.2) * 0.6 + n2(p * 2.3 - TIME * 0.1) * 0.4;
	float vein = 1.0 - smoothstep(0.0, 0.13, abs(a - 0.5));
	vec3 col = mix(vec3(0.05, 0.006, 0.018), vec3(0.25, 0.02, 0.07), smoothstep(0.3, 0.7, a));
	col += vec3(1.0, 0.16, 0.3) * vein * (0.65 + 0.2 * sin(TIME * 1.3));
	col += vec3(1.0, 0.45, 0.42) * pow(1.0 - smoothstep(0.0, 5.0, length(p)), 2.0) * 0.7;
	ALBEDO = col;
}
"""
## The cloud tops of a big planet at dusk, in bands.
const SKY := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 wp;
varying vec3 wn;
#COMMON
#WORLD_VERTEX
float fb(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * n2(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + 3.1;
		a *= 0.5;
	}
	return s;
}
void fragment() {
	vec2 q = vec2(wp.x * 0.010 + TIME * 0.008, wp.z * 0.034);
	float w = fb(q * 1.5);
	float a = fb(q + vec2(w * 1.2, w * 0.5));
	float band = 0.5 + 0.5 * sin(wp.z * 0.09 + a * 5.0 + w * 2.0);
	vec3 col = mix(vec3(0.10, 0.06, 0.13), vec3(0.42, 0.24, 0.24), smoothstep(0.3, 0.75, a));
	col = mix(col, vec3(0.72, 0.52, 0.38), band * smoothstep(0.45, 0.75, a) * 0.6) * 0.55;
	ALBEDO = mix(col, vec3(0.13, 0.08, 0.10), smoothstep(150.0, 420.0, length(wp.xz))) * 0.85;
}
"""
## A lift: a round plate with chevrons running up it while it works.
const LIFT := """
shader_type spatial;
uniform vec3 plate : source_color;
uniform vec3 lit : source_color;
uniform float on = 1.0;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	vec2 e = (UV - 0.5) * 2.0;
	float d = length(e);
	if (d > 1.0) discard;
	vec3 col = plate * (0.85 + 0.2 * step(0.5, fract(atan(e.y, e.x) / 6.2831853 * 8.0)));
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_PLATE, wp.xz, 3.0, 0.4, dFdx(wp.xz), dFdy(wp.xz)), 1.0, vec3(0.16, 0.14, 0.1), 0.5);
	float run = fract(e.y * 1.6 + abs(e.x) * 1.1 + TIME * 0.5 * on);
	float glow = aa_line(abs(run - 0.5), 0.13) * (1.0 - step(0.5, abs(e.x))) * (1.0 - step(0.72, d)) * 0.8;
	glow = max(glow, aa_line(abs(d - 0.9), 0.05));
	ALBEDO = mix(col, vec3(0.02), 0.5 * smoothstep(0.94, 1.0, d));
	ROUGHNESS = 0.7;
	EMISSION = lit * glow * (0.08 + 0.95 * on);
}
"""

var beds: SeedBeds = null
## Per bed: what grows there (null while it is empty), the ring that shows a
## seed can go in, and the line over it.
var _plants: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _prompts: Array[Label3D] = []
var _lift_mats: Array[ShaderMaterial] = []
var _lift_words: Array[Label3D] = []


# --------------------------------------------------------- what stands still

static func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	HoldoutLook.light(parent, Color("0B0A10"), Color(0.74, 0.72, 0.68), Color(1.0, 0.93, 0.78))
	var sky := PlaneMesh.new()
	sky.size = Vector2(1400, 1400)
	HoldoutLook.add(root, sky, HoldoutLook.mat(SKY)).position.y = -30.0
	HoldoutLook.floor_of(root, HoldoutMap.polys(layout.deck), HoldoutLook.mat(HoldoutLook.GROUND, {"deck": DECK, "seam": SEAM, "pale": CAP}, FLOOR))
	var lane := HoldoutLook.mat(HoldoutLook.ROAD, {"lane": LANE, "seam": SEAM, "edge_col": EDGE, "lane_w": layout.lane_w, "cell": 2.8, "bow": 0.0, "rows": 3.0})
	for i in layout.lanes.size():
		var pts := HoldoutMap.poly(layout.lanes[i])
		# It breaks off in the rubble on the breach's rim.
		pts[-1] += (pts[-1] - pts[-2]).normalized() * 2.0
		HoldoutLook.add(root, HoldoutLook.road(HoldoutLook.rounded(pts), layout.lane_w), lane).position.y = 0.012 - 0.002 * i
	for p in layout.reactors.slice(0, 2):
		HoldoutLook.pad(root, HoldoutMap.v2(p), Vector2.ZERO, LANE.darkened(0.25), EDGE, false)
	# A round court under each Core, where its two roads meet.
	for c in layout.cores:
		var court := PlaneMesh.new()
		court.size = Vector2(14.5, 14.5)
		HoldoutLook.add(root, court, HoldoutLook.mat(HoldoutLook.PAD, {"deck": LANE.darkened(0.12), "edge_col": EDGE, "landing": false})).position = Vector3(c[0], 0.02, c[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	_edge(solid, HoldoutMap.poly(layout.edges[0]), rng)
	_breach(root, solid, HoldoutMap.poly(layout.edges[1]), rng)
	var shapes := HoldoutMap.polys(layout.blocks)
	for i in shapes.size():
		var k: Array = BLOCKS[layout.kinds[i]]
		HoldoutLook.block(root, shapes[i], k[2], {"side": k[0], "top": k[1], "trim": EDGE, "glow": GLOW})
		if layout.kinds[i] == "bed":
			_planter(solid, shapes[i], k[2], rng)
	HoldoutLook.add(root, PrimeLook._solid_mesh(solid), HoldoutLook.mat(HoldoutLook.SOLID), true)


## The deck's edge: posts with lamps, a rail of two bars, shrubs, and the
## greenhouse's own ribs on the far side, where they hide nobody.
static func _edge(st: SurfaceTool, ring: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var out := HoldoutLook.outward(ring)
	HoldoutLook.hull(st, ring, out, HULL, CAP, GLOW, 1.2)
	HoldoutLook.along_edge(ring, out, 4.4, func(at: Vector2, along: Vector2, away: Vector2) -> void:
		var t := Transform3D(Basis(Vector3.UP, -along.angle()), _on(at - away * 0.35))
		PrimeLook._box(st, t, Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.5), POST)
		PrimeLook._box(st, t, Vector3(0, 1.95, 0), Vector3(0.3, 0.3, 0.3), GLOW, 0.7)
		if rng.randf() < 0.55:
			PrimeLook._boulder(st, _on(at - away * 1.1, 0.1), rng.randf_range(0.5, 0.8), rng, Color("6E7A38")))
	for i in ring.size():
		var a := ring[i] - out[i] * 0.35
		var b := ring[(i + 1) % ring.size()] - out[(i + 1) % ring.size()] * 0.35
		var t := Transform3D(Basis(Vector3.UP, -(b - a).angle()), _on((a + b) * 0.5))
		for y in [0.5, 1.5]:
			PrimeLook._box(st, t, Vector3(0, y, 0), Vector3(a.distance_to(b) + 0.08, 0.12, 0.16), HULL.lightened(0.2))
	HoldoutLook.along_edge(ring, out, 8.8, func(at: Vector2, _along: Vector2, away: Vector2) -> void:
		if at.y < -14.0:
			_rib(st, at, away))


## One rib of the greenhouse: it leaves the hull, leans out and curves back in.
static func _rib(st: SurfaceTool, at: Vector2, away: Vector2) -> void:
	var was := Vector3.ZERO
	for k in 7:
		var u := k / 6.0
		var here := _on(at + away * (0.5 + 3.4 * sin(u * PI * 0.62)), -1.0 + 11.0 * u)
		if k > 0:
			var mid := (was + here) * 0.5
			var b := Basis.looking_at((here - was).normalized(), Vector3(away.x, 0, away.y)) * Basis(Vector3.RIGHT, PI * 0.5)
			PrimeLook._box(st, Transform3D(b, mid), Vector3.ZERO, Vector3(0.45, was.distance_to(here) + 0.15, 0.45), POST.darkened(0.1 * u))
		was = here
	PrimeLook._box(st, Transform3D(Basis(), was), Vector3(0, 0.1, 0), Vector3(0.6, 0.5, 0.6), GLOW, 0.7)


## The breach: torn rim, rubble, and something glowing at the bottom.
static func _breach(root: Node3D, st: SurfaceTool, ring: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var out := HoldoutLook.outward(ring, true)
	HoldoutLook.hull(st, ring, out, HULL.darkened(0.25), CAP.darkened(0.2), SCAR)
	HoldoutLook.along_edge(ring, out, 1.7, func(at: Vector2, _along: Vector2, _away: Vector2) -> void:
		PrimeLook._boulder(st, _on(at, 0.05), rng.randf_range(0.6, 1.1), rng, Color("4A3F3A")))
	for i in 26:
		var a := i * 2.4
		PrimeLook._boulder(st, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 6.0) + Vector3(0, 0.2 - PIT_DEPTH, 0), rng.randf_range(0.6, 1.3), rng, Color("2A1F22"))
	# Cracks of it running out into the deck.
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var from := Vector2.from_angle(a) * 7.4
		for k in 3:
			var to := from + Vector2.from_angle(a + rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.8, 1.5)
			var t := Transform3D(Basis(Vector3.UP, -(to - from).angle()), _on((from + to) * 0.5, 0.0))
			PrimeLook._box(st, t, Vector3.ZERO, Vector3(from.distance_to(to), 0.03, 0.12 - 0.03 * k), SCAR.darkened(0.45), 0.2)
			from = to
	var pit := PlaneMesh.new()
	pit.size = Vector2(15, 15)
	HoldoutLook.add(root, pit, HoldoutLook.mat(PIT)).position.y = -PIT_DEPTH


## Shrubs and small trees on a raised bed `high` off the deck.
static func _planter(st: SurfaceTool, shape: PackedVector2Array, high: float, rng: RandomNumberGenerator) -> void:
	var area := absf(LaneWalls.signed_area(shape))
	for i in int(area / 1.5):
		var p := MapLook._random_inside(shape, rng)
		if p.x == INF or MapLook._edge_dist(shape, p) < 0.7:
			continue
		if i % 9 == 0 and area > 14.0:
			_tree(st, _on(p, high), rng.randf_range(0.9, 1.25), CROWNS[rng.randi() % CROWNS.size()], rng)
		else:
			PrimeLook._boulder(st, _on(p, high), rng.randf_range(0.45, 0.95), rng, SHRUBS[rng.randi() % SHRUBS.size()])


static func _tree(st: SurfaceTool, at: Vector3, s: float, crown: Color, rng: RandomNumberGenerator) -> void:
	PrimeLook._drum(st, Transform3D(Basis(), at + Vector3(0, s * 0.7, 0)), 0.16 * s, 1.5 * s, Color("6B4F3A"))
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		PrimeLook._boulder(st, at + Vector3(cos(a) * 0.55, 1.5 + 0.35 * (k % 2), sin(a) * 0.55) * s, 0.8 * s, rng, crown)
	PrimeLook._boulder(st, at + Vector3(0, 2.1 * s, 0), 0.8 * s, rng, crown.lightened(0.1))


static func _on(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


# --------------------------------------------------------- beds and lifts

func _ready() -> void:
	for at in beds.beds:
		_plants.append(null)
		var spot := _spot(at, 0.0)
		_rings.append(NpcCue.marker(spot, 3.0, Color(LEAF, 0.9), 6, 0.05, 0.3))
		_prompts.append(_words(spot, 3.0))
	for side in 2:
		var spot := _spot(beds.lifts[side], 0.0)
		var plate := PlaneMesh.new()
		plate.size = Vector2.ONE * beds.lift_radius * 2.3
		var m := HoldoutLook.mat(LIFT, {"plate": LANE.darkened(0.35), "lit": Game.team_color(Game.TEAM_BLUE)})
		HoldoutLook.add(spot, plate, m).position.y = 0.03
		_lift_mats.append(m)
		_lift_words.append(_words(spot, 2.2))
	_read()


func _spot(at: Vector3, y: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at + Vector3(0, y, 0)
	return n


func _words(spot: Node3D, y: float) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = DarkRelay.display_font()
	l.font_size = 40
	l.pixel_size = 0.01
	l.outline_size = 10
	l.position.y = y
	l.modulate = Color(0.95, 0.97, 1.0)
	l.visible = false
	spot.add_child(l)
	return l


func _process(_delta: float) -> void:
	_read()


## What the player standing near can do, and which rings and lifts are lit.
func _read() -> void:
	var me = Game.player
	var p: Vector3 = me.global_position if is_instance_valid(me) and me.alive else Vector3(INF, 0, INF)
	for i in _rings.size():
		var open := beds.seeds > 0 and not beds.lost[SeedBeds.side_of(i)] and beds.why_not(i, beds.choice) == ""
		_rings[i].visible = open
		_prompts[i].visible = open and Game.flat_dist(p, beds.beds[i]) < 9.0
		if _prompts[i].visible:
			_say(_prompts[i], "%s: Plant %s" % [Keybinds.label("interact"), SeedBeds.PLANTS[beds.choice]])
	for side in 2:
		var to := beds.lift_goal(side)
		_lift_mats[side].set_shader_parameter("on", 1.0 if to >= 0 else 0.0)
		_lift_words[side].visible = Game.flat_dist(p, beds.lifts[side]) < 7.0 and beds.lift_at(p) != side
		if _lift_words[side].visible:
			_say(_lift_words[side], "Lift To The %s\nStand Here %d s" % [SeedBeds.SIDES[to], roundi(beds.lift_seconds)] if to >= 0 else "Lift Closed")


func _say(l: Label3D, text: String) -> void:
	if l.text != text:
		l.text = text


## `kind` comes up in bed `i`, in place of whatever grew there.
func grow(i: int, kind: String) -> void:
	if _plants[i] != null:
		_plants[i].queue_free()
	var spot := _spot(beds.beds[i], 0.0)
	_plants[i] = spot
	var body := Node3D.new()
	spot.add_child(body)
	body.position.y = BLOCKS.seed[2] - 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + i
	var tree := kind == SeedBeds.TREE
	if tree:
		_healing_tree(st, rng)
	else:
		_thorn_heart(st, rng)
	HoldoutLook.add(body, PrimeLook._solid_mesh(st), HoldoutLook.mat(HoldoutLook.SOLID), true)
	var col := LEAF if tree else THORN
	var does := AbilityData.new()
	AbilityFx.apply_rim(does, 3 if tree else 2)
	var floor_mat := AbilityFx.ground_decal(spot, Vector3(0, -0.02, 0), {"color": col, "accent": BLOSSOM}, beds.reach, col, "petals" if tree else "cracks")
	AbilityFx.mark_zone(floor_mat, Game.TEAM_BLUE, does)
	floor_mat.set_shader_parameter("edge_width", 0.03)
	floor_mat.set_shader_parameter("spin", 0.12)
	floor_mat.set_shader_parameter("intensity", 0.35 if tree else 0.55)
	var brush: MeshInstance3D = null
	if not tree:
		var low := SurfaceTool.new()
		low.begin(Mesh.PRIMITIVE_TRIANGLES)
		_briars(low, beds.reach, rng)
		brush = HoldoutLook.add(spot, PrimeLook._solid_mesh(low), HoldoutLook.mat(HoldoutLook.SOLID))
		brush.scale.y = 0.01
	NpcFx._emit(spot, {"pos": Vector3(0, 0.4, 0), "col": Color(BLOSSOM if tree else THORN, 0.8), "amount": 14 if tree else 8, "life": 3.2,
		"ring": [0.5, beds.reach * 0.85], "speed": 0.5, "dir": Vector3.UP, "spread": 18.0, "size": 0.16 if tree else 0.12, "damping": 0.0})
	# It shoots up, sways past its height and settles; the zone opens with it.
	body.scale = Vector3.ONE * 0.05
	floor_mat.set_shader_parameter("fade", 0.0)
	var t := spot.create_tween().set_parallel()
	t.tween_property(body, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void: floor_mat.set_shader_parameter("fade", v), 0.0, 0.55, 0.8).set_delay(0.3)
	if brush != null:
		t.tween_property(brush, "scale:y", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.45)
	var fx := AbilityFx.spawn_root(beds.beds[i], 1.2)
	if fx != null:
		AbilityFx.shock_ring(fx, Vector3.ZERO, col, beds.reach, 0.7, 0.14)
	Audio.play_at("structures/core_open", beds.beds[i])


## A pale blossom tree with lit buds.
static func _healing_tree(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var bark := Color("8C7B6A")
	PrimeLook._drum(st, Transform3D(Basis(Vector3.FORWARD, 0.08), Vector3(0, 1.0, 0)), 0.3, 2.2, bark)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var side := Vector3(cos(a), 0, sin(a))
		var limb := Basis(side.cross(Vector3.UP).normalized(), -0.85)
		PrimeLook._drum(st, Transform3D(limb, side * 0.5 + Vector3(0, 2.1, 0)), 0.13, 1.3, bark.darkened(0.1))
		var crown := Color("6FC07F") if k % 2 == 0 else Color("4FA566")
		PrimeLook._boulder(st, side * 1.15 + Vector3(0, 2.7 + 0.3 * (k % 2), 0), rng.randf_range(0.8, 1.0), rng, crown)
	PrimeLook._boulder(st, Vector3(0, 3.5, 0), 1.15, rng, Color("8AD596"))
	for k in 16:
		var a := k * 2.4
		var r := 1.0 + 0.8 * RiseFx.odd(k)
		var at := Vector3(cos(a) * r, 2.5 + 1.5 * RiseFx.odd(k * 3 + 1), sin(a) * r)
		PrimeLook._box(st, Transform3D(Basis(Vector3(1, 1, 0).normalized(), a), at), Vector3.ZERO, Vector3.ONE * 0.2, BLOSSOM, 0.9)
	for k in 9:
		var a := TAU * k / 9.0
		PrimeLook._boulder(st, Vector3(cos(a), 0, sin(a)) * 1.15, rng.randf_range(0.28, 0.42), rng, Color("4F9A5E"))


## The knot the thorns grow from: dark vines arching out of the bed.
static func _thorn_heart(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf_range(-0.15, 0.15)
		_vine(st, Vector3(cos(a), 0, sin(a)), rng.randf_range(1.6, 2.5), rng.randf_range(1.4, 2.0), rng)
	PrimeLook._boulder(st, Vector3(0, 0.3, 0), 0.8, rng, BRIAR.darkened(0.2))
	for k in 5:
		var a := k * 2.4
		PrimeLook._box(st, Transform3D(Basis(Vector3(1, 1, 0).normalized(), a), Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5)), Vector3.ZERO, Vector3.ONE * 0.22, THORN, 0.9)


## One vine `high` tall that comes down `far` meters out toward `way`.
static func _vine(st: SurfaceTool, way: Vector3, high: float, far: float, rng: RandomNumberGenerator) -> void:
	var was := Vector3.ZERO
	var side := way.cross(Vector3.UP)
	for k in range(1, 7):
		var u := k / 6.0
		var here := way * far * u + Vector3(0, high * sin(u * PI * 0.92), 0) + side * sin(u * 5.0) * 0.12
		var b := Basis.looking_at((here - was).normalized(), side) * Basis(Vector3.RIGHT, PI * 0.5)
		PrimeLook._drum(st, Transform3D(b, (was + here) * 0.5), 0.16 - 0.09 * u, was.distance_to(here) + 0.08, BRIAR)
		_spike(st, here, (Vector3.UP + side * (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(0.5, 1.2)).normalized(), 0.42, 0.07)
		was = here


## Low thorns over the whole zone, closer together toward its edge, and none
## higher than a Voyager's knee.
static func _briars(st: SurfaceTool, r: float, rng: RandomNumberGenerator) -> void:
	for k in 46:
		var a := k * 2.39996
		var at := Vector3(cos(a), 0, sin(a)) * lerpf(2.4, r * 0.84, sqrt((k + 0.5) / 46.0))
		for j in 3:
			var lean := Vector3(rng.randf_range(-0.8, 0.8), 1.0, rng.randf_range(-0.8, 0.8)).normalized()
			_spike(st, at + Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)), lean, rng.randf_range(0.3, 0.55), 0.08)


## A three-sided thorn with a pale tip.
static func _spike(st: SurfaceTool, at: Vector3, way: Vector3, long: float, wide: float) -> void:
	var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
	var z := way.cross(x)
	var foot := []
	var neck := []
	for k in 3:
		var a := TAU * k / 3.0
		var off := (x * cos(a) + z * sin(a)) * wide
		foot.append(at + off)
		neck.append(at + way * long * 0.6 + off * 0.45)
	for k in 3:
		var j := (k + 1) % 3
		var away: Vector3 = (foot[k] + foot[j]) * 0.5 - at
		PrimeLook._quad(st, foot[k], foot[j], neck[j], neck[k], Color(BRIAR.lightened(0.1), 0.0), away)
		PrimeLook._tri(st, neck[k], neck[j], at + way * long, Color(THORN.lightened(0.2), 0.0), away)
