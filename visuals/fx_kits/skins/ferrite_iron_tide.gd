extends "res://visuals/fx_kits/ferrite.gd"
## Iron Tide (Ferrite): black filings that roll like the sea and stand up in
## spikes wherever he looks. A trident comes down with them in the last form.

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const BLACK := Color("14171D")
const SILVER := Color("C8D6E0")
## The harbor lantern's light, the only warm thing about him.
const LAMP := ["9A5E1C", "FFC878", "FFF6E0"]
const SEA := ["4A5C68", "BCD0DA", "FFFFFF"]
const SOOT := [Color("22262C"), Color("7C8890")]
const RUST := Color("8A4E2C")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/ferrite_iron_tide.gdshader")


## Fine black sand blown off the crest of a wave.
static func _sand(root: Node3D, count: int, r: float, size: float, out := 1.8, life := 0.7, delay := 0.0) -> void:
	PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(count, r, size, out, 0.5, delay), life, 0.45, {"dense": 0.4})


## Loose filings and flakes of rust thrown up.
static func _grit(root: Node3D, count: int, at: Vector3, out := 2.6, up := 3.4, size := 0.22) -> void:
	TossFx.fling(root, OrbitFx.spike(), BLACK, SILVER, count, at, {"out": out, "up": up, "size": size, "life": 0.7, "heat": 0.1, "metal": 0.6, "ring": 0.25})
	TossFx.fling(root, TossFx.shard(), RUST, Color("D08A50"), maxi(count / 3, 2), at, {"out": out * 0.8, "up": up, "size": size * 0.8, "life": 0.7, "heat": 0.05, "metal": 0.1})


## Liquid iron lying on the deck, `r` wide.
static func _iron(root: Node3D, r: float, tall: float, life: float) -> void:
	MoltenFx.pour(root, null, life, {"r_from": r * 0.2, "r_to": r, "roll": life * 0.45, "tall": tall, "wide": 0.7, "crust": Color("0E1014"), "body": Color("2E353E"), "hot": Color("AEBECA"), "crusty": 0.05, "glow": 0.25})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	match rec.ground:
		"lodestone":
			Harbor.tide(root, 0.45 * sc, 1.0 * sc, 0.75 * sc, 0.08, 0.45, 0.5)
			_grit(root, 6 + 3 * f, Vector3(0, 0.5, 0))
			_sand(root, 7, 0.6 * sc, 0.75 * sc)
		"polarity":
			Harbor.tide(root, 1.5 * sc, 0.75 * sc, 0.9 * sc, 0.16, 0.45, -0.35)
			StrandFx.up(root, StrandFx.hoop(), SEA, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.4 * sc), Vector3(0, 0.9 * sc, 0)), 0.0, 0.26]], 0.4, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
		"rail":
			_sand(root, 9, 0.5 * sc, 0.9 * sc, 2.4)
			Harbor.tide(root, 0.5 * sc, 1.0 * sc, 0.8 * sc, 0.08, 0.35, 0.7)
		"iron_slam":
			# The tide draws in under him before it breaks.
			Harbor.tide(root, 2.2 * sc, 0.8 * sc, 1.1 * sc, 0.3, 0.35, -0.6)
			_grit(root, 8 + 4 * f, Vector3(0, 0.6, 0), 2.8, 4.4)
			if f == 3:
				_iron(root, 1.6 * sc, 0.35 * sc, 0.8)
		_:
			Harbor.tide(root, 0.7 * sc, 0.95 * sc, 0.6 * sc, 0.06, 0.55, 0.3)


## Polarity Shield: the tide stands up round him in a collar of spikes that
## point at whoever comes near, as long as he slows them.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "polarity":
		return
	var f := Harbor.form(rec)
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "PolarityShield", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		SkinKit.painting = null
		TossFx.fling(at, OrbitFx.spike(), BLACK, SILVER, 18, Vector3(0, 0.9 * sc, 0), {"out": 3.2, "up": 2.6, "ring": 0.7 * sc, "size": 0.4 * sc, "life": 0.6, "heat": 0.15, "metal": 0.6})
	for row in 1 + mini(f, 2):
		var n: int = [15, 12, 9][row]
		var y: float = [0.42, 0.95, 1.45][row] * sc
		var r: float = [0.70, 0.72, 0.56][row] * sc
		PropFx.play(coat, Harbor.spike(), n, 600.0, 2.5, func(i: int, t: float) -> Transform3D:
			var a: float = TAU * i / n + t * [0.5, -0.4, 0.6][row]
			# A swell that keeps running round the coat.
			var swell := 0.5 + 0.5 * sin(a * 3.0 - t * 5.0 + row)
			var out := Vector3(sin(a), 0, cos(a))
			var lean := Basis(Vector3.UP.cross(out).normalized(), 1.45 - 0.35 * row)
			var open := clampf((t - 0.05 * row) / 0.18, 0.01, 1.0)
			return Transform3D(lean * Basis.from_scale(Vector3(0.34, 0.45 + 0.42 * swell, 0.34) * sc * open), out * r * (1.0 + 0.6 * (1.0 - open)) + Vector3(0, y, 0)), {"rough": 0.32, "metal": 0.55})
	StrandFx.up(coat, StrandFx.hoop(), LAMP if f == 3 else SEA, [[Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 0.9 * sc, 0)), 0.1, 0.14]], 600.0, {"taper": 0.0, "beads": 3.0, "bead_speed": 1.4, "spin": 1.0})


## Slam: the filings on the deck ripple toward him, all the way in from the rim.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	Harbor.tide(tel, r * 0.92, r * 0.25, 0.42, maxf(area.delay - 0.25, 0.1), 0.3, -0.5)


## And it breaks: waves of spikes run out from him to the edge, one behind the
## other. In the last form his trident stands in the middle of it.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var f := Harbor.form(rec)
	Harbor.tide(root, 1.2, r * 0.90, 1.5, 0.30, 0.42, 0.55)
	if f > 1:
		Harbor.tide(root, 1.0, r * 0.80, 0.95, 0.30, 0.40, 0.55, 0.26)
	_sand(root, 16, 1.4, 2.0, r * 1.4, 0.9)
	_grit(root, 14 + 6 * f, Vector3(0, 0.5, 0), 5.0, 6.0, 0.36)
	StrandFx.up(root, StrandFx.hoop(), SEA, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.94), Vector3(0, 0.25, 0)), 0.0, 0.5]], 0.5, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "wisp": 0.3})
	if f == 3:
		_iron(root, r * 0.55, 0.7, 1.0)
		PropFx.play(root, Harbor.trident(), 1, 1.1, 5.0, func(_i: int, t: float) -> Transform3D:
			var down := clampf(t / 0.08, 0.0, 1.0)
			return Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.BACK, 0.06 * sin(t * 40.0) * exp(-t * 7.0)) * Basis.from_scale(Vector3.ONE * 1.5 * clampf((1.1 - t) / 0.2, 0.01, 1.0)), Vector3(-0.9, 2.75 + 2.5 * (1.0 - down), -0.9)), {"rough": 0.3, "metal": 0.5})


## Ore Throw: a ball of filings that bristles as it flies, with an iron tail.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	OrbitFx.hang(node, OrbitFx.rock(0), BLACK, SILVER, [[0.0, 0.0, 0.0, Vector3(0.95, 0.9, 1.05) * w, 0.0]], 60.0, {"enter": 0.04, "from_y": 0.0, "tumble": 9.0, "bob": 0.0, "glow": 0.12, "metal": 0.6, "rough": 0.3, "near": 1.0})
	var n := 12 + 5 * f
	PropFx.play(node, Harbor.spike(), n, 60.0, w * 4.0, func(i: int, t: float) -> Transform3D:
		var k := (i + 0.5) / n
		var way := Vector3(sqrt(maxf(1.0 - pow(1.0 - 2.0 * k, 2.0), 0.0)) * cos(i * 2.39996), 1.0 - 2.0 * k, sqrt(maxf(1.0 - pow(1.0 - 2.0 * k, 2.0), 0.0)) * sin(i * 2.39996)).normalized()
		way = (Basis(Vector3.RIGHT, t * 9.0) * way + Vector3(0, 0, -0.35)).normalized()
		var side := way.cross(Vector3.RIGHT) if absf(way.x) < 0.9 else way.cross(Vector3.UP)
		side = side.normalized()
		return Transform3D(Basis(side, way, side.cross(way)) * Basis.from_scale(Vector3(0.55, 0.85 + 0.3 * sin(t * 24.0 + i), 0.55) * w), way * 0.32 * w), {"rough": 0.32, "metal": 0.55})
	RayFx.light(node, SEA, [[Vector3(0, 0, -0.2 * w), Vector3(0, 0, -2.2 * w), 0.9 * w, 0.0]], 60.0, {"tip": 0.9, "taper": 0.6, "flow": 8.0})
	WakeFx.after(node, 0.9, func(root: Node3D, _way: Vector3, i: int) -> void:
		Harbor.bristle(root, [[Vector3(0.12 * (1 if i % 2 == 0 else -1), 0, 0), 0.42 + 0.08 * f, 0.0, 0.4, 0.3]], 0.45)
		_sand(root, 2, 0.2, 0.5, 0.6, 0.5))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var feet := Node3D.new()
	feet.position = Vector3(0, -1.0 * sc, 0)
	root.add_child(feet)
	match rec.ground:
		"lodestone":
			_grit(root, 14, Vector3.ZERO, 3.2, 3.2, 0.34)
			Harbor.tide(feet, 0.3 * sc, 0.95 * sc, 0.9 * sc, 0.08, 0.45, 0.5)
			_sand(root, 7, 0.3, 0.8, 1.8)
		"iron_slam":
			# Only the magnetized are held: the tide closes over their feet.
			var spots := []
			for i in 13:
				var a := TAU * i / 13.0
				spots.append([Vector3(sin(a), 0, cos(a)) * 0.82 * sc, (1.25 if cos(a) < 0.3 else 0.8) * sc, 0.0, 1.05, -0.45])
			Harbor.bristle(feet, spots, 1.1)
			StrandFx.up(feet, StrandFx.hoop(), SEA, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.6 * sc, 0)), 0.0, 0.26]], 0.35, {"swell": Vector2(1.0, 0.35), "taper": 0.0})
		"rail":
			_grit(root, 9, Vector3(0, -0.6, 0) * sc)
			Harbor.tide(feet, 0.4 * sc, 0.9 * sc, 0.8 * sc, 0.06, 0.4, 0.6)


## Filings climb the legs of whoever he magnetizes, and quills fly at whoever
## strikes his shield.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var sc := AbilityFx._scale(target)
	match str(ev.get("pe", "")):
		"magnetized":
			Harbor.tide(root, 1.3 * sc, 0.5 * sc, 0.55 * sc, 0.16, 0.4, -0.7)
			return true
		"repel":
			StrandFx.cord(u, target, 0.3, SEA, [], 0.3)
			var way: Vector3 = target.global_position - u.global_position
			way.y = 0.0
			var from := -way.normalized() * minf(way.length(), 1.6) + Vector3(0, 0.9, 0)
			TossFx.fling(root, OrbitFx.spike(), BLACK, SILVER, 9, from, {"aim": way.normalized(), "out": 7.0, "up": 1.2, "size": 0.42, "life": 0.4, "heat": 0.15, "metal": 0.6})
			return true
	return false


## Rail Slide: he rides the wave. Spikes rise beside him and lie down behind.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground != "rail":
		return false
	var f := Harbor.form(rec)
	WakeFx.behind(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var spots := []
		for s: float in [-1.0, 1.0]:
			for k in 1 + mini(f, 2):
				spots.append([side * s * (0.45 + 0.30 * k) - way * 0.22 * k, (1.0 - 0.22 * k) * (0.85 + 0.3 * RiseFx.odd(n * 3 + k)), 0.05 * k, 0.55, 0.6])
		Harbor.bristle(root, spots, 0.75)
		_sand(root, 3, 0.4, 0.8, 1.2, 0.6)
		if f == 3 and n % 2 == 0:
			_iron(root, 0.7, 0.25, 0.7))
	return true


## Basic attack: the magnet's blow, with filings that jump to it.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.9)
	SlashFx.cut(pivot, SEA, 1.4, [[SlashFx.at(0.0, reach, 0.0, 0.7), 0.0, 1.0]], 0.24, {"swell": Vector2(0.85, 1.0), "body": 0.6})
	var n := 5 + 3 * f
	PropFx.play(pivot, Harbor.spike(), n, 0.30, reach + 1.5, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n
		var out := Vector3(cos(a), sin(a), 0)
		var way := (out + Vector3(0, 0, 0.5)).normalized()
		var side := way.cross(Vector3.BACK).normalized()
		return Transform3D(Basis(side, way, side.cross(way)) * Basis.from_scale(Vector3(0.22, 0.48 + 0.08 * f, 0.22) * PropFx.pop(t, 0.30, 0.06, 0.12)), Vector3(0, 0, reach) + out * 0.10), {"rough": 0.32, "metal": 0.55})
	return true


# ------------------------------------------------------- leaving and dying

## The tide has drained: rings of filings lie down where he stood.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Harbor.tide(root, 1.5 * sc, 0.2 * sc, 0.65 * sc, 0.7, 0.4, -0.5)
	_sand(root, 9, 0.8 * sc, 0.8 * sc, -0.6, 1.1)
	if Harbor.form(rec) == 3:
		_iron(root, 1.0 * sc, 0.2 * sc, 1.2)
	return true


## He melts flat. The filings shiver up round him once, then lie still.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Harbor.tide(root, 0.4 * sc, 1.4 * sc, 0.7 * sc, 0.5, 0.5, 0.4, 0.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_iron(root, 1.5 * sc, 0.18 * sc, 1.4)
		Harbor.tide(root, 1.3 * sc, 0.5 * sc, 0.4 * sc, 0.5, 0.35, -0.4, 0.1)
		_sand(root, 9, 0.6 * sc, 0.9 * sc, 1.0, 1.0)
		# What he carried stands up alone out of the pool: the harbor bronze, or the black iron.
		var bare := Harbor.trident() if Harbor.form(rec) < 3 else Harbor.trident("39414E", "A8B8C4")
		PropFx.play(root, bare, 1, 1.5, 3.0, func(_i: int, t: float) -> Transform3D:
			var up := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.25, 1.5, t))
			return Transform3D(Basis(Vector3.BACK, 0.10 * sin(t * 14.0) * exp(-t * 4.0)) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, -1.65 * sc * (1.0 - up), 0)), {"rough": 0.35, "metal": 0.4}))
	return true
