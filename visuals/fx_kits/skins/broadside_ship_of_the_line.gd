extends "res://visuals/fx_kits/broadside.gd"
## Ship Of The Line (Broadside): paper boats and splashes, then a frigate's
## round shot, splinters and white powder smoke, then a first rate's whole
## lines of gun flashes in gold spray. Waves roll with Rolling Barrage.

const Guns := preload("res://visuals/fx_kits/skins/gunnery.gd")
const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const WATER := [Color("1F5F58"), Color("74C8B4"), Color("F8FFF6")]
const FOAM := ["3E8F80", "BFF0E0", "FFFFFF"]
const POWDER := ["B4641A", "FFC65C", "FFF8E0"]
const WHITE := [Color("9C978C"), Color("FFFEF8")]
const HULL := Color("6E4A2E")
const LAMP := Color("FFE3A0")
const SPRAY_LOW := Color("D9941F")
const SPRAY := Color("FFE9A6")


func _init() -> void:
	super()
	motes = false
	shader = preload("res://visuals/fx_kits/skins/broadside_ship_of_the_line.gdshader")


func _splash(root: Node3D, at: Vector3, size: float, count := 10, delay := 0.0) -> void:
	Sea.splash(root, WATER, at, size, count, delay)


func _spray(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2, delay := 0.0, aim := Vector3.ZERO) -> void:
	TossFx.fling(root, MomentKit.mesh("star"), SPRAY_LOW, SPRAY, count, at, {"out": out, "up": up, "size": size, "life": 0.8, "heat": 1.6, "gravity": 9.0, "delay": delay, "aim": aim})


func _smoke(root: Node3D, count: int, r: float, size: float, out := 1.6, life := 0.8, delay := 0.0) -> void:
	PuffFx.burst(root, WHITE[0], WHITE[1], PuffFx.ring(count, r, size, out, 0.5, delay), life, 0.42)


## What flies in form `f`: a paper boat, iron, or gilded iron.
static func _round(f: int) -> ArrayMesh:
	return Guns.paper_boat() if f == 1 else Guns.round_shot(f == 3)


static func _ware(f: int) -> Dictionary:
	return Guns.PAPER if f == 1 else Guns.IRONWARE


## One gun going off along +Z: a wet pop, a gun's flash in white smoke, or two
## flashes with gold in them.
func _gun(at: Node3D, k: float, f: int) -> void:
	if f == 1:
		HandShots.hoop(at, FOAM, 0.34 * k, 0.22, 0.12, 0.12)
		Sea.splash(at, WATER, Vector3(0, 0, 0.1), 0.4 * k, 6)
		return
	RayFx.light(at, POWDER, [[Vector3.ZERO, Vector3(0, 0, 1.15) * k, 0.42 * k, 0.0], [Vector3.ZERO, Vector3(0.36, 0.12, 0.5) * k, 0.2 * k, 0.0], [Vector3.ZERO, Vector3(-0.36, 0.12, 0.5) * k, 0.2 * k, 0.0]], 0.17, {"tip": 0.6, "taper": 0.8, "boil": 0.6})
	PuffFx.burst(at, WHITE[0], WHITE[1], HandShots.puffs(4 + 2 * f, 0.36 * k, 0.8, 2.6), 0.8, 0.45, {"grow": 1.9})
	if f == 3:
		HandShots.hoop(at, POWDER, 0.5 * k, 0.26, 0.2, 0.12)
		_spray(at, 6, Vector3.ZERO, 3.2 * k, 1.4, 0.16, 0.0, Vector3.BACK)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Harbor.form(rec)
	match rec.ground:
		"shell_rack":
			_splash(root, Vector3(0, 0.1, 0), 0.4 * sc, 6)
		"gun_deck":
			if f == 1:
				_splash(root, Vector3(0, 0.1, 0), 0.8 * sc, 12)
			else:
				_smoke(root, 5 + 2 * f, 0.5 * sc, 0.55 * sc)
			Sea.pool(root, WATER, 0.9 * sc, 0.7, {"thick": 0.4, "spread": 0.4})
		"fresh_rack":
			_load(root, f, sc)
		"skid_marks":
			_splash(root, Vector3(0, 0.1, 0), 0.7 * sc, 10)
		"firing_table":
			TideFx.wave(root, WATER, 0.5 * sc, (1.5 + 0.35 * f) * sc, (0.35 + 0.1 * f) * sc, 0.8, {"swirl": 0.3, "thick": 0.6})
			if f > 1:
				_smoke(root, 6 + f, 0.7 * sc, 0.7 * sc, 2.2, 0.9, 0.06)
			if f == 3:
				_spray(root, 14, Vector3(0, 0.3, 0), 2.6, 4.2)
		_:
			pass


## Fresh Rack: what she loads climbs round her into the rack.
func _load(root: Node3D, f: int, sc: float) -> void:
	var mesh := _round(f)
	var big := (0.38 if f == 1 else 0.27) * sc
	PropFx.play(root, mesh, 5, 0.85, 3.0, func(i: int, t: float) -> Transform3D:
		var own := clampf((t - 0.05 * i) / 0.55, 0.0, 1.0)
		if own <= 0.0 or own >= 1.0:
			return PropFx.GONE
		var a := TAU * i / 5.0 + own * 4.6
		var r := lerpf(1.0, 0.28, own * own) * sc
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * big), Vector3(sin(a) * r, lerpf(0.15, 1.35, own) * sc, cos(a) * r)), _ware(f))
	var hoops := []
	for i in f + 1:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75) * sc), Vector3(0, (0.12 + 0.42 * i) * sc, 0)), 0.09 * i, 0.12])
	StrandFx.up(root, StrandFx.hoop(), FOAM if f == 1 else POWDER, hoops, 0.45, {"swell": Vector2(1.35, 0.85), "taper": 0.0})
	if f == 1:
		_splash(root, Vector3(0, 0.1, 0), 0.6 * sc, 8)
	elif f == 3:
		_spray(root, 10, Vector3(0, 1.2, 0) * sc, 1.8, 2.6, 0.17, 0.4)


## Both Sides: one paper wave on either side, then two guns run out, then a
## first rate's whole line of them. Rolling Barrage brings her ships up.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := Harbor.form(rec)
	if rec.ground == "skid_marks":
		dash(u, rec)
	var aim := AbilityFx.aim_dir(ev, u)
	var across := Vector3(aim.z, 0.0, -aim.x)
	if rec.ground == "firing_table":
		_fleet(root, aim, f)
	if rec.ground != "gun_deck":
		return
	for side in [1.0, -1.0]:
		var way: Vector3 = across * side
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		var guns: int = [1, 2, 4][f - 1]
		for k in guns:
			var off := (k - (guns - 1) * 0.5) * (0.62 if f == 2 else 0.46)
			var mouth := Node3D.new()
			root.add_child(mouth)
			mouth.position = way * (0.95 if f == 1 else 1.35) + aim * off + Vector3(0, 0.62 if f > 1 else 0.8, 0)
			mouth.basis = face
			if f == 1:
				_gun(mouth, 1.3, f)
			else:
				# A first rate fires from bow to stern.
				MomentKit.later(root, 0.01 + 0.035 * k * (f - 2), _gun.bind(mouth, 1.15 if f == 2 else 0.95, f))
		if f > 1:
			_gunwale(root, face, way * 0.92, 0.95 if f == 2 else 1.25, f)


## A stretch of the ship's side with its guns run out, standing beside her.
func _gunwale(root: Node3D, face: Basis, at: Vector3, wide: float, f: int) -> void:
	var guns: int = [1, 2, 4][f - 1]
	var mesh := PropFx.made("ship_gunwale_%d" % f, func(st: SurfaceTool) -> void:
		var oak := PropFx.paint("7A5434", 0.05)
		var trim := PropFx.paint("FFCF6A" if f == 3 else "E2C08A", 0.45 if f == 3 else 0.12)
		var iron := PropFx.paint("C98B34" if f == 3 else "4A4E57", 0.08)
		var x := wide * 0.5 + 0.28
		for y in [0.30, 0.84]:
			PropFx.box(st, Vector3(0, y, 0), Vector3(x * 2.0, 0.09, 0.09), trim)
		PropFx.box(st, Vector3(0, 0.14, 0), Vector3(x * 1.9, 0.22, 0.06), oak)
		for k in guns + 1:
			var px := (float(k) / guns - 0.5) * 2.0 * (x - 0.06)
			PropFx.box(st, Vector3(px, 0.45, 0), Vector3(0.12, 0.92, 0.10), oak)
		for k in guns:
			var gx := (k - (guns - 1) * 0.5) * (0.62 if f == 2 else 0.46)
			for i in 8:
				var a := TAU * i / 8.0
				var b := TAU * (i + 1) / 8.0
				var c := Vector3(gx, 0.60, 0)
				PropFx.face(st, [c + Vector3(cos(a) * 0.12, sin(a) * 0.12, -0.3), c + Vector3(cos(a) * 0.10, sin(a) * 0.10, 0.34), c + Vector3(cos(b) * 0.10, sin(b) * 0.10, 0.34), c + Vector3(cos(b) * 0.12, sin(b) * 0.12, -0.3)], iron)
				PropFx.face(st, [c + Vector3(cos(a) * 0.10, sin(a) * 0.10, 0.34), c + Vector3(cos(a) * 0.13, sin(a) * 0.13, 0.42), c + Vector3(cos(b) * 0.13, sin(b) * 0.13, 0.42), c + Vector3(cos(b) * 0.10, sin(b) * 0.10, 0.34)], trim))
	Guns.stand(root, mesh, [[Transform3D(face, at), 0.0]], 0.62, Guns.IRONWARE, 0.14)


## Her ships come up out of the swell behind her: a big paper boat, a frigate,
## then two of the line, firing over her head.
func _fleet(root: Node3D, aim: Vector3, f: int) -> void:
	var s := 1.0 if aim.x >= 0.0 else -1.0
	if f == 1:
		var at := Vector3(-0.2 * s, 0, -1.35)
		PropFx.play(root, Guns.paper_boat(), 1, 1.5, 4.0, func(_i: int, t: float) -> Transform3D:
			var k := PropFx.pop(t, 1.5, 0.25, 0.3)
			return Transform3D(Basis(Vector3.UP, PI * 0.5 * s) * Basis(Vector3.RIGHT, 0.13 * sin(t * 7.0)) * Basis.from_scale(Vector3.ONE * 1.7 * maxf(k, 0.01)), at + Vector3(0.4 * s * t, 0.06 * sin(t * 6.0), 0)), Guns.PAPER)
		_splash(root, at, 1.0, 12)
		return
	var places := [[Vector3(-0.3 * s, 0, -1.75), 0.66]] if f == 2 else [[Vector3(1.4 * s, 0, -2.0), 0.72], [Vector3(-2.4 * s, 0, -1.6), 0.62]]
	for i in places.size():
		var at: Vector3 = places[i][0]
		var size: float = places[i][1]
		MomentKit.later(root, 0.01 + 0.16 * i, func() -> void:
			var hull := Node3D.new()
			root.add_child(hull)
			hull.position = at
			hull.rotation.y = PI * 0.5 * s + (0.12 if i == 0 else -0.2) * s
			Sea.ship(hull, HULL, LAMP, 1.8, size)
			Harbor._surface(hull, 0.0, 1.5, 1.8)
			_splash(root, at, 0.9, 10)
			for g in 2 + f:
				var mouth := Node3D.new()
				root.add_child(mouth)
				mouth.position = at + Vector3((g - (1 + f) * 0.5) * 0.85 * size, 0.55 * size, 0.6 * size)
				mouth.rotation.x = -0.35
				MomentKit.later(root, 0.38 + 0.06 * g, _gun.bind(mouth, 0.75, f)))


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Harbor.form(rec)
	var n: int = [3, 3, 5][f - 1]
	var gap := 0.34 if n == 3 else 0.2
	PropFx.play(node, _round(f), n, HandShots.FLIGHT, 3.0, func(i: int, t: float) -> Transform3D:
		var x := (i - (n - 1) * 0.5) * w * gap
		if f == 1:
			return Transform3D(Basis(Vector3.BACK, 0.16 * sin(t * 14.0 + i)) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(x, -0.5 + 0.05 * sin(t * 17.0 + i * 2.0), -0.14 * absf(i - 1)))
		return Transform3D(Basis(Vector3.RIGHT, t * 9.0) * Basis.from_scale(Vector3.ONE * (0.34 if f == 2 else 0.30)), Vector3(x, 0, -0.10 * absf(i - (n - 1) * 0.5))), _ware(f))
	for i in n:
		HandShots.streak(node, FOAM if f == 1 else POWDER, 1.5 + 0.3 * f, 0.3, Vector3((i - (n - 1) * 0.5) * w * gap, -0.4 if f == 1 else 0.0, -0.15), 9.0)
	PathFx.behind(node, 1.2, func(root: Node3D, way: Vector3, k: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized() * ((k % 3) - 1) * w * 0.32
		if f == 1:
			_splash(root, side + Vector3(0, 0.05, 0), 0.5, 6)
			return
		PuffFx.burst(root, WHITE[0], WHITE[1], [[side + Vector3(0, 0.5, 0), Vector3(0, 0.3, 0), 0.8, 0.0], [side * -0.8 + Vector3(0, 0.45, 0), Vector3(0, 0.25, 0), 0.65, 0.04]], 0.9, 0.36)
		if f == 3:
			_spray(root, 3, side + Vector3(0, 0.6, 0), 0.9, 1.4, 0.15), 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := Harbor.form(rec)
	var k := 0.75 if rec.ground == "firing_table" else 1.0
	_splash(root, Vector3(0, -0.3, 0), (0.85 if f == 1 else 0.55) * k * sc, 10)
	if f == 1:
		return
	RayFx.light(root, POWDER, [[Vector3(0, -0.2, 0), Vector3(0.5, 0.7, 0.2) * k, 0.3, 0.0], [Vector3(0, -0.2, 0), Vector3(-0.55, 0.5, 0.2) * k, 0.3, 0.0], [Vector3(0, -0.2, 0), Vector3(0.05, 0.9, -0.2) * k, 0.3, 0.0]], 0.2, {"tip": 0.8, "taper": 0.7, "boil": 0.6})
	Guns.fling(root, Guns.splinter(), 5, Vector3.ZERO, 2.6, 3.4, 0.34 * k, 0.75, Guns.WOOD)
	PuffFx.burst(root, WHITE[0], WHITE[1], PuffFx.ring(5, 0.25 * sc, 0.45 * k * sc, 1.4, 0.6), 0.6, 0.4)
	if f == 3:
		_spray(root, 8, Vector3.ZERO, 2.8, 3.2, 0.18)


## Hard To Port: she goes about, and a bow wave runs off her boots.
func dash(u, rec: Dictionary) -> bool:
	var f := Harbor.form(rec)
	PathFx.dash(u, 0.45, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized() * (1.0 if n % 2 == 0 else -1.0)
		_splash(root, side * 0.2, 0.55 + 0.08 * f, 7)
		StrandFx.up(root, StrandFx.line(), FOAM, [[Transform3D(Basis(Quaternion(Vector3.UP, (way.normalized() - side * 0.45).normalized())) * Basis.from_scale(Vector3(1, 0.7, 1)), side * 0.6 - way.normalized() * 0.4 + Vector3(0, 0.06, 0)), 0.0, 0.14]], 0.6, {"taper": 0.4})
		if f == 3:
			_spray(root, 3, side * 0.2 + Vector3(0, 0.1, 0), 1.6, 2.4, 0.15), 0.9)
	return true


# ---------------------------------------------------------- the basic attack

func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Harbor.form(rec)
	var size: float = [0.48, 0.24, 0.28][f - 1]
	PropFx.play(node, _round(f), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D((Basis(Vector3.BACK, 0.2 * sin(t * 15.0)) if f == 1 else Basis(Vector3.RIGHT, t * 9.0)) * Basis.from_scale(Vector3.ONE * size), Vector3(0, -size * 0.3 if f == 1 else 0.0, 0)), _ware(f))
	HandShots.streak(node, FOAM if f == 1 else POWDER, 0.8 + 0.1 * f, 0.18 + 0.02 * f, Vector3(0, 0, -0.1), 8.0)


func loose(f_: Node3D, rec: Dictionary, _u) -> void:
	_gun(f_, 0.75, Harbor.form(rec))


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := Harbor.form(rec)
	if f == 1:
		Sea.splash(root, WATER, Vector3.ZERO, 0.5, 8)
		return
	HandShots.burst(root, POWDER, 5, 0.45, 0.10, 0.18, -1.0)
	Guns.fling(root, Guns.splinter(), 2 + f, Vector3.ZERO, 1.8, 2.4, 0.24, 0.55, Guns.WOOD)


# --------------------------------------------------- moments from her kit file

func moment(what: String, ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.25))
	var f := Harbor.form(rec)
	var trim: Array = FOAM if f == 1 else POWDER
	match what:
		"shell":
			Guns.reach(root, trim, r, 0.12, 0.3)
			_splash(root, Vector3(0, 0.1, 0), 0.65, 9)
			if f > 1:
				Guns.fling(root, Guns.splinter(), 3 + f, Vector3(0, 0.2, 0), r, 2.8, 0.28, 0.6, Guns.WOOD)
				_smoke(root, 5, r * 0.4, r * 0.4, 1.2, 0.6)
			if f == 3:
				_spray(root, 7, Vector3(0, 0.3, 0), r * 1.4, 2.8, 0.17)
		"last_shell":
			Guns.reach(root, trim, r, 0.2, 0.45)
			TideFx.wave(root, WATER, r * 0.25, r * 0.92, 0.35 + 0.1 * f, 0.6, {"swirl": 0.2, "thick": 0.6})
			_splash(root, Vector3(0, 0.1, 0), 1.2, 18)
			if f == 1:
				# A little boat is left rocking where it burst.
				PropFx.play(root, Guns.paper_boat(), 1, 1.2, 3.0, func(_i: int, t: float) -> Transform3D:
					return Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.35 * sin(t * 11.0) * exp(-1.6 * t)) * Basis.from_scale(Vector3.ONE * 0.8 * maxf(PropFx.pop(t, 1.2), 0.01)), Vector3(0.1, 0.08 + 0.08 * sin(t * 9.0), 0.55)), Guns.PAPER)
				return
			var rays := []
			for i in 5 + 2 * f:
				var a := TAU * i / (5 + 2 * f)
				var way := Vector3(sin(a), 0.5, cos(a)).normalized()
				rays.append([Vector3(0, 0.2, 0) + way * 0.15, way * r * 0.7, 0.34, 0.0])
			RayFx.light(root, POWDER, rays, 0.24, {"tip": 0.85, "taper": 0.7, "boil": 0.5})
			Guns.fling(root, Guns.splinter(), 8 + 2 * f, Vector3(0, 0.3, 0), r * 1.1, 4.4, 0.42, 0.95, Guns.WOOD)
			_smoke(root, 9, r * 0.45, r * 0.55, 2.0, 0.95, 0.03)
			if f == 3:
				_spray(root, 18, Vector3(0, 0.3, 0), r * 1.5, 5.0, 0.24)
		"reload":
			_splash(root, Vector3(0, 0.1, 0), 0.4, 6)
		"loaded":
			if target != null:
				StrandFx.up(root, StrandFx.hoop(), trim, [[Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6)), Vector3(0, 1.0, 0)), 0.0, 0.1]], 0.3, {"swell": Vector2(1.5, 0.9), "taper": 0.0})
		"row":
			_wave(root, ev, f)


## One row of Rolling Barrage: a wave as wide as the lane rolls through with
## paper boats on it, with round shot falling in it, or under a whole line of
## guns.
func _wave(root: Node3D, ev: Dictionary, f: int) -> void:
	var half := float(ev.get("r", 2.5))
	root.basis = Basis(Vector3.UP, atan2(float(ev.get("px", 0.0)), float(ev.get("pz", 1.0))))
	var swell := Node3D.new()
	root.add_child(swell)
	swell.position.z = -1.0
	swell.scale = Vector3(1, 0.05, 1)
	Sea.curl(swell, WATER, half * 1.9, [0.6, 0.7, 0.8][f - 1])
	var tw := swell.create_tween()
	tw.tween_property(swell, "scale:y", 1.0, 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(swell, "position:z", 1.1, 0.8)
	tw.parallel().tween_property(swell, "scale:y", 0.02, 0.35).set_delay(0.45)
	tw.tween_callback(swell.queue_free)
	var n: int = [5, 5, 9][f - 1]
	var smoke := []
	var rays := []
	for i in n:
		var odd := RiseFx.odd(i + int(ev.get("n", 0)) * 5)
		var x := (i - (n - 1) * 0.5) * half * 2.0 * 0.9 / n
		var late := 0.025 * i if f == 3 else 0.02 * absf(i - 2)
		var at := Vector3(x, 0, (odd - 0.5) * 0.7)
		if f == 1 or i % 2 == 0:
			_splash(root, at + Vector3(0, 0.1, 0), 0.85, 7, late)
		if f > 1:
			rays.append([at + Vector3(0, 0.15, -0.2), Vector3((odd - 0.5) * 0.5, 0.9 + 0.35 * odd, 0.75), 0.5 if f == 2 else 0.42, late])
			smoke.append([at + Vector3(0, 0.3, 0), Vector3((odd - 0.5) * 0.9, 1.0, 1.0), 1.05 if f == 2 else 0.85, late + 0.05])
	if f == 1:
		PropFx.play(root, Guns.paper_boat(), 5, 1.1, half + 2.0, func(i: int, t: float) -> Transform3D:
			var odd := RiseFx.odd(i + int(ev.get("n", 0)) * 5)
			var ride := sin(PI * clampf(t / 0.75, 0.0, 1.0))
			return Transform3D(Basis(Vector3.UP, (odd - 0.5) * 0.7) * Basis(Vector3.RIGHT, -0.5 * cos(PI * clampf(t / 0.75, 0.0, 1.0))) * Basis(Vector3.BACK, 0.18 * sin(t * 12.0 + i)) * Basis.from_scale(Vector3.ONE * 0.85 * maxf(PropFx.pop(t, 1.1), 0.01)),
					Vector3((i - 2) * half * 0.40, 0.08 + 0.62 * ride, -0.7 + 1.7 * minf(t / 0.75, 1.0))), Guns.PAPER)
		return
	RayFx.light(root, POWDER, rays, 0.26, {"tip": 0.8, "taper": 0.7, "boil": 0.6})
	PuffFx.burst(root, WHITE[0], WHITE[1], smoke, 1.0, 0.42)
	Guns.fling(root, Guns.splinter(), 9, Vector3(0, 0.3, 0), half * 0.9, 4.6, 0.40, 0.95, Guns.WOOD)
	if f == 2:
		var balls := []
		for i in 5:
			balls.append([Vector3((i - 2) * half * 0.42, 0, 0.0), Vector3(0, 0, 1.4), 2.8 + RiseFx.odd(i), 0.02 * absf(i - 2)])
		Guns.hop(root, Guns.round_shot(), balls, 0.36, 0.95, Guns.IRONWARE)
	else:
		_spray(root, 22, Vector3(0, 0.3, 0), half * 1.2, 5.4, 0.25)


## Rolling Barrage's lane, in sea foam and then in gold.
func show_barrage(zone) -> void:
	super(zone)
	var lane: MeshInstance3D = zone.get_node_or_null("Lane")
	if lane != null and not lane.has_meta("painted"):
		lane.set_meta("painted", true)
		(lane.material_override as ShaderMaterial).set_shader_parameter("color", Color("A8E6D4") if SkinKit.form_shown("broadside", zone) == 1 else Color("FFD070"))


# ------------------------------------------------------- leaving and dying

## She has sailed away into a small point of light: the water closes again.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Harbor.form(rec)
	Sea.pool(root, WATER, (1.0 + 0.1 * f) * sc, 1.4, {"thick": 0.45, "spread": 0.35})
	_splash(root, Vector3(0, 0.2, 0), 0.5 * sc, 6 + 2 * f)
	AbilityFx.flash(root, Vector3(0, 1.5, -0.4) * sc, SPRAY, 0.45 * sc, 0.18)
	_spray(root, 5 + 3 * f, Vector3(0, 1.5, -0.4) * sc, 0.8, 1.2, 0.16)
	return true


## She goes under with her lanterns out: water, then bubbles round the hat.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Harbor.form(rec)
	Sea.pool(root, WATER, 1.4 * sc, VoyagerMoments.BODY_GONE + 1.3, {"thick": 0.5, "spread": 0.9})
	for i in 2:
		_splash(root, Vector3(0, 0.1, 0), (0.35 + 0.06 * f) * sc, 5 + f, [0.7, 1.15][i])
	MomentKit.later(root, 1.55, func() -> void:
		_splash(root, Vector3(0, 0.1, 0), 0.8 * sc, 12)
		Sea.bubbles(root, Color(FOAM[1]), 12, 0.7 * sc, 0.8 * sc, 1.1))
	return true
