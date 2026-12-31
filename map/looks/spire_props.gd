class_name SpireProps
extends RefCounted
## What the wind and the crews have left along The Spire's walls: snow banked
## in their lee, icicles and clusters of ice, lashed cable runs, equipment
## cases, antenna racks and fallen dishes, and more of the same on top of the
## cover blocks, with each winch's cable run down to a junction box.
##
## Pure presentation. Everything hugs a wall: tall pieces stay within
## WALL_DEPTH of it and the rest within FLOOR_DEPTH and under FLOOR_TALL, so a
## prop never looks like something that blocks walking and never hides a unit.
## Nothing stands on the lane, a camp's pad, a brush, a door or round the
## Beacon, and the heated base plazas have no snow or ice. Pieces are merged
## into a few large meshes while the map loads (CHUNK meters square), so they
## cost next to nothing to draw. tests/spire_props_smoke.gd checks all of it.

const WALL_DEPTH := 0.45
const FLOOR_DEPTH := 1.0
const FLOOR_TALL := 0.6
## How far a piece on a block may stand above it.
const TOP_TALL := 1.2
const CHUNK := 34.0
## Clear of the lane's edge (its drain included), of a camp's middle, of the
## Beacon's circle, of a door and of a brush (m).
const LANE_GAP := 1.1
const CAMP_GAP := 3.6
const BEACON_GAP := 5.6
const DOOR_GAP := 2.0
const BRUSH_GAP := 0.9
## A wall facing away from the camera more than this hides its own foot.
const HIDDEN := -0.6

const SNOW := Color("8799AA")
const ICE := Color("9DB7C9")
## Worn khaki of the crews' cases, the one warm paint on the walls.
const KHAKI := Color("76705A")


## Fills `root` with the props of the cover blocks (`drawn` outlines, `h`
## tall, `winches` and `vents` on top of them), the base walls and the far rim wall.
static func build(root: Node3D, drawn: Array[PackedVector2Array], h: float, winches: Array, vents: Array, mat: Material) -> void:
	var kits := {}
	var machines := winches + vents
	var brush: Array[PackedVector2Array] = []
	for poly in LaneMap.brush_patches():
		brush.append_array(Geometry2D.offset_polygon(poly, BRUSH_GAP))
	var rng := RandomNumberGenerator.new()
	for i in drawn.size():
		rng.seed = 104729 * (i + 1)
		var walk := PrimeProps.Outline.new(drawn[i])
		_along(kits, brush, walk, h, 0.0, rng)
		_tops(kits, drawn[i], walk, h, machines, rng)
		_lead(kits, brush, walk, h, drawn[i], winches)
	var faces := wall_faces()
	for i in faces.size():
		rng.seed = 7919 * (i + 1)
		_along(kits, brush, faces[i], faces[i].height, 0.9, rng)
	var group := Node3D.new()
	group.name = "SpireProps"
	group.add_to_group(SpireLook.NO_MINIMAP)
	root.add_child(group)
	MapPaint.props(group)
	for key: Vector2i in kits:
		SpireLook._node(group, "Props%d_%d" % [key.x, key.y], kits[key].commit(), mat, true)


## The faces of the base walls, and of the rim wall the camera looks at.
static func wall_faces() -> Array[Face]:
	var out: Array[Face] = []
	var b := Terrain.rim_bounds(LaneMap.HALF)
	out.append(Face.new(b[0], b[1], Vector2(0, 1), Terrain.RIM_HEIGHT))
	out.append(Face.new(b[0], b[3], Vector2(1, 0), Terrain.RIM_HEIGHT))
	out.append(Face.new(b[1], b[2], Vector2(-1, 0), Terrain.RIM_HEIGHT))
	for w in LaneMap.base_wall_segments():
		for side in [-1.0, 1.0]:
			var off := Vector2(side * BaseWalls.THICKNESS * 0.5, 0.0)
			var z0 := maxf(minf(w.y, w.w), b[0].y)
			var z1 := minf(maxf(w.y, w.w), b[2].y)
			out.append(Face.new(Vector2(w.x, z0) + off, Vector2(w.x, z1) + off, Vector2(side, 0), BaseWalls.HEIGHT))
	return out


static func _kit(kits: Dictionary, at: Vector3) -> SpireKit:
	var key := Vector2i(floori(at.x / CHUNK), floori(at.z / CHUNK))
	if not kits.has(key):
		kits[key] = SpireKit.new()
	return kits[key]


## True where a prop may stand. `brush`: the brush outlines, grown.
static func clear(p: Vector2, brush: Array[PackedVector2Array]) -> bool:
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < LaneMap.LANE_WIDTH * 0.5 + LANE_GAP:
			return false
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for c in LaneMap.HOME_CAMPS:
			if p.distance_to(LaneMap.turned(c, t)) < CAMP_GAP:
				return false
		if p.distance_to(LaneMap.turned(LaneMap.OUTER, t)) < BEACON_GAP:
			return false
	if p.length() < BEACON_GAP:
		return false
	for d in LaneMap.doors():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, d.a, d.b)) < DOOR_GAP:
			return false
	return not brush.any(func(poly: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, poly))


## True out of the heated base plazas, where snow and ice lie.
static func cold(p: Vector2) -> bool:
	return minf(p.distance_to(Vector2(-LaneMap.CORE_X, 0.0)), p.distance_to(Vector2(LaneMap.CORE_X, 0.0))) > LaneMap.BASE_PLAZA_RADIUS + 0.5


## True where the wall at `s`, half a meter either way, is in view and free.
static func _open(walk: RefCounted, s: float, brush: Array[PackedVector2Array]) -> bool:
	if walk.at(s).basis.z.z < HIDDEN:
		return false
	for side in [-0.5, 0.5]:
		var at: Transform3D = walk.at(s + side)
		if not clear(Vector2(at.origin.x, at.origin.z) + Vector2(at.basis.z.x, at.basis.z.z) * 0.6, brush):
			return false
	return true


## Meters of open wall from `s`, `want` at most.
static func _span(walk: RefCounted, s: float, want: float, brush: Array[PackedVector2Array]) -> float:
	var good := 0.0
	while good < want and _open(walk, s + good, brush):
		good += 0.4
	return minf(good, want)


## Walks one wall and sets pieces against it, `margin` clear of its ends.
static func _along(kits: Dictionary, brush: Array[PackedVector2Array], walk: RefCounted, h: float, margin: float, rng: RandomNumberGenerator) -> void:
	var end: float = walk.length - margin
	var s := margin + rng.randf_range(0.0, 1.5)
	while s < end - 1.0:
		var here: Transform3D = walk.at(s)
		if not _open(walk, s, brush):
			s += 0.8
			continue
		var kit := _kit(kits, here.origin)
		var icy := cold(Vector2(here.origin.x, here.origin.z))
		# Snow lies where the wind drops it: behind the wall it blows over.
		var lee := Vector2(here.basis.z.x, here.basis.z.z).dot(Vector2(0.9457, 0.3251)) > 0.15
		var roll := rng.randf()
		var left := end - s
		if icy and roll < (0.5 if lee else 0.16):
			var run := _span(walk, s, minf(rng.randf_range(2.5, 6.5), left), brush)
			if run > 1.4:
				_drift(kit, walk, s, run, rng)
				if rng.randf() < 0.45:
					_shards(kit, walk.at(s + run * rng.randf_range(0.2, 0.8)), rng)
			s += run + rng.randf_range(0.2, 1.2)
		elif roll < 0.66:
			var run := _span(walk, s, minf(rng.randf_range(3.0, 7.5), left), brush)
			if run > 1.8:
				_cables(kit, walk, s, run, h, icy, rng)
				if rng.randf() < 0.5:
					_cases(kit, walk.at(s + run * 0.5), icy, rng)
			s += run + rng.randf_range(0.6, 1.6)
		elif roll < 0.78:
			_cases(kit, here, icy, rng)
			s += rng.randf_range(1.8, 3.0)
		elif roll < 0.86:
			_rack(kit, here, h, rng)
			s += rng.randf_range(1.6, 2.8)
		elif roll < 0.93 or not icy:
			_dish(kit, here, rng)
			s += rng.randf_range(1.5, 2.6)
		else:
			_shards(kit, here, rng)
			s += rng.randf_range(1.2, 2.2)
	if h <= 0.0:
		return
	# Icicles under the lip, in clusters.
	s = margin
	while s < end:
		var here: Transform3D = walk.at(s)
		if here.basis.z.z > HIDDEN and cold(Vector2(here.origin.x, here.origin.z)) and rng.randf() < 0.55:
			_icicles(_kit(kits, here.origin), walk, s, minf(rng.randf_range(0.6, 1.5), end - s), h, rng)
		s += rng.randf_range(1.2, 3.0)


# --- Pieces. Each stands at `here`: x along the wall, z out of it. --------------

## A bank of snow against the wall, tapered at both ends and rippled.
static func _drift(kit: SpireKit, walk: RefCounted, s0: float, run: float, rng: RandomNumberGenerator) -> void:
	var tall := rng.randf_range(0.28, 0.52)
	var deep := rng.randf_range(0.6, 0.92)
	var phase := rng.randf() * TAU
	var n := ceili(run / 0.25)
	var m := 5
	var rows: Array[PackedVector3Array] = []
	for i in n + 1:
		var u := float(i) / n
		var at: Transform3D = walk.at(s0 + run * u)
		var swell := pow(sin(PI * clampf(u, 0.001, 0.999)), 0.6) * (0.8 + 0.2 * sin(u * run * 2.1 + phase))
		# A torn edge, with tongues of snow blown out from it.
		var reach := deep * (0.35 + 0.5 * swell + 0.1 * sin(u * run * 3.7 + phase * 2.0) + rng.randf_range(-0.06, 0.06))
		var row := PackedVector3Array()
		for k in m + 1:
			var v := float(k) / m
			var y := tall * swell * pow(1.0 - v, 1.5) * (1.0 + 0.25 * sin(v * 9.0 + u * run * 2.3 + phase))
			row.append(at * Vector3(0.0, y - 0.015 * v, lerpf(-0.14, reach, v)))
		rows.append(row)
	kit.sheet(rows, SNOW)


## Fingers of ice hanging from the wall's lip.
static func _icicles(kit: SpireKit, walk: RefCounted, s0: float, run: float, h: float, rng: RandomNumberGenerator) -> void:
	var s := s0
	while s < s0 + run:
		var long := h * rng.randf_range(0.1, 0.38)
		var r := 0.03 + long * 0.06
		kit.lathe([[0.0, -long], [r * 0.55, -long * 0.55], [r, 0.0], [0.0, 0.05]], 5, ICE.lightened(rng.randf() * 0.15), 0.0, walk.at(s) * Transform3D(Basis(), Vector3(0.0, h - 0.28, 0.03)))
		s += rng.randf_range(0.09, 0.2)


## Blades of clear ice grown out from the wall's foot.
static func _shards(kit: SpireKit, here: Transform3D, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(4, 7):
		var tall := rng.randf_range(0.2, 0.55)
		var r := tall * rng.randf_range(0.13, 0.2)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(0.0, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.UP, rng.randf() * TAU)
		var at := Transform3D(lean, Vector3(rng.randf_range(-0.5, 0.5), -0.04, rng.randf_range(0.06, 0.34)))
		kit._loft([[0.0, r, r * 0.9], [tall * 0.68, r * 0.9, r * 0.75], [tall, 0.012, 0.012]], -0.4, ICE.lightened(rng.randf_range(-0.1, 0.2)), 0.05, here * at)


## Two or three cables lashed along the wall, sagging between their brackets
## and hung with ice.
static func _cables(kit: SpireKit, walk: RefCounted, s0: float, run: float, h: float, icy: bool, rng: RandomNumberGenerator) -> void:
	var paints := [SpireLook.P_CABLE.lightened(0.06), KHAKI.darkened(0.25), SpireLook.P_STEEL]
	var bays := maxi(1, roundi(run / 1.7))
	var first := rng.randi() % 3
	for c in rng.randi_range(2, 3):
		var r: float = [0.085, 0.055, 0.06][c]
		var y: float = h * [0.36, 0.5, 0.24][c]
		var sag := rng.randf_range(0.06, 0.16)
		var pts := PackedVector3Array()
		var steps := bays * 4
		pts.append(walk.at(s0) * Vector3(0.0, y, -0.15))
		for k in steps + 1:
			var bay := fposmod(float(k) / 4.0, 1.0)
			pts.append(walk.at(s0 + run * k / steps) * Vector3(0.0, y - sag * 4.0 * bay * (1.0 - bay), r + 0.09))
		pts.append(walk.at(s0 + run) * Vector3(0.0, y, -0.15))
		kit.tube(pts, r, paints[(first + c) % 3], 6)
		if icy:
			for k in rng.randi_range(2, 5) * bays:
				var p := rng.randi_range(1, steps)
				var long := rng.randf_range(0.08, 0.2)
				kit.lathe([[0.0, -long], [0.03, 0.0]], 4, ICE, 0.0, Transform3D(Basis(), pts[p].lerp(pts[p + 1], rng.randf()) - Vector3(0, r * 0.8, 0)))
	for k in bays + 1:
		var at: Transform3D = walk.at(clampf(s0 + run * k / bays, s0 + 0.1, s0 + run - 0.1))
		kit.box_at(at * Transform3D(Basis(), Vector3(0.0, h * 0.38, 0.1)), Vector3(0.12, h * 0.42, 0.3), SpireLook.P_DARK, 0.03)


## Equipment cases, strapped and stacked against the wall.
static func _cases(kit: SpireKit, here: Transform3D, icy: bool, rng: RandomNumberGenerator) -> void:
	var paints := [KHAKI, SpireLook.P_STEEL, SpireLook.P_HULL.lightened(0.1)]
	var x := rng.randf_range(-0.6, -0.4)
	for k in rng.randi_range(1, 3):
		var size := Vector3(rng.randf_range(0.55, 0.9), rng.randf_range(0.36, 0.5), rng.randf_range(0.36, 0.42))
		var at := here * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(x, size.y * 0.5, size.z * 0.5 - 0.02))
		_case(kit, at, size, paints[rng.randi() % 3], icy, rng)
		if rng.randf() < 0.4:
			var small := size * Vector3(0.72, 0.8, 0.8)
			_case(kit, at * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(0.0, (size.y + small.y) * 0.5, -0.03)), small, paints[rng.randi() % 3], icy, rng)
		x += size.x + rng.randf_range(0.06, 0.2)
		if x > 0.7:
			break


static func _case(kit: SpireKit, at: Transform3D, size: Vector3, paint: Color, icy: bool, rng: RandomNumberGenerator) -> void:
	kit.box_at(at, size, paint, 0.035)
	for sx in [-0.28, 0.28]:
		kit.box_at(at * Transform3D(Basis(), Vector3(size.x * sx, 0.005, 0.005)), Vector3(0.06, size.y + 0.01, size.z + 0.02), SpireLook.P_DARK, 0.0)
	kit.box_at(at * Transform3D(Basis(), Vector3(0.0, size.y * 0.12, size.z * 0.5)), Vector3(0.12, 0.07, 0.03), SpireLook.P_PALE, 0.0)
	if icy and rng.randf() < 0.6:
		kit.box_at(at * Transform3D(Basis(), Vector3(0.0, size.y * 0.5 + 0.02, -0.02)), Vector3(size.x * 0.96, 0.07, size.z * 0.9), SNOW, 0.03)


## A short antenna rack bolted to the wall: a mast with rods across it.
static func _rack(kit: SpireKit, here: Transform3D, h: float, rng: RandomNumberGenerator) -> void:
	var tall := h * rng.randf_range(0.82, 0.98)
	kit.box_at(here * Transform3D(Basis(), Vector3(0.0, 0.16, 0.17)), Vector3(0.5, 0.32, 0.34), SpireLook.P_HULL, 0.05)
	kit.box_at(here * Transform3D(Basis(), Vector3(0.12, 0.2, 0.345)), Vector3(0.09, 0.06, 0.02), SpireLook.AMBER, 0.0, 0.5)
	kit.beam(here * Vector3(0.0, 0.3, 0.17), here * Vector3(0.0, tall, 0.17), 0.08, 0.08, SpireLook.P_STEEL)
	var rows := rng.randi_range(3, 5)
	for k in rows:
		var y := lerpf(0.55, tall - 0.05, float(k) / (rows - 1))
		var w := lerpf(0.62, 0.3, float(k) / (rows - 1))
		var tilt := rng.randf_range(-0.05, 0.05) if k > 0 else rng.randf_range(-0.35, 0.35)
		kit.beam(here * Vector3(-w, y - tilt * w, 0.24), here * Vector3(w, y + tilt * w, 0.24), 0.045, 0.045, SpireLook.P_PALE)


## A small dish off its mount, leaning on the wall.
static func _dish(kit: SpireKit, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(0.36, 0.48)
	var at := here * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, PI * 0.5 - 0.32), Vector3(0.0, r * 0.93, 0.13))
	kit.lathe([[0.0, 0.0], [r * 0.6, 0.07], [r, 0.22], [r * 0.95, 0.24], [r * 0.55, 0.1], [0.0, 0.04]], 14, SpireLook.P_PALE.darkened(rng.randf_range(0.0, 0.15)), 0.0, at)
	kit.lathe([[0.03, 0.03], [0.03, 0.26], [0.06, 0.27], [0.0, 0.32]], 6, SpireLook.P_RUST, 0.0, at)


## Loose gear round the top of a block, clear of the machine that stands there.
static func _tops(kits: Dictionary, poly: PackedVector2Array, walk: RefCounted, h: float, machines: Array, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(0.0, 1.5)
	while s < walk.length:
		var here: Transform3D = walk.at(s) * Transform3D(Basis(), Vector3(0.0, h - 0.01, -rng.randf_range(0.88, 1.15)))
		s += rng.randf_range(0.9, 4.2)
		if not _fits(poly, here.origin, machines):
			continue
		var kit := _kit(kits, here.origin)
		var turn := here * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3.ZERO)
		var roll := rng.randf()
		if roll < 0.24:
			# A coil of spare cable.
			var coil := PackedVector3Array()
			for i in 37:
				var r := lerpf(0.42, 0.16, i / 36.0)
				coil.append(turn * Vector3(cos(TAU * i / 12.0) * r, 0.06 + 0.05 * (i / 36.0), sin(TAU * i / 12.0) * r))
			kit.tube(coil, 0.05, [KHAKI.darkened(0.2), SpireLook.P_STEEL.darkened(0.25)][rng.randi() % 2], 5)
		elif roll < 0.5:
			var size := Vector3(rng.randf_range(0.5, 0.75), 0.4, 0.42)
			_case(kit, here * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(0.0, 0.2, 0.0)), size, [KHAKI, SpireLook.P_STEEL][rng.randi() % 2], true, rng)
		elif roll < 0.72:
			# Whip aerials on one foot, bent by the wind.
			kit.box_at(turn * Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.5, 0.16, 0.34), SpireLook.P_HULL, 0.04)
			for k in 3:
				var foot := turn * Vector3(-0.16 + 0.16 * k, 0.14, 0.0)
				var tall := rng.randf_range(0.6, 1.0)
				kit.beam(foot, foot + Vector3(0.1 * tall, tall, 0.035 * tall), 0.035, 0.035, SpireLook.P_PALE)
		elif roll < 0.86:
			# A capped vent pipe.
			kit.lathe([[0.15, 0.0], [0.15, 0.34], [0.26, 0.36], [0.24, 0.46], [0.0, 0.52]], 10, SpireLook.P_STEEL, 0.0, turn)
		else:
			_shards(kit, turn, rng)


## True if gear at `at` on the block `poly` stands clear of its edge and of
## the machine.
static func _fits(poly: PackedVector2Array, at: Vector3, machines: Array) -> bool:
	var p := Vector2(at.x, at.z)
	if not Geometry2D.is_point_in_polygon(p, poly) or MapLook._edge_dist(poly, p) < 0.8:
		return false
	for m: Transform3D in machines:
		var q := m.affine_inverse() * at
		if absf(q.x) < 2.15 and absf(q.z) < 1.45:
			return false
	return true


## The cable from the winch on block `poly`, over the edge the camera sees
## and down to a junction box at its foot.
static func _lead(kits: Dictionary, brush: Array[PackedVector2Array], walk: RefCounted, h: float, poly: PackedVector2Array, machines: Array) -> void:
	for m: Transform3D in machines:
		if not Geometry2D.is_point_in_polygon(Vector2(m.origin.x, m.origin.z), poly):
			continue
		var best := -1.0
		var near := INF
		var s := 0.0
		while s < walk.length:
			var at: Transform3D = walk.at(s)
			var d := at.origin.distance_to(Vector3(m.origin.x, 0.0, m.origin.z)) - at.basis.z.z * 3.0
			if d < near and at.basis.z.z > 0.3 and _open(walk, s, brush):
				near = d
				best = s
			s += 0.5
		if best < 0.0:
			return
		var foot: Transform3D = walk.at(best)
		var kit := _kit(kits, foot.origin)
		var from := m.origin + Vector3(0.0, 0.55, 0.0)
		# Over the raised middle of the big blocks, then down to their edge.
		var edge := foot * Vector3(0.0, h + 0.06, -0.5)
		var step := foot * Vector3(0.0, h + 0.42, -1.75)
		kit.tube(PackedVector3Array([from, step, foot * Vector3(0.0, h + 0.07, -1.35), edge, foot * Vector3(0.0, h + 0.03, -0.12),
			foot * Vector3(0.0, h - 0.18, 0.08), foot * Vector3(0.04, 0.5, 0.1), foot * Vector3(0.0, 0.3, 0.14)]), 0.06, SpireLook.P_CABLE.lightened(0.05), 6)
		kit.box_at(foot * Transform3D(Basis(), Vector3(0.0, 0.22, 0.17)), Vector3(0.52, 0.44, 0.34), SpireLook.P_STEEL, 0.05)
		kit.box_at(foot * Transform3D(Basis(), Vector3(0.13, 0.28, 0.345)), Vector3(0.1, 0.07, 0.02), SpireLook.AMBER, 0.0, 0.5)


## One straight wall face, by the meter, like PrimeProps.Outline.
class Face:
	var length := 0.0
	var height := 0.0
	var _from: Vector2
	var _way: Vector2
	var _basis: Basis

	func _init(a: Vector2, b: Vector2, out: Vector2, h: float) -> void:
		_from = a
		length = a.distance_to(b)
		_way = (b - a).normalized()
		height = h
		var z := Vector3(out.x, 0.0, out.y)
		_basis = Basis(Vector3.UP.cross(z), Vector3.UP, z)

	func at(s: float) -> Transform3D:
		var p := _from + _way * s
		return Transform3D(_basis, Vector3(p.x, 0.0, p.y))
