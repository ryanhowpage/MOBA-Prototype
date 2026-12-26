extends "res://visuals/fx_kits/summit.gd"
## Snow Leopard (Summit): pale claws of ice and quiet snow. Snowballs fall with
## claws in them, four claws rake the crack open, paws land where the climber
## lands, and a ring of claws closes on whoever the peak drops on.
## AbilityFx's summit_* functions call the static ones. Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
const GUST := ["2F6AB4", "A8DCFF", "FFFFFF"]


static func _gust(root: Node3D, r: float, tall: float, life: float, count := 2) -> void:
	var spirals := []
	for i in count:
		spirals.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.08 * i, 0.30 * r])
	StrandFx.up(root, StrandFx.helix(1.2, 1.35), GUST, spirals, life, {"wisp": 1.0, "spin": -5.0, "climb": 0.5, "draw_time": life * 0.3, "strength": 0.8})


## Two paw prints side by side, facing `turn`.
static func _pads(root: Node3D, size: float, life: float, turn := 0.0, delay := 0.0) -> void:
	var side := Vector3(cos(turn), 0, -sin(turn)) * size * 0.62
	Ice.prints(root, [[side, turn, size, delay], [-side, turn, size, delay + 0.06]], life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"cairn", "gale":
			second_wind(root, sc)
		"peak":
			Ice.puffs(root, PuffFx.ring(12, 0.5 * sc, 0.8 * sc, 2.6, 0.9), 0.8, 0.7)
			_pads(root, 0.8 * sc, 0.9)
		"crampon":
			Ice.puffs(root, PuffFx.ring(8, 0.4 * sc, 0.6 * sc, 1.8, 0.6), 0.6, 0.7)
		_:
			# Snow shaken out of the fur.
			Ice.puffs(root, PuffFx.ring(7, 0.45 * sc, 0.5 * sc, 1.2, 1.2), 0.55, 0.5)
			Ice.burst(root, Vector3(0, 1.2, 0) * sc, 9, 2.2, 2.0, 0.2 * sc, 0.8)


## Second Wind: a leopard shakes itself, and the snow goes round with the wind.
static func second_wind(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	_gust(root, 0.85 * sc, 2.3 * sc, 1.3)
	Ice.puffs(root, PuffFx.ring(12, 0.7 * sc, 0.7 * sc, 1.6, 0.8), 1.0, 0.55)
	Ice.burst(root, Vector3(0, 1.1, 0) * sc, 16, 2.8, 3.0, 0.22 * sc, 1.2)
	var walk := []
	for i in 7:
		var a := TAU * i / 7.0
		walk.append([Vector3(sin(a), 0, cos(a)) * 1.05 * sc, a + PI * 0.5, 0.46 * sc, 0.07 * i])
	Ice.prints(root, walk, 0.8)


## A snowball with ice in it, 1 m across, around its foot.
static func _ball() -> ArrayMesh:
	return PropFx.made("ice_snowball", func(st: SurfaceTool) -> void:
		var snow := PropFx.paint("EEF6FF", 0.12)
		var shade := PropFx.paint("B4CDEE", 0.05)
		var rows := []
		for k in 8:
			var a := PI * (k / 7.0 - 0.5)
			rows.append([0.5 * cos(a), 0.42 + 0.5 * sin(a), shade if k < 3 else snow])
		PropFx.lathe(st, rows, 11)
		for i in 6:
			var a := i * 2.4
			var way := Vector3(cos(a), 0.35 * sin(i * 1.7), sin(a)).normalized()
			var side := way.cross(Vector3.UP).normalized() * 0.09
			var up := side.cross(way).normalized() * 0.09
			var mid := Vector3(0, 0.42, 0) + way * 0.42
			var tip := Vector3(0, 0.42, 0) + way * 0.72
			var ring := [mid + side, mid + up, mid - side, mid - up]
			for j in 4:
				PropFx.face(st, [ring[j], tip, ring[(j + 1) % 4]], PropFx.paint("7CC8F8", 0.5))
				PropFx.face(st, [ring[(j + 1) % 4], tip, ring[j]], PropFx.paint("7CC8F8", 0.5)))


## Rockfall on its way down: five great snowballs.
static func falling(root: Node3D, core: float, secs: float) -> void:
	SkinKit.painting = null
	var n := RESTS.size()
	secs = maxf(secs, 0.05)
	PropFx.play(root, _ball(), n, secs, 9.0, func(i: int, t: float) -> Transform3D:
		var rest := _rest(i, core)
		var u := pow(clampf(t / secs, 0.001, 1.0), 2.0)
		var from: Vector3 = rest[0] + Vector3(0.6 * RiseFx.odd(i), 7.0 + 0.6 * i, -0.4)
		return Transform3D(Basis(Vector3(1, 0.3, 0).normalized(), i + 9.0 * t) * Basis.from_scale(Vector3.ONE * float(rest[1]) * 1.1), from.lerp(rest[0], u)), {"glow": 0.5, "rough": 0.8})
	Ice.fall(root, core * 1.2, 5.0, 14, secs + 0.3, 0.2)


## They burst: snow heaps lie round whoever is stunned, claws of ice hold them
## there, and loose snow rolls out to the slow's edge.
static func rockfall(root: Node3D, r: float, core: float) -> void:
	SkinKit.painting = null
	var lumps := []
	for i in RESTS.size():
		var rest := _rest(i, core)
		lumps.append([Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3.ONE * float(rest[1]) * 1.35), rest[0]), 0.0])
	for p: Array in RiseFx.ring(15, r * 0.76, Vector3(0.62, 0.6, 0.62), 0.0, 0.1, 0.6):
		lumps.append(p)
	Ice.heaps(root, lumps, 1.0, r + 1.5)
	Ice.claws(root, Ice.grip(8, core * 0.98, 1.15 * clampf(core / 1.2, 0.8, 1.4), 1.0, 0.02), 1.0, r + 1.5)
	Ice.puffs(root, PuffFx.ring(12, core * 0.8, 0.9, 2.2, 1.6), 0.9, 0.7)
	Ice.puffs(root, PuffFx.ring(20, r * 0.55, 0.85, 2.4, 0.4, 0.05), 0.9, 0.45)
	Ice.burst(root, Vector3(0, 0.6, 0), 22, r * 1.6, 3.4, 0.28, 1.2)


## Axe Drop: one swipe of a paw as big as the crack. Four rows of claws tear up
## through the deck, `length` m along -Z, one row a moment after the other.
static func ridge(root: Node3D, length: float, width: float) -> void:
	SkinKit.painting = null
	var rows := []
	var clouds := []
	var steps := 7
	for k in 4:
		var x := (k - 1.5) * width * 0.24
		for i in steps:
			var u := (i + 0.6) / steps
			# The middle two reach furthest.
			var far := length * (0.10 + (0.86 if k in [1, 2] else 0.74) * u)
			var tall := (0.42 + 0.75 * sin(PI * minf(u * 0.95, 1.0))) * (1.0 if k in [1, 2] else 0.8)
			var bend := x * 0.35 * sin(PI * u)
			rows.append([Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, x * 0.25) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3(0.85, tall, 1.1)), Vector3(x + bend, 0, -far)), 0.03 * k + 0.12 * u])
		clouds.append([Vector3(x, 0.15, -length * 0.35), Vector3(x * 0.6, 0.9, -2.0), 0.8, 0.03 * k])
		clouds.append([Vector3(x, 0.15, -length * 0.7), Vector3(x * 0.6, 0.9, -2.0), 0.9, 0.03 * k + 0.08])
	Ice.claws(root, rows, 0.8, length + 2.0)
	Ice.puffs(root, clouds, 0.85, 0.55)
	Ice.shatter(root, Vector3(0, 0.2, -length * 0.55), 9, 2.4, 3.6, 0.18, 0.7, 0.05)
	Ice.burst(root, Vector3(0, 0.4, -length * 0.5), 14, 2.4, 2.8, 0.22, 1.0)


## Bound's take-off: two paw prints and the snow kicked out of them.
static func kick_off(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	_pads(root, 0.62 * sc, 0.9)
	Ice.puffs(root, PuffFx.ring(12, 0.5 * sc, 0.75 * sc, 2.4, 0.8), 0.7, 0.6)
	Ice.burst(root, Vector3(0, 0.2, 0), 9, 2.4, 2.6, 0.18 * sc, 0.8)


## Bound's landing: a great paw comes down, and its claws come up around it.
static func snow_crest(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	Ice.prints(root, [[Vector3.ZERO, 0.0, r * 1.15, 0.0]], 0.9, r + 1.0)
	Ice.claws(root, Ice.grip(9, r * 0.84, 0.72, -1.0), 0.7, r + 1.5)
	Ice.puffs(root, PuffFx.ring(14, r * 0.45, 0.8, 2.6, 0.9), 0.8, 0.6)
	Ice.burst(root, Vector3(0, 0.3, 0), 14, r * 1.7, 3.0, 0.22, 1.0)


## Peak Drop's rise: wind under the leopard, and snow that keeps blowing off
## the ledge it left for `secs`.
static func ride_up(root: Node3D, sc: float, secs: float) -> void:
	SkinKit.painting = null
	_gust(root, 0.6 * sc, 4.5, 0.8, 3)
	_pads(root, 0.7 * sc, minf(secs, 1.4))
	var spume := []
	var n := clampi(int(secs * 9.0), 8, 22)
	for i in n:
		var a := i * 2.4
		spume.append([Vector3(cos(a) * 0.1, 0.7, sin(a) * 0.1), Vector3(1.0 + 0.4 * cos(a), 1.5 + 0.5 * RiseFx.odd(i), 0.3 * sin(a)), 0.45 + 0.25 * RiseFx.odd(i * 3), secs * i / n])
	Ice.puffs(root, spume, 0.95, 0.6, {"rise": 0.7, "drag": 1.4})
	Ice.fall(root, 1.4 * sc, 4.5, 14, 1.6, 0.18, 0.2)


## Peak Drop's landing: every claw it has closes on the ones it knocks up.
static func summits(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	Ice.prints(root, [[Vector3.ZERO, 0.0, r * 0.95, 0.0]], 1.1, r + 1.0)
	Ice.claws(root, Ice.grip(10, r * 0.72, r * 0.72, 1.0), 1.05, r * 2.5)
	Ice.claws(root, Ice.grip(14, r * 0.90, r * 0.30, -1.0, 0.07, 0.2), 0.9, r * 2.5)
	var lumps := RiseFx.ring(11, r * 0.86, Vector3(0.8, 0.7, 0.8), 0.0, 0.08, 0.5)
	Ice.heaps(root, lumps, 1.0, r + 2.0)
	Ice.puffs(root, PuffFx.ring(16, r * 0.4, 1.3, 3.4, 1.8), 1.1, 0.7)
	Ice.puffs(root, PuffFx.disc(10, r * 0.75, 1.0, 1.0, 0.1), 1.0, 0.4)
	Ice.burst(root, Vector3(0, 0.6, 0), 26, r * 1.9, 4.6, 0.3, 1.4)


## Rockfall's slow: snow packed around the feet, riding on `root`.
static func packed(root: Node3D, sc: float, secs: float) -> void:
	SkinKit.painting = null
	Ice.heaps(root, RiseFx.ring(8, 0.50 * sc, Vector3(0.5, 0.5, 0.5) * sc, 0.0), secs, 2.0)
	Ice.puffs(root, PuffFx.ring(6, 0.4 * sc, 0.5 * sc, 0.8, 0.5), 0.6, 0.45)


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	Ice.burst(root, Vector3.ZERO, 8, 2.4, 1.8, 0.2 * sc, 0.6)


# --------------------------------------------------------- leaving and dying

## One leap and it is gone, tail last: two prints, and the snow settles.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_pads(root, 0.62 * sc, 1.4)
	Ice.puffs(root, PuffFx.ring(10, 0.5 * sc, 0.65 * sc, 2.0, 0.6), 0.8, 0.55)
	Ice.fall(root, 1.1 * sc, 2.6 * sc, 16, 1.5, 0.15, 0.1)
	return true


## Snow comes down without a sound on whoever is curled up in it.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.fall(root, 1.2 * sc, 2.8 * sc, 24, 1.7, 0.15)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.1, func() -> void:
		SkinKit.painting = null
		Ice.heaps(root, [[Transform3D(Basis.from_scale(Vector3(1.15, 0.85, 1.05) * sc), Vector3.ZERO), 0.0], [Transform3D(Basis.from_scale(Vector3(0.7, 0.5, 0.7) * sc), Vector3(0.42, 0, 0.12) * sc), 0.04]], 1.0, 2.5)
		Ice.puffs(root, PuffFx.ring(9, 0.45 * sc, 0.6 * sc, 0.8, 0.4), 1.0, 0.45)
		Ice.fall(root, 1.0 * sc, 1.8 * sc, 10, 1.3, 0.14))
	return true
