class_name BaseWalls
extends RefCounted
## The wall round each base: a ring (Relay Prime, The Delta) or a straight
## wall across the deck (The Spire), with an opening at each lane where that
## lane's last tower stands in the middle, so units pass on either side of it.
## Openings closer together than their width merge into one wide gate (Relay
## Prime's three lanes meet at the base).
##
## The walls are plain (ax, az, bx, bz) segments: map builders add them to the
## single Game.walls (LaneWalls) of the map, so they block walking, units path
## round them through the openings, and the fog of war (core/sight_blockers.gd)
## treats them as sight blockers like the other walls. build() draws them.

## Longest straight piece of a ring wall, in meters (the ring is drawn and
## blocks as a chain of chords this long or shorter).
const CHORD := 4.0
## Ring sampling step when finding where openings and the deck edge cut it.
const SAMPLE := 0.2
const HEIGHT := 1.8
## Thick enough that the fog of war can't step over it (at least 0.5 m).
const THICKNESS := 0.8


## Segments round the circle (c, r) inside convex `outline` (the deck's
## edge), leaving an opening of `width` (center line to center line) about
## each point in `gates`.
static func ring(c: Vector2, r: float, gates: PackedVector2Array, width: float, outline: PackedVector2Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	var n := maxi(64, ceili(TAU * r / SAMPLE))
	var ok: Array[bool] = []
	ok.resize(n)
	var any_gap := false
	for i in n:
		var p := c + Vector2.from_angle(TAU * i / n) * r
		var keep := outline.is_empty() or Geometry2D.is_point_in_polygon(p, outline)
		for g in gates:
			if p.distance_to(g) < width * 0.5:
				keep = false
		ok[i] = keep
		if not keep:
			any_gap = true
	if not any_gap:
		return _chords(c, r, 0.0, TAU, out)
	# Start just after a gap so every run of wall is contiguous.
	var start := 0
	while ok[start]:
		start += 1
	var i := 0
	while i < n:
		var k := (start + i) % n
		if not ok[k]:
			i += 1
			continue
		var j := i
		while j + 1 < n and ok[(start + j + 1) % n]:
			j += 1
		var a0 := TAU * float(start + i) / n
		var a1 := TAU * float(start + j) / n
		# A run behind the base (facing away from the middle of the map, where
		# the circle cuts across a corner of the deck) would only wall off an
		# empty pocket nobody could reach: leave it out.
		var behind := Vector2.from_angle((a0 + a1) * 0.5).dot(c.normalized()) > 0.5
		if a1 - a0 > 0.0 and not behind:
			_chords(c, r, a0, a1, out)
		i = j + 1
	return out


static func _chords(c: Vector2, r: float, a0: float, a1: float, out: PackedVector4Array) -> PackedVector4Array:
	var m := maxi(1, ceili((a1 - a0) * r / CHORD))
	for s in m:
		var p := c + Vector2.from_angle(lerpf(a0, a1, float(s) / m)) * r
		var q := c + Vector2.from_angle(lerpf(a0, a1, float(s + 1) / m)) * r
		out.append(Vector4(p.x, p.y, q.x, q.y))
	return out


## A straight wall across the deck at x (The Spire) from z = -half_z to
## half_z, with an opening of `width` centered on z = 0.
static func straight(x: float, half_z: float, width: float) -> PackedVector4Array:
	return PackedVector4Array([Vector4(x, -half_z, x, -width * 0.5), Vector4(x, width * 0.5, x, half_z)])


## Every base's wall for a three-lane or triangle layout: each team's ring
## about its base center, with an opening at each of its lanes' last tower.
## `lanes` are the map's Lane objects (towers stand at lane_tower_distances).
static func for_layout(layout: MapLayout, lanes: Array, teams: Array, outline: PackedVector2Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	if layout.base_wall_radius <= 0.0:
		return out
	for t in teams:
		var c3 := layout.world(layout.base_wall_center, t)
		var gates := PackedVector2Array()
		for i in lanes.size():
			var lane: Lane = lanes[i]
			if not lane.has_team(t) or i >= layout.lane_tower_distances.size():
				continue
			var d: PackedFloat32Array = layout.lane_tower_distances[i]
			var p: Vector3 = lane.team_point(t, d[d.size() - 1])
			gates.append(Vector2(p.x, p.z))
		out.append_array(ring(Vector2(c3.x, c3.z), layout.base_wall_radius, gates, layout.base_choke_width, outline))
	return out


## Draws `segments` as plated hull walls with a team-colored glow along the
## top, and a lit post at each end of a run (the edges of the openings).
## `team_of` maps a segment's midpoint to its team's color.
static func build(root: Node3D, segments: PackedVector4Array, team_of: Callable) -> void:
	if segments.is_empty():
		return
	var node := Node3D.new()
	node.name = "BaseWalls"
	root.add_child(node)
	var m := ShaderMaterial.new()
	m.shader = Terrain._shader(Terrain.WALL_SHADER)
	m.set_shader_parameter("hull_col", DarkRelay.HULL.lightened(0.02))
	m.set_shader_parameter("seam_col", DarkRelay.VOID)
	m.set_shader_parameter("glow_col", DarkRelay.NEBULA)
	m.set_shader_parameter("height", HEIGHT)
	m.set_shader_parameter("half_thick", THICKNESS * 0.5)
	Terrain._register_fog(m)
	var post_mat := Terrain._prop_material(DarkRelay.HULL_EDGE)
	var post_mesh := CylinderMesh.new()
	post_mesh.radial_segments = 6
	post_mesh.top_radius = THICKNESS * 0.5 + 0.05
	post_mesh.bottom_radius = THICKNESS * 0.5 + 0.15
	post_mesh.height = HEIGHT + 0.6
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.2
	tip_mesh.height = 0.4
	var glow_mats := {}
	var ends := {}
	for w in segments:
		for e in [Vector2(w.x, w.y), Vector2(w.z, w.w)]:
			var key := Vector2i(roundi(e.x * 10.0), roundi(e.y * 10.0))
			ends[key] = ends.get(key, 0) + 1
	for w in segments:
		var a := Vector3(w.x, 0, w.y)
		var b := Vector3(w.z, 0, w.w)
		var d := b - a
		var col: Color = team_of.call((a + b) * 0.5)
		if not glow_mats.has(col):
			glow_mats[col] = DarkRelay.glow_mat(col, 1.8)
		var seg := MeshInstance3D.new()
		var box := BoxMesh.new()
		# A little longer than the chord so neighbouring pieces overlap at
		# the joints instead of leaving a notch.
		box.size = Vector3(d.length() + THICKNESS * 0.5, HEIGHT, THICKNESS)
		seg.mesh = box
		seg.material_override = m
		seg.position = (a + b) * 0.5 + Vector3(0, HEIGHT * 0.5, 0)
		seg.rotation.y = atan2(-d.z, d.x)
		node.add_child(seg)
		var top := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(d.length() + THICKNESS * 0.5, 0.05, 0.22)
		top.mesh = tb
		top.material_override = glow_mats[col]
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top.position = (a + b) * 0.5 + Vector3(0, HEIGHT + 0.03, 0)
		top.rotation.y = seg.rotation.y
		node.add_child(top)
		# Posts only where a run of wall ends (not at the joints between chords).
		for e in [a, b]:
			var key := Vector2i(roundi(e.x * 10.0), roundi(e.z * 10.0))
			if ends.get(key, 0) != 1:
				continue
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = post_mat
			post.position = e + Vector3(0, (HEIGHT + 0.6) * 0.5, 0)
			node.add_child(post)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = glow_mats[col]
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.position = e + Vector3(0, HEIGHT + 0.75, 0)
			node.add_child(tip)


## The team whose base is nearest `p` (for wall colors), given each team's
## base center.
static func nearest_team(p: Vector3, centers: Dictionary) -> int:
	var best := -1
	var bd := INF
	for t in centers:
		var d := Game.flat_dist(p, centers[t])
		if d < bd:
			bd = d
			best = t
	return best


## How far inside the base wall (back from each lane's last tower) the lane's
## plating starts. Inside that the lanes cross the plaza, which is floored
## by the deck's plaza, so the lanes don't pile up on top of each other
## where they meet at the base.
const STRIP_IN := 3.0


## The stretch of `lane` (index `i` in `layout`) that gets lane plating: all
## of it without a base wall, else from STRIP_IN inside one base's opening to
## STRIP_IN inside the other's, so each lane is one unbroken ribbon from gate
## to gate.
static func strip_points(lane: Lane, layout: MapLayout, i: int) -> PackedVector3Array:
	if layout.base_wall_radius <= 0.0 or i >= layout.lane_tower_distances.size():
		return lane.points
	var d: PackedFloat32Array = layout.lane_tower_distances[i]
	var cut := maxf(0.0, d[d.size() - 1] - STRIP_IN)
	return sub_path(lane.points, cut, lane.length() - cut)


## The part of polyline `pts` from s0 to s1 meters along it.
static func sub_path(pts: PackedVector3Array, s0: float, s1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var run := 0.0
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var len := a.distance_to(b)
		var t0 := clampf((s0 - run) / len, 0.0, 1.0) if len > 0.0 else 0.0
		var t1 := clampf((s1 - run) / len, 0.0, 1.0) if len > 0.0 else 0.0
		if t1 > t0:
			var p := a.lerp(b, t0)
			if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.01:
				out.append(p)
			out.append(a.lerp(b, t1))
		run += len
	return out
