extends "res://visuals/fx_kits/summit.gd"
## Top Of The World (Summit): small flags, blocks of snow and blue shadow at
## first. The Snow Face breathes frost over everything it does, and the Peak
## raises real mountains with cloud round their middles. AbilityFx's summit_*
## functions call the static ones. Presentation only.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const WIND := ["5A6CB8", "C4D4FF", "FFFFFF"]
const DAWN := ["A06A20", "FFD08A", "FFF6E4"]
const CLOUD := [Color("A9B6D8"), Color("FFFDF8")]
const DRIFT := [Color("8FA2D0"), Color("F6F9FF")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/summit_top_of_the_world.gdshader")
	motes = false


## AbilityFx doesn't say whose effect it draws, so this is the form of the one
## Summit on the field.
static func _f(root: Node3D) -> int:
	return W.form("summit", root)


static func _plume(root: Node3D, puffs: Array, life: float, thick := 0.6, look := {}) -> void:
	PuffFx.burst(root, DRIFT[0], DRIFT[1], puffs, life, thick, {"glow": 0.1}.merged(look, true))


## A ring of low cloud that turns as it spreads.
static func _cloud_ring(root: Node3D, r: float, size: float, life: float, y := 0.5, delay := 0.0) -> void:
	var puffs := []
	for i in 14:
		var a := TAU * i / 14.0
		var way := Vector3(sin(a), 0, cos(a))
		var near := maxf(way.z, 0.0)
		puffs.append([way * r + Vector3(0, y * (1.0 - 0.6 * near), 0), way.cross(Vector3.UP) * 1.6, size * (0.8 + 0.4 * RiseFx.odd(i * 3)) * (1.0 - 0.3 * near), delay + 0.02 * (i % 4)])
	PuffFx.burst(root, CLOUD[0], CLOUD[1], puffs, life, 0.6, {"rise": 0.05, "glow": 0.15})


static func _gusts(root: Node3D, r: float, tall: float, life: float, count := 2) -> void:
	var spirals := []
	for i in count:
		spirals.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.08 * i, 0.28 * r])
	StrandFx.up(root, StrandFx.helix(1.2, 1.35), WIND, spirals, life, {"wisp": 1.0, "spin": -5.0, "climb": 0.5, "draw_time": life * 0.3, "strength": 0.8})


static func _blocks(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.85, delay := 0.0) -> void:
	Wild.scatter(root, W.slab(), count, at, out, up, size, life, delay)


static func _peaks(root: Node3D, pieces: Array, life: float, rise := 0.14) -> void:
	for k in 3:
		var mine := []
		for i in range(k, pieces.size(), 3):
			mine.append(pieces[i])
		if not mine.is_empty():
			Wild.stand(root, W.peak(k), mine, life, {}, 0.0, rise)


static func _flakes(root: Node3D, count: int, r: float, high: float, life := 1.2) -> void:
	AbilityFx.particles(root, {"tex": "flake", "col": Color(0.96, 0.98, 1.0, 0.95), "amount": count, "life": life, "once": true, "explosive": 0.5,
		"pos": Vector3(0, high, 0), "sphere": r, "dir": Vector3.DOWN, "spread": 60.0, "speed": 0.5, "size": 0.14, "gravity": Vector3(0, -0.9, 0)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	match rec.ground:
		"cairn", "gale":
			second_wind(root, sc)
		"peak":
			_plume(root, PuffFx.ring(12, 0.5 * sc, 0.8 * sc, 2.6, 0.9), 0.8)
			if f == 3:
				_cloud_ring(root, 1.0 * sc, 0.8 * sc, 0.9, 0.5 * sc)
		"crampon":
			_plume(root, PuffFx.ring(8, 0.4 * sc, 0.6 * sc, 1.8, 0.6), 0.6)
		_:
			_plume(root, PuffFx.ring(7, 0.45 * sc, 0.5 * sc, 1.2, 1.2), 0.55, 0.5)
			_blocks(root, 4 + f, Vector3(0, 1.0, 0) * sc, 1.6, 2.6, 0.16 * sc, 0.65)
			if f >= 2:
				_gusts(root, 0.7 * sc, 1.7 * sc, 0.5, 1)


## Second Wind: the pack is off, the wind goes round them, and the flag stands
## up in the snow beside them.
static func second_wind(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	_gusts(root, 0.85 * sc, 2.3 * sc, 1.3)
	_plume(root, PuffFx.ring(12, 0.7 * sc, 0.7 * sc, 1.6, 0.8), 1.0, 0.55)
	_blocks(root, 7, Vector3(0, 1.0, 0) * sc, 2.2, 2.6, 0.24 * sc)
	Wild.stand(root, W.flag(), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(-0.75, 0, -0.45) * sc), 0.1]], 1.5, {}, 0.05)
	if f >= 2:
		_flakes(root, 22, 1.1 * sc, 1.8 * sc)
	if f == 3:
		_cloud_ring(root, 1.05 * sc, 0.75 * sc, 1.3, 0.8 * sc)
		_peaks(root, Wild.ring(7, 1.05 * sc, Vector3(0.6, 0.55, 0.6) * sc, 0.0, 0.05), 1.0)


## Rockfall on its way down: great blocks off a cornice, or the tops of small
## mountains.
static func falling(root: Node3D, core: float, secs: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	secs = maxf(secs, 0.05)
	PropFx.play(root, W.slab() if f < 3 else W.peak(1), RESTS.size(), secs, 9.0, func(i: int, t: float) -> Transform3D:
		var rest := _rest(i, core)
		var u := pow(clampf(t / secs, 0.001, 1.0), 2.0)
		var from: Vector3 = rest[0] + Vector3(0.6 * RiseFx.odd(i), 7.0 + 0.6 * i, -0.4)
		return Transform3D(Basis(Vector3(1, 0.3, 0).normalized(), (1.0 - u) * (5.0 + i)) * Basis.from_scale(Vector3.ONE * float(rest[1]) * 1.25), from.lerp(rest[0], u)))
	_flakes(root, 12, core * 1.2, 4.0, secs + 0.4)


## It lands round whoever it stuns, and the avalanche runs out to the slow.
static func rockfall(root: Node3D, r: float, core: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	var tops := []
	for i in RESTS.size():
		var rest := _rest(i, core)
		tops.append([Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(1.25, 1.1, 1.25) * float(rest[1])), rest[0]), 0.0])
	_peaks(root, tops, 1.0, 0.05)
	_peaks(root, Wild.ring(16, r * 0.78, Vector3(0.75, 0.5, 0.75), 0.15, 0.1), 0.85)
	_blocks(root, 12 + 4 * f, Vector3(0, 0.4, 0), r * 1.2, 3.6, 0.34, 0.95)
	_plume(root, PuffFx.ring(12, core * 0.8, 0.9, 2.2, 1.6), 0.9)
	_plume(root, PuffFx.ring(22, r * 0.5, 1.0, 3.0, 0.35, 0.04), 1.0, 0.5)
	if f >= 2:
		_flakes(root, 26, r * 0.7, 1.4)
	if f == 3:
		_cloud_ring(root, r * 0.62, 1.1, 1.1, 0.35, 0.1)


## Axe Drop: a range of mountains comes up along the crack, taller the farther
## it runs, with a flag on the last one.
static func ridge(root: Node3D, length: float, width: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	var tops := []
	var puffs := []
	var n := 10 + 2 * f
	for i in n:
		var u := (i + 0.5) / n
		var side := -1.0 if i % 2 == 0 else 1.0
		var tall := (0.55 + 0.6 * u + 0.25 * RiseFx.odd(i * 3)) * (1.0 + 0.08 * f)
		var at := Vector3(side * width * (0.14 + 0.16 * RiseFx.odd(i)), 0, -length * (0.12 + 0.82 * u))
		tops.append([Transform3D(Basis(Vector3.BACK, -side * 0.25) * Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(1.05, tall, 1.05)), at), 0.15 * u])
		puffs.append([at + Vector3(0, 0.15, 0), Vector3(side * 1.3, 0.9, -1.0), 0.75 + 0.25 * RiseFx.odd(i * 5), 0.15 * u])
	_peaks(root, tops, 0.95, 0.1)
	_plume(root, puffs, 0.85, 0.55)
	_blocks(root, 9 + 3 * f, Vector3(0, 0.3, -length * 0.5), 2.4, 3.8, 0.24, 0.85, 0.05)
	Wild.stand(root, W.flag(), [[Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.55, -length * 0.9)), 0.2]], 0.95, {}, 0.06)
	if f >= 2:
		StrandFx.up(root, StrandFx.line(), WIND, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, length, 1)), Vector3(-width * 0.18, 0.35, 0)), 0.0, 0.3], [Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, length, 1)), Vector3(width * 0.18, 0.5, 0)), 0.06, 0.24]], 0.55, {"wisp": 1.0, "draw_time": 0.2, "wriggle": 0.12, "wriggle_size": 3.0})


static func kick_off(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	Wild.stand(root, W.flag(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, 0, -0.1)), 0.05]], 1.1, {}, 0.08)
	_plume(root, PuffFx.ring(12, 0.5 * sc, 0.75 * sc, 2.4, 0.8), 0.7, 0.55)
	_blocks(root, 5 + 2 * f, Vector3(0, 0.2, 0), 2.2, 2.8, 0.2 * sc, 0.7)


static func snow_crest(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	Wild.stand(root, W.slab(), Wild.ring(9, r * 0.74, Vector3.ONE * 0.75, 0.6), 0.75, {}, 0.0, 0.1)
	if f >= 2:
		_peaks(root, Wild.ring(9, r * 0.88, Vector3(0.7, 0.55, 0.7), 0.2, 0.05), 0.8)
	_plume(root, PuffFx.ring(14, r * 0.45, 0.8, 2.6, 0.9), 0.8, 0.55)
	_blocks(root, 8, Vector3(0, 0.3, 0), r * 1.6, 3.2, 0.24, 0.75)
	if f == 3:
		_cloud_ring(root, r * 0.8, 0.8, 0.9, 0.25)


## Peak Drop's rise: thin wind up a rope of light, and snow blowing off the
## ledge they left.
static func ride_up(root: Node3D, sc: float, secs: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	_gusts(root, 0.6 * sc, 4.5, 0.8, 3)
	Wild.stand(root, W.flag(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.1]], minf(secs + 0.4, 2.2), {}, 0.08)
	var spume := []
	var n := clampi(int(secs * 9.0), 8, 22)
	for i in n:
		var a := i * 2.4
		spume.append([Vector3(cos(a) * 0.1, 0.5, sin(a) * 0.1), Vector3(1.0 + 0.4 * cos(a), 1.5 + 0.5 * RiseFx.odd(i), 0.3 * sin(a)), 0.45 + 0.25 * RiseFx.odd(i * 3), secs * i / n])
	_plume(root, spume, 0.95, 0.5, {"rise": 0.7, "drag": 1.4})
	if f == 3:
		_cloud_ring(root, 0.95 * sc, 0.8 * sc, 1.3, 1.2 * sc)


## Peak Drop's landing: mountains stand up in a ring round whoever they throw
## into the air, with the last sun on their points.
static func summits(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	var f := _f(root)
	_peaks(root, Wild.ring(9, r * 0.70, Vector3(r * 0.55, r * (0.42 + 0.06 * f), r * 0.55), 0.22), 1.15, 0.12)
	_peaks(root, Wild.ring(14, r * 0.92, Vector3(0.9, 0.7, 0.9), 0.3, 0.07), 0.95)
	_plume(root, PuffFx.ring(16, r * 0.4, 1.3, 3.4, 1.8), 1.1)
	_plume(root, PuffFx.disc(10, r * 0.75, 1.0, 1.0, 0.1), 1.0, 0.4)
	_blocks(root, 16 + 4 * f, Vector3(0, 0.5, 0), r * 1.5, 5.6, 0.36, 1.1)
	W.hoops(root, DAWN, r * 0.95, 0.5, Vector2(0.15, 1.0), 0.34, [0.25])
	if f >= 2:
		_flakes(root, 34, r * 0.9, 2.0, 1.5)
		_gusts(root, r * 0.55, 2.6, 0.8, 3)
	if f == 3:
		_cloud_ring(root, r * 0.70, 1.4, 1.3, r * 0.22, 0.12)


static func packed(root: Node3D, sc: float, secs: float) -> void:
	SkinKit.painting = null
	Wild.stand(root, W.slab(), Wild.ring(6, 0.52 * sc, Vector3.ONE * 0.36 * sc, 0.0), secs, {}, 0.0)
	_plume(root, PuffFx.ring(6, 0.4 * sc, 0.5 * sc, 0.8, 0.5), 0.6, 0.45)


## Basic attack: the axe comes round with a plume of snow off its edge.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	var reach := clampf(gap - 0.1, 0.9, 1.9)
	SlashFx.cut(pivot, WIND, 1.8, [[SlashFx.at(0.0, reach, 0.0, 0.45), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.45})
	var at := Vector3(0, 0, reach)
	_blocks(pivot, 4 + f, at, 1.8, 1.8, 0.14, 0.55, 0.06)
	_plume(pivot, [[at, Vector3(0.7, 0.5, 0.3), 0.7, 0.05], [at, Vector3(-0.7, 0.6, 0.3), 0.6, 0.07]], 0.5, 0.5)
	if f == 3:
		Wild.scatter(pivot, W.peak(1), 3, at, 1.6, 1.8, 0.26, 0.6, 0.06)
	return true


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	_blocks(root, 6, Vector3.ZERO, 2.0, 2.0, 0.16 * sc, 0.6)


# ----------------------------------------------------- recall and death

## The peak has thinned out into the sky: a ring of cloud opens where it was,
## and there is only air and a little snow in it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	_cloud_ring(root, 0.9 * sc, 0.9 * sc, 1.5, 0.9 * sc)
	W.hoops(root, DAWN, 1.0 * sc, 0.8, Vector2(0.3, 1.1), 0.12, [1.2 * sc])
	_flakes(root, 12 + 8 * f, 1.0 * sc, 2.4 * sc, 1.6)
	_plume(root, PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 1.2, 0.3), 0.8, 0.4)
	return true


## The snow slides off and runs out over the deck. When the body goes, the
## small flag still stands in it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	_plume(root, PuffFx.ring(14, 0.7 * sc, 0.9 * sc, 2.0, 0.4), 1.0, 0.5)
	_blocks(root, 6 + 3 * f, Vector3(0, 1.1, 0) * sc, 1.5, 1.2, 0.26 * sc, 1.2)
	_flakes(root, 10 + 6 * f, 1.0 * sc, 2.2 * sc, 1.6)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PropFx.play(root, W.flag(), 1, 1.6, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 0.05 * sin(t * 5.0)) * Basis.from_scale(Vector3.ONE * 0.6 * sc * minf(1.0, (1.6 - t) / 0.3)), Vector3(0, 0, 0.6 * sc)))
		_plume(root, PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 1.2, 0.35), 1.0, 0.45)
		_blocks(root, 5, Vector3(0, 0.3, 0) * sc, 1.0, 1.0, 0.22 * sc, 1.0)
		if f == 3:
			_cloud_ring(root, 0.9 * sc, 0.7 * sc, 1.3, 0.2))
	return true
