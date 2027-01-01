class_name Terrain
extends RefCounted
## Relay Prime's walls, jungle blocks, clouds and map edge as the simulation
## uses them (Game.obstacles, Game.walls, Game.clouds, Game.map_bounds), and the
## terrain shaders and mesh helpers the maps share. PrimeLook draws Relay Prime.
##
## Positions come from the MapLayout (data/map/three_lane.tres): they are given
## for blue's west quadrant and reflected into the other three, so the map stays
## fair. Scenery darkens under the fog of war like the ground does (see
## FogOverlay.tinted).

const NEBULA_DEPTH := -14.0

## Fog-of-war darkening, shared by every terrain shader above the ground
## (fog_amount, fog_shade; see FogOverlay.FOG_GLSL).
const FOG_GLSL := FogOverlay.FOG_GLSL

const NOISE_GLSL := """
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.07; a *= 0.5; }
	return v;
}
"""

## Props (the base walls' posts). Flat color with an
## optional glow, and fog darkening.
const PROP_SHADER := """
shader_type spatial;

uniform vec3 albedo : source_color;
uniform vec3 glow : source_color;
uniform float glow_energy = 0.0;
uniform float stripe = 0.0;
varying vec3 world_pos;
varying vec3 local_pos;
#NOISE
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
}

void fragment() {
	float n = noise3(world_pos * 4.0);
	vec3 col = albedo * (0.75 + 0.45 * n);
	// One hazard band across the middle of a crate.
	float sd = abs(fract((local_pos.x + local_pos.z) * 4.0 - 0.25) - 0.5);
	float s = stripe * (1.0 - aa_step(0.06, abs(local_pos.y))) * (1.0 - aa_step(0.25, sd));
	col = mix(col, vec3(0.42, 0.33, 0.14), s * 0.6);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = fog_shade(col, fog);
	ROUGHNESS = 0.6;
	METALLIC = 0.4;
	EMISSION = glow * glow_energy * (1.0 - fog * 0.85);
}
"""


## Wall (lane, base and rim walls, swept by MapSculpt): hull plates
## between solid ribs, recessed panels a touch darker, a band and bolts, a
## lighter top with a glow line along each rounded top edge and a glowing lip
## under it. UV is (distance along, height); COLOR is (top, recess, top edge).
## Darkens under the fog of war.
const WALL_SHADER := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 glow_col : source_color;
// Brings a map's walls up with its painted blocks (MapLook.PAINT).
uniform vec3 lift = vec3(1.0);
uniform float height = 1.0;
// Height of the glowing lip under the rounded top edge (MapSculpt.lip_y).
uniform float lip_y = 0.8;
varying vec3 world_pos;
varying vec3 wnormal;
#NOISE
#AA
#DETAIL
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float y = UV.y;
	float top = step(0.5, COLOR.r);
	float recess = COLOR.g;
	// Plates 2.4 m long, their seams down the middle of each rib.
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float plate_id = floor(along / 2.4);
	float seam = aa_soft_line(0.008, 0.02, min(f, 1.0 - f)) * (1.0 - top);
	vec3 col = hull_col * (0.85 + 0.25 * hash(vec2(plate_id, 3.1)));
	col *= 0.8 + 0.3 * noise(world_pos.xz * 0.9 + vec2(0.0, y * 3.0));
	// Recessed panels darker, with a band low across them; bolts on the ribs.
	col *= 1.0 - 0.24 * recess;
	float band = aa_soft_line(0.05, 0.07, abs(y - height * 0.32)) * (1.0 - top);
	col *= 1.0 - 0.4 * band * recess;
	float fb = abs(f - 0.5) * 2.4;
	float bolt = aa_soft_line(0.035, 0.05, length(vec2(fb - 1.12, y - height * 0.62))) * (1.0 - top) * (1.0 - recess);
	col = mix(col, hull_col * 2.0, bolt);
	col = mix(col, seam_col, seam * 0.85);
	// The rounded top edge catches the light; lighter top plate.
	float bevel = (1.0 - top) * smoothstep(lip_y + 0.01, lip_y + 0.08, y);
	col = mix(col, hull_col * 1.8, bevel * 0.55);
	col = mix(col, hull_col * 1.45, top);
	// Triplanar detail (MapLook) and grime where the wall meets the deck.
	vec3 dt = ml_detail(world_pos * 1.4, wnormal);
	col *= dt.x;
	col = mix(col, hull_col * 2.2, dt.y * 0.3);
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.45, y) * (1.0 - top) + top);
	float edge = smoothstep(0.55, 1.0, COLOR.b);
	float lip = (1.0 - top) * aa_soft_line(0.02, 0.045, abs(y - lip_y));
	float fog = fog_amount(world_pos.xz);
	ALBEDO = fog_shade(col * lift, fog);
	ROUGHNESS = 0.6 + dt.z;
	METALLIC = 0.45;
	EMISSION = glow_col * (edge * 1.4 + lip * 0.7) * (1.0 - fog * 0.9);
}
"""


static var _shaders := {}


static func _shader(code: String) -> Shader:
	if _shaders.has(code):
		return _shaders[code]
	var s := Shader.new()
	s.code = MapLook.shader_code(code.replace("#NOISE", NOISE_GLSL).replace("#FOG", FOG_GLSL).replace("#PART", BrushSway.GLSL))
	_shaders[code] = s
	return s


## Fills Game.obstacles with the rocks' footprints, Game.walls with the walls and
## blocks and Game.clouds with the clouds, then draws the map (PrimeLook).
static func build(parent: Node3D, layout: MapLayout, base_walls := PackedVector4Array()) -> void:
	FogOverlay.tinted.clear()
	var rocks := _mirrored_rocks(layout)
	Game.obstacles = rocks
	var walls := _mirrored_walls(layout)
	var blocks := mirrored_blocks(layout)
	var has_walls := not walls.is_empty() or not blocks.is_empty() or not base_walls.is_empty()
	if has_walls:
		# One LaneWalls for every wall on the map (the last assignment wins):
		# the jungle walls, then the base walls (map/base_walls.gd).
		var all := walls.duplicate()
		all.append_array(base_walls)
		Game.walls = LaneWalls.new(all, layout.wall_thickness, rocks, Game.map_half.x, blocks)

	var clouds: Array[PackedVector2Array] = []
	for poly in layout.clouds:
		clouds.append_array(_mirrored_polygons(poly))
	for poly in layout.river_clouds:
		clouds.append(poly)
		var red := PackedVector2Array()
		for v in poly:
			red.append(-v)
		clouds.append(red)
	Game.clouds = clouds

	if not Game.presentation:
		return

	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)
	PrimeLook.build(root, layout, blocks, clouds)


## Every rock (x, z, radius) on the map: the layout's quadrant reflected
## across the middle lane, then turned half a turn for red's side.
static func _mirrored_rocks(layout: MapLayout) -> PackedVector3Array:
	var out := PackedVector3Array()
	for r in layout.rocks:
		for q in _quadrants(Vector2(r.x, r.y)):
			out.append(Vector3(q.x, q.y, r.z))
	return out


## Every lane wall segment (ax, az, bx, bz) on the map, mirrored like the rocks.
static func _mirrored_walls(layout: MapLayout) -> PackedVector4Array:
	var out := PackedVector4Array()
	for w in layout.walls:
		var qa := _quadrants(Vector2(w.x, w.y))
		var qb := _quadrants(Vector2(w.z, w.w))
		for i in qa.size():
			out.append(Vector4(qa[i].x, qa[i].y, qb[i].x, qb[i].y))
	return out


## Every jungle block on the map, mirrored like the rocks. Reflections flip
## a polygon's winding, so every block is put back in the same (clockwise) order.
static func mirrored_blocks(layout: MapLayout) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for poly in layout.blocks:
		for img in _mirrored_polygons(poly):
			if not Geometry2D.is_polygon_clockwise(img):
				img.reverse()
			out.append(img)
	return out


## Static clouds: a glowing teal haze on the ground with a soft rim, and a
## thinner layer floating above it, both drifting. Units inside are hidden
## from enemies outside (core/vision.gd).
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
uniform float strength = 1.0;
varying vec3 world_pos;
varying float inner;
#NOISE
#AA
#FOG
#PART

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inner = COLOR.a;
}

void fragment() {
	vec3 part = brush_part(world_pos.xz);
	vec2 p = (world_pos.xz - part.xy * 0.5) * 0.45;
	float t = TIME * 0.12;
	float n = noise(p + vec2(t, -t * 0.6)) * 0.6 + noise(p * 2.7 - vec2(t * 0.8, t)) * 0.4;
	float body = smoothstep(0.0, 0.45, inner);
	float rim = 1.0 - smoothstep(0.0, 0.07, inner);
	float wisps = smoothstep(0.45, 0.75, n);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(cloud_col * (0.55 + 0.7 * n), edge_col, max(rim * 0.7, wisps * 0.35));
	ALPHA = clamp((body * (0.16 + 0.34 * n + 0.2 * wisps) * (1.0 - 0.75 * part.z) + rim * 0.32) * strength * (1.0 - fog * 0.6), 0.0, 1.0);
}
"""


static func _clouds(root: Node3D, clouds: Array[PackedVector2Array]) -> void:
	if clouds.is_empty():
		return
	var layers := [[0.05, 1.0], [0.75, 0.45]]
	var mats: Array[ShaderMaterial] = []
	for l in layers:
		var m := ShaderMaterial.new()
		m.shader = _shader(CLOUD_SHADER)
		m.set_shader_parameter("cloud_col", DarkRelay.STATIC_CLOUD.darkened(0.25))
		m.set_shader_parameter("edge_col", DarkRelay.STATIC_CLOUD.lightened(0.35))
		m.set_shader_parameter("strength", l[1])
		_register_fog(m)
		mats.append(m)
	# Low billows along the inside of each edge give the brush a body.
	MapSculpt.billows(root, clouds, _shader(MapSculpt.BILLOW_SHADER), _register_fog)
	for poly in clouds:
		var mesh := _cloud_mesh(poly)
		for i in layers.size():
			var mi := MeshInstance3D.new()
			mi.name = "StaticCloud"
			mi.mesh = mesh
			mi.position.y = layers[i][0]
			mi.material_override = mats[i]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)


## A fan from the cloud's middle (vertex alpha 1) to its edge (alpha 0), so
## the shader knows how far in each point is.
static func _cloud_mesh(poly: PackedVector2Array) -> ArrayMesh:
	var mid := Vector2.ZERO
	for v in poly:
		mid += v
	mid /= poly.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		for v in [[mid, 1.0], [a, 0.0], [b, 0.0]]:
			st.set_color(Color(1, 1, 1, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v[0].x, 0.0, v[0].y))
	return st.commit()


## The four images of a point in blue's west quadrant.
static func _mirrored_polygons(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var images: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for v in poly:
		var points := _quadrants(v)
		for i in 4:
			images[i].append(points[i])
	return images


static func _quadrants(p: Vector2) -> Array:
	return [p, Vector2(-p.y, -p.x), Vector2(-p.x, -p.y), Vector2(p.y, p.x)]


static func _register_fog(m: ShaderMaterial) -> void:
	FogOverlay.tinted.append(m)


static func _prop_material(albedo: Color, glow := Color.BLACK, energy := 0.0, stripe := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(PROP_SHADER)
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", energy)
	m.set_shader_parameter("stripe", stripe)
	_register_fog(m)
	return m


## The deck's outline: the rim wall's inner face (kite_bounds) grown by the
## wall's thickness, so the deck ends flush with the wall's outer face.
## Clockwise on screen, like kite.
static func deck_outline(layout: MapLayout) -> PackedVector2Array:
	var inner := kite_bounds(layout)
	var grown := Geometry2D.offset_polygon(inner, RIM_THICK, Geometry2D.JOIN_MITER)
	if grown.is_empty():
		return kite(layout.map_half + RIM_INSET + RIM_THICK, layout.base_corner_pull)
	var out: PackedVector2Array = grown[0]
	if Geometry2D.is_polygon_clockwise(out) != Geometry2D.is_polygon_clockwise(inner):
		out.reverse()
	return out


## The square of half-side `half` with its two base corners (blue's at -x +z,
## red's at +x -z) pulled `pull` further out along the diagonal: Relay
## Prime's kite. Clockwise on screen, like rim_bounds. pull 0: the square.
static func kite(half: float, pull: float, corner_round := 0.0) -> PackedVector2Array:
	var k := half + pull
	var pts := PackedVector2Array([Vector2(-half, -half), Vector2(k, -k), Vector2(half, half), Vector2(-k, k)])
	if corner_round <= 0.0:
		return pts
	# Round the two river corners (index 0 and 2) with arcs of radius `corner_round`,
	# so the rim follows the bends of the top and bottom lanes.
	var out := PackedVector2Array()
	for i in pts.size():
		if i % 2 == 1:
			out.append(pts[i])
			continue
		out.append_array(fillet(pts[(i + 3) % 4], pts[i], pts[(i + 1) % 4], corner_round))
	return out


## The corner at `v` (between edges from `prev` and to `next`) replaced by a
## circular arc of radius `r` tangent to both edges, as points from the
## `prev` side to the `next` side, about every LaneRibbon.ARC_STEP radians.
static func fillet(prev: Vector2, v: Vector2, next: Vector2, r: float) -> PackedVector2Array:
	var a := (prev - v).normalized()
	var b := (next - v).normalized()
	var alpha := acos(clampf(a.dot(b), -1.0, 1.0))
	if alpha < 0.02 or alpha > PI - 0.02:
		return PackedVector2Array([v])
	var t := r / tan(alpha * 0.5)
	var center := v + (a + b).normalized() * (r / sin(alpha * 0.5))
	var p0 := v + a * t
	var p1 := v + b * t
	var a0 := (p0 - center).angle()
	var sweep := wrapf((p1 - center).angle() - a0, -PI, PI)
	var steps := maxi(2, ceili(absf(sweep) / LaneRibbon.ARC_STEP))
	var out := PackedVector2Array()
	for k in steps + 1:
		out.append(center + Vector2.from_angle(a0 + sweep * float(k) / steps) * r)
	return out


## Game.map_bounds for a three-lane layout: the rim wall's inner face.
static func kite_bounds(layout: MapLayout) -> PackedVector2Array:
	return kite(layout.map_half + RIM_INSET, layout.base_corner_pull, layout.river_corner_round)


## How far the rim wall's inner face stands outside map_half. Voyagers'
## centers stop at map_half (Game.clamp_to_map), so with a 0.5 m body they
## stand right against the wall instead of in it or short of it.
const RIM_INSET := 0.5
## The rim wall's thickness and height.
const RIM_THICK := 1.0
const RIM_HEIGHT := 1.8


## A plated wall round any convex outline (clockwise on screen) given at the
## wall's inner face (Relay Prime's kite), with a line along its foot and
## pylons, in the materials given.
static func rim_wall_poly(root: Node3D, inner: PackedVector2Array, wall_mat: Material, line_mat: Material, pylon_mat: Material, tip_mat: Material) -> Node3D:
	var rim := Node3D.new()
	rim.name = "RimWall"
	root.add_child(rim)
	var pyl_mesh := MapSculpt.pylon(0.62, 0.42, RIM_HEIGHT + 0.9)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.2
	tip_mesh.height = 0.4
	var n := inner.size()
	# The wall's center line: the inner face pushed out half the thickness,
	# mitred at the corners so the sides meet without overlapping.
	var outs: Array[Vector2] = []
	for i in n:
		var d := inner[(i + 1) % n] - inner[i]
		outs.append(Vector2(d.y, -d.x).normalized())
	var center := PackedVector2Array()
	for i in n:
		var o := (outs[(i - 1 + n) % n] + outs[i]).normalized()
		center.append(inner[i] + o * RIM_THICK * 0.5 / maxf(o.dot(outs[i]), 0.35))
	var frames: Array = []
	for i in n:
		var a := inner[i]
		var b := inner[(i + 1) % n]
		var d := b - a
		var c := (a + b) * 0.5 + outs[i] * RIM_THICK * 0.5
		frames.append(Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(c.x, RIM_HEIGHT * 0.5, c.y)))
	var meshes := MapSculpt.ring_meshes(center, RIM_HEIGHT, RIM_THICK, frames)
	var pylons := 0
	for i in n:
		var a := inner[i]
		var b := inner[(i + 1) % n]
		var d := b - a
		var out := outs[i]
		var rot := atan2(-d.y, d.x)
		var w := MeshInstance3D.new()
		w.name = "Wall%d" % i
		w.mesh = meshes[i]
		w.material_override = wall_mat
		w.transform = frames[i]
		rim.add_child(w)
		var l := MeshInstance3D.new()
		l.name = "EdgeLine%d" % i
		var lb := BoxMesh.new()
		lb.size = Vector3(d.length(), 0.04, 0.16)
		l.mesh = lb
		l.material_override = line_mat
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lc := (a + b) * 0.5 - out * 0.08
		l.position = Vector3(lc.x, 0.03, lc.y)
		l.rotation.y = rot
		rim.add_child(l)
		# Pylons about every 17 m along the wall's center line, one per corner
		# (none on the short pieces of a rounded corner).
		var steps := maxi(1, roundi(d.length() / 17.0)) if d.length() > 4.0 else 0
		for k in steps:
			var p := a.lerp(b, float(k) / steps) + out * RIM_THICK * 0.5
			var pyl := MeshInstance3D.new()
			pyl.name = "Pylon%d" % pylons
			pylons += 1
			pyl.mesh = pyl_mesh
			pyl.material_override = pylon_mat
			pyl.position = Vector3(p.x, (RIM_HEIGHT + 0.9) * 0.5, p.y)
			rim.add_child(pyl)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = tip_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.position = Vector3(p.x, RIM_HEIGHT + 1.1, p.y)
			rim.add_child(tip)
	return rim


## The material for a sculpted wall (MapSculpt.wall_profile) `h` high and
## `t` thick: WALL_SHADER in `hull`, `seam` and `glow`, darkening under fog.
static func wall_material(hull: Color, seam: Color, glow: Color, h: float, t: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(WALL_SHADER)
	m.set_shader_parameter("hull_col", hull)
	m.set_shader_parameter("seam_col", seam)
	m.set_shader_parameter("glow_col", glow)
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("lip_y", MapSculpt.lip_y(h, MapSculpt.wall_bevel(t)))
	_register_fog(m)
	return m


## Game.map_bounds for a rim wall round the box of half-extents `half` (x, z):
## the rectangle at the wall's inner face, RIM_INSET outside the clamp line.
static func rim_bounds(half: Vector2) -> PackedVector2Array:
	var ex := half.x + RIM_INSET
	var ez := half.y + RIM_INSET
	return PackedVector2Array([Vector2(-ex, -ez), Vector2(ex, -ez), Vector2(ex, ez), Vector2(-ex, ez)])


## Clipper rounds corners to a fixed 0.25-unit tolerance, too coarse in
## meters, so drawn_blocks offsets in 5 cm units and scales back.
const DRAWN_BLOCK_SCALE := 20.0


## `blocks` as drawn: each grown by `pad` with round corners (the outline
## walking stops at for a unit of zero radius), clockwise like the input.
static func drawn_blocks(blocks: Array[PackedVector2Array], pad: float) -> Array[PackedVector2Array]:
	if pad <= 0.0:
		return blocks
	var out: Array[PackedVector2Array] = []
	for poly in blocks:
		var big := Transform2D.IDENTITY.scaled(Vector2.ONE * DRAWN_BLOCK_SCALE) * poly
		for grown in Geometry2D.offset_polygon(big, pad * DRAWN_BLOCK_SCALE, Geometry2D.JOIN_ROUND):
			grown = Transform2D.IDENTITY.scaled(Vector2.ONE / DRAWN_BLOCK_SCALE) * grown
			if not Geometry2D.is_polygon_clockwise(grown):
				grown.reverse()
			out.append(grown)
	return out


## True if blue-side point `p` is in the west jungle quadrant, at least
## `margin` meters from the lanes and the river.
static func _in_west_jungle(p: Vector2, layout: MapLayout, margin: float) -> bool:
	var lane_half := layout.lane_width * 0.5 + margin
	var river_half := layout.river_width * 0.5 + margin
	# Not on any lane (Relay Prime's top lane bends out along the rim).
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < lane_half:
			return false
	# Inside the side lanes (they run 8 m in from the rim): not between them
	# and the rim.
	var p3 := Vector3(p.x, 0.0, p.y)
	if not Game.map_bounds.is_empty() and Game.flat_dist(Game.inside_bounds(p3, 8.0 + lane_half), p3) > 0.01:
		return false
	if (p.x - p.y) * 0.70710678 > -river_half:
		return false
	if (p.x + p.y) * 0.70710678 > -lane_half:
		return false
	return true


static func _multimesh(root: Node3D, xforms: Array, mesh: Mesh, mat: Material, scale: Vector3, lift: float) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		t = t.scaled_local(scale)
		t.origin.y += lift
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## Warm lamps over the camps and violet light over the objective pits.
static func _lights(root: Node3D, layout: MapLayout) -> void:
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for p in layout.minor_camps:
			_lamp(root, layout.world(p, t), Game.neutral_color(), 6.5, 0.7)
		for p in layout.major_camps:
			_lamp(root, layout.world(p, t), Game.neutral_color(), 8.0, 1.0)
	_lamp(root, layout.world(layout.salvage_pit, Game.TEAM_BLUE), ThreeLaneMap.PIT_GLOW, layout.pit_radius + 4.0, 1.3)
	_lamp(root, layout.world(layout.relay_pit, Game.TEAM_BLUE), ThreeLaneMap.PIT_GLOW, layout.pit_radius + 4.0, 1.3)


static func _lamp(root: Node3D, pos: Vector3, c: Color, rng: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = rng
	l.light_energy = energy
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.position = pos + Vector3(0, 2.6, 0)
	root.add_child(l)
