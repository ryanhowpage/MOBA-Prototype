extends "res://visuals/fx_kits/mirage.gd"
## Oasis' effects: hot air, then water, then a palace that may be there. Dust
## and shimmer at first, a blue pool and its palms at level 6, white arches
## with gold tops at level 12. Reach and timing are Mirage's own.

## Seconds after death when the pool starts to dry, and when the leaf is down.
const DRIES := 0.26
const AFTER := 1.55
const DRY := [Color("8A6A4C"), Color("F6DDB4")]
## The heat over it: foot, top, brightest.
const HEAT := [["FFDDA8", "8FD8E0", "FFF6E4"], ["BFF0F0", "3FB4DC", "F2FFFF"], ["FFE9B8", "6FD8EC", "FFFFFF"]]
## Lines of light: glow, body, heart.
const LINE := [["C08A3C", "FFDFA0", "FFF8E8"], ["1C86B8", "7FE4F0", "F4FFFF"], ["C88E2C", "FFE08A", "FFFFFF"]]
const POOL := [Color("0B5FA0"), Color("38BCDC"), Color("EAFFFF")]
const BARK := Color("7A5232")
## Kept to the blue side of green, clear of the green team's color.
const PALM := Color("2FA893")

var now := 0


func _form(rec: Dictionary) -> void:
	now = clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Hot air in this form's colors.
func _veil(root: Node3D, rings: Array, life: float, rays := 9.0) -> void:
	super(root, rings, life, rays)
	var veil := root.get_child(-1) as RiseFx.Pieces
	for k in 3:
		veil.mat.set_shader_parameter(["low", "high", "hot"][k], Color(HEAT[now][k]))


func _devil(root: Node3D, r: float, tall: float, life: float) -> void:
	var twist := []
	for i in 2 + mini(now, 1):
		twist.append([Transform3D(Basis(Vector3.UP, TAU * i / (2 + mini(now, 1))) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.05 * i, 0.22])
	StrandFx.up(root, StrandFx.helix(1.3, 0.65), LINE[now], twist, life, {"spin": -5.0, "wisp": 1.0 if now == 0 else 0.3, "draw_time": 0.25, "strength": 0.6})


## Dust off a dry road; from level 6, the splash of the pool as well.
func _sand(root: Node3D, count: int, r: float, size: float, out: float, thick := 0.45) -> void:
	if now == 0:
		PuffFx.burst(root, DRY[0], DRY[1], PuffFx.ring(count, r, size, out, 0.5), 0.9, thick, {"dense": 0.15})
		return
	PuffFx.burst(root, POOL[1].darkened(0.25), POOL[2], PuffFx.ring(count, r, size * 0.8, out, 0.6), 0.7, thick * 0.6, {"dense": 0.1})
	_splash(root, 5 + count / 2, r, out + 0.8)


func _splash(root: Node3D, count: int, r: float, out: float) -> void:
	TossFx.fling(root, MomentKit.mesh("drop"), POOL[1], POOL[2], count, Vector3(0, 0.1, 0), {"ring": r * 0.7, "size": 0.15, "out": out, "up": 3.2, "life": 0.75, "heat": 0.5, "metal": 0.0, "rough": 0.1})


## Rings running out over water.
func _ripples(root: Node3D, r: float, count := 3, delay := 0.0) -> void:
	var rows := []
	for i in count:
		rows.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.22 * i)), Vector3(0, 0.07, 0)), delay + 0.09 * i, 0.09])
	StrandFx.up(root, StrandFx.hoop(), LINE[1], rows, 0.6, {"swell": Vector2(0.25, 1.0), "taper": 0.0})


## Arches of the palace standing in a ring for a moment. `spots` are [where,
## turn, height, delay]; they rise out of the shimmer and sink back.
func _arches(root: Node3D, spots: Array, life: float, reach: float) -> void:
	PropFx.play(root, arch(), spots.size(), life + 0.5, reach + 2.0, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var u: float = t - s[3]
		if u <= 0.0 or u >= life:
			return PropFx.GONE
		var up := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(life - 0.25, life, u))
		var thin := 1.0 + 0.03 * sin(u * 7.0 + i)
		return Transform3D(Basis(Vector3.UP, s[1]) * Basis.from_scale(Vector3(thin, maxf(up, 0.01), 1.0) * float(s[2])), s[0]), {"glow": 0.9, "rough": 0.35})


func _hall(count: int, r: float, tall: float, step := 0.03) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		out.append([Vector3(sin(a), 0, cos(a)) * r, a, tall * (0.7 if cos(a) > 0.3 else 1.0), step * i])
	return out


## Palm leaves opening round someone.
func _palms(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	GrowFx.up(root, GrowFx.palm(), BARK, PALM, GrowFx.ring(count, r, Vector3.ONE * tall, 0.15, 0.0, 0.3).filter(func(p) -> bool: return p[0].origin.z < r * 0.6), life, {"soft": true, "solid": 0.85, "waver": 0.03, "glow": 0.5, "sprout": 0.3, "sway": 0.05})


func _grow(root: Node3D, sc: float, big := 1.0) -> void:
	if now > 0:
		_ripples(root, 1.1 * sc * big)
	if now == 2:
		_arches(root, _hall(5, 0.95 * sc * big, 1.5 * sc * big), 0.75, sc * big)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_form(rec)
	super(root, rec, sc)
	match rec.ground:
		"heat_haze", "twinned", "heat_fade":
			_grow(root, sc)
		"oasis":
			_grow(root, sc, 1.2)
			if now > 0:
				_palms(root, 4, 0.8 * sc, 1.3 * sc, 0.9)
		_:
			if now > 0:
				_ripples(root, 0.9 * sc, 2)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	_form(rec)
	if rec.ground == "twinned":
		rec["quiet"] = true
		var at := AbilityFx.spawn_root(_between(u), 1.3)
		if at != null:
			_veil(at, [[1.9 * sc, 2.5 * sc, 0.0, 0.95], [1.2 * sc, 2.9 * sc, 0.05, 0.7]], 1.0)
			_sand(at, 14, 1.5 * sc, 1.25 * sc, 0.7, 0.65)
			_devil(at, 1.6 * sc, 2.0 * sc, 0.9)
			_grow(at, sc, 1.5)
	else:
		_veil(root, [[0.8 * sc, 2.7 * sc, 0.0, 1.0], [1.15 * sc, 1.6 * sc, 0.08, 0.8]], 1.55)
		GrowFx.shine(root, Color(LINE[now][1]), 1.2 * sc, 1.4, 0.4)
		_devil(root, 0.95 * sc, 1.9 * sc, 1.1)
		_sand(root, 9, 0.8 * sc, 0.7 * sc, 0.6)
		_grow(root, sc)
		if now > 0:
			_palms(root, 3 + now, 0.85 * sc, 1.35 * sc, 1.3)
		if AbilityFx._ok(src) and src != u:
			StrandFx.cord(src, u, 0.6, LINE[now], [], 0.4)
	return true


func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	_form(rec)
	_veil(root, [[0.7 * sc, 2.2 * sc, 0.0, 0.75], [1.0 * sc, 1.1 * sc, 0.1, 0.5]], life + 0.3)
	var dust: Color = DRY[1] if now == 0 else POOL[2]
	AbilityFx.particles(root, {"tex": "smoke" if now == 0 else "dot", "col": Color(dust, 0.4 if now == 0 else 0.8), "add": now > 0, "ring": [0.2, 0.6 * sc], "pos": Vector3(0, 0.15, 0), "amount": 16 + 4 * now, "life": 0.7,
		"speed": 0.7, "dir": Vector3.UP, "spread": 50.0, "size": 0.32 if now == 0 else 0.09, "grow": 1.6 if now == 0 else 1.0, "world": true})


func save(root: Node3D, sc: float) -> void:
	super(root, sc)
	_grow(root, sc, 1.2)


func feedback(root: Node3D, sc: float) -> void:
	RayFx.light(root, LINE[now], [[Vector3(0, 0.1, 0), Vector3(-0.5, 1.5, 0) * sc, 0.4 * sc, 0.0], [Vector3(0, 0.1, 0), Vector3(0.5, 1.3, 0.1) * sc, 0.4 * sc, 0.03], [Vector3(0, 0.1, 0), Vector3(0, 1.8, -0.2) * sc, 0.45 * sc, 0.01]], 0.4, {"boil": 0.7, "tip": 0.8, "taper": -0.4})
	_sand(root, 6, 0.4 * sc, 0.6 * sc, 1.2)


func vanish(root: Node3D) -> void:
	super(root)
	if now > 0:
		_ripples(root, 0.8, 2)


## Oasis: the pool with palms round it. At level 6 it is deeper and greener,
## at level 12 the palace stands along its far shore.
func dress(dome, root: Node3D, rec: Dictionary) -> bool:
	if not dome is VisionDome:
		return false
	_form(rec)
	var r: float = dome.radius
	var last := maxf(dome.duration, 0.4)
	_veil(root, [[r * 0.97, 1.5, 0.0, 0.8]], last, 30.0)
	_veil(root, [[r * 0.5, 2.6, 0.0, 0.35]], 1.0, 14.0)
	var palms := []
	var rows := [[-2.75, 1.0], [-1.95, 0.8], [2.8, 0.95], [2.1, 0.78], [PI, 0.7], [-2.35, 0.7], [2.45, 0.66]]
	for p: Array in rows.slice(0, 3 + 2 * now):
		var at := Vector3(sin(p[0]), 0, cos(p[0])) * r * 0.9
		palms.append([Transform3D(Basis(Vector3.UP, p[0]) * Basis.from_scale(Vector3.ONE * r * 0.78 * p[1]), at), 0.1 + 0.12 * RiseFx.odd(palms.size()), 0.10])
	GrowFx.up(root, GrowFx.palm(), BARK, PALM, palms, last, {"soft": true, "solid": 0.88, "waver": 0.03, "glow": 0.5, "sprout": 0.45, "sway": 0.05})
	var reeds := GrowFx.ring(24 + 12 * now, r * 0.88, Vector3(1.5, 0.85, 1.5), 0.25, 0.05, 0.8).filter(func(p) -> bool: return p[0].origin.z < r * 0.2)
	GrowFx.up(root, GrowFx.blade(), PALM.darkened(0.35), DRY[1], reeds, last, {"soft": true, "waver": 0.03, "glow": 0.5, "sway": 0.10, "sprout": 0.35})
	if now == 2:
		var spots := []
		for i in 7:
			var a := lerpf(PI * 0.66, PI * 1.34, i / 6.0)
			var way := Vector3(sin(a), 0, cos(a))
			spots.append([way * r * 0.98, a, r * (0.75 if i % 2 == 1 else 0.55), 0.06 * absf(i - 3)])
		_arches(root, spots, last, r)
	for k in maxi(1, roundi(last / 1.1)):
		_ripples(root, r * 0.85, 2 + now, 1.1 * k)
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.2, 1.1, 0.8, 0.9), "ring": [0.2, r * 0.75], "pos": Vector3(0, 0.1, 0), "amount": 10 + 8 * now, "life": 1.3,
		"speed": 0.5, "dir": Vector3.UP, "spread": 10.0, "size": 0.18})
	_sand(root, 16, r * 0.8, 1.2, 1.0, 0.5)
	return true


## Basic attack: a spark of the lantern in blown dust, then in a twist of
## water, then a small gold star with both round it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	_form(rec)
	OrbFx.hang(node, OrbFx.SUN, LINE[0] if now == 0 else LINE[2], [[Vector3(0, 0, 0.2), 0.13 + 0.03 * now, 0.0]], HandShots.FLIGHT, {"boil": 1.0, "reach": 2.2})
	HandShots.streak(node, LINE[now], 1.0 + 0.15 * now, 0.34, Vector3(0, 0, 0.2))
	for i in 1 + now:
		StrandFx.up(node, StrandFx.helix(1.1, 1.5), LINE[mini(now, 1)],
			[[Transform3D(HandShots.BACK * Basis(Vector3.UP, TAU * i / (1 + now)) * Basis.from_scale(Vector3(0.15, 1.1, 0.15)), Vector3(0, 0, 0.12)), 0.0, 0.16]], HandShots.FLIGHT, {"spin": 9.0, "wisp": 0.6 if now == 0 else 0.1})


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	_form(rec)
	for i in 1 + mini(now, 1):
		HandShots.hoop(at, LINE[now], 0.32 + 0.12 * i, 0.28, 0.1 + 0.12 * i)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_form(rec)
	if now == 0:
		PuffFx.burst(root, DRY[0], DRY[1], HandShots.puffs(6, 0.32, 1.5, 0.7), 0.45, 0.4, {"dense": 0.15})
	else:
		TossFx.fling(root, MomentKit.mesh("drop"), POOL[1], POOL[2], 6 + 3 * now, Vector3.ZERO, {"size": 0.12, "out": 2.2, "up": 2.0, "life": 0.5, "heat": 0.5, "metal": 0.0, "rough": 0.1})
	HandShots.burst(root, LINE[now], 5 + now, 0.45, 0.13, 0.26, -0.6)


## They have walked in through a wall. The palace wavers once, and it is air.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_form(rec)
	_veil(root, [[0.7 * sc, 2.6 * sc, 0.0, 1.1], [1.1 * sc, 1.7 * sc, 0.07, 0.7]], 1.2)
	_sand(root, 7, 0.5 * sc, 0.7 * sc, 0.7)
	if now > 0:
		_ripples(root, 1.0 * sc)
	return true


## The water dries up as they reach for it. When the leaf is down, dust turns once round
## where it lay.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_form(rec)
	var form := now
	MomentKit.later(root, DRIES, func() -> void:
		now = form
		if form > 0:
			_ripples(root, 1.0 * sc, 3)
		_veil(root, [[0.7 * sc, 1.9 * sc, 0.0, 0.8]], 0.9))
	MomentKit.later(root, AFTER, func() -> void:
		now = form
		PuffFx.burst(root, DRY[0], DRY[1], PuffFx.ring(9, 0.6 * sc, 0.6 * sc, -0.3, 0.4), 1.1, 0.4, {"dense": 0.15})
		_devil(root, 0.7 * sc, 0.9 * sc, 1.1))
	return true


# ----------------------------------------------------------------- shapes

## One arch of the palace, a unit tall, facing out along +Z: two pale columns,
## a pointed arch with a lit edge, and a gold dome over it.
static func arch() -> ArrayMesh:
	return PropFx.made("oasis_arch", func(st: SurfaceTool) -> void:
		var stone := PropFx.paint("F4F8F6", 0.3)
		var shade := PropFx.paint("A9D9E4", 0.25)
		var gold := PropFx.paint("F2BE4A", 0.5)
		for s in [-1.0, 1.0]:
			PropFx.lathe(st, [[0.05, 0.0, gold], [0.05, 0.03, stone], [0.032, 0.05, stone], [0.03, 0.42, gold], [0.048, 0.45, shade], [0.0, 0.47, shade]], 8, 0.0, TAU, Vector3(0.24 * s, 0, 0))
		var inner := []
		for i in 9:
			var a := PI * i / 8.0
			inner.append(Vector2(cos(a) * 0.20, 0.46 + sin(a) * 0.17 + 0.07 * maxf(0.0, 1.0 - absf(i - 4) / 2.0)))
		for i in 8:
			var p: Vector2 = inner[i]
			var q: Vector2 = inner[i + 1]
			PropFx.sheet(st, PackedVector2Array([p, Vector2(lerpf(0.29, -0.29, i / 8.0), 0.74), Vector2(lerpf(0.29, -0.29, (i + 1) / 8.0), 0.74), q]), 0.06, stone, Vector3.ZERO, PropFx.paint("BFF6FA", 1.0))
		PropFx.box(st, Vector3(0, 0.755, 0), Vector3(0.62, 0.03, 0.09), gold)
		PropFx.lathe(st, [[0.10, 0.77, shade], [0.10, 0.80, gold], [0.125, 0.84, gold], [0.11, 0.89, gold], [0.05, 0.94, gold], [0.012, 0.965, gold], [0.0, 1.0, gold]], 10))
