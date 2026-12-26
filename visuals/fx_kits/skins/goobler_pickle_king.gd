extends "res://visuals/fx_kits/goobler.gd"
## Pickle King's effects: brine that splashes, sprigs of dill and gold crowns.
## He sells off a cart, then he rules, and in the end a lit kingdom in a jar
## goes where he goes. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
## Deep, lit and foam of the brine.
const BRINE := [Color("4E620A"), Color("A8C41E"), Color("EEFA9A")]
const GLOW := ["6E8208", "C2E02A", "F4FFA8"]
const GOLD := ["B87414", "FFD24A", "FFF8DA"]
const TWINE := ["5E3B22", "C99A5A", "FFE9B8"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/skins/goobler_pickle_king.gdshader")
	# The names the Voyager's own kit switches on, drawn as slices and crowns.
	grounds = ["intercept", "solar_flare", "docking_burn", "red_giant", "binary_lock"]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


# ----------------------------------------------------------------- pieces

## A bumpy pickle one unit long along Y, a little bent.
static func pickle() -> ArrayMesh:
	return PropFx.made("king_pickle", func(st: SurfaceTool) -> void:
		var low := PropFx.paint("5E7A1E", 0.1)
		var high := PropFx.paint("A6C03E", 0.25)
		var rows := []
		for i in 9:
			var u := i / 8.0
			rows.append([0.20 * pow(maxf(sin(PI * (0.04 + 0.92 * u)), 0.0), 0.55), u - 0.5, low if i % 2 else high])
		PropFx.lathe(st, rows, 10)
		for i in 12:
			var a := i * 2.39996
			var y := (i - 5.5) * 0.07
			var r := 0.19 * pow(maxf(cos(y * PI * 0.95), 0.0), 0.5)
			PropFx.box(st, Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * 0.05, PropFx.paint("CBE066", 0.4), 0.5))


## A slice, one unit across, facing +Z.
static func slice() -> ArrayMesh:
	return PropFx.made("king_slice", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PropFx.round_(0.5, 16), 0.12, PropFx.paint("7C9A2A", 0.1), Vector3.ZERO, PropFx.paint("55701C", 0.05))
		for s in [-1.0, 1.0]:
			PropFx.sheet(st, PropFx.round_(0.40, 14), 0.02, PropFx.paint("DCEB8E", 0.45), Vector3(0, 0, 0.065 * s))
			for i in 7:
				var a := TAU * i / 7.0
				PropFx.sheet(st, PropFx.round_(0.05, 6, Vector2(cos(a), sin(a)) * 0.24), 0.02, PropFx.paint("FFFBE0", 0.6), Vector3(0, 0, 0.08 * s)))


## A gold crown one unit wide, standing on y = 0.
static func crown() -> ArrayMesh:
	return PropFx.made("king_crown", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("F2B62E", 0.35)
		var pale := PropFx.paint("FFE28A", 0.6)
		PropFx.lathe(st, [[0.44, 0.0, pale], [0.50, 0.03, pale], [0.50, 0.14, pale], [0.45, 0.17, gold]], 20)
		for i in 7:
			var a := TAU * i / 7.0
			var b := TAU * (i + 1) / 7.0
			var m := (a + b) * 0.5
			var p := Vector3(cos(a) * 0.46, 0.14, sin(a) * 0.46)
			var q := Vector3(cos(b) * 0.46, 0.14, sin(b) * 0.46)
			var t := Vector3(cos(m) * 0.56, 0.58, sin(m) * 0.56)
			PropFx.face(st, [p, q, t], gold)
			PropFx.face(st, [q, p, t], PropFx.paint("B87A1A", 0.1))
			PropFx.box(st, t, Vector3.ONE * 0.09, PropFx.paint("E8F6A0", 0.9))
			PropFx.box(st, Vector3(cos(m) * 0.50, 0.085, sin(m) * 0.50), Vector3.ONE * 0.08, PropFx.paint("8E4FC0" if i % 2 else "9FBE3E", 0.7)))


## A sprig of dill one unit tall.
static func dill() -> ArrayMesh:
	return PropFx.made("king_dill", func(st: SurfaceTool) -> void:
		var stem := PropFx.paint("7E9A2A", 0.1)
		var leaf := PropFx.paint("B4CC50", 0.35)
		PropFx.box(st, Vector3(0, 0.45, 0), Vector3(0.035, 0.95, 0.035), stem, 0.4)
		for i in 9:
			var y := 0.25 + 0.08 * i
			var w := 0.36 * (1.12 - y)
			var turn := Basis(Vector3.UP, i * 1.2)
			for s in [-1.0, 1.0]:
				var a := turn * Vector3(0, y, 0.012)
				var b := turn * Vector3(s * w, y + w * 0.7, 0)
				var c := turn * Vector3(0, y + 0.035, -0.012)
				PropFx.face(st, [a, b, c], leaf)
				PropFx.face(st, [c, b, a], leaf))


## A jar's gold lid, one unit wide, lying flat on y = 0.
static func lid() -> ArrayMesh:
	return PropFx.made("king_lid", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("D08E1C", 0.08)
		var dark := PropFx.paint("9A5E12", 0.02)
		PropFx.lathe(st, [[0.0, 0.0, dark], [0.48, 0.0, dark], [0.50, 0.02, gold], [0.50, 0.14, PropFx.paint("FFD860", 0.3)], [0.44, 0.19, dark], [0.40, 0.19, gold], [0.0, 0.20, gold]], 22)
		PropFx.lathe(st, [[0.26, 0.205, PropFx.paint("7C9A2A", 0.15)], [0.0, 0.215, PropFx.paint("7C9A2A", 0.15)]], 14))


## A jar's glass, one unit in radius and one tall, open at the neck. UV.y is how
## far up it is (sea_glass.gdshader fills it to a level).
static func jar() -> ArrayMesh:
	return PropFx.made("king_jar", func(st: SurfaceTool) -> void:
		var side := [Vector2(0.90, 0.0), Vector2(0.98, 0.04), Vector2(1.0, 0.12), Vector2(1.0, 0.45), Vector2(1.0, 0.76), Vector2(0.90, 0.86), Vector2(0.64, 0.93), Vector2(0.60, 0.96), Vector2(0.60, 1.0)]
		for i in 28:
			for j in side.size() - 1:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var a := TAU * (i + q.x) / 28.0
					var at: Vector2 = side[j + q.y]
					var before: Vector2 = side[maxi(j + q.y - 1, 0)]
					var after: Vector2 = side[mini(j + q.y + 1, side.size() - 1)]
					var way := (after - before).normalized()
					st.set_normal(Vector3(cos(a) * way.y, -way.x, sin(a) * way.y).normalized())
					st.set_uv(Vector2(0, at.y))
					st.add_vertex(Vector3(cos(a) * at.x, at.y, sin(a) * at.x)))


## A little house of the kingdom, one unit tall, its windows lit.
static func house() -> ArrayMesh:
	return PropFx.made("king_house", func(st: SurfaceTool) -> void:
		var wall := PropFx.paint("FFF0D0", 0.15)
		PropFx.box(st, Vector3(0, 0.3, 0), Vector3(0.36, 0.6, 0.36), wall)
		PropFx.lathe(st, [[0.32, 0.58, PropFx.paint("8E4FC0", 0.15)], [0.14, 0.80, PropFx.paint("6E3494", 0.1)], [0.0, 1.0, PropFx.paint("6E3494", 0.1)]], 8)
		for i in 4:
			var turn := Basis(Vector3.UP, PI / 2.0 * i)
			for y in [0.18, 0.42]:
				var at := Vector3(0, y, 0.185)
				PropFx.face(st, [turn * (at + Vector3(-0.07, -0.07, 0)), turn * (at + Vector3(-0.07, 0.07, 0)), turn * (at + Vector3(0.07, 0.07, 0)), turn * (at + Vector3(0.07, -0.07, 0))], PropFx.paint("FFE27A", 1.0)))


func _splash(root: Node3D, size: float, count := 16, delay := 0.0, at := Vector3(0, 0.15, 0)) -> void:
	Sea.splash(root, BRINE, at, size, count, delay)


func _dills(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, lean := -0.2) -> void:
	Deep.stand(root, dill(), Deep.ring(count, r, Vector3.ONE * tall, lean, delay), life)


## A crown that drops onto someone `high` up, bounces once and fades.
func _crowning(root: Node3D, high: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, crown(), 1, life + delay, high + 2.0, func(_i: int, t: float) -> Transform3D:
		var s := t - delay
		if s <= 0.0:
			return PropFx.GONE
		var fall := 1.3 * maxf(1.0 - s / 0.16, 0.0)
		var hop := 0.16 * absf(sin(clampf((s - 0.16) / 0.2, 0.0, 1.0) * PI)) if s > 0.16 else 0.0
		return Transform3D(Basis(Vector3.UP, s * 1.4) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(s, life, 0.08, 0.2)), Vector3(0, high + fall + hop, 0)))


## A jar closes round someone: glass, brine to the waist, and the lid on top.
func _jar(root: Node3D, r: float, tall: float, life: float, kingdom := false) -> void:
	var glass := Sea._timed(root, jar(), Sea.GLASS, life, {"level": 0.58, "water": BRINE[1], "rim": BRINE[2]})
	glass.scale = Vector3(r, tall, r)
	StrandFx.up(root, StrandFx.hoop(), GLOW, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, 0.08, 0)), 0.0, 0.10], [Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, tall * 0.55, 0)), 0.05, 0.08], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.62), Vector3(0, tall * 0.97, 0)), 0.1, 0.10]], life, {"taper": 0.0})
	Sea.bubbles(root, BRINE[2], 14, r * 0.85, tall * 0.8, minf(life, 1.1), 0.12)
	PropFx.play(root, lid(), 1, life, tall + 2.5, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / 0.24, 0.0, 1.0)
		var up := tall + 0.9 * (1.0 - k * k)
		if life - t < 0.25:
			up += 3.0 * (0.25 - life + t)
		return Transform3D(Basis(Vector3.UP, 3.0 * k) * Basis.from_scale(Vector3(1.15 * r, 1.0 * r, 1.15 * r) * PropFx.pop(t, life, 0.08, 0.2)), Vector3(0, up, 0)))
	if kingdom:
		_town(root, 7, r * 1.12, 0.42, life)


## Houses of the kingdom that pop up in a ring, all their windows lit.
func _town(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	Deep.stand(root, house(), Deep.ring(count, r, Vector3.ONE * tall, 0.0, delay, 0.3, 0.3), life, 0.2, 0.25)


## What the loops of sunfire were: jets of brine that arch up and fall back.
func _loops(root: Node3D, count: int, r: float, wide: float, tall: float, life: float, _colors := SUN, delay := 0.0, turn := 0.0, width := 0.36) -> void:
	var parts := []
	for i in count:
		var a := TAU * i / count + turn + 0.5 * RiseFx.odd(i * 3)
		var way := Vector3(sin(a), 0, cos(a))
		var stand := Basis(Vector3.UP, a + 0.6 * (RiseFx.odd(i + 5) - 0.5)) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.35)
		stand *= Basis.from_scale(Vector3(wide, 1, tall * (1.0 - 0.45 * maxf(way.z, 0.0)) * (0.75 + 0.5 * RiseFx.odd(i))))
		parts.append([Transform3D(stand, way * r), delay + 0.05 * RiseFx.odd(i * 7), width * 0.6])
	StrandFx.up(root, StrandFx.arc(PI), GLOW, parts, life, {"swell": Vector2(0.35, 1.1), "wriggle": 0.05, "beads": 4.0, "bead_speed": 3.0, "taper": 0.3})


func _toss(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, delay := 0.0) -> void:
	Deep.toss(root, pickle(), count, at, out, up, size, 0.85, delay)
	Deep.toss(root, slice(), count + 2, at, out * 1.1, up * 0.9, size * 0.6, 0.85, delay)
	if f > 0:
		Deep.toss(root, crown(), 1 + f, at, out * 0.9, up * 1.1, size * 0.8, 0.9, delay)


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"intercept":
			_lasso(root, 0.95 * sc, 2.15 * sc, 0.6)
			_splash(root, 0.8 * sc)
			_dills(root, 5, 0.75 * sc, 0.9 * sc, 0.55)
		"solar_flare":
			# The lid pops.
			_splash(root, 1.0 * sc, 20, 0.05)
			Sea.bubbles(root, BRINE[2], 18, 0.8 * sc, 1.8 * sc, 0.8)
			PropFx.play(root, lid(), 1, 0.8, 4.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3(0.3, 0.2, 1).normalized(), t * 9.0) * Basis.from_scale(Vector3.ONE * 0.75 * sc * PropFx.pop(t, 0.8, 0.05, 0.2)), Vector3(0.9 * t, 1.6 * sc + 4.2 * t - 5.0 * t * t, -0.3 * t)))
		"docking_burn":
			Sea.pool(root, BRINE, 1.5 * sc, 0.95, {"thick": 0.75, "spread": 0.3})
			_splash(root, 0.8 * sc, 12)
			_dills(root, 6, 0.95 * sc, 1.0 * sc, 0.7)
		"red_giant":
			_lasso(root, 1.1 * sc, 2.2 * sc, 0.7)
			Sea.pool(root, BRINE, 2.0 * sc, 1.2, {"thick": 0.8, "spread": 0.35})
			_splash(root, 1.2 * sc, 22)
			_loops(root, 5, 0.7 * sc, 0.45 * sc, 1.6 * sc, 0.7)
			_crowning(root, 2.35 * sc, 0.7 * sc, 0.9)
			if f == 2:
				_town(root, 9, 1.3 * sc, 0.6 * sc, 1.0)
		_:
			_crowning(root, 2.35 * sc, 0.55 * sc, 0.7)
			Sea.bubbles(root, BRINE[2], 10, 0.6 * sc, 1.5 * sc, 0.7)
	if f > 0 and rec.ground != "binary_lock":
		StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.1, 0)), 0.0, 0.16]], 0.5, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "beads": 7.0})


func _lasso(root: Node3D, r: float, high: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), TWINE, [[Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), 0.0, 0.075]], life, {"braid": 30.0, "taper": 0.0, "spin": 11.0, "swell": Vector2(0.5, 1.1)})
	PropFx.play(root, pickle(), 1, life, r + high, func(_i: int, t: float) -> Transform3D:
		var a := -11.0 * t
		return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 1.4) * Basis.from_scale(Vector3.ONE * 0.42 * PropFx.pop(t, life)), Vector3(cos(a) * r, high + 0.12 * sin(a), sin(a) * r)))


func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	var pet := _pet(u)
	if pet == null:
		return
	var f := _f(rec)
	match rec.ground:
		"intercept":
			StrandFx.cord(u, pet, 0.4, GLOW, TWINE, 0.2)
			var at := AbilityFx.spawn_root(Vector3(pet.global_position.x, 0, pet.global_position.z), 1.3)
			if at != null:
				_splash(at, 1.0, 16, 0.2)
				_dills(at, 5, 0.6, 0.8, 0.5, 0.18, -0.5)
			# He goes over like a cork out of a jar, brine behind him.
			var ride := AbilityFx.Follow.new()
			ride.target = pet
			ride.offset = Vector3(0, 0.55, 0)
			ride.face_motion = true
			ride.max_time = maxf(float(ev.get("dl", 0.25)), 0.1) + 0.45
			ride.linger = 0.7
			if AbilityFx.spawn_into_world(ride, pet.global_position + ride.offset):
				var seen := PilotFx.Seen.new()
				seen.unit = pet
				ride.add_child(seen)
				RayFx.light(ride, GLOW, [[Vector3(0, 0, 0.2), Vector3(0, 0.1, -2.4), 0.8, 0.12], [Vector3(0.2, -0.1, 0), Vector3(0.35, 0.2, -1.8), 0.4, 0.14], [Vector3(-0.2, -0.1, 0), Vector3(-0.35, 0.2, -1.8), 0.4, 0.14]], 60.0, {"flow": 9.0, "foot": 0.1, "tip": 0.7, "taper": -0.2, "boil": 1.2})
				PilotFx.path(ride, 0.8, func(root: Node3D, _way: Vector3, n: int) -> void:
					_splash(root, 0.6, 7)
					Deep.toss(root, slice(), 2, Vector3(0, 0.4, 0), 1.2, 2.0, 0.3, 0.7)
					if f > 0 and n % 2 == 0:
						Deep.toss(root, crown(), 1, Vector3(0, 0.5, 0), 1.0, 2.6, 0.34, 0.8), 0.9)
		"red_giant":
			_reign(pet, f, float(ev.get("dl", 0.4)), clampf(float(ev.get("dur", 8.0)), 1.0, 12.0), float(ev.get("ar", 2.0)))


## Red Giant: the Pickler is crowned, and brine and the royal household keep
## close to him for as long as he stays big.
func _reign(pet: Node3D, f: int, wait: float, long: float, r: float) -> void:
	var on := Giant.new()
	on.grace = wait + 0.4
	on.add_to_group("ability_fx")
	pet.add_child(on)
	var rings := []
	for i in 4:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, 0.15 + 0.4 * i, 0)), 0.04 * i, 0.24])
	StrandFx.up(on, StrandFx.hoop(), GOLD if f > 0 else GLOW, rings, maxf(wait, 0.2) * 0.9, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
	_splash(on, r * 0.8, 26, wait)
	_toss(on, f, 5, Vector3(0, 0.5, 0), 3.0, 4.5, 0.45, wait)
	_loops(on, 8, r * 0.42, r * 0.28, r * 0.9, 0.9, GIANT, wait, 0.0, 0.42)
	_dills(on, 8, r * 0.55, r * 0.6, 1.4, wait)
	if f == 2:
		_town(on, 8, r * 0.62, 0.6, 1.8, wait + 0.1)
	# Brine light licks round him for as long as it lasts.
	on.corona = FlameFx.light(on, GLOW, FlameFx.ring(8, r * 0.36, r * 0.20, r * 0.26, wait + 0.4), maxf(long, 6.0), Vector2.ZERO, false)
	PilotFx.beat(on, 0.9, INF, 1.4, func(at: Node3D, n: int) -> void:
		Sea.bubbles(at, BRINE[2], 8, r * 0.5, 1.5, 1.0)
		_loops(at, 2, r * 0.38, r * 0.2, r * 0.5, 0.75, SUN, 0.0, 1.9 * n, 0.3)
		if n % 2 == 0:
			_dills(at, 3 + f, r * 0.5, r * 0.4, 1.0)
		elif f == 2:
			_town(at, 5, r * 0.55, 0.45, 1.2)
		if f > 0 and n % 3 == 0:
			Deep.toss(at, crown(), 2, Vector3(0, 1.0, 0), 1.6, 3.0, 0.3, 0.9), wait + 0.8)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := _f(rec)
	match rec.ground:
		"solar_flare":
			# Shaken up: he fizzes.
			_loops(root, 7, 0.55 * sc, 0.42 * sc, 1.3 * sc, 0.7)
			_splash(root, 0.9 * sc, 18)
			Sea.bubbles(root, BRINE[2], 20, 0.8 * sc, 1.9 * sc, 0.9)
			if f > 0:
				_crowning(root, 1.5 * sc, 0.6 * sc, 0.9)
			var on := PilotFx.held(u, 5.2)
			if on != null:
				PilotFx.beat(on, 0.7, 4.5, 1.1, func(at: Node3D, n: int) -> void:
					Sea.bubbles(at, BRINE[2], 7, 0.6 * sc, 1.3 * sc, 0.8)
					_loops(at, 2, 0.45 * sc, 0.3 * sc, 0.75 * sc, 0.6, SUN, 0.0, 1.3 * n, 0.28)
					if n % 2 == 0:
						Deep.toss(at, slice(), 2 + f, Vector3(0, 0.6, 0), 1.2, 2.4, 0.26, 0.7), 0.4)
			return true
		"docking_burn":
			# Pickled for keeping: the jar is the shield.
			_jar(root, 0.92 * sc, 1.75 * sc, 0.95, f == 2)
			_splash(root, 0.7 * sc, 12)
			if f > 0:
				StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 1.72 * sc, 0)), 0.2, 0.12]], 0.75, {"taper": 0.0})
			if AbilityFx._ok(src) and u != src:
				StrandFx.cord(src, u, 0.7, GLOW, TWINE, 0.22)
			return true
	return false


## A wet crunch.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	var big := 1.35 if rec.ground == "red_giant" else 1.0
	_splash(feet, 1.0 * sc * big, 20, 0.0, Vector3(0, 0.5, 0))
	_toss(feet, f, 4, Vector3(0, 0.6, 0), 2.4, 3.8, 0.42 * sc * big)
	_loops(feet, 5, 0.6 * sc, 0.4 * sc, 1.1 * sc * big, 0.55)
	Sea.pool(feet, BRINE, 1.2 * sc * big, 0.9, {"thick": 0.75, "spread": 0.2})


## Binary Lock pays out: the target is jarred, and the lid goes on.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(target)
	_jar(root, 0.8 * sc, 1.9 * sc, 0.7, f == 2)
	_splash(root, 0.9 * sc, 16, 0.2)
	if f > 0:
		Deep.toss(root, crown(), 2 + f, Vector3(0, 1.4, 0), 1.8, 3.2, 0.34, 0.8, 0.2)
	return true


## Basic attack: whatever his scepter throws bursts like a ripe pickle.
func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	var f := _f(rec)
	_splash(root, 0.5, 10, 0.0, Vector3.ZERO)
	Deep.toss(root, slice(), 3, Vector3.ZERO, 1.8, 2.4, 0.26, 0.55)
	HandShots.burst(root, GOLD if f > 0 else GLOW, 7, 0.55, 0.13, 0.24, 0.0)
	if f == 2:
		_crowning(root, 0.75, 0.32, 0.4)
	return true


# ---------------------------------------------------------- leaving, dying

## The lid is on and the jar has been carried off (the model's own recall):
## what slopped over the rim, a slice or two, and the smell of dill.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	Sea.pool(root, BRINE, 0.9 * sc, 1.5, {"thick": 0.8, "spread": 0.15})
	StrandFx.up(root, StrandFx.hoop(), GOLD if f > 0 else GLOW, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(0, 0.1, 0)), 0.0, 0.10]], 1.0, {"taper": 0.0})
	_splash(root, 0.5 * sc, 10, 0.05, Vector3(0, 1.2, 0))
	Deep.toss(root, slice(), 3, Vector3(0, 1.4, 0), 0.8, 1.0, 0.32, 1.1)
	_dills(root, 4 + f, 0.7 * sc, 0.7 * sc, 1.2, 0.15)
	if f == 2:
		_town(root, 7, 0.85 * sc, 0.4 * sc, 1.2, 0.1)
	return true


## His crown falls and he goes flat at 0.88 s (the model's own death): that is
## the splash. His brine spreads, and the last bubbles come up when he is gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 0.84, func() -> void:
		_splash(root, 0.75 * sc, 16)
		Deep.toss(root, slice(), 3, Vector3(0, 0.3, 0), 1.6 * sc, 2.0, 0.3, 0.8)
		Sea.pool(root, BRINE, 1.2 * sc, 2.0, {"thick": 0.8, "spread": 0.3}))
	MomentKit.later(root, 1.6, func() -> void:
		_splash(root, 0.6 * sc, 10)
		_dills(root, 5 + f, 0.75 * sc, 0.8 * sc, 1.1, 0.05)
		Sea.bubbles(root, BRINE[2], 12, 0.8 * sc, 1.0 * sc, 1.1)
		if f == 2:
			_town(root, 6, 0.8 * sc, 0.4 * sc, 1.0, 0.1))
	return true
