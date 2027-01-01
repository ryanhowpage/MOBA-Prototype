class_name MapSculpt
extends RefCounted
## Sculpted shapes for the map's hard masses (graphics overhaul, map props
## pass): jungle and cover blocks, base, lane and rim walls, pylons, and the
## billows that give the brush clouds a body.
##
## Every shape is swept along the outline it stands on (a block's walking
## outline, a wall's center line) with a cross-section profile: a low foot,
## a face that leans in a little, a rounded top edge, and for walls a raised
## rail along the top. Faces are split into recessed panels between solid
## ribs every RIB_EVERY meters, and a block with room gets a raised plateau on
## its top.
##
## Visual only, and built so collision stays honest: the face starts exactly
## on the collision outline and only leans or steps INWARD from it. Only the
## foot (below FOOT_H, under ankle height) reaches FOOT_OUT past it. Collision,
## pathing and vision (Game.walls, Game.obstacles, Game.clouds) are unchanged.

## Foot: a low skirt that grounds a mass on the deck.
const FOOT_H := 0.1
const FOOT_OUT := 0.05
## How far a face leans in from its foot to its top edge.
const BATTER := 0.06
## Panels: recessed this deep between ribs RIB_W wide, every RIB_EVERY meters
## along the outline, and never within CORNER_KEEP of a corner.
const PANEL_DEPTH := 0.05
const RIB_EVERY := 2.4
const RIB_W := 0.36
const CORNER_KEEP := 0.25
## Longest stretch between two stations along a straight edge.
const STEP := 6.0
## Segments in a rounded top edge.
const ARC := 3
## The raised rail along a wall's top.
const RAIL_H := 0.07
## Block plateaus: inset this far from the top edge, this much higher.
const PLATEAU_IN := 1.6
const PLATEAU_H := 0.32
const PLATEAU_BEV := 0.18
const PLATEAU_MIN_AREA := 6.0
## A plateau narrower than this (2 x area / perimeter) would read as a line.
const PLATEAU_MIN_WIDTH := 2.4

## Profile point kinds.
const K_TOP := 0
const K_EDGE := 1  # The top edge, where the glow line runs.
const K_ARC := 2
const K_FACE := 3
const K_FOOT := 4

const EPS := 0.02


# --- Profiles ----------------------------------------------------------------

## One side of a mass, from the inner end of its top (lat < 0) out over the
## rounded edge and down the face to the ground. `lat` is measured from the
## collision outline, positive outward. [lat, y, kind, inward] per point,
## where inward is the sign of lat that points into the mass.
static func edge_profile(y0: float, y1: float, bev: float, batter: float, foot: bool) -> Array:
	var out := []
	var cx := -batter - bev
	var cy := y1 - bev
	for k in ARC + 1:
		var a := PI * 0.5 * (1.0 - float(k) / ARC)
		out.append([cx + bev * cos(a), cy + bev * sin(a), K_EDGE if k == 0 else K_ARC, -1.0])
	if foot:
		out.append([-batter, cy - 0.03, K_FACE, -1.0])
		out.append([0.0, y0 + FOOT_H + 0.05, K_FACE, -1.0])
		out.append([FOOT_OUT, y0 + FOOT_H, K_FOOT, -1.0])
		out.append([FOOT_OUT, y0, K_FOOT, -1.0])
	else:
		out.append([0.0, y0, K_FACE, -1.0])
	return out


## The rounded top edge's radius for a wall `t` thick.
static func wall_bevel(t: float) -> float:
	return minf(0.28, t * 0.5 * 0.45)


## The rounded top edge's radius for blocks inset at most `max_inset`.
static func block_bevel(max_inset: float) -> float:
	return clampf(max_inset - BATTER, 0.12, 0.3)


## Height of the glowing lip line: the top of the face, under the rounded
## edge, on a mass `h` high with an edge of radius `bev`.
static func lip_y(h: float, bev: float) -> float:
	return h - bev - 0.03


## A wall `t` thick and `h` high, across from its left foot over the rail to
## its right foot. `lat` is measured from the center line.
static func wall_profile(h: float, t: float) -> Array:
	var w := t * 0.5
	var bev := wall_bevel(t)
	var rail := minf(0.1, w * 0.25)
	var side := edge_profile(0.0, h, bev, BATTER, true)
	var out := []
	for i in range(side.size() - 1, -1, -1):
		var p: Array = side[i]
		out.append([-w - p[0], p[1], p[2], 1.0])
	out.append([-rail, h, K_TOP, 1.0])
	out.append([-rail + 0.03, h + RAIL_H, K_TOP, 1.0])
	out.append([0.0, h + RAIL_H, K_TOP, 1.0])
	out.append([rail - 0.03, h + RAIL_H, K_TOP, -1.0])
	out.append([rail, h, K_TOP, -1.0])
	for p in side:
		out.append([w + p[0], p[1], p[2], -1.0])
	return out


# --- Stations along an outline ---------------------------------------------

## Stations along `pts` (closed or open), each [point, lateral unit vector,
## miter scale, along distance, recess 0..1]. `outward` flips the lateral
## side (blocks pass the side that faces out of the mass). Ribs and corners
## keep recess 0; the stretches between them are recessed panels.
static func stations(pts: PackedVector2Array, closed: bool, outward := 1.0, panels := true) -> Array:
	var n := pts.size()
	var out := []
	if n < 2:
		return out
	var edges := n if closed else n - 1
	var normals: Array[Vector2] = []
	for i in edges:
		var d := (pts[(i + 1) % n] - pts[i]).normalized()
		normals.append(Vector2(-d.y, d.x) * outward)
	var s := 0.0
	for i in edges:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var len := a.distance_to(b)
		var nrm := normals[i]
		# The corner station at a, mitred between this edge and the last.
		var prev := -1
		if closed:
			prev = (i - 1 + edges) % edges
		elif i > 0:
			prev = i - 1
		if prev >= 0:
			var m := (normals[prev] + nrm).normalized()
			if m.length_squared() < 0.5:
				m = nrm
			out.append([a, m, 1.0 / maxf(m.dot(nrm), 0.35), s, 0.0])
		else:
			out.append([a, nrm, 1.0, s, 0.0])
		# Stations inside the edge: rib and panel boundaries, and every STEP.
		var ts := PackedFloat32Array()
		if len > 0.01:
			var k := 1
			while k * STEP < len:
				ts.append(k * STEP)
				k += 1
			if panels and len > CORNER_KEEP * 2.0 + 0.1:
				for c in [CORNER_KEEP, len - CORNER_KEEP]:
					ts.append(c - EPS)
					ts.append(c + EPS)
				var first := floorf(s / RIB_EVERY) * RIB_EVERY
				var r := first
				while r < s + len:
					for edge in [r, r + RIB_W]:
						var t: float = edge - s
						if t > EPS and t < len - EPS:
							ts.append(t - EPS)
							ts.append(t + EPS)
					r += RIB_EVERY
		ts.sort()
		var last := 0.0
		for t in ts:
			if t - last < 0.004 or t >= len - 0.004:
				continue
			last = t
			out.append([a.lerp(b, t / len), nrm, 1.0, s + t, _recess(t, len, s + t) if panels else 0.0])
		s += len
	if not closed:
		var d := (pts[n - 1] - pts[n - 2]).normalized()
		out.append([pts[n - 1], Vector2(-d.y, d.x) * outward, 1.0, s, 0.0])
	return out


static func _recess(t: float, len: float, s: float) -> float:
	if t < CORNER_KEEP or t > len - CORNER_KEEP:
		return 0.0
	if fposmod(s, RIB_EVERY) < RIB_W:
		return 0.0
	return 1.0


# --- Sweeping ----------------------------------------------------------------

## Sweeps `profile` along `sts` (from stations()) into `st`; profile lat is
## measured from the stations' line (a wall's center line or a block's
## outline). UV is (distance along, height); COLOR is (top, recess, top
## edge, 1).
static func sweep(st: SurfaceTool, sts: Array, profile: Array, closed: bool) -> void:
	var np := profile.size()
	var normals := _profile_normals(profile)
	var count := sts.size()
	var spans := count if closed else count - 1
	if spans < 1 or np < 2:
		return
	# Every station's swept points are worked out once and shared by the spans
	# on both sides of it (a map sweeps about a quarter of a million corners).
	var rows := []
	for stn: Array in sts:
		rows.append(_station_row(stn, profile, normals))
	for i in spans:
		var sa: Array = sts[i]
		var sb: Array = sts[(i + 1) % count]
		var sa_s: float = sa[3]
		var sb_s: float = sb[3]
		if closed and i == count - 1:
			sb_s = sa_s + (sa[0] as Vector2).distance_to(sb[0])
		var ra: Array = rows[i]
		var rb: Array = rows[(i + 1) % count]
		var pa: PackedVector3Array = ra[0]
		var pb: PackedVector3Array = rb[0]
		var na: PackedVector3Array = ra[1]
		var nb: PackedVector3Array = rb[1]
		var ca: PackedColorArray = ra[2]
		var cb: PackedColorArray = rb[2]
		for m in np - 1:
			var lo := m * 2
			var hi := lo + 1
			var a := pa[m]
			var b := pb[m]
			var c := pb[m + 1]
			var d := pa[m + 1]
			var uva := Vector2(sa_s, profile[m][1])
			var uvc := Vector2(sb_s, profile[m + 1][1])
			# Two triangles, a-b-c and a-c-d, each wound to face along its
			# normals (Godot draws clockwise ones as front faces).
			var cross := (b - a).cross(c - a)
			if cross.length_squared() >= 1e-12:
				var flip := cross.dot(na[lo] + nb[lo] + nb[hi]) > 0.0
				_put(st, a, na[lo], uva, ca[m])
				if flip:
					_put(st, c, nb[hi], uvc, cb[m + 1])
				_put(st, b, nb[lo], Vector2(sb_s, uva.y), cb[m])
				if not flip:
					_put(st, c, nb[hi], uvc, cb[m + 1])
			cross = (c - a).cross(d - a)
			if cross.length_squared() >= 1e-12:
				var flip := cross.dot(na[lo] + nb[hi] + na[hi]) > 0.0
				_put(st, a, na[lo], uva, ca[m])
				if flip:
					_put(st, d, na[hi], Vector2(sa_s, uvc.y), ca[m + 1])
				_put(st, c, nb[hi], uvc, cb[m + 1])
				if not flip:
					_put(st, d, na[hi], Vector2(sa_s, uvc.y), ca[m + 1])


## One station's part of a sweep: [the position and the color at each profile
## point, and between them the normals at the two ends of each segment].
static func _station_row(stn: Array, profile: Array, normals: Array) -> Array:
	var np := profile.size()
	var points := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	points.resize(np)
	colors.resize(np)
	norms.resize((np - 1) * 2)
	for m in np:
		var end: Vector2 = normals[m][0] if m < np - 1 else normals[m - 1][1]
		var v := _vertex(stn, 0.0, profile[m], end)
		points[m] = v[0]
		colors[m] = v[3]
	var lat: Vector2 = stn[1]
	for m in np - 1:
		for k in 2:
			var n2: Vector2 = normals[m][k]
			norms[m * 2 + k] = Vector3(lat.x * n2.x, n2.y, lat.y * n2.x).normalized()
	return [points, norms, colors]


static func _put(st: SurfaceTool, pos: Vector3, normal: Vector3, uv: Vector2, color: Color) -> void:
	st.set_normal(normal)
	st.set_uv(uv)
	st.set_color(color)
	st.add_vertex(pos)


## End cap for an open wall run: the right half of `profile` turned half a
## turn round the run's end, from its right side over the end to its left.
## `forward` points out of the run.
static func cap(st: SurfaceTool, stn: Array, forward: Vector2, profile: Array, s: float) -> void:
	var half := []
	for p in profile:
		if p[0] >= -0.001:
			half.append(p)
	var normals := _profile_normals(half)
	var lat: Vector2 = stn[1]
	# Turn from +lat over forward to -lat.
	var steps := 8
	var prev_dir := lat
	for k in range(1, steps + 1):
		var ang := PI * float(k) / steps
		var dir := (lat * cos(ang) + forward * sin(ang)).normalized()
		var a0 := [stn[0], prev_dir, 1.0, s, 0.0]
		var a1 := [stn[0], dir, 1.0, s, 0.0]
		for m in half.size() - 1:
			var quad := []
			for corner in [[a0, m, 0], [a1, m, 0], [a1, m + 1, 1], [a0, m + 1, 1]]:
				quad.append(_vertex(corner[0], s, half[corner[1]], normals[m][corner[2]]))
			_quad(st, quad)
		prev_dir = dir


## Per profile segment, the normal at its two ends as (lat, y): flat, except
## along the rounded edge, where neighbors are averaged so it shades smooth.
static func _profile_normals(profile: Array) -> Array:
	var flat: Array[Vector2] = []
	for m in profile.size() - 1:
		var a: Array = profile[m]
		var b: Array = profile[m + 1]
		var dl: float = b[0] - a[0]
		var dy: float = b[1] - a[1]
		flat.append(Vector2(-dy, dl).normalized())
	var out := []
	for m in flat.size():
		var n0 := flat[m]
		var n1 := flat[m]
		if _arc_seg(profile, m):
			if m > 0 and _arc_seg(profile, m - 1):
				n0 = (flat[m - 1] + flat[m]).normalized()
			if m + 1 < flat.size() and _arc_seg(profile, m + 1):
				n1 = (flat[m] + flat[m + 1]).normalized()
		out.append([n0, n1])
	return out


static func _arc_seg(profile: Array, m: int) -> bool:
	var ka: int = profile[m][2]
	var kb: int = profile[m + 1][2]
	return (ka == K_ARC or ka == K_EDGE) and (kb == K_ARC or kb == K_EDGE)


## One swept vertex: [position, normal, uv, color].
static func _vertex(stn: Array, s: float, p: Array, n2: Vector2) -> Array:
	var c: Vector2 = stn[0]
	var lat: Vector2 = stn[1]
	var scale: float = stn[2]
	var l: float = p[0]
	if p[2] == K_FACE:
		l += PANEL_DEPTH * float(stn[4]) * float(p[3])
	var pos := c + lat * l * scale
	var n := Vector3(lat.x * n2.x, n2.y, lat.y * n2.x).normalized()
	var kind: int = p[2]
	var top := 1.0 if kind == K_TOP or kind == K_EDGE else 0.0
	var edge := 1.0 if kind == K_EDGE else 0.0
	var recess := float(stn[4]) if kind == K_FACE else 0.0
	return [Vector3(pos.x, p[1], pos.y), n, Vector2(s, p[1]), Color(top, recess, edge, 1.0)]


## Adds quad a-b-c-d as two triangles, wound to face along their normals.
static func _quad(st: SurfaceTool, q: Array) -> void:
	_tri(st, q[0], q[1], q[2])
	_tri(st, q[0], q[2], q[3])


static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	var cross := (pb - pa).cross(pc - pa)
	if cross.length_squared() < 1e-12:
		return
	var n: Vector3 = a[1] + b[1] + c[1]
	# Godot draws clockwise triangles as front faces.
	if cross.dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(v[1])
		st.set_uv(v[2])
		st.set_color(v[3])
		st.add_vertex(v[0])


## Flat cap over polygon `poly` at height `y` (normal up, COLOR.r = 1).
## False if the polygon would not triangulate.
static func top_cap(st: SurfaceTool, poly: PackedVector2Array, y: float) -> bool:
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		return false
	for i in range(0, tris.size(), 3):
		var vs := []
		for k in 3:
			var v := poly[tris[i + k]]
			vs.append([Vector3(v.x, y, v.y), Vector3.UP, Vector2(0.0, y), Color(1, 0, 0, 1)])
		_tri(st, vs[0], vs[1], vs[2])
	return true


# --- Walls -------------------------------------------------------------------

## Wall `segments` (ax, az, bx, bz) joined into runs where their ends meet:
## each run is one polyline, and a run's free ends get rounded caps (the
## walking shape round a wall is a capsule, so its ends are round too).
static func runs(segments: PackedVector4Array) -> Array[PackedVector2Array]:
	var ends := {}
	var used := PackedByteArray()
	used.resize(segments.size())
	for i in segments.size():
		var w := segments[i]
		for e in [Vector2(w.x, w.y), Vector2(w.z, w.w)]:
			var key := _key(e)
			if not ends.has(key):
				ends[key] = []
			ends[key].append(i)
	var out: Array[PackedVector2Array] = []
	for i in segments.size():
		if used[i]:
			continue
		used[i] = 1
		var w := segments[i]
		var line := PackedVector2Array([Vector2(w.x, w.y), Vector2(w.z, w.w)])
		# Grow from the back end, then from the front end.
		for dir in [1, -1]:
			while true:
				var tip := line[line.size() - 1] if dir == 1 else line[0]
				var next := -1
				for j in ends.get(_key(tip), []):
					if not used[j]:
						next = j
						break
				# Only join two pieces at a plain joint (not a T or a cross).
				if next < 0 or ends.get(_key(tip), []).size() != 2:
					break
				used[next] = 1
				var o := segments[next]
				var far := Vector2(o.z, o.w) if _key(Vector2(o.x, o.y)) == _key(tip) else Vector2(o.x, o.y)
				if dir == 1:
					line.append(far)
				else:
					line.insert(0, far)
		out.append(line)
	return out


static func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0))


## The walls in `segments`, `h` high and `t` thick, in world space: one mesh
## per run (so runs off screen are culled), swept with wall_profile, free
## ends capped round.
static func wall_meshes(segments: PackedVector4Array, h: float, t: float) -> Array[Mesh]:
	var out: Array[Mesh] = []
	if not Game.presentation:
		return out  # The dedicated server draws nothing.
	var profile := wall_profile(h, t)
	for line in runs(segments):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sts := stations(line, false)
		sweep(st, sts, profile, false)
		var first: Array = sts[0]
		var last: Array = sts[sts.size() - 1]
		cap(st, first, (line[0] - line[1]).normalized(), profile, 0.0)
		cap(st, last, (line[line.size() - 1] - line[line.size() - 2]).normalized(), profile, last[3])
		out.append(_commit(st))
	return out


## A closed ring of wall round `loop` (its center line), cut into one mesh
## per edge so each side can be its own node: mesh i runs from loop[i] to
## loop[i + 1], mitred at both corners, in the frame `frames[i]`.
## The map's edge walls are long and mostly far from the action, so they
## skip the ribbed panels (`panels` false): far fewer triangles, same profile.
static func ring_meshes(loop: PackedVector2Array, h: float, t: float, frames: Array, panels := false) -> Array[Mesh]:
	var out: Array[Mesh] = []
	if not Game.presentation:
		for i in loop.size():
			out.append(ArrayMesh.new())  # The dedicated server draws nothing.
		return out
	var profile := wall_profile(h, t)
	var sts := stations(loop, true, 1.0, panels)
	var n := loop.size()
	# Station index where each corner starts.
	var corner_at: Array[int] = []
	for i in sts.size():
		if corner_at.size() < n and (sts[i][0] as Vector2).is_equal_approx(loop[corner_at.size()]):
			corner_at.append(i)
	for c in n:
		var a := corner_at[c]
		var b := corner_at[c + 1] if c + 1 < n else sts.size()
		var part := sts.slice(a, b)
		var end: Array = sts[corner_at[(c + 1) % n]].duplicate()
		end[3] = (part[part.size() - 1][3] as float) + (part[part.size() - 1][0] as Vector2).distance_to(end[0])
		part.append(end)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sweep(st, part, profile, false)
		var mesh := _commit(st, frames[c] if c < frames.size() else Transform3D.IDENTITY)
		out.append(mesh)
	return out


# --- Blocks ------------------------------------------------------------------

## Sculpted jungle/cover blocks: each drawn outline swept with a foot, a
## leaning paneled face and a rounded top edge (inset up to `max_inset` so
## the round corners of the drawn outline never fold over), capped flat at
## `h`, with a raised plateau where the top has room. One mesh per block, so
## blocks off screen are culled and far ones drop to their LODs.
## Returns [meshes, tops]: tops is [[polygon, height], ...], where props can
## stand (each plateau, or the whole top of a block without one).
static func block_meshes(blocks: Array[PackedVector2Array], h: float, max_inset: float) -> Array:
	var meshes: Array[Mesh] = []
	if not Game.presentation:
		return [meshes, []]  # The dedicated server draws nothing.
	var bev := block_bevel(max_inset)
	var profile := edge_profile(0.0, h, bev, BATTER, true)
	var top_in: float = -profile[0][0]
	var tops := []
	for poly in blocks:
		if poly.size() < 3:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var out_sign := -1.0 if LaneWalls.signed_area(poly) > 0.0 else 1.0
		var sts := stations(trim_convex(poly, OUTLINE_GAP), true, out_sign)
		sweep(st, sts, profile, true)
		# The lid: the outline inset to where the rounded edge starts (less a
		# few cm, so it laps onto the edge's flat start and leaves no gap). A
		# Clipper offset, not the stations moved in: those fold over at sharp
		# inner corners.
		for lid in inset(poly, top_in - LID_LAP):
			top_cap(st, lid, h)
		var plateaus := _plateaus(poly)
		if plateaus.is_empty():
			tops.append([poly, h])
		for pl in plateaus:
			var psign := -1.0 if LaneWalls.signed_area(pl) > 0.0 else 1.0
			var pprof := edge_profile(h - 0.02, h + PLATEAU_H, PLATEAU_BEV, 0.0, false)
			var psts := stations(pl, true, psign, false)
			sweep(st, psts, pprof, true)
			for lid in inset(pl, PLATEAU_BEV - LID_LAP):
				top_cap(st, lid, h + PLATEAU_H)
			tops.append([pl, h + PLATEAU_H])
		meshes.append(_commit(st))
	return [meshes, tops]


## Outline points closer than this along a rounded corner are merged.
const OUTLINE_GAP := 0.25


## `poly` with convex points closer than `gap` to the last kept point
## dropped: the round corners of a drawn block (offset in 5 cm steps) keep a
## few segments instead of dozens. Only convex points go, so every dropped
## stretch is replaced by a chord INSIDE the outline, never outside it.
static func trim_convex(poly: PackedVector2Array, gap: float) -> PackedVector2Array:
	var n := poly.size()
	if n < 5:
		return poly
	var o := 1.0 if LaneWalls.signed_area(poly) > 0.0 else -1.0
	var out := PackedVector2Array([poly[0]])
	for i in range(1, n):
		var v := poly[i]
		var nxt := poly[(i + 1) % n]
		var last := out[out.size() - 1]
		var convex := (v - last).cross(nxt - v) * o > 0.0
		if convex and last.distance_to(v) < gap and i < n - 1:
			continue
		out.append(v)
	return out if out.size() >= 3 else poly


## How far a lid laps past the start of the rounded edge it sits on.
const LID_LAP := 0.04


## `poly` inset by `d` meters (mitred corners), as one or more polygons.
static func inset(poly: PackedVector2Array, d: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var sc := 20.0
	var big := Transform2D.IDENTITY.scaled(Vector2.ONE * sc) * poly
	for p in Geometry2D.offset_polygon(big, -d * sc, Geometry2D.JOIN_MITER):
		out.append(Transform2D.IDENTITY.scaled(Vector2.ONE / sc) * p)
	return out


## The plateau outlines on a block top: the outline inset PLATEAU_IN, kept
## where big enough.
static func _plateaus(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var sc := 20.0
	var big := Transform2D.IDENTITY.scaled(Vector2.ONE * sc) * poly
	for p in Geometry2D.offset_polygon(big, -PLATEAU_IN * sc, Geometry2D.JOIN_ROUND):
		var q := Transform2D.IDENTITY.scaled(Vector2.ONE / sc) * p
		var area := absf(LaneWalls.signed_area(q))
		if area >= PLATEAU_MIN_AREA and 2.0 * area / _perimeter(q) >= PLATEAU_MIN_WIDTH:
			out.append(_simplify(q, 0.25))
	return out


## `poly` with points closer than `gap` to the last kept one dropped.
static func _simplify(poly: PackedVector2Array, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in poly:
		if out.is_empty() or out[out.size() - 1].distance_to(v) >= gap:
			out.append(v)
	if out.size() > 3 and out[0].distance_to(out[out.size() - 1]) < gap:
		out.remove_at(out.size() - 1)
	return out if out.size() >= 3 else poly


static func _perimeter(poly: PackedVector2Array) -> float:
	var p := 0.0
	for i in poly.size():
		p += poly[i].distance_to(poly[(i + 1) % poly.size()])
	return maxf(p, 0.001)


static func _commit(st: SurfaceTool, frame := Transform3D.IDENTITY) -> Mesh:
	st.index()
	var arr := st.commit_to_arrays()
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return ArrayMesh.new()
	if frame != Transform3D.IDENTITY:
		var inv := frame.affine_inverse()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			verts[i] = inv * verts[i]
			norms[i] = (inv.basis * norms[i]).normalized()
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
	return ArtDirection.lod_mesh(arr)


# --- Pylons --------------------------------------------------------------------

static var _pylon_cache := {}


## A turned hull pylon `h` tall, centered on its middle like a CylinderMesh:
## a flared foot, a tapered shaft, a collar near the top and a chamfered cap.
static func pylon(r_bottom: float, r_top: float, h: float) -> Mesh:
	var key := "%.3f,%.3f,%.3f" % [r_bottom, r_top, h]
	if _pylon_cache.has(key):
		return _pylon_cache[key]
	var y0 := -h * 0.5
	var prof := [
		[0.0, y0],
		[r_bottom + 0.08, y0],
		[r_bottom + 0.08, y0 + 0.07],
		[r_bottom, y0 + 0.15],
		[r_top, y0 + h * 0.76],
		[r_top + 0.06, y0 + h * 0.78],
		[r_top + 0.06, y0 + h * 0.85],
		[r_top, y0 + h * 0.87],
		[r_top, y0 + h - 0.07],
		[maxf(r_top - 0.08, 0.02), y0 + h],
		[0.0, y0 + h],
	]
	var sides := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dm := (d0 + d1).normalized()
		for m in prof.size() - 1:
			var p: Array = prof[m]
			var q: Array = prof[m + 1]
			var dl: float = q[0] - p[0]
			var dy: float = q[1] - p[1]
			var n2 := Vector2(dy, -dl).normalized()
			var quad := []
			for c in [[d0, p], [d1, p], [d1, q], [d0, q]]:
				var dir: Vector3 = c[0]
				var pt: Array = c[1]
				# Facet normals per side, so the pylon reads machined.
				var n := (dm * n2.x + Vector3.UP * n2.y).normalized()
				quad.append([dir * float(pt[0]) + Vector3.UP * float(pt[1]), n, Vector2(float(k) / sides, pt[1]), Color.WHITE])
			_quad(st, quad)
	st.index()
	var mesh := ArtDirection.lod_mesh(st.commit_to_arrays())
	_pylon_cache[key] = mesh
	return mesh


# --- Brush billows -----------------------------------------------------------

## Billows: soft, low puffs of cloud along the inside of each brush outline,
## so a brush patch reads as a bank of mist with a body, not a flat decal.
## Low (under 0.45 m) and see-through, so units in the brush still read to
## their own team; drawn only, never part of vision.
const BILLOW_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, cull_back;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
uniform float strength = 1.0;
varying vec3 world_pos;
#NOISE
#AA
#FOG
#PART

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 0.45 + world_pos.x * 0.7 + world_pos.z * 0.5;
	VERTEX *= (1.0 + 0.05 * sin(t)) * (1.0 - 0.6 * brush_part(MODEL_MATRIX[3].xz).z);
}

void fragment() {
	// Dense where a puff faces the camera, fading to nothing at its outline,
	// so neighboring puffs melt into one bank instead of reading as bubbles.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float body = smoothstep(0.15, 0.9, facing);
	float n = noise(world_pos.xz * 0.8 + vec2(TIME * 0.1, -TIME * 0.07));
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(cloud_col * (0.7 + 0.5 * n), edge_col, up * 0.45);
	ALPHA = clamp(body * (0.16 + 0.12 * n) * strength * (1.0 - fog * 0.6), 0.0, 1.0);
}
"""

const BILLOW_SPACING := 1.3
const BILLOW_INSET := 0.6


## Adds the billows for `clouds` under `root`: one MultiMesh per cloud, so
## clouds off screen are culled.
static func billows(root: Node3D, clouds: Array[PackedVector2Array], shader: Shader, register: Callable) -> void:
	if not Game.presentation:
		return
	var m: ShaderMaterial = null
	var mesh: Mesh = null
	for poly in clouds:
		var xforms := _billow_xforms(poly)
		if xforms.is_empty():
			continue
		if m == null:
			var ball := SphereMesh.new()
			ball.radius = 1.0
			ball.height = 2.0
			ball.radial_segments = 12
			ball.rings = 4
			ball.is_hemisphere = true
			mesh = ArtDirection.lod_primitive(ball)
			m = ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("cloud_col", DarkRelay.STATIC_CLOUD.darkened(0.2))
			m.set_shader_parameter("edge_col", DarkRelay.STATIC_CLOUD.lightened(0.4))
			register.call(m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BrushBillows"
		mmi.multimesh = mm
		mmi.material_override = m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


## Puffs along the inside of one cloud's outline, seeded by the outline.
static func _billow_xforms(poly: PackedVector2Array) -> Array[Transform3D]:
	var xforms: Array[Transform3D] = []
	if poly.size() < 3:
		return xforms
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(poly)
	var out_sign := -1.0 if LaneWalls.signed_area(poly) > 0.0 else 1.0
	var n := poly.size()
	var carry := 0.0
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var d := b - a
		var len := d.length()
		if len < 0.001:
			continue
		var inward := Vector2(-d.y, d.x).normalized() * -out_sign
		var t := carry
		while t < len:
			var p := a + d * (t / len) + inward * BILLOW_INSET * rng.randf_range(0.9, 1.6)
			if Geometry2D.is_point_in_polygon(p, poly):
				var r := rng.randf_range(0.55, 0.85)
				var b3 := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * rng.randf_range(0.5, 0.65), r * rng.randf_range(0.8, 1.1)))
				xforms.append(Transform3D(b3, Vector3(p.x, 0.02, p.y)))
			t += BILLOW_SPACING * rng.randf_range(0.8, 1.2)
		carry = t - len
	return xforms
