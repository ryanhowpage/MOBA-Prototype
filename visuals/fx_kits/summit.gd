extends FxKit
## Summit's effects: boulders with snow on their backs, ridges of rock that
## split the deck, wind, and flare smoke. AbilityFx's summit_* functions own the
## timing and the warnings and call in here for everything solid.

const ROCK := Color("5F584F")
const SNOW := Color("E8F4FF")
## Packed snow catches the sun; pure SNOW would burn out to a flat white.
const CAP := Color("C2D3E8")
const SHADE := Color("8FA6C4")
const FLARE := Color("D9933A")
## Where Rockfall's boulders come to rest, as a share of the stun core: around
## whoever stands in it, the ones nearest the camera smaller.
const RESTS := [[2.5, 0.78, 1.0], [3.9, 0.86, 1.15], [5.2, 0.82, 0.85], [0.5, 0.92, 0.6], [1.7, 1.0, 0.45]]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/summit.gdshader")
	grounds = ["scarp", "fissure", "crampon", "peak", "cairn", "gale"]


static func _snow(root: Node3D, puffs: Array, life: float, thick := 0.8, look := {}) -> void:
	PuffFx.burst(root, SHADE, SNOW, puffs, life, thick, look)


## Boulders and crags: rock below, snow on top.
static func _crags(root: Node3D, mesh: Mesh, pieces: Array, life: float, snowline := 0.72) -> void:
	RiseFx.up(root, mesh, ROCK, CAP, pieces, life, 0.05, snowline)


static func _wind(root: Node3D, r: float, tall: float, life: float, count := 2) -> void:
	var spirals := []
	for i in count:
		spirals.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.08 * i, 0.32 * r])
	StrandFx.up(root, StrandFx.helix(1.2, 1.35), ["7FA8D8", "DCEBFF", "FFFFFF"], spirals, life,
		{"wisp": 1.0, "spin": -5.0, "climb": 0.5, "draw_time": life * 0.3, "strength": 0.85})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"cairn", "gale":
			second_wind(root, sc)
		"peak":
			_snow(root, PuffFx.ring(12, 0.5 * sc, 0.8 * sc, 2.6, 0.9), 0.8)
		"crampon":
			_snow(root, PuffFx.ring(8, 0.4 * sc, 0.6 * sc, 1.8, 0.6), 0.6)
		_:
			# Snow shaken off the shoulders as she throws or swings.
			_snow(root, PuffFx.ring(7, 0.45 * sc, 0.5 * sc, 1.2, 1.2), 0.55, 0.6)
			TossFx.fling(root, RiseFx.boulder(), ROCK, SNOW, 6, Vector3(0, 0.2, 0), {"size": 0.13 * sc, "out": 1.6, "up": 3.0, "heat": 0.0, "life": 0.6, "metal": 0.0})


## Second Wind: a mountain gust winds up around her and lifts the snow.
static func second_wind(root: Node3D, sc: float) -> void:
	_wind(root, 0.85 * sc, 2.3 * sc, 1.3)
	_snow(root, PuffFx.ring(12, 0.7 * sc, 0.7 * sc, 1.6, 0.8), 1.0, 0.7)
	_crags(root, RiseFx.boulder(), RiseFx.ring(7, 0.95 * sc, Vector3(0.34, 0.3, 0.34) * sc, 0.2, 0.05), 0.9, 0.55)


## Rockfall's boulders on their way down, trailing snow, under `root` for
## `secs`. What they leave standing is rockfall().
static func falling(root: Node3D, core: float, secs: float) -> void:
	for i in RESTS.size():
		var rest := _rest(i, core)
		var rock := MeshInstance3D.new()
		rock.mesh = RiseFx.boulder()
		rock.material_override = AbilityFx._summit_rock()
		rock.scale = Vector3.ONE * rest[1]
		rock.position = rest[0] + Vector3(0.6 * RiseFx.odd(i), 7.0 + 0.6 * i, -0.4)
		rock.rotation = Vector3(RiseFx.odd(i * 3) * TAU, RiseFx.odd(i * 5) * TAU, 0)
		root.add_child(rock)
		AbilityFx.particles(rock, {"tex": "smoke", "col": Color(SNOW, 0.5), "add": false, "amount": 14, "life": 0.35, "speed": 0.4,
			"spread": 180.0, "size": 0.45, "grow": 1.5, "world": true, "sphere": 0.2})
		var tw := rock.create_tween()
		tw.tween_property(rock, "position", rest[0] as Vector3, maxf(secs, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(rock, "rotation", Vector3(0, i * 1.3, 0), maxf(secs, 0.05))
		tw.tween_callback(rock.queue_free)


static func _rest(i: int, core: float) -> Array:
	var r: Array = RESTS[i]
	return [Vector3(cos(r[0]), 0, sin(r[0])) * core * float(r[1]), 0.95 * float(r[2]) * clampf(core / 1.2, 0.8, 1.4)]


## The boulders stand buried around whoever they stunned, while snow and scree
## roll out to the slow's edge.
static func rockfall(root: Node3D, r: float, core: float) -> void:
	var rocks := []
	for i in RESTS.size():
		var rest := _rest(i, core)
		rocks.append([Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(1.05, 1.0, 1.05) * float(rest[1])), rest[0]), 0.0])
	_crags(root, RiseFx.boulder(), rocks, 1.0)
	_crags(root, RiseFx.boulder(), RiseFx.ring(17, r * 0.76, Vector3(0.42, 0.34, 0.42), 0.2, 0.1, 0.6), 0.85)
	_snow(root, PuffFx.ring(12, core * 0.8, 0.9, 2.2, 1.6), 0.9)
	_snow(root, PuffFx.ring(20, r * 0.55, 0.85, 2.4, 0.4, 0.05), 0.9, 0.55)
	TossFx.fling(root, RiseFx.boulder(), ROCK, SNOW, 16, Vector3(0, 0.3, 0), {"ring": core * 0.6, "size": 0.2, "out": 3.4, "up": 4.6, "heat": 0.0, "metal": 0.0})


## Axe Drop: the deck splits `length` m along -Z and rock is thrust up on both
## sides of the crack, taller the farther it runs.
static func ridge(root: Node3D, length: float, width: float) -> void:
	var crags := []
	var puffs := []
	var n := 12
	for i in n:
		var u := (i + 0.5) / n
		var side := -1.0 if i % 2 == 0 else 1.0
		var tall := 0.5 + 0.55 * u + 0.25 * RiseFx.odd(i * 3)
		var at := Vector3(side * width * (0.14 + 0.16 * RiseFx.odd(i)), 0, -length * (0.12 + 0.84 * u))
		var lean := Basis(Vector3.BACK, -side * (0.35 + 0.3 * RiseFx.odd(i * 7)))
		crags.append([Transform3D(lean * Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(0.62, tall, 0.62)), at), 0.15 * u])
		puffs.append([at + Vector3(0, 0.15, 0), Vector3(side * 1.3, 0.9, -1.0), 0.7 + 0.25 * RiseFx.odd(i * 5), 0.15 * u])
	_crags(root, RiseFx.crag(), crags, 0.95, 0.6)
	_snow(root, puffs, 0.85, 0.65)
	TossFx.fling(root, RiseFx.boulder(), ROCK, SNOW, 14, Vector3(0, 0.2, -length * 0.55), {"ring": width * 0.35, "size": 0.15, "out": 2.0, "up": 4.2, "heat": 0.0, "metal": 0.0, "delay": 0.05})


## Bound's take-off: snow and scree kicked back off the boots.
static func kick_off(root: Node3D, sc: float) -> void:
	_snow(root, PuffFx.ring(12, 0.5 * sc, 0.75 * sc, 2.4, 0.8), 0.7)
	TossFx.fling(root, RiseFx.boulder(), ROCK, SNOW, 9, Vector3(0, 0.15, 0), {"ring": 0.35 * sc, "size": 0.14, "out": 2.4, "up": 3.2, "heat": 0.0, "metal": 0.0, "life": 0.6})


## Bound's landing: slabs of packed snow heave up around the boots.
static func snow_crest(root: Node3D, r: float) -> void:
	RiseFx.up(root, RiseFx.slab(), SHADE, CAP, RiseFx.ring(11, r * 0.72, Vector3(0.62, 0.62, 0.8), 0.6), 0.75, 0.1)
	_snow(root, PuffFx.ring(14, r * 0.45, 0.8, 2.6, 0.9), 0.8)
	TossFx.fling(root, RiseFx.boulder(), SNOW, SNOW, 10, Vector3(0, 0.2, 0), {"ring": r * 0.5, "size": 0.14, "out": 2.4, "up": 3.6, "heat": 0.0, "metal": 0.0, "life": 0.7})


## Peak Drop's rise: the wind she rides up on, and flare smoke that keeps
## pouring from where she left for `secs`.
static func ride_up(root: Node3D, sc: float, secs: float) -> void:
	_wind(root, 0.6 * sc, 4.5, 0.8, 3)
	var smoke := []
	var n := clampi(int(secs * 11.0), 8, 26)
	for i in n:
		var a := i * 2.4
		smoke.append([Vector3(cos(a) * 0.08, 0.75, sin(a) * 0.08), Vector3(0.7 + 0.3 * cos(a), 2.0 + 0.5 * RiseFx.odd(i), 0.25 * sin(a)),
			0.45 + 0.25 * RiseFx.odd(i * 3), secs * i / n])
	PuffFx.burst(root, FLARE.darkened(0.35), Color("FFE08A"), smoke, 0.95, 0.8, {"rise": 0.9, "drag": 1.6, "glow": 0.25})


## Peak Drop's landing: a ring of peaks bursts through the deck around whoever
## she knocks up, snow line and all.
static func summits(root: Node3D, r: float) -> void:
	_crags(root, RiseFx.crag(), RiseFx.ring(9, r * 0.66, Vector3(r * 0.4, r * 0.62, r * 0.4), 0.38, 0.0, 0.5), 1.1, 0.58)
	_crags(root, RiseFx.boulder(), RiseFx.ring(13, r * 0.88, Vector3(0.5, 0.42, 0.5), 0.3, 0.07, 0.5), 0.95)
	_snow(root, PuffFx.ring(16, r * 0.4, 1.3, 3.4, 1.8), 1.1)
	_snow(root, PuffFx.disc(10, r * 0.75, 1.0, 1.0, 0.1), 1.0, 0.45)
	TossFx.fling(root, RiseFx.boulder(), ROCK, SNOW, 26, Vector3(0, 0.4, 0), {"ring": r * 0.4, "size": 0.26, "out": 4.2, "up": 6.5, "heat": 0.0, "metal": 0.0, "life": 1.1})


## Rockfall's slow: snow packed around the feet, riding on `root`.
static func packed(root: Node3D, sc: float, secs: float) -> void:
	_crags(root, RiseFx.boulder(), RiseFx.ring(8, 0.52 * sc, Vector3(0.34, 0.26, 0.34) * sc, 0.1), secs, 0.4)
	_snow(root, PuffFx.ring(6, 0.4 * sc, 0.5 * sc, 0.8, 0.5), 0.6, 0.6)
