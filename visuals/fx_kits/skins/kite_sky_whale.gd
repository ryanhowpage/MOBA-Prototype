extends "res://visuals/fx_kits/kite.gd"
## Sky Whale (Kite): birds do the drones' work, on long strings of light, and
## the wind is soft. Paper swallows first, then silk ones, and from the third
## form the whale itself swims through. Reach, timing and warnings are Kite's.

const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
## Body, second paint and light of her birds, by form.
const BIRDS := [["F4EBD6", "6FA8E8", "FFE9A8"], ["7FB6F0", "FFF4DC", "FFE39A"], ["8FC4FF", "F2FBFF", "FFFFFF"]]
## Outer glow, body and heart of her strings, by form.
const STRING := [["A88A4A", "FFEBB4", "FFFFFF"], ["3E80D8", "9AD2FF", "FFFFFF"], ["2F6CE8", "86C6FF", "FFFFFF"]]
const WIND := [Color("8FA2BC"), Color("F4F9FF")]
const FEATHER := ["FFF3D6", "D8ECFF", "E8F6FF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/kite_sky_whale.gdshader")
	motes = false


static func _fly(root: Node3D, f: int, runs: Array, size: float, look := {}) -> void:
	look.merge({"flap": 0.5, "tail": 0.35 + 0.1 * f, "thick": 0.3, "strength": 0.8 + 0.2 * f})
	FlockFx.fly(root, Heroes.silk_bird(), BIRDS[f], runs, size * 1.35, look)


static func _lap(root: Node3D, f: int, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> void:
	look.merge({"flap": 0.45, "tail": 0.35 + 0.1 * f, "thick": 0.3, "strength": 0.8 + 0.2 * f})
	FlockFx.circle(root, Heroes.silk_bird(), BIRDS[f], count, r, high, deep, size * 1.35, lap, life, look)


static func _air(root: Node3D, puffs: Array, life := 0.6, thick := 0.28) -> void:
	PuffFx.burst(root, WIND[0], WIND[1], puffs, life, thick, {"glow": 0.25, "drag": 3.0})


## A few small feathers left hanging.
static func _down(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 1.0) -> void:
	Heroes.Night.drift(root, Heroes.Night.feather(BIRDS[f][0], FEATHER[f]), count, at, out, up, size, life)


## Soft wind wound round her, `count` threads.
static func _gust(root: Node3D, f: int, count: int, r: float, tall: float, life: float, width := 0.16) -> void:
	var out := []
	for i in count:
		out.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.06, 0)), 0.03 * i, width])
	StrandFx.up(root, StrandFx.helix(1.2, 1.25), STRING[f], out, life, {"spin": 7.0, "draw_time": 0.2, "wisp": 0.6})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	match rec.ground:
		"volley_run":
			_air(root, PuffFx.ring(5, 0.35 * sc, 0.55 * sc, 1.5, 0.3), 0.45)
			_down(root, f, 4, Vector3(0, 1.1, 0) * sc, 0.6 * sc, 0.3 * sc, 0.26 * sc, 0.7)
		"boost_wash":
			# The flock pulls her up on her toes.
			_fly(root, f, Heroes.Night.climb(5 + 2 * f, 0.9 * sc, 0.4 * sc, 1.4 * sc, 3.4 * sc, 0.8), 0.5 * sc)
			_gust(root, f, 3 + f, 0.85 * sc, 1.7 * sc, 0.75, 0.2)
			_air(root, PuffFx.ring(10, 0.5 * sc, 0.8 * sc, 3.4, 0.5), 0.7)
			Heroes.hoops(root, STRING[f], 1.1 * sc, 0.12, 2, 0.5, 1.6)
		"recoil_ring":
			_gust(root, f, 2 + f, 0.7 * sc, 0.8 * sc, 0.4)
		"strafe_box":
			_fly(root, f, Heroes.Night.climb(8 + 3 * f, 0.7 * sc, 0.8 * sc, 1.6 * sc, 5.2 * sc, 0.75), 0.5 * sc)
			_air(root, PuffFx.ring(8, 0.5 * sc, 0.7 * sc, 2.4, 0.4), 0.6)
			_down(root, f, 7, Vector3(0, 1.3, 0) * sc, 1.0 * sc, 0.9 * sc, 0.3 * sc, 1.2)
			if f == 2:
				# The whale rolls over above her.
				Heroes.swim(root, func(t: float) -> Vector3: return Vector3(-1.8 + 3.0 * t, 2.2 + 2.2 * t, -0.9 + 0.4 * sin(t * 3.0)) * sc, 2.6 * sc, 1.2, 7.0 * sc)
		_:
			_gust(root, f, 2, 0.6 * sc, 1.0 * sc, 0.55)
			if f > 0:
				_lap(root, f, 1 + f, 0.75 * sc, 0.5 * sc, 0.2 * sc, 0.34 * sc, 0.6, 0.6)


## Drone Volley leaves on a breath of wind, with the strings still in her hand.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "volley_run":
		return
	var f := Heroes.form(rec)
	var sc := AbilityFx._scale(u)
	var way := AbilityFx.aim_dir(ev, u)
	var from := Vector3(0, 1.15 * sc, 0) + way * 0.4
	var side := way.cross(Vector3.UP)
	var spans := []
	for i in 3:
		spans.append(PilotFx.span(from, from + way * 2.4 * sc + side * 0.4 * (i - 1), 0.02 * i, 0.12))
	StrandFx.up(root, StrandFx.line(), STRING[f], spans, 0.4, {"draw_time": 0.12, "wriggle": 0.06})
	AbilityFx.flash(root, from, Color(STRING[f][1]), 0.8 * sc, 0.14)


## Boost Pack: her birds fly laps while it lasts, and the wind stays under her.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	if rec.ground != "boost_wash":
		return
	var f := Heroes.form(rec)
	_lap(root, f, 3 + 2 * f, 1.0 * sc, 1.0 * sc, 0.8 * sc, 0.42 * sc, 1.0, life)
	StrandFx.up(root, StrandFx.hoop(), STRING[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.66 * sc), Vector3(0, 0.12, 0)), 0.0, 0.24 * sc]], life, {"taper": 0.0, "spin": 6.0, "wisp": 0.7})
	if f == 2:
		Heroes.swim(root, func(t: float) -> Vector3:
			var a := t * 2.2
			return Vector3(sin(a) * 1.15, 0.55 + 0.12 * sin(t * 3.0), cos(a) * 1.15) * sc, 0.9 * sc, life, 3.0 * sc)


## Three birds in a wedge, each on its string.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var at := [Vector3(0, 0, w * 0.55), Vector3(-w * 0.72, 0.06, -w * 0.25), Vector3(w * 0.72, 0.06, -w * 0.25)]
	var runs := []
	var strings := []
	for i in 3:
		runs.append([at[i], at[i] + Vector3(0, 0, 3), at[i] + Vector3(0, 0, 6), 0.0, 60.0])
		strings.append([at[i] - Vector3(0, 0, w * 0.3), Vector3(-at[i].x * 0.6, 0.05, -w * (4.6 if i == 0 else 3.8)), w * (0.26 + 0.06 * f), 0.0])
	FlockFx.fly(node, Heroes.silk_bird(), BIRDS[f], runs, w * (1.25 + 0.1 * f), {"life": 60.0, "bob": 0.0, "strength": 0.0, "flap": 0.5})
	RayFx.light(node, STRING[f], strings, 60.0, {"tip": 0.8, "taper": 0.5, "flow": 5.0, "boil": 0.3})
	PathFx.behind(node, 1.3, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		_down(root, f, 1 + f, Vector3(0, 0.8, 0), 0.4, 0.2, 0.24, 0.8)
		if f == 2:
			Heroes.glitter(root, "DDF2FF", 5, Vector3(0, 0.8, 0), 0.4, 0.3, 0.08, 0.7), 1.0)


## Recoil Blast: every wing beats at once and the wind goes out in a ring.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var r: float = area.radius
	WaveFx.roll(root, STRING[f], [[r, 0.9, 0.0], [r * 0.96, 0.5, 0.1]], 0.5, {"depth": 0.12, "swell": Vector2(0.15, 1.0), "veil": 0.5})
	_air(root, PuffFx.ring(16, r * 0.3, 1.1, r * 1.9, 0.7), 0.8, 0.4)
	_fly(root, f, Heroes.Night.away(7 + 3 * f, Vector3(0, 0.8, 0), r * 0.95, 2.4, 0.75), 0.55)
	_down(root, f, 12, Vector3(0, 0.6, 0), r * 0.7, 0.9, 0.32, 1.1)
	if f == 2:
		# One stroke of the whale's tail did that.
		PropFx.play(root, Heroes.fin("3E6FC8", "D6F0FF"), 2, 0.75, r + 3.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			var down := smoothstep(0.0, 0.16, t)
			return Transform3D(Basis(Vector3.RIGHT, lerpf(-1.3, 0.05, down)) * Basis(Vector3.BACK, s * 0.16 * (1.0 - down)) * Basis.from_scale(Vector3(s * r * 0.66, 1.0, r * 0.8) * maxf(PropFx.pop(t, 0.75, 0.08, 0.3), 0.001)), Vector3(0, lerpf(1.8, 0.35, down), -0.3)), {"glow": 1.1, "rough": 0.5})


## Swarm Barrage: the whole flock circles over the box and dives in turns, down
## its strings. In the third form the whale leads them round.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4) + from
	const TOP := 3.0
	const RUN := 0.8
	_lap(zone, f, 8 + 3 * f, r * 0.85, TOP, 0.9, 0.5, 2.3, last, {"wide": Vector2(1.25, 1.0)})
	if f == 2:
		Heroes.swim(zone, func(t: float) -> Vector3:
			var a := t * 1.5
			return Vector3(sin(a) * r * 0.62, TOP + 0.7 + 0.2 * sin(t * 2.0), cos(a) * r * 0.62 - 0.6), clampf(r * 0.85, 2.0, 3.6), last, r + 6.0)
	var runs := []
	var strings := []
	var rings := []
	var puffs := []
	var n := clampi(int((last - from) / 0.15), 3, 32)
	for i in n:
		var a := i * 2.39996
		var spot := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * r * 0.8 * sqrt(RiseFx.odd(i * 3 + 1))
		var in_ := Vector3(cos(a), 0, sin(a)) * r * 0.9 + Vector3(0, TOP, 0)
		var out := Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * r * 0.9 + Vector3(0, TOP, 0)
		var low := spot + Vector3(0, 0.65, 0)
		var at := from * 0.4 + maxf(last - from - 0.35, 0.0) * i / n
		runs.append([in_, low * 2.0 - (in_ + out) * 0.5, out, at, RUN])
		var lands := at + RUN * 0.42
		strings.append(PilotFx.span(spot + (in_ - low) * 0.5, spot, lands - 0.06, 0.16))
		rings.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.75), spot + Vector3(0, 0.1, 0)), lands, 0.18])
		puffs.append([spot + Vector3(0, 0.15, 0), Vector3(0, 0.8, 0), 0.85, lands])
	_fly(zone, f, runs, 0.6, {"life": last})
	StrandFx.up(zone, StrandFx.line(), STRING[f], strings, 0.32, {"draw_time": 0.08})
	StrandFx.up(zone, StrandFx.hoop(), STRING[f], rings, 0.4, {"taper": 0.0, "swell": Vector2(0.2, 1.0)})
	_air(zone, puffs, 0.55, 0.35)
	Heroes.Night.drift(zone, Heroes.Night.feather(BIRDS[f][0], FEATHER[f]), 12 + 4 * f, Vector3(0, 2.2, 0), r * 0.8, 0.3, 0.34, minf(last, 2.4), from * 0.5)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "volley_run":
		return
	# The wedge breaks on them, all feathers, and climbs away for home.
	var f := Heroes.form(rec)
	_fly(root, f, Heroes.Night.away(3 + f, Vector3(0, 0.1, 0), 1.5 * sc, 2.8 * sc, 0.6), 0.5 * sc)
	_down(root, f, 8, Vector3(0, 0.2, 0), 0.9 * sc, 0.4 * sc, 0.3 * sc, 0.9)
	Heroes.hoops(root, STRING[f], 0.95 * sc, -0.2, 2, 0.35, 0.0, 0.2, Vector2(0.2, 1.1))
	AbilityFx.flash(root, Vector3.ZERO, Color(STRING[f][1]), 1.2 * sc, 0.16)
	_air(root, PuffFx.ring(5, 0.2 * sc, 0.6 * sc, 1.6, 0.5), 0.5, 0.3)


## Basic attack: one small bird, very sure of itself.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	FlockFx.fly(node, Heroes.silk_bird(), BIRDS[f], [[Vector3.ZERO, Vector3(0, 0, 3), Vector3(0, 0, 6), 0.0, 60.0]], 0.5, {"life": 60.0, "bob": 0.0, "strength": 0.0, "flap": 0.6})
	HandShots.streak(node, STRING[f], 1.2 + 0.2 * f, 0.16)


func loose(f_: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f_, STRING[Heroes.form(rec)], 0.26, 0.2)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_down(root, f, 3, Vector3(0, 0.1, 0), 0.4, 0.2, 0.18, 0.5)
	HandShots.burst(root, STRING[f], 5, 0.5, 0.12, 0.24, -0.6)
	HandShots.hoop(root, STRING[f], 0.32, 0.22, 0.0)


## She is up and away on its tail: the whale's whole back passes over, birds
## strung out behind it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.swim(root, func(t: float) -> Vector3:
		return Vector3(-0.4 + 1.8 * t, 2.7 + 0.8 * t + 1.6 * t * t, -0.6 - 0.8 * t) * sc, 2.4 * sc, 1.3, 11.0 * sc)
	_fly(root, f, Heroes.Night.climb(6 + 3 * f, 0.8 * sc, 0.5 * sc, 2.0 * sc, 5.4 * sc, 1.1), 0.5 * sc)
	_gust(root, f, 2, 0.8 * sc, 2.6 * sc, 0.9)
	_down(root, f, 10, Vector3(0, 2.0, 0) * sc, 0.9 * sc, 0.4 * sc, 0.34 * sc, 1.5)
	return true


## The strings let go; the model's own paper kite glides down to her. The flock comes down to
## see, waits round her, and goes up again; the whale turns once overhead.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var strings := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		strings.append(PilotFx.span(Vector3(sin(a) * 0.5, 3.4, cos(a) * 0.4) * sc, Vector3(sin(a) * 0.3, 0.5, cos(a) * 0.3) * sc, 0.06 * i, 0.1))
	StrandFx.up(root, StrandFx.line(), STRING[f], strings, 0.7, {"wriggle": 0.16, "wisp": 0.5})
	_lap(root, f, 4 + f, 1.1 * sc, 1.9 * sc, 0.6 * sc, 0.46 * sc, 2.0, 1.65)
	# Her legs give way, and at 1.1 s she is on her back.
	_air(root, PuffFx.ring(6, 0.35 * sc, 0.4 * sc, 0.9, 0.25, 0.62), 0.6)
	_air(root, PuffFx.ring(9, 0.6 * sc, 0.5 * sc, 1.3, 0.3, 1.06), 0.7)
	MomentKit.later(root, 1.55, func() -> void:
		SkinKit.painting = null
		_fly(root, f, Heroes.Night.climb(5 + 2 * f, 0.9 * sc, 0.4 * sc, 1.4 * sc, 4.6 * sc, 1.1), 0.46 * sc)
		_down(root, f, 9, Vector3(0, 0.4, 0) * sc, 0.8 * sc, 0.7 * sc, 0.32 * sc, 1.35)
		Heroes.swim(root, func(t: float) -> Vector3:
			return Vector3(-1.8 + 2.8 * t, 2.3 + 0.4 * sin(t * 2.0), -0.9 - 0.2 * t) * sc, 2.0 * sc, 1.35, 6.0 * sc))
	return true
