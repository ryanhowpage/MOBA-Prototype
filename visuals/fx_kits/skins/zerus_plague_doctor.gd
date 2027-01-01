extends "res://visuals/fx_kits/zerus.gd"
## Plague Doctor: bottles, not magic. Dust Bank is a flask that smashes and
## rolls out a sick yellow-green cloud, Veil Ring a circle drawn in chalk, and
## Inversion a jar that drinks every cloud back in. In Condensed Form his
## bottles boil over and everything burns ember orange.

const MIASMA := [Color("3F5216"), Color("C4DC5C")]
const LAMP := ["5B7412", "BBD94A", "F9FFDC"]
const EMBER := ["B4560A", "FFA02E", "FFF0C8"]
const SOOT := [Color("2E221A"), Color("A8764A")]
const CHALK := ["8C8E70", "EEEBD8", "FFFFFF"]
const BOTTLE := Color("7E9A3A")
const RIM := Color("E9F5B4")
const CORK := Color("9A6A3C")

static var _shapes := {}
static var _glass: StandardMaterial3D


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/zerus_plague_doctor.gdshader")


## True while the effect being drawn is one of his Condensed ones.
static func _hot() -> bool:
	return SkinKit.painting != null and SkinKit.painting.skin_id == ""


# ---------------------------------------------------------------- glassware

## A turned shape from rows of [height, radius], one unit tall, closed at both ends.
static func _turned(key: String, rows: Array, sides := 10) -> ArrayMesh:
	if not _shapes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := func(row: Array, i: int) -> Vector3:
			var a := TAU * i / sides
			return Vector3(sin(a) * row[1], row[0], cos(a) * row[1])
		for k in rows.size() - 1:
			for i in sides:
				var q := [ring.call(rows[k], i), ring.call(rows[k + 1], i), ring.call(rows[k + 1], i + 1), ring.call(rows[k], i + 1)]
				if rows[k][1] < 0.001:
					q = [q[0], q[1], q[2]]
				elif rows[k + 1][1] < 0.001:
					q = [q[0], q[1], q[3]]
				var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
				for t: Array in ([[0, 1, 2], [0, 2, 3]] if q.size() == 4 else [[0, 1, 2]]):
					for c: int in t:
						st.set_normal(n)
						st.add_vertex(q[c])
		_shapes[key] = st.commit()
	return _shapes[key]


## A round flask with a long neck.
static func flask() -> ArrayMesh:
	return _turned("flask", [[0.0, 0.0], [0.0, 0.2], [0.12, 0.33], [0.28, 0.38], [0.44, 0.32], [0.58, 0.14], [0.86, 0.11], [0.88, 0.16], [0.95, 0.16], [0.95, 0.0]])


## The foot of a bottle after it broke: jagged round the top.
static func broken() -> ArrayMesh:
	if not _shapes.has("broken"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 10
		var tops := [0.9, 0.4, 0.72, 0.3, 0.55, 1.0, 0.45, 0.62, 0.25, 0.7]
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var lo := [Vector3(sin(a) * 0.4, 0, cos(a) * 0.4), Vector3(sin(b) * 0.4, 0, cos(b) * 0.4)]
			var hi := [Vector3(sin(a) * 0.46, tops[i], cos(a) * 0.46), Vector3(sin(b) * 0.46, tops[(i + 1) % n], cos(b) * 0.46)]
			RiseFx._face(st, [lo[0], hi[0], hi[1], lo[1]])
			RiseFx._face(st, [lo[1], hi[1], hi[0], lo[0]])
		_shapes["broken"] = st.commit()
	return _shapes["broken"]


## A curved splinter of a bottle.
static func splinter() -> ArrayMesh:
	return RiseFx.cut("bottle_splinter", PackedVector2Array([Vector2(-0.32, 0.0), Vector2(-0.4, 0.45), Vector2(-0.12, 1.0), Vector2(0.14, 0.62), Vector2(0.36, 0.74), Vector2(0.3, 0.1)]), 0.09, 0.6)


## A corked flask `size` tall under `parent`, with something glowing in it.
static func _bottle(parent: Node3D, size: float, hot := false) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.82, 0.9, 0.62, 0.38)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.08
		_glass.rim_enabled = true
		_glass.rim = 1.0
	for row: Array in [[_glass, 1.0], [DarkRelay.glow_mat(Color(EMBER[1] if hot else LAMP[1]), 1.7), 0.8]]:
		var mi := MeshInstance3D.new()
		mi.mesh = flask()
		mi.material_override = row[0]
		mi.scale = Vector3(row[1], row[1] * 0.75 if row[1] < 1.0 else 1.0, row[1])
		mi.position.y = 0.0 if row[1] >= 1.0 else 0.05
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var cork := MeshInstance3D.new()
	cork.mesh = _turned("cork", [[0.0, 0.0], [0.0, 0.1], [0.16, 0.12], [0.16, 0.0]])
	var wood := StandardMaterial3D.new()
	wood.albedo_color = CORK
	cork.material_override = wood
	cork.position.y = 0.92
	cork.name = "Cork"
	root.add_child(cork)
	return root


# ----------------------------------------------------- what he is made of now

## The black glass is bottle glass, broken off and standing up.
func glass(root: Node3D, pieces: Array, life: float) -> RiseFx.Pieces:
	var hot := _hot()
	var was := SkinKit.painting
	SkinKit.painting = null
	var low := Color("6A3A12") if hot else BOTTLE.darkened(0.35)
	var out := RiseFx.up(root, splinter(), low, Color(EMBER[1]) if hot else RIM, pieces, life, 0.55)
	SkinKit.painting = was
	return out


func splinters(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	var hot := _hot()
	var was := SkinKit.painting
	SkinKit.painting = null
	var o := {"size": size * 0.8, "out": out, "up": up, "life": 0.9, "heat": 0.4, "rough": 0.08, "metal": 0.1}
	o.merge(opts, true)
	o["heat"] = minf(o.heat, 0.6)
	TossFx.fling(root, splinter(), Color("8A5420") if hot else BOTTLE, Color(EMBER[1]) if hot else RIM, count, at, o)
	SkinKit.painting = was


## His cloud: thick and yellow-green, or the soot off his boiling bottles.
func dust(root: Node3D, puffs: Array, life: float, thick := 0.5, look := {}) -> void:
	var hot := _hot()
	var was := SkinKit.painting
	SkinKit.painting = null
	var c: Array = SOOT if hot else MIASMA
	PuffFx.burst(root, c[0], c[1], puffs, life, minf(thick * 1.12, 0.85), {"glow": 0.22}.merged(look, true))
	SkinKit.painting = was


## Threads of vapor, thin beside the cloud they turn in.
func wind(root: Node3D, r: float, at: Array, life: float, look := {}, width := 0.3, wait := 0.0) -> void:
	super(root, r, at, life, {"strength": 0.55, "wriggle": 0.06, "wriggle_size": 3.0}.merged(look, true), width * 0.6, wait)


func _ember() -> void:
	SkinKit.painting = SkinKit.of("zerus_plague_doctor").painter({"key": "zerus:CQ"})


# ----------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"dust_bank":
			dust(root, PuffFx.ring(6, 0.3 * sc, 0.6 * sc, 1.4, 0.6), 0.6, 0.35)
		"veil_ring":
			# Chalk off his glove, and the circle's first stroke round his feet.
			SkinKit.painting = null
			PuffFx.burst(root, Color(CHALK[0]), Color(CHALK[1]), PuffFx.ring(8, 0.4 * sc, 0.55 * sc, 1.6, 0.7), 0.6, 0.4)
			StrandFx.up(root, StrandFx.hoop(), CHALK, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.06, 0)), 0.0, 0.1], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.06, 0)), 0.06, 0.06]], 0.6,
				{"draw_time": 0.3, "taper": 0.0})
		"inversion":
			# He holds the jar up and pulls the cork.
			wind(root, 1.4 * sc, [0.5, 0.9, 1.3], 0.5, {"swell": Vector2(1.1, 0.12), "spin": -7.0}, 0.5 * sc, 0.05)
			dust(root, PuffFx.ring(10, 1.5 * sc, 0.6 * sc, -4.2, 0.9), 0.5, 0.45)
			SkinKit.painting = null
			var jar := _bottle(root, 0.55 * sc)
			jar.position = Vector3(0, 1.55, 0.25) * sc
			var cork := jar.get_node("Cork") as Node3D
			var tw := jar.create_tween()
			tw.tween_property(cork, "position", Vector3(0.7, 2.2, 0), 0.22).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(jar, "scale", Vector3.ONE * 0.62 * sc, 0.3)
			tw.tween_property(jar, "scale", Vector3.ONE * 0.02, 0.18)
			tw.tween_callback(jar.queue_free)
		"wick", "seep", "black_glass":
			_ember()
			if rec.ground == "black_glass":
				splinters(root, 8, Vector3(0, 0.9, 0) * sc, 0.26, 2.4, 3.4)
			dust(root, PuffFx.ring(8, 0.35 * sc, 0.7 * sc, 1.7, 1.0), 0.7, 0.5)
			_boil(root, 12, 0.35 * sc, Vector3(0, 0.9, 0) * sc)
		"phase":
			dust(root, PuffFx.ring(9, 0.9 * sc, 0.8 * sc, -1.6, 0.8), 0.7)
		_:
			dust(root, PuffFx.ring(5, 0.4 * sc, 0.6 * sc, 1.2, 0.5), 0.7)
			splinters(root, 4, Vector3(0, 0.6, 0) * sc, 0.18, 1.8, 2.6)


## Drops of what boils in his bottles, spat upward.
func _boil(root: Node3D, count: int, ring: float, at: Vector3) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.9, 1.05, 0.3), "size": 0.1, "amount": count, "life": 0.6, "ring": [ring * 0.4, ring],
		"dir": Vector3.UP, "spread": 35.0, "speed": 3.0, "gravity": Vector3(0, -6, 0), "pos": at, "once": true})


## Dust Bank: the flask turns over in the air and breaks where the cloud starts.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "dust_bank":
		return
	var from := Vector3(u.global_position.x, 0, u.global_position.z)
	var spot := from + (Vector3(ev.get("px", from.x), 0, ev.get("pz", from.z)) - from).limit_length(float(ev.get("rng", 8.0)))
	if not Game.viewer_sees_landing(u.team, spot):
		return
	SkinKit.painting = null
	var there := AbilityFx.spawn_root(spot, 1.8)
	if there == null:
		return
	var t := Throw.new()
	t.kit = self
	t.from = from + Vector3(0, 1.5, 0) - spot
	t.secs = clampf(float(ev.get("dl", 0.3)), 0.16, 0.45)
	there.add_child(t)


class Throw extends Node3D:
	var kit
	var from := Vector3.ZERO
	var secs := 0.3
	var _t := 0.0

	func _ready() -> void:
		var b: Node3D = kit._bottle(self, 0.6)
		b.position.y = -0.25
		position = from

	func _process(delta: float) -> void:
		_t += delta
		var k := minf(_t / secs, 1.0)
		position = from.lerp(Vector3(0, 0.15, 0), k) + Vector3(0, 4.0 * k * (1.0 - k) * 1.1, 0)
		rotation = Vector3(k * 9.0, 0.5, k * 2.0)
		if k >= 1.0:
			var root := get_parent() as Node3D
			kit.splinters(root, 14, Vector3(0, 0.2, 0), 0.26, 3.2, 3.6)
			kit.dust(root, PuffFx.ring(12, 0.5, 1.1, 3.4, 0.5), 0.8, 0.6)
			AbilityFx.flash(root, Vector3(0, 0.3, 0), Color(LAMP[2]), 1.2, 0.14)
			queue_free()


## Dust Bank rolls over the bottle it came from. Veil Ring smokes along its
## chalk, thin enough to see through.
func field(root: Node3D, a: AbilityData, life: float, fresh: bool) -> void:
	var r: float = a.radius
	SkinKit.painting = null
	if a.kind == "veil_ring":
		var curtain := []
		for i in 44:
			var ang := i * 2.39996
			var way := Vector3(cos(ang), 0, sin(ang))
			var near := maxf(way.z, 0.0)
			curtain.append([way * r + Vector3(0, 0.15 + 0.35 * RiseFx.odd(i) * (1.0 - near), 0), way.cross(Vector3.UP) * 0.35 + Vector3(0, 0.55, 0),
				0.95 - 0.35 * near, maxf(life - 1.5, 0.0) * maxf(i - 22, 0.0) / 22.0])
		PuffFx.burst(root, Color("5C6440"), Color("E6EAC4"), curtain, 1.7, 0.5, {"drag": 0.5, "grow": 1.5, "rise": 0.35, "glow": 0.15})
		StrandFx.up(root, StrandFx.hoop(), CHALK, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.05, 0)), 0.0, 0.16]], life, {"taper": 0.0, "draw_time": 0.35 if fresh else 0.02, "strength": 0.8})
		return
	var puffs := PuffFx.ring(10, r * 0.2, r * 0.5, 1.7, 0.2) if fresh else []
	for i in 38:
		var ang := i * 2.39996
		var way := Vector3(cos(ang), 0, sin(ang))
		puffs.append([way * r * 0.72 * sqrt((i % 17 + 0.5) / 17.0) + Vector3(0, 0.25, 0), way.cross(Vector3.UP) * 0.5 + Vector3(0, 0.1, 0),
			r * (0.5 - 0.14 * maxf(way.z, 0.0)), maxf(life - 1.7, 0.0) * maxf(i - 16, 0.0) / 22.0])
	dust(root, puffs, 1.9, 0.6, {"drag": 1.1, "grow": 1.4, "rise": 0.05, "glow": 0.3})
	# What is left of the flask, still giving it off.
	RiseFx.up(root, broken(), BOTTLE.darkened(0.2), RIM, [[Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3(0.42, 0.4, 0.42)), Vector3(0, 0, 0)), 0.0]], life, 0.8)
	RiseFx.up(root, splinter(), BOTTLE, RIM, RiseFx.ring(7, r * 0.34, Vector3(0.16, 0.2, 0.2), 1.2, 0.0, 0.9), life, 0.5)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.0, 1.25, 0.4, 0.8), "size": 0.12, "grow": 1.6, "amount": 14, "life": 1.3, "ring": [0.1, r * 0.7],
		"dir": Vector3.UP, "spread": 12.0, "speed": 0.7, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.15, 0)})


## Inversion: the cloud goes down the neck of a jar, and the cork goes in.
func drained(root: Node3D, r: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	var jar := _bottle(root, 0.9)
	jar.scale = Vector3.ONE * 0.05
	var cork := jar.get_node("Cork") as Node3D
	cork.position = Vector3(0, 2.1, 0)
	var tw := jar.create_tween()
	tw.tween_property(jar, "scale", Vector3.ONE * 0.95, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.2)
	tw.tween_property(cork, "position:y", 0.92, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_property(jar, "scale", Vector3(1.15, 0.8, 1.15), 0.06)
	tw.tween_property(jar, "scale", Vector3.ONE * 0.95, 0.1)
	tw.tween_interval(0.25)
	tw.tween_property(jar, "scale", Vector3.ONE * 0.02, 0.16)
	tw.tween_callback(jar.queue_free)
	StrandFx.up(root, StrandFx.helix(1.6, 0.12), LAMP, [[Transform3D(Basis.from_scale(Vector3(r * 0.6, 1.9, r * 0.6)), Vector3(0, 0.3, 0)), 0.0, 0.3], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(r * 0.6, 1.9, r * 0.6)), Vector3(0, 0.3, 0)), 0.04, 0.3]],
		0.42, {"spin": -12.0, "swell": Vector2(1.0, 0.1), "wisp": 0.5})
	SkinKit.painting = was


## His coat closes over the lamps, or flies open and the bottles boil.
func changed(_u, root: Node3D, sc: float, into: String) -> void:
	if into == "condensed":
		_boil(root, 26, 0.7 * sc, Vector3(0, 0.5, 0) * sc)
		FlameFx.light(root, EMBER, FlameFx.ring(6, 0.75 * sc, 0.5 * sc, 1.0 * sc, 0.12), 0.45)
	else:
		AbilityFx.particles(root, {"tex": "dot", "col": Color(1.0, 1.3, 0.4), "size": 0.12, "amount": 18, "life": 0.9, "ring": [0.3 * sc, 1.0 * sc],
			"dir": Vector3.UP, "spread": 20.0, "speed": 1.4, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.3, 0), "once": true})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.key.contains(":C"):
		_ember()
	super(root, rec, sc, u, src)


## Basic attack: a small vial, spinning and leaking.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var spin := HandShots.spinner(node, 13.0)
	var vial := _bottle(spin, 0.42)
	vial.transform = Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 0, -0.18))
	HandShots.streak(node, LAMP, 0.9, 0.34, Vector3(0, 0, 0.05))
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(MIASMA[1], 0.6), "sphere": 0.1, "amount": 18, "life": 0.55, "speed": 0.4, "spread": 180.0, "size": 0.3, "grow": 1.8, "add": false, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PuffFx.burst(f, MIASMA[0], MIASMA[1], HandShots.puffs(6, 0.25, 0.9, 1.5), 0.4, 0.5)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PuffFx.burst(root, MIASMA[0], MIASMA[1], HandShots.puffs(9, 0.42, 1.7, 0.7), 0.55, 0.6)
	TossFx.fling(root, splinter(), BOTTLE, RIM, 8, Vector3.ZERO, {"size": 0.15, "out": 2.6, "up": 2.6, "life": 0.55, "heat": 0.5, "metal": 0.1, "rough": 0.1})
	HandShots.burst(root, LAMP, 4, 0.4, 0.12, 0.22, -0.6)
