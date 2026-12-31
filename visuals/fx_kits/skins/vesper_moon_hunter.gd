extends "res://visuals/fx_kits/vesper.gd"
## Moon Hunter's effects: arrows of moonlight, a white flower for a mine and
## two pale hounds. Every width, range and time is Vesper's own.

## Halo, body and heart of the moonlight.
const MOONLIGHT := ["3A5FD0", "A8C0FF", "F6FAFF"]
const SILVER := Color("E4EAF6")
const STEEL := Color("8E9BC4")
const NIGHT := Color("243056")
const MIST := [Color("3A4670"), Color("C6D2F2")]
const PETAL := [Color("BFCDF4"), Color("FBFCFF")]
## Which way a flat arc opens when it stands up across a shot.
const LEVEL := Basis(Vector3.RIGHT, PI / 2.0)


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/vesper_moon_hunter.gdshader")


## Thin crescents of light that hang in a ring round her, their horns up.
func _moons(root: Node3D, count: int, r: float, size: float, life: float, high := 0.9, gap := 0.05) -> void:
	var arcs := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var out := Vector3(sin(a), 0, cos(a))
		arcs.append([Transform3D(Basis(Vector3.UP, a) * LEVEL * Basis.from_scale(Vector3.ONE * size), out * r + Vector3.UP * high), gap * i, size * 0.34])
	StrandFx.up(root, StrandFx.arc(2.7), MOONLIGHT, arcs, life, {"climb": 0.5 / life, "taper": 1.0, "swell": Vector2(0.7, 1.05)})


func _petals(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var look := {"size": 0.34, "out": 2.6, "up": 3.4, "life": 1.1, "heat": 0.45, "metal": 0.0, "gravity": 5.0, "drag": 2.2, "spin": 5.0}
	look.merge(opts, true)
	TossFx.fling(root, petal(), PETAL[0], PETAL[1], count, at, look)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"breech":
			# The string sings: rings of light spread from the bow, low and thin.
			_moons(root, 5, 0.75 * sc, 0.34 * sc, 0.5, 0.35 * sc)
			PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(7, 0.45 * sc, 0.6 * sc, 2.2, 0.3), 0.7, 0.35)
			PaneFx.pool(root, Color(MOONLIGHT[1]), 1.0 * sc, 0.45, 0.35)
		"tripfield":
			_petals(root, 5, Vector3(0, 0.9, 0.2) * sc, {"size": 0.22, "out": 1.4, "up": 2.2})
		"hot_coils":
			# She calls them: a ring of moonlight opens and the hounds run out
			# of it (aura).
			_moons(root, 7, 0.95 * sc, 0.38 * sc, 0.6, 0.3 * sc, 0.03)
			PaneFx.pool(root, Color(MOONLIGHT[1]), 1.5 * sc, 0.7, 0.4)
			PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.7 * sc, 0.8 * sc, 1.8, 0.5), 0.8, 0.35)
		"lance_bore":
			PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(11, 0.7 * sc, 1.0 * sc, 4.2, 0.5), 0.9, 0.4)
			_moons(root, 9, 1.05 * sc, 0.55 * sc, 0.75, 0.3 * sc, 0.02)
			PaneFx.pool(root, Color(MOONLIGHT[1]), 1.8 * sc, 0.8, 0.5)
		_:
			# The third round: a new moon, a half and a full one rise round her.
			_moons(root, 3, 0.62 * sc, 0.36 * sc, 0.55, 0.8 * sc, 0.09)
			PaneFx.pool(root, Color(MOONLIGHT[1]), 1.1 * sc, 0.4, 0.4)


## The ultimate: the moon behind her shines down the barrel, and rings of its
## light close on the shot.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "lance_bore":
		return
	var way: Vector3 = AbilityFx.aim_dir(ev, u)
	way.y = 0.0
	if way.length() < 0.01:
		return
	way = way.normalized()
	var back := Vector3(0, 1.25, 0) - way * 1.0
	RayFx.light(root, MOONLIGHT, [[back, way * 3.4, 1.5, 0.0]], 0.5, {"flow": 9.0, "foot": 0.02, "tip": 0.5, "taper": 0.65})
	var turn := Basis(Quaternion(Vector3.UP, way))
	var rings := []
	for i in 4:
		rings.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * (1.05 - 0.17 * i)), back + way * 0.55 * i), 0.035 * i, 0.15])
	StrandFx.up(root, StrandFx.hoop(), MOONLIGHT, rings, 0.5, {"swell": Vector2(1.25, 0.8), "taper": 0.0})


## The mine: a moonflower stands shut on the deck, and opens as it arms. It is
## wide open when it goes off.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var secs := maxf(area.delay, 0.1)
	var bloom := {"soft": true, "glow": 0.9, "veins": 0.35, "sprout": minf(0.25, secs * 0.3), "shut": 0.05, "open_at": secs * 0.25, "open_time": secs * 0.75,
		"sway": 0.02, "heart": Color(MOONLIGHT[1], 0.9), "solid": 0.97}
	GrowFx.up(tel, GrowFx.petal(), PETAL[0], PETAL[1], GrowFx.flower(Vector3(0, 0.05, 0), 0.62 * r, 6, 1.15), 60.0, bloom)
	GrowFx.up(tel, GrowFx.petal(), PETAL[0], PETAL[1], GrowFx.flower(Vector3(0, 0.08, 0), 0.5 * r, 5, 0.62, 0.0, 0.5), 60.0, bloom)
	GrowFx.up(tel, GrowFx.leaf(), NIGHT, STEEL, GrowFx.flower(Vector3(0, 0.03, 0), 0.6 * r, 5, 1.42, 0.0, 0.9), 60.0, {"glow": 0.15, "veins": 0.5, "sway": 0.01})
	# Its light grows with it.
	var ray := RayFx.light(tel, MOONLIGHT, [RayFx.column(Vector3.ZERO, 0.34 * r, 1.5)], 60.0, {"flow": -1.6, "tip": 0.85, "boil": 0.3, "floor": 0.75 * r})
	ray.power = 0.1
	ray.create_tween().tween_property(ray, "power", 1.0, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


## The flower bursts: petals, a splash of moonlight and night mist.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	RayFx.light(root, MOONLIGHT, [RayFx.column(Vector3.ZERO, r * 0.8, 3.6)], 0.5, {"flow": -8.0, "tip": 0.8, "floor": r})
	GrowFx.up(root, GrowFx.petal(), PETAL[0], PETAL[1], GrowFx.ring(9, r * 0.2, Vector3(1, 1, 1) * r * 0.74, 1.3, 0.0, 0.15), 0.75,
		{"soft": true, "glow": 1.3, "veins": 0.3, "sprout": 0.12, "shut": 0.5, "open_at": 0.0, "open_time": 0.22, "heart": Color(MOONLIGHT[1], 1.0)})
	_petals(root, 18, Vector3(0, 0.4, 0), {"out": 4.0, "up": 5.0})
	StrandFx.up(root, StrandFx.hoop(), MOONLIGHT, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.18, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.7), Vector3(0, 0.5, 0)), 0.06, 0.14]], 0.45,
		{"swell": Vector2(0.25, 0.96), "taper": 0.0})
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, r * 0.35, r * 0.5, 2.4, 1.0, 0.06), 0.9, 0.35)


func through(root: Node3D, way: Vector3) -> void:
	_burn_line(root, way, MOONLIGHT)


## Hair Trigger: the two hounds run round her for as long as it lasts.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	LightBeasts.pack(root, 2, 1.3 * sc, life, 1.12 * sc)


## A silver arrow, or the moonbeam of Orbital Lance with the moon at its head.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var big: bool = rec.shape == "orbital_lance"
	var long := 3.6 if big else 2.1
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	var girth := w * (0.95 if big else 1.25)
	RiseFx.up(node, arrow(), STEEL, Color("F2F6FF"), [[Transform3D(fly * Basis.from_scale(Vector3(girth, long, girth)), Vector3(0, 0, -long * 0.72)), 0.0]], 60.0, 1.1)
	var back := Vector3.FORWARD
	var tail: Node3D
	if big:
		tail = RayFx.light(node, MOONLIGHT, [[Vector3(0, 0, 1.0), back * 9.0, w * 1.5, 0.0]], 60.0, {"flow": 10.0, "foot": 0.05, "tip": 0.6, "taper": 0.3, "boil": 0.35})
		OrbFx.hang(node, OrbFx.MOON, MOONLIGHT, [[Vector3(0, 0, -0.5), w * 0.5, 0.0, 0.0]], 60.0, {"reach": 1.7, "dawn": 0.02})
	else:
		tail = RayFx.light(node, MOONLIGHT, [[Vector3(0, 0, 0.2), back * 4.2, w * 0.62, 0.0]], 60.0, {"flow": 9.0, "foot": 0.08, "tip": 0.8, "taper": 0.85, "boil": 0.25})
	var wake := MoonWake.new()
	wake.wide = 1.1 if big else 0.55
	wake.step = 1.9 if big else 1.5
	wake.torn = big
	wake.glow = MOONLIGHT
	wake.tail = tail
	wake.long = 9.0 if big else 4.2
	node.add_child(wake)


## The arrow goes through: a crescent opens where it left, and splinters of
## silver fly on.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "tripfield":
		return
	var k := 1.6 if rec.ground == "lance_bore" else 1.0
	StrandFx.up(root, StrandFx.sign_of("moon_hit", _crescent()), MOONLIGHT, [[StrandFx.facing(Vector3(0, -0.35 * sc * k, 0.3), 1.5 * k * sc), 0.0, 0.10 * k]], 0.5,
		{"swell": Vector2(0.55, 1.1), "taper": 0.0, "draw_time": 0.08})
	RayFx.light(root, MOONLIGHT, [[Vector3.ZERO, Vector3(0.75, 0.5, 0) * k * sc, 0.3 * k, 0.0], [Vector3.ZERO, Vector3(-0.8, 0.35, 0) * k * sc, 0.26 * k, 0.02], [Vector3.ZERO, Vector3(0.1, 0.95, 0) * k * sc, 0.3 * k, 0.01],
		[Vector3.ZERO, Vector3(-0.3, -0.7, 0.2) * k * sc, 0.24 * k, 0.03]], 0.28, {"taper": 1.0, "tip": 0.6, "foot": 0.0, "boil": 0.2})
	TossFx.fling(root, TossFx.shard(), SILVER, Color(MOONLIGHT[2]), 10 if k > 1.0 else 6, Vector3.ZERO,
		{"size": 0.24 * k, "out": 3.4 * k, "up": 3.5, "life": 0.7, "heat": 0.9, "metal": 0.4, "deck": -0.95 * sc})


static func _crescent() -> Array:
	var out := []
	for i in 13:
		var a := lerpf(0.9, TAU - 0.9, i / 12.0)
		out.append(Vector2(cos(a), sin(a)) * 0.5)
	for i in range(1, 9):
		var a := lerpf(TAU - 1.27, 1.27, i / 9.0)
		out.append(Vector2(0.19 + cos(a) * 0.41, sin(a) * 0.41))
	return out


## A loose petal about one unit long, for throwing (GrowFx's carry colors of
## their own, which the thrown pieces' shader would read as speed).
static func petal() -> ArrayMesh:
	return RiseFx._made("moon_petal", func(st: SurfaceTool) -> void:
		var wide := [0.10, 0.30, 0.34, 0.20, 0.0]
		var at := func(i: int, side: float) -> Vector3: return Vector3(wide[i] * side, 0.10 * absf(side) * wide[i] * 4.0 - 0.25 * pow(i / 4.0 - 0.5, 2.0), i / 4.0 - 0.5)
		for i in 4:
			for side in [-1.0, 0.0]:
				var quad := [at.call(i, side), at.call(i, side + 1.0), at.call(i + 1, side + 1.0), at.call(i + 1, side)]
				RiseFx._face(st, quad)
				quad.reverse()
				RiseFx._face(st, quad))


## An arrow one unit long along Y, its broadhead at the top: a slim shaft, a
## four-edged head and three vanes, 1 unit wide at the vanes.
static func arrow() -> ArrayMesh:
	return RiseFx._made("moon_arrow", func(st: SurfaceTool) -> void:
		var ring := func(y: float, r: float, n: int, turn := 0.0) -> Array:
			return range(n).map(func(i: int) -> Vector3: return Vector3(cos(turn + TAU * i / n) * r, y, sin(turn + TAU * i / n) * r))
		var skin := func(a: Array, b: Array) -> void:
			for i in a.size():
				var j := (i + 1) % a.size()
				RiseFx._face(st, [a[i], b[i], b[j], a[j]])
		var foot: Array = ring.call(0.02, 0.07, 5)
		skin.call(foot, ring.call(0.80, 0.07, 5))
		# The head: wide barbs that run to a needle.
		var barb: Array = range(8).map(func(i: int) -> Vector3:
			var r := 0.36 if i % 2 == 0 else 0.10
			return Vector3(cos(TAU * i / 8.0) * r, 0.70 if i % 2 == 0 else 0.79, sin(TAU * i / 8.0) * r))
		for i in 8:
			var j := (i + 1) % 8
			RiseFx._face(st, [barb[i], Vector3(0, 1.0, 0), barb[j]])
			RiseFx._face(st, [barb[j], Vector3(0, 0.80, 0), barb[i]])
		for i in 3:
			var a := TAU * i / 3.0 + PI / 6.0
			var out := Vector3(cos(a), 0, sin(a))
			var side := out.cross(Vector3.UP) * 0.02
			var vane := [out * 0.06 + Vector3.UP * 0.30, out * 0.42 + Vector3.UP * 0.12, out * 0.46 - Vector3.UP * 0.02, out * 0.06 + Vector3.UP * 0.05]
			RiseFx._face(st, vane.map(func(v: Vector3) -> Vector3: return v + side))
			var other := vane.map(func(v: Vector3) -> Vector3: return v - side)
			other.reverse()
			RiseFx._face(st, other))


## What an arrow leaves standing in the air: thin crescents of light, and
## moonlit mist along the deck under the ultimate.
class MoonWake extends Wake:
	func _mark(at: Vector3, way: Vector3) -> void:
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, at)):
			return
		var root := AbilityFx.spawn_root(at, 0.9)
		if root == null:
			return
		var turn := Basis(Quaternion(Vector3.UP, way))
		var arcs := [[Transform3D(turn * Basis(Vector3.UP, 0.9) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3.ZERO), 0.0, 0.17 * wide + 0.04]]
		if torn:
			arcs.append([Transform3D(turn * Basis(Vector3.UP, 0.9 + PI) * Basis.from_scale(Vector3(wide, 1, wide) * 0.7), way * 0.6), 0.05, 0.14])
		StrandFx.up(root, StrandFx.arc(3.6), glow, arcs, 0.6, {"swell": Vector2(0.5, 1.0), "taper": 1.0})
		if torn:
			var foot := Vector3(0, -at.y + 0.1, 0)
			PuffFx.burst(root, MIST[0], MIST[1], [[foot, way.cross(Vector3.UP) * 1.4, 1.0, 0.0], [foot, way.cross(Vector3.UP) * -1.4, 1.0, 0.02]], 0.8, 0.3)
