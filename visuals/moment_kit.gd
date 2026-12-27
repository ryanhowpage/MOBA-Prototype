class_name MomentKit
extends RefCounted
## What each Voyager's recall, departure and death are made of. The 34 forms in
## visuals/voyager_moments.gd say what happens (a cage closes, a body burns
## out); this says what it happens with: a matter (fire, ice, steel, stone,
## lightning, air, void, light, glass, leaves or water) and a thing (rivets,
## cogs, petals, stars...). Presentation only, and built from the shared effect
## tools, so a form costs a handful of draws.

## [matter, thing] per Voyager (its data file name).
const STUFF := {
	"accretor": ["rock", "rock"], "albedo": ["glass", "tile"], "ansible": ["volt", "link"],
	"astronaut": ["light", "star"], "ballast": ["metal", "weight"], "beepis": ["volt", "casing"],
	"bivouac": ["air", "tile"], "bloom": ["life", "petal"], "breach": ["fire", "casing"],
	"broadside": ["fire", "plate"],
	"bulkhead": ["metal", "plate"], "cadence": ["volt", "arrow"], "capcom": ["light", "arrow"],
	"chorus": ["void", "note"], "cinder": ["fire", "rock"], "coil": ["volt", "link"],
	"comet": ["ice", "crystal"], "compactor": ["metal", "tile"], "cordon": ["glass", "tile"], "corona": ["fire", "star"],
	"corvid": ["metal", "bird"], "coupler": ["metal", "link"], "crucible": ["fire", "crate"],
	"drogue": ["fire", "scrap"], "drone_druid": ["life", "leaf"], "drydock": ["metal", "rivet"],
	"epoch": ["light", "cog"], "equinox": ["void", "star"], "ferrite": ["metal", "spike"],
	"flashpoint": ["fire", "shard"], "geyser": ["water", "drop"], "glass": ["glass", "shard"],
	"goobler": ["rock", "crate"], "gyre": ["air", "scrap"], "hawser": ["metal", "hook"],
	"hoo_ahn": ["metal", "lamp"],
	"hush": ["void", "tile"], "infall": ["void", "rock"], "ion": ["volt", "bolt"], "keel": ["water", "link"],
	"kessler": ["metal", "scrap"], "kite": ["air", "bird"], "klaxon": ["air", "lamp"],
	"lagrange": ["void", "drop"], "lodestar": ["light", "star"], "lumen": ["light", "drop"],
	"matriarch": ["glass", "star"],
	"magnetar": ["volt", "spike"], "meridian": ["light", "nut"], "mirage": ["air", "petal"],
	"maser": ["light", "note"],
	"monolith": ["void", "slab"], "null": ["void", "shard"], "oort": ["ice", "rock"],
	"orrery": ["light", "drop"], "parsec": ["air", "star"], "payload": ["fire", "casing"],
	"perihelion": ["fire", "star"], "photon": ["light", "shard"], "quasar": ["light", "bolt"],
	"redshift": ["volt", "arrow"], "regolith": ["rock", "rock"], "rime": ["ice", "crystal"],
	"retrograde": ["void", "cog"],
	"rivet": ["metal", "rivet"], "roche": ["rock", "slab"], "rover": ["rock", "cog"],
	"sable": ["void", "shard"], "salvor": ["metal", "scrap"], "sharkbite": ["water", "spike"],
	"shear": ["fire", "plate"], "solstice": ["light", "star"], "spall": ["rock", "slab"],
	"stowaway": ["metal", "crate"], "strafe": ["fire", "casing"], "summit": ["ice", "rock"],
	"tardigrade": ["water", "rock"],"stoker": ["fire", "rock"],
	"tachyon": ["volt", "arrow"], "torque": ["metal", "nut"], "torpor": ["ice", "petal"], "truss": ["metal", "girder"],
	"umbra": ["void", "star"], "vela": ["light", "petal"], "vesper": ["light", "casing"],
	"vigil": ["glass", "crystal"], "wane": ["void", "drop"], "zerus": ["void", "shard"],
	"sapper": ["fire", "bolt"], "gemini": ["light", "link"], "airlock": ["air", "plate"],
	"wiretap": ["volt", "tile"],
	"launchpad": ["fire", "girder"], "flyby": ["void", "arrow"],
	"wingman": ["air", "casing"],
	"knell": ["light", "lamp"],
}
## A fallback per matter-less Voyager (a brand-new one).
const PLAIN := ["light", "shard"]
## How long a thing that is held on purpose lives: until its holder lets go.
const HELD := 600.0

static var _meshes := {}
static var _paints := {}


## Everything one Voyager's moments are painted with.
class Paint extends RefCounted:
	var matter := "light"
	var thing := "shard"
	## Colors of light: [the outer glow, the body, the heart].
	var glow: Array
	## The same in its second color.
	var glow2: Array
	## A solid piece: its body and what it glows with.
	var low: Color
	var high: Color
	## Clouds: their underside and lit top.
	var dust: Color
	var haze: Color
	## How much a solid piece lights itself, and how metallic it is.
	var shine := 0.5
	var metal := 0.1


## The paint of recipe `rec` ("passive:<id>").
static func paint(rec: Dictionary) -> Paint:
	var id := str(rec.get("key", "")).get_slice(":", 1)
	var look: String = rec.get("skin", id)
	if _paints.has(look) and id != "":
		return _paints[look]
	var row: Array = STUFF.get(id, PLAIN)
	var kit := SkinKit.of(rec.get("skin", ""))
	if kit != null and kit.stuff.size() == 2:
		row = kit.stuff
	var p := of(row[0], row[1], rec.color, rec.accent)
	_paints[look] = p
	return p


## A paint of any `matter` and `thing` in `col` and `accent`.
static func of(matter: String, thing: String, col: Color, accent: Color) -> Paint:
	var p := Paint.new()
	p.matter = matter
	p.thing = thing
	p.glow = StrandFx.tint(col)
	p.glow2 = StrandFx.tint(accent if accent.s > 0.12 else col.lerp(accent, 0.45))
	p.high = col.lerp(accent, 0.35)
	p.shine = 0.5
	match matter:
		"metal":
			p.low = Color(0.40, 0.43, 0.50).lerp(col, 0.28)
			p.metal = 0.45
		"rock":
			p.low = Color(0.40, 0.36, 0.33).lerp(col, 0.25)
			p.shine = 0.25
		"ice", "glass", "water":
			p.low = col.darkened(0.12)
			p.shine = 0.7
		"life":
			p.low = col.darkened(0.3)
			p.shine = 0.4
		"void":
			p.low = Color(0.10, 0.08, 0.16).lerp(col, 0.25)
			p.shine = 1.0
		_:
			p.low = col.darkened(0.08)
			p.shine = 0.9
	match matter:
		"rock", "metal":
			p.dust = Color(0.30, 0.27, 0.25).lerp(col, 0.12)
			p.haze = Color(0.74, 0.70, 0.66).lerp(col, 0.18)
		"fire":
			p.dust = Color(0.10, 0.08, 0.08)
			p.haze = Color(0.42, 0.35, 0.32).lerp(col, 0.2)
		"void":
			p.dust = Color(0.05, 0.04, 0.09)
			p.haze = col.darkened(0.35)
		_:
			p.dust = col.darkened(0.45).lerp(Color(0.4, 0.42, 0.5), 0.35)
			p.haze = col.lerp(Color.WHITE, 0.55)
	return p


# ------------------------------------------------------------------ matter

## The matter bursting up out of the deck once, in a ring `r` wide and about
## `tall` high, for `life` seconds. `count` is how many pieces.
static func burst(root: Node3D, p: Paint, r: float, tall: float, life := 0.8, count := 9, delay := 0.0) -> void:
	match p.matter:
		"fire":
			FlameFx.light(root, p.glow, FlameFx.ring(count, r, tall * 0.42, tall, delay), life)
		"ice":
			RiseFx.up(root, RiseFx.crystal(), p.low, p.glow[2], RiseFx.ring(count, r, Vector3(0.26, 0.75, 0.26) * tall, 0.45, delay, 0.6), life, 0.7)
			puff(root, p, r, 0.7, 1.6, life, delay)
		"metal":
			sparks(root, p, Vector3(0, 0.15, 0), 16, r * 2.2, tall * 3.4, life, delay, r * 0.6)
			puff(root, p, r * 0.8, 0.6, 1.4, life, delay)
		"rock":
			RiseFx.up(root, RiseFx.slab(), p.low.darkened(0.2), p.low.lightened(0.2), RiseFx.ring(count, r, Vector3(0.45, 0.5, 0.5) * minf(tall, 1.25), 0.55, delay, 0.7), life, 0.1)
			puff(root, p, r, 0.8, 1.8, life, delay)
		"volt":
			ArcFx.strike(root, p.glow, ArcFx.cage(maxi(count - 3, 4), r, tall * 1.25, 0.5, 0.45, delay) + ArcFx.crawl(3, r * 1.4, 0.4, 0.3, delay), life * 0.75, 0.25)
			pool(root, p, r * 1.4, life, 0.45)
		"air":
			puff(root, p, r, 0.85, 1.7, life, delay, 0.75)
			winds(root, p, r, tall, life, delay)
		"void":
			puff(root, p, r, 0.8, 0.9, life * 1.1, delay, 0.75)
			FlameFx.light(root, [p.glow[0].darkened(0.45), p.glow[0], p.glow[1]], FlameFx.ring(count, r, tall * 0.34, tall, delay), life)
		"glass":
			PaneFx.up(root, PaneFx.shard(), p.glow, _stood(count, r, tall * 1.1, delay), life, {"glass": 0.3, "gather": 0.4})
			pool(root, p, r * 1.3, life, 0.35)
		"life":
			GrowFx.up(root, GrowFx.leaf(), p.low, p.high, GrowFx.ring(count + 3, r * 0.8, Vector3(0.5, 0.95, 0.5) * tall, 0.75, delay, 0.5), life, {"soft": true, "glow": 0.5})
			pool(root, p, r * 1.2, life, 0.35)
		"water":
			JetFx.burst(root, [p.glow[0], p.glow[1], Color.WHITE], JetFx.ring(count, r, tall * 0.5, tall * 1.15, delay), life)
			puff(root, p, r, 0.6, 1.4, life, delay, 0.45)
		_:
			RayFx.light(root, p.glow, _rays(count, r, tall, delay), life, {"flow": 5.0, "tip": 0.7, "taper": 0.4})
			pool(root, p, r * 1.4, life, 0.45)


## The matter standing at someone's feet for as long as it is held (a recall):
## `set_power` grows it. Low, so whoever is inside stays in view.
static func hold(root: Node3D, p: Paint, r: float, tall: float) -> Held:
	var h := Held.new()
	h.name = "Held"
	root.add_child(h)
	match p.matter:
		"fire":
			h.keep(FlameFx.light(h, p.glow, FlameFx.ring(9, r, tall * 0.55, tall), HELD), "power", 1.0)
		"void":
			h.keep(FlameFx.light(h, [p.glow[0].darkened(0.5), p.glow[0], p.glow[1]], FlameFx.ring(10, r, tall * 0.42, tall * 1.1), HELD), "power", 1.0)
			h.keep(_veil(h, p, r * 0.95, tall * 0.8, 0.35, 1.2), "thick", 0.55)
		"volt":
			h.keep(ArcFx.strike(h, p.glow, ArcFx.cage(6, r, tall * 1.2, 0.42, 0.7), HELD, 0.45), "power", 1.0)
		"air", "water":
			h.keep(_veil(h, p, r * 0.95, tall * 1.15, 0.5, 2.4), "thick", 0.8)
		"ice":
			h.stand(RiseFx.up(h, RiseFx.crystal(), p.low, p.glow[2], RiseFx.ring(11, r, Vector3(0.24, 0.72, 0.24) * tall, 0.3, 0.0, 0.7), HELD, 0.6))
			h.keep(_veil(h, p, r * 1.02, tall * 0.7, 0.3, 0.9), "thick", 0.45)
		"glass":
			h.stand(PaneFx.up(h, PaneFx.shard(), p.glow, _stood(9, r, tall, 0.0), HELD, {"glass": 0.28}))
		"rock":
			h.stand(RiseFx.up(h, RiseFx.slab(), p.low.darkened(0.2), p.low.lightened(0.22), RiseFx.ring(9, r, Vector3(0.5, 0.5, 0.7) * tall, 0.45, 0.0, 0.8), HELD, 0.12))
			h.keep(_veil(h, p, r * 1.05, tall * 0.6, 0.35, 0.8), "thick", 0.5)
		"life":
			h.stand(GrowFx.up(h, GrowFx.leaf(), p.low, p.high, GrowFx.ring(12, r * 0.85, Vector3(0.55, 1.0, 0.55) * tall, 0.7, 0.0, 0.5), HELD, {"soft": true, "glow": 0.5}))
		"metal":
			h.stand(RiseFx.up(h, RiseFx.plate(), p.low.darkened(0.15), p.high, RiseFx.ring(8, r, Vector3(0.62, 0.62, 0.6) * tall, 0.22, 0.0, 0.1), HELD, 0.8, 0.86))
		_:
			h.keep(RayFx.light(h, p.glow, _rays(9, r, tall * 1.3, 0.0), HELD, {"flow": 3.0, "tip": 0.8, "taper": 0.3}), "power", 0.85)
	return h


## What stands around a channel for as long as it runs.
class Held extends Node3D:
	var _kept := []
	var _stood: Array[Node3D] = []

	## `n` shows by its `key`: `full` at full power.
	func keep(n: Node3D, key: String, full: float) -> void:
		_kept.append([n, key, full])

	## `n` is solid: it grows out of the deck.
	func stand(n: Node3D) -> void:
		_stood.append(n)

	## 0 is gone, 1 is all of it.
	func set_power(k: float) -> void:
		visible = k > 0.01
		for row: Array in _kept:
			if row[1] == "power" and "power" in row[0]:
				row[0].power = maxf(k * row[2], 0.001)
			else:
				row[0].mat.set_shader_parameter(row[1], k * row[2])
		for n in _stood:
			n.scale = Vector3(minf(0.7 + k, 1.0), maxf(k, 0.01), minf(0.7 + k, 1.0))


static func _veil(root: Node3D, p: Paint, r: float, tall: float, cover: float, spin: float) -> VeilFx.Veil:
	return VeilFx.raise(root, [p.dust, p.haze, p.glow[2]], r, tall, HELD, {"cover": cover, "spin": spin, "thick": 0.0})


## Splinters standing on the deck in a ring, facing out.
static func _stood(count: int, r: float, tall: float, delay: float) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i + 2)) / count
		var big := tall * (0.7 + 0.6 * RiseFx.odd(i * 3 + 1)) * (1.0 - 0.35 * maxf(cos(a), 0.0))
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3(big * 1.1, big, 1.0)),
			Vector3(sin(a) * r, big * 0.42, cos(a) * r)), delay + 0.08 * RiseFx.odd(i * 7)])
	return out


static func _rays(count: int, r: float, tall: float, delay: float) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i + 5)) / count
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * r, Vector3.UP * tall * (0.6 + 0.8 * RiseFx.odd(i * 3)) * (1.0 - 0.35 * maxf(way.z, 0.0)) + way * 0.12, 0.34 + 0.16 * RiseFx.odd(i * 5), delay + 0.08 * RiseFx.odd(i * 7)])
	return out


# ------------------------------------------------------------------ pieces

## Runs `f` after `secs` on `root`'s clock (nothing if `root` is gone).
static func later(root: Node3D, secs: float, f: Callable) -> void:
	var tw := root.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(SkinKit.draw_with.bind(SkinKit.painting, f, []))


## A cloud of the matter's dust rolling out from a ring `r` wide.
static func puff(root: Node3D, p: Paint, r: float, size: float, out := 1.6, life := 0.8, delay := 0.0, thick := 0.6) -> void:
	PuffFx.burst(root, p.dust, p.haze, PuffFx.ring(12, r, size * 1.15, out, 0.5, delay), life, thick, {"glow": 0.0 if p.matter in ["rock", "metal", "fire", "void"] else 0.15})


## Hot bits of light thrown up from `at`.
static func sparks(root: Node3D, p: Paint, at: Vector3, count: int, out: float, up: float, life := 0.7, delay := 0.0, r := 0.15) -> void:
	SprayFx.burst(root, spark(), count, at, r, out, up, 0.10, life, {"cold": p.glow[0], "hot": p.glow[2].lerp(p.glow[1], 0.5), "glow": 2.6, "cool": life, "gravity": 9.0, "tumble": 3.0}, Vector3.ZERO, delay)


## Two or three threads of wind winding up around a body.
static func winds(root: Node3D, p: Paint, r: float, tall: float, life: float, delay := 0.0, look := {}) -> void:
	var rows := []
	for i in 3:
		rows.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), delay + 0.05 * i, 0.2])
	var l := {"spin": 7.0, "wisp": 0.6, "wriggle": 0.05, "climb": 0.5}
	l.merge(look, true)
	StrandFx.up(root, StrandFx.helix(0.7, 0.75), p.glow, rows, life, l)


## Hoops of light around a body: `rows` are [height, radius, width, delay].
static func hoops(root: Node3D, colors: Array, rows: Array, life: float, look := {}) -> StrandFx.Strands:
	var out := []
	for h: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(h[1], 1.0, h[1])), Vector3(0, h[0], 0)), h[3], h[2]])
	var l := {"taper": 0.0}
	l.merge(look, true)
	return StrandFx.up(root, StrandFx.hoop(), colors, out, life, l)


## Light lying on the deck that swells and dies.
static func pool(root: Node3D, p: Paint, r: float, life: float, power := 0.4) -> void:
	PaneFx.pool(root, p.glow[1], r, life, power)


## A soft ball of light at `at` that swells to `r` and is gone: the one flash a
## moment gets.
static func flash(root: Node3D, p: Paint, at: Vector3, r: float, life := 0.28) -> void:
	OrbFx.hang(root, OrbFx.SUN, p.glow, [[at, r]], life, {"swell": Vector2(0.45, 1.0), "dawn": 0.03, "dusk": life * 0.75, "boil": 2.0})


## `count` of the Voyager's things thrown from `at` (TossFx options).
static func fling(root: Node3D, p: Paint, count: int, at: Vector3, opts := {}) -> void:
	var o := {"size": 0.3, "heat": p.shine * 0.8, "metal": p.metal}
	o.merge(opts, true)
	o.size *= size_of(p.thing)
	TossFx.fling(root, mesh(p.thing), p.low, p.high, count, at, o)


## `count` torn pieces of the Voyager's own hull thrown from `at`.
static func wreck(root: Node3D, hull: Color, count: int, at: Vector3, opts := {}) -> void:
	var o := {"size": 0.34, "heat": 0.15, "metal": 0.3, "out": 3.2, "up": 4.0, "life": 1.0}
	o.merge(opts, true)
	TossFx.fling(root, OrbitFx.scrap(), hull.darkened(0.2), hull.lightened(0.3), count, at, o)


## `count` of its things held in the air in a ring (OrbitFx settings in `look`).
static func circle(root: Node3D, p: Paint, count: int, r: float, y: float, size: float, life: float, look := {}, delay := 0.0, spread := 0.25) -> RiseFx.Pieces:
	var l := {"glow": p.shine, "metal": p.metal, "tumble": 1.5, "spin": 2.0}
	l.merge(look, true)
	return OrbitFx.hang(root, mesh(p.thing), p.low, p.high, OrbitFx.ring(count, r, y, Vector3.ONE * size * size_of(p.thing), delay, 0.4, spread), life, l)


## A set of its things that the caller moves itself: set each one's place with
## multimesh.set_instance_transform (put()).
static func props(root: Node3D, p: Paint, count: int) -> RiseFx.Pieces:
	var rows := []
	for i in count:
		rows.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO), 0.0])
	var out := RiseFx.up(root, mesh(p.thing), p.low, p.high, rows, HELD, p.shine)
	out.custom_aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 7, 5))
	return out


## Puts prop `i` at `at`, `size` big, turned by `turn`.
static func put(set_: RiseFx.Pieces, p: Paint, i: int, at: Vector3, size: float, turn: Vector3) -> void:
	set_.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * maxf(size * size_of(p.thing), 0.001)), at))


# ------------------------------------------------------------------ things

## How big a thing is drawn next to the others.
static func size_of(thing: String) -> float:
	match thing:
		"cog", "nut", "crate", "weight", "lamp":
			return 0.62
		"drop", "tile":
			return 0.8
		"petal", "leaf", "girder", "bolt", "spike":
			return 1.25
		"bird":
			return 1.5
	return 1.0


## The mesh of a thing: about 1 m across, solid and lit like the models.
static func mesh(thing: String) -> Mesh:
	match thing:
		"rock":
			return OrbitFx.rock(0)
		"scrap":
			return OrbitFx.scrap()
		"girder":
			return OrbitFx.girder()
		"spike":
			return OrbitFx.spike()
		"crystal":
			return RiseFx.crystal()
		"plate":
			return RiseFx.plate()
		"slab":
			return RiseFx.slab()
		"casing":
			return TossFx.casing()
		"cog":
			return GearFx.cog()
		"nut":
			return GearFx.nut()
		"rivet":
			return GearFx.rivet()
		"crate":
			return GearFx.crate()
		"weight":
			return GearFx.weight()
		"hook":
			return GearFx.hook()
		"lamp":
			return GearFx.lamp()
		"petal":
			return _plain("petal", GrowFx.petal())
		"leaf":
			return _plain("leaf", GrowFx.leaf())
		"star":
			return _made("star", _star)
		"tile":
			return _made("tile", _tile)
		"arrow":
			return _made("arrow", _slab_of.bind([Vector2(-0.5, -0.35), Vector2(0, 0.15), Vector2(0.5, -0.35), Vector2(0.5, 0.0), Vector2(0, 0.5), Vector2(-0.5, 0.0)], 0.12, [[0, 1, 4, 5], [1, 2, 3, 4]]))
		"bolt":
			return _made("bolt", _slab_of.bind([Vector2(-0.08, -0.55), Vector2(-0.02, -0.06), Vector2(-0.28, -0.06), Vector2(0.10, 0.55), Vector2(0.04, 0.10), Vector2(0.28, 0.10)], 0.1, [[0, 1, 4, 5], [1, 2, 3, 4]]))
		"note":
			return _made("note", _note)
		"bird":
			return _made("bird", _bird)
		"link":
			return _made("link", _link)
		"drop":
			return _made("drop", _ball)
	return TossFx.shard()


## The small bit of light in sparks().
static func spark() -> Mesh:
	return _made("spark", func(st: SurfaceTool) -> void:
		var box := BoxMesh.new()
		box.size = Vector3(0.35, 1.1, 0.35)
		st.append_from(box, 0, Transform3D.IDENTITY))


static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]


## `from` without its vertex colors: a flying piece keeps its speed there.
static func _plain(key: String, from: ArrayMesh) -> ArrayMesh:
	if not _meshes.has(key):
		var a := from.surface_get_arrays(0)
		a[Mesh.ARRAY_COLOR] = null
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_meshes[key] = out
	return _meshes[key]


## A four-pointed star with a raised middle on both sides.
static func _star(st: SurfaceTool) -> void:
	for i in 8:
		var a := PI * i / 4.0
		var b := PI * (i + 1) / 4.0
		var p := Vector3(sin(a), cos(a), 0) * (0.56 if i % 2 == 0 else 0.17)
		var q := Vector3(sin(b), cos(b), 0) * (0.56 if i % 2 == 1 else 0.17)
		RiseFx._face(st, [Vector3(0, 0, 0.16), p, q])
		RiseFx._face(st, [Vector3(0, 0, -0.16), q, p])


## A six-sided tile with a beveled rim.
static func _tile(st: SurfaceTool) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var p := Vector3(sin(a), cos(a), 0)
		var q := Vector3(sin(b), cos(b), 0)
		for z: float in [0.07, -0.07]:
			var rows := [[Vector3(0, 0, z), p * 0.38 + Vector3(0, 0, z), q * 0.38 + Vector3(0, 0, z)],
				[p * 0.38 + Vector3(0, 0, z), p * 0.5, q * 0.5, q * 0.38 + Vector3(0, 0, z)]]
			for f: Array in rows:
				if z < 0.0:
					f.reverse()
				RiseFx._face(st, f)


## A flat shape cut from plate, `deep` thick: `cells` are its convex parts, by
## corner, clockwise seen from the front.
static func _slab_of(st: SurfaceTool, corners: Array, deep: float, cells: Array) -> void:
	var front := corners.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, deep * 0.5))
	var back := corners.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, -deep * 0.5))
	for c: Array in cells:
		var f := c.map(func(i: int) -> Vector3: return front[i])
		var g := c.map(func(i: int) -> Vector3: return back[i])
		if (f[2] - f[0]).cross(f[1] - f[0]).z < 0.0:
			f.reverse()
		else:
			g.reverse()
		RiseFx._face(st, f)
		RiseFx._face(st, g)
	for i in corners.size():
		var j := (i + 1) % corners.size()
		RiseFx._face(st, [front[i], front[j], back[j], back[i]])


## A music note: a tilted head, a stem and a flag.
static func _note(st: SurfaceTool) -> void:
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.28
	head.radial_segments = 10
	head.rings = 5
	st.append_from(head, 0, Transform3D(Basis(Vector3.BACK, 0.4), Vector3(-0.12, -0.36, 0)))
	for part: Array in [[Vector3(0.07, 0.85, 0.07), Vector3(0.05, 0.06, 0), 0.0], [Vector3(0.32, 0.09, 0.07), Vector3(0.18, 0.40, 0), -0.55]]:
		var box := BoxMesh.new()
		box.size = part[0]
		st.append_from(box, 0, Transform3D(Basis(Vector3.BACK, part[2]), part[1]))


## A small winged drone, nose at +Z.
static func _bird(st: SurfaceTool) -> void:
	var nose := Vector3(0, 0, 0.5)
	var top := Vector3(0, 0.12, -0.05)
	var low := Vector3(0, -0.08, -0.05)
	var tail := Vector3(0, 0.05, -0.4)
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(0.55 * s, 0.16, -0.28)
		var elbow := Vector3(0.16 * s, 0.02, 0.1)
		for f: Array in [[nose, top, elbow], [top, tail, elbow], [nose, elbow, low], [low, elbow, tail], [elbow, top, tip], [elbow, tip, low]]:
			if s < 0.0:
				f.reverse()
			RiseFx._face(st, f)


## A chain link: a stretched ring.
static func _link(st: SurfaceTool) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.22
	ring.outer_radius = 0.42
	ring.rings = 16
	ring.ring_segments = 6
	st.append_from(ring, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1.0, 1.25)), Vector3.ZERO))


static func _ball(st: SurfaceTool) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.34
	ball.height = 0.68
	ball.radial_segments = 14
	ball.rings = 7
	st.append_from(ball, 0, Transform3D.IDENTITY)


## One of every effect these moments use, for the loading screen, so none of
## them is built for the first time in a fight.
static func warm(root: Node3D) -> void:
	for m in ["fire", "ice", "metal", "rock", "volt", "air", "void", "light", "glass", "life", "water"]:
		burst(root, of(m, "shard", Color(0.9, 0.8, 0.5), Color.WHITE), 0.8, 1.0, 30.0)
	var p := of("light", "star", Color(0.9, 0.8, 0.5), Color.WHITE)
	flash(root, p, Vector3.UP, 0.4, 30.0)
	circle(root, p, 3, 1.0, 1.0, 0.3, 30.0)
	fling(root, p, 3, Vector3.UP, {"life": 30.0})
	sparks(root, p, Vector3.UP, 3, 1.0, 1.0, 30.0)
	HoleFx.open(root, Vector3.UP, 0.3, p.glow, 30.0)
	GrowFx.up(root, GrowFx.petal(), p.low, p.high, GrowFx.ring(3, 0.5, Vector3.ONE, 0.6), 30.0)
