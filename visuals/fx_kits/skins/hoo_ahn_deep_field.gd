extends "res://visuals/fx_kits/hoo_ahn.gd"
## Deep Field (Flagship). Form 1 fires a flashlight's beam and stars of chalk
## dust. Form 2 fires stars that thin gold lines join, as on a chart. Form 3
## fires small galaxies, and light bends round its shots.
## There is one instance of this script for each form (SkinKit.effects).

const Siege := preload("res://visuals/fx_kits/skins/siege.gd")
const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
const M := preload("res://visuals/fx_kits/skins/myths.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["B07A22", "FFD27C", "FFFAEA"]
const WHITE := ["C9B4FF", "FFF6DC", "FFFFFF"]
const VIOLET := ["5530B8", "A584F6", "F1EAFF"]
const CHALK := [Color("8A8494"), Color("F6F1E6")]
const HAZE := [Color("2E2546"), Color("B4A2DC")]
const NIGHT := Color("2B2150")

## The form it draws, 0 to 2.
var f := 0


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/hoo_ahn_deep_field.gdshader")
	motes = false


func bind_skin_form(form: int) -> void:
	f = clampi(form, 1, 3) - 1


# ------------------------------------------- the same pieces, of other stuff

static func _star_mesh(k: int) -> ArrayMesh:
	return Orbits.star(0 if k % 3 else 2)


func _toss(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24, life := 0.8, delay := 0.0, way := Vector3.ZERO) -> void:
	Presses.toss(root, _star_mesh(1), ceili(count * 0.7), at, out, up, size, life, delay, {"glow": 1.8}, way)
	Presses.toss(root, _star_mesh(0), ceili(count * 0.3), at, out, up, size * 0.8, life, delay, {"glow": 1.8}, way)


func _dust(root: Node3D, count: int, r: float, size: float, out: float, life := 0.7, delay := 0.0) -> void:
	var c: Array = CHALK if f == 0 else HAZE
	PuffFx.burst(root, c[0], c[1], PuffFx.ring(count, r, size, out, 0.35, delay), life, 0.42 if f == 0 else 0.34, {"glow": 0.2 * f})


func _chips(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	_toss(root, count, at, opts.get("out", 3.0), opts.get("up", 3.4), float(opts.get("size", 0.24)) * 1.1, opts.get("life", 0.65), 0.0, opts.get("aim", Vector3.ZERO))


## Pieces of the night stand up out of the floor, each with a lit edge.
func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab() if f == 0 else RiseFx.crystal(), NIGHT if f > 0 else Color("4C4468"), Color(GOLD[1]) if f < 2 else Color(VIOLET[2]), RiseFx.ring(count, r, size if f == 0 else size * Vector3(0.55, 1.25, 0.55), 0.55, delay), life, 0.7, 0.8)


func _hoop(root: Node3D, r: float, wide: float, life: float, colors := FIRE, delay := 0.0) -> void:
	super(root, r, wide, life, WHITE if colors == HOT else GOLD, delay)


## Light out of the barrel: a flashlight's cone, a lens flare, a small galaxy.
func _muzzle(at: Node3D, k: float, colors := FIRE) -> void:
	RayFx.light(at, GOLD if f < 2 else WHITE, [[Vector3.ZERO, Vector3(0, 0, 1.7 * k), 0.95 * k, 0.0], [Vector3.ZERO, Vector3(0, 0, 1.2 * k), 0.4 * k, 0.0]], 0.22, {"foot": 0.05, "tip": 0.7, "taper": -0.7, "flow": 0.0, "power": 0.8})
	Orbits.stars(at, Vector3(0, 0, 0.3 * k), Color(GOLD[1]) if colors != HOT else Color(GOLD[2]), 6 + 4 * f, 2.6 * k, 0.16, 0.45)
	if f == 0:
		PuffFx.burst(at, CHALK[0], CHALK[1], HandShots.puffs(6, 0.42 * k, 0.8, 1.8), 0.65, 0.42)
	else:
		HandShots.hoop(at, GOLD if f == 1 else VIOLET, 0.55 * k, 0.28, 0.25, 0.13)
		HandShots.hoop(at, GOLD, 0.35 * k, 0.32, 0.55, 0.1, 0.04)
	if f == 2:
		Orbits.disc(at, Vector3(0, 0, 0.35 * k), 0.75 * k, 0.4, Basis.IDENTITY, Orbits.LEAP, {"opens": 0.2, "rate": 7.0, "power": 1.1})


## Stars at `spots`, joined in order by a thin gold line that is drawn from the
## first to the last in `secs`.
func _chart(root: Node3D, spots: Array, size: float, life: float, secs := 0.16, delay := 0.0) -> void:
	var lines := []
	var n := spots.size()
	for i in n - 1:
		lines.append([spots[i], spots[i + 1], delay + secs * i / n])
	M.taut(root, GOLD, lines, life - secs - delay, 0.085, {"taper": 0.0, "draw_time": secs / n})
	PropFx.play(root, Orbits.star(0), n, life, 12.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay - secs * i / n, life - secs - delay)
		if k <= 0.0:
			return PropFx.GONE
		return Transform3D(Orbits.FACING * Basis(Vector3.BACK, 0.5 * sin(t * 5.0 + i)) * Basis.from_scale(Vector3.ONE * size * k * (0.8 + 0.5 * RiseFx.odd(i * 5))), spots[i]), {"glow": 2.0})


# ------------------------------------------------------------------- casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"buckshot":
			_dust(root, 5, 0.7 * sc, 0.5 * sc, 1.6, 0.55)
		"tramp":
			_dust(root, 7, 0.7 * sc, 0.5 * sc, 1.8, 0.6)
			E.ring_out(root, GOLD, 1.4 * sc, 1 + f, 0.45, 0.2, 0.05, 0.16)
			_toss(root, 6 + 3 * f, Vector3(0, 0.4 * sc, 0), 2.0, 3.0, 0.2)
		"broken_rings":
			# It leaves the ground on its own light.
			RayFx.light(root, WHITE, [[Vector3(0, 1.0 * sc, 0), Vector3(0, -1.0 * sc, 0), 1.3 * sc, 0.0]], 0.36, {"taper": -0.6, "flow": 2.0, "tip": 0.9, "power": 0.8})
			_dust(root, 11, 0.6 * sc, 0.8 * sc, 3.8, 0.75)
			_toss(root, 8 + 4 * f, Vector3(0, 0.2, 0), 3.4, 3.4)
			if f > 0:
				Orbits.disc(root, Vector3(0, 0.12, 0), 1.5 * sc, 0.55, Orbits.FLAT, Orbits.LEAP, {"opens": 0.15, "rate": 6.0})
		"range_arc":
			_look_up(root, sc)
		"spades_down":
			_dust(root, 9, 1.0 * sc, 0.6 * sc, 1.6, 0.8, 0.1)
			_hoop(root, 1.5 * sc, 0.12, 0.45, GOLD, 0.1)
			_toss(root, 6 + 4 * f, Vector3(0, 0.3, 0), 2.4, 3.0, 0.2, 0.8, 0.1)
		"turn_over":
			_dust(root, 6, 0.4 * sc, 0.45 * sc, 0.9, 0.6)
			if f > 0:
				E.ring_out(root, VIOLET, 1.3 * sc, 1, 0.5, 0.2, 0.0, 0.14)
		"gun_sight":
			# One star answers.
			var high := Vector3(0, 2.5 * sc, 0)
			Orbits.rays(root, WHITE, high, 6 + 2 * f, 0.6 * sc, 0.16, 0.32)
			M.taut(root, WHITE, [[high, Vector3(0, 0.9 * sc, 0), 0.03]], 0.28, 0.16 + 0.04 * f)
			if f == 2:
				Orbits.swallowed(root, Vector3(0, 1.0 * sc, 0), 1.5 * sc, 9, 0.24, 0.45, 0.6)
		"three_shells":
			_toss(root, 3, Vector3(0, 1.2, 0) * sc, 1.0, 2.6, 0.34)


## Sights Up: the rings of a lens slide into line, up toward one star.
func _look_up(root: Node3D, sc: float) -> void:
	var hoops := []
	for i in 3 + f:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.80 - 0.10 * i, 1, 0.80 - 0.10 * i) * sc), Vector3(0, (0.7 + 0.42 * i) * sc, 0)), 0.05 * i, 0.09 * sc])
	StrandFx.up(root, StrandFx.hoop(), GOLD if f < 2 else VIOLET, hoops, 0.45, {"swell": Vector2(1.35, 0.9), "taper": 0.0})
	var high := Vector3(0, (2.3 + 0.25 * f) * sc, 0)
	Orbits.rays(root, WHITE, high, 6 + 2 * f, 0.5 * sc, 0.14, 0.4, 0.12)
	RayFx.light(root, WHITE, [[high, Vector3(0, 0.6 * sc - high.y, 0), 0.5 * sc, 0.1]], 0.4, {"taper": -0.5, "tip": 0.6, "power": 0.5, "flow": 0.5})


func cone(area, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = area.length
	var half := deg_to_rad(float(area.angle) * 0.5)
	var mouth := Node3D.new()
	root.add_child(mouth)
	mouth.position = Vector3(0, 1.0, 0.9)
	_muzzle(mouth, 1.5)
	# The beam, as wide as what it hits.
	var rays := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0)
		var way := Vector3(sin(a), 0, cos(a))
		rays.append([Vector3(0, 0.95, 0) + way * 0.8, way * (length - 0.9) - Vector3(0, 0.75, 0), 0.55, 0.0])
	RayFx.light(root, [GOLD, GOLD, VIOLET][f], rays, 0.3, {"foot": 0.03, "tip": 0.6, "taper": -0.7, "flow": 0.0, "power": [0.55, 0.32, 0.42][f]})
	var spot := func(i: int, n: int, share: float) -> Vector3:
		var a := lerpf(-half, half, (i + 0.3 + 0.4 * RiseFx.odd(i * 3)) / n) * 0.92
		return Vector3(sin(a), 0, cos(a)) * (length - 0.4) * share + Vector3(0, 0.25 + 0.55 * RiseFx.odd(i * 7), 0)
	match f:
		0:
			_toss(root, 16, Vector3(0, 0.9, 1.0), 1.2, 1.8, 0.42, 0.65, 0.0, Vector3(0, 0, length * 1.1))
			var puffs := []
			for i in 8:
				var at: Vector3 = spot.call(i, 8, 0.45 + 0.5 * RiseFx.odd(i * 5))
				puffs.append([at, at.normalized() * 1.1 + Vector3(0, 0.5, 0), 0.65, 0.02 + 0.02 * (i % 4)])
			PuffFx.burst(root, CHALK[0], CHALK[1], puffs, 0.6, 0.42)
		1:
			# Two charts that zigzag down the beam.
			for side in 2:
				var spots := []
				for i in 6:
					var a := half * (0.75 if (i + side) % 2 == 0 else 0.15) * (1.0 if side == 0 else -1.0) * (0.75 + 0.3 * RiseFx.odd(i * 3 + side))
					spots.append(Vector3(sin(a), 0, cos(a)) * (0.9 + (length - 1.4) * i / 5.0) + Vector3(0, 0.9 - 0.10 * i + 0.25 * RiseFx.odd(i * 7), 0))
				_chart(root, spots, 0.34, 0.75, 0.16)
			_toss(root, 8, Vector3(0, 0.9, 1.0), 1.2, 1.4, 0.2, 0.55, 0.0, Vector3(0, 0, length))
		_:
			for i in 5:
				var at: Vector3 = spot.call(i, 5, [0.55, 0.92, 0.62, 0.90, 0.5][i])
				MomentKit.later(root, 0.03 * i, func() -> void:
					Orbits.disc(root, at + Vector3(0, 0.2, 0), 0.55 + 0.2 * RiseFx.odd(i * 3), 0.6, Orbits.FACING * Basis(Vector3.RIGHT, 0.7 * (RiseFx.odd(i * 5) - 0.5)), Orbits.LEAP if i % 2 else Orbits.EMBER, {"opens": 0.15, "rate": 6.0, "power": 1.2})
					Orbits.rays(root, WHITE, at + Vector3(0, 0.2, 0), 6, 0.7, 0.14, 0.24))
			_toss(root, 12, Vector3(0, 0.9, 1.0), 1.4, 1.8, 0.24, 0.6, 0.0, Vector3(0, 0, length * 1.1))
	return true


# --------------------------------------------------- the line of starlight

## Last Call: a star, and all the light it left behind on the way here.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	node.add_child(Unseen.new())
	var star := Presses.solid(Orbits.star(2 if f == 2 else 0), {"glow": 2.2}, (1.1 + 0.15 * f) * w)
	star.basis = Basis(Vector3.RIGHT, PI / 2.0)
	node.add_child(star)
	HandShots.streak(node, GOLD if f < 2 else VIOLET, 4.8 + 0.8 * f, w * 0.85, Vector3(0, 0, 0.2), 3.0)
	HandShots.streak(node, WHITE, 3.4 + 0.8 * f, w * 0.34, Vector3(0, 0, 0.35), 4.0)
	if f == 2:
		Orbits.bend(node, Vector3.ZERO, w * 1.25, HandShots.FLIGHT)
	PathFx.behind(node, 1.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var on := _turned(root, way)
		if f == 0:
			var side := Vector3(way.z, 0, -way.x).normalized()
			PuffFx.burst(root, CHALK[0], CHALK[1], [[side * 0.1, side * 0.6 + Vector3(0, 0.2, 0), 0.5, 0.0], [side * -0.1, side * -0.6 + Vector3(0, 0.2, 0), 0.45, 0.02]], 0.55, 0.36)
		else:
			HandShots.hoop(on, GOLD if n % 2 else VIOLET, w * 0.6, 0.34, 0.0, 0.1)
		_toss(root, 2 + f, Vector3.ZERO, 0.7, 0.8, 0.2, 0.6)
		if f == 2 and n % 2 == 0:
			Orbits.disc(on, Vector3.ZERO, w * 0.7, 0.5, Basis.IDENTITY, Orbits.LEAP, {"opens": 0.15, "rate": 6.0}), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"broken_rings":
			_toss(root, 6 + 2 * f, Vector3(0, -0.8, 0) * sc, 1.6, 4.6)
			RayFx.light(root, GOLD if f < 2 else VIOLET, [RayFx.column(Vector3(0, -0.9, 0) * sc, 0.5 * sc, 2.4 * sc)], 0.35, {"taper": 0.7, "power": 0.7})
		"gun_sight":
			HandShots.burst(root, WHITE, 9 + 2 * f, (1.5 + 0.2 * f) * sc, 0.2, 0.28, 0.4)
			E.ring_out(root, GOLD if f < 2 else VIOLET, (1.0 + 0.2 * f) * sc, 1 + f, 0.4, 0.0)
			_toss(root, 8 + 4 * f, Vector3.ZERO, 3.8, 3.2)
			if f == 2:
				Orbits.bend(root, Vector3.ZERO, 1.6 * sc, 0.35)
		_:
			HandShots.burst(root, GOLD if f < 2 else WHITE, 5 + f, 0.7 * sc, 0.12, 0.2, -0.6)
			_toss(root, 4 + 2 * f, Vector3.ZERO, 2.6, 2.6, 0.18, 0.55)


# ---------------------------------------------------------- basic attacks

func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	pivot.position.z = clampf(gap - 1.1, 0.5, 1.15)
	_muzzle(pivot, 0.95)
	return true


func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	var kit := _kit_of(u)
	var high := kit != null and kit.sights_left > 0.0
	var k := 0.65 if kit != null and not kit.unfolded else 1.0
	var star := Presses.solid(Orbits.star(0 if f < 2 else 2), {"glow": 2.1}, (0.34 + 0.05 * f) * k)
	star.basis = Basis(Vector3.RIGHT, PI / 2.0)
	HandShots.spinner(node, 6.0).add_child(star)
	HandShots.streak(node, WHITE if high else GOLD, (1.9 if high else 1.2) * k * (1.0 + 0.15 * f), 0.24 * k, Vector3(0, 0, -0.05), 5.0)
	if f == 1:
		HandShots.threads(node, GOLD, 2, 0.12, 1.0 * k, 0.05)
	elif f == 2:
		Orbits.bend(node, Vector3.ZERO, 0.42 * k, HandShots.FLIGHT)
		HandShots.threads(node, VIOLET, 3, 0.14, 1.2 * k, 0.06)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, GOLD if f < 2 else WHITE, 6 + f, 0.65, 0.11, 0.2, -1.0)
	_toss(root, 4 + 2 * f, Vector3.ZERO, 2.2, 2.2, 0.17, 0.5)
	if f == 0:
		PuffFx.burst(root, CHALK[0], CHALK[1], [[Vector3.ZERO, Vector3(0, 0.6, -0.8), 0.45, 0.0]], 0.45, 0.4)
	elif f == 2:
		Orbits.disc(root, Vector3.ZERO, 0.5, 0.35, Orbits.FACING, Orbits.LEAP, {"opens": 0.15, "rate": 7.0})


# --------------------------------------------------- moments from its kit file

func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"reload":
			_toss(root, 3, Vector3(0, 1.5, 0) - _ahead(u) * 0.7, 1.0, 3.0, 0.32, 1.0, 0.0, -_ahead(u))
		"loaded":
			_hoop(root, 0.95, 0.08, 0.3, HOT)
			Orbits.stars(root, Vector3(0, 1.4, 0), Color(GOLD[1]), 5 + 3 * f, 1.8, 0.14, 0.45)
		_:
			super(what, ev, u, target, root, rec)


## Unfold: cloth, copper or gold comes open, and the light with it.
func _steam(root: Node3D, u, dur: float, opens: bool) -> void:
	var turn := Basis(Vector3.UP, atan2(_ahead(u).x, _ahead(u).z))
	var c: Array = CHALK if f == 0 else HAZE
	var puffs := []
	for i in 10:
		var side := Vector3(1 if i % 2 == 0 else -1, 0, 1 if i % 4 < 2 else -1)
		puffs.append([turn * (side * Vector3(0.5, 0, 0.5)) + Vector3(0, 0.9, 0), turn * side * (0.9 + 0.5 * RiseFx.odd(i)) + Vector3(0, 0.4, 0), 0.4 + 0.25 * RiseFx.odd(i * 3), dur * 0.7 * (i / 10.0)])
	PuffFx.burst(root, c[0], c[1], puffs, 0.65, 0.36)
	var at := Vector3(0, 1.35, 0)
	if opens:
		if f == 2:
			Orbits.swallowed(root, at, 1.6, 12, 0.24, dur + 0.25, 0.7)
		_hoop(root, 1.35, 0.12, 0.35, HOT, dur * 0.92)
		MomentKit.later(root, dur * 0.92, func() -> void: Orbits.rays(root, GOLD if f < 2 else WHITE, at, 6 + 2 * f, 0.9 + 0.2 * f, 0.18, 0.3))
	else:
		_hoop(root, 0.95, 0.12, 0.3, FIRE, dur * 0.92)
	_dust(root, 8, 0.9 if opens else 0.7, 0.55, 2.0 if opens else 1.4, 0.6, dur * 0.92)


func _last_call(u, way: Vector3, root: Node3D) -> void:
	var at := _barrel(u, way, 1.2)
	if at != null:
		_muzzle(at, 1.9, HOT)
		HandShots.burst(at, WHITE, 8 + 2 * f, 1.3 + 0.2 * f, 0.16, 0.26, 0.2)
		if f == 2:
			Orbits.bend(at, Vector3(0, 0, 0.3), 1.5, 0.3)
	var side := Vector3(way.z, 0, -way.x)
	var c: Array = CHALK if f == 0 else HAZE
	var kick := []
	for i in 8:
		var s := 1.0 if i % 2 == 0 else -1.0
		kick.append([side * s * 0.5 + way * (0.3 - 0.12 * i) + Vector3(0, 0.2, 0), side * s * (2.2 + RiseFx.odd(i)) - way * 0.6 + Vector3(0, 0.3, 0), 0.6, 0.01 * i])
	PuffFx.burst(root, c[0], c[1], kick, 0.75, 0.38)


## Whoever it finished becomes one more star.
func _horn(root: Node3D) -> void:
	var high := Vector3(0, 3.2, 0)
	M.taut(root, WHITE, [[Vector3(0, 0.6, 0), high, 0.0]], 0.5, 0.26, {"draw_time": 0.2})
	RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.5, 4.0)], 0.4, {"taper": 0.6, "power": 0.7})
	MomentKit.later(root, 0.2, func() -> void:
		Orbits.rays(root, WHITE, high, 8 + 2 * f, 1.0 + 0.2 * f, 0.22, 0.6)
		_toss(root, 6 + 4 * f, high, 1.6, 0.8, 0.2, 0.9))
	E.ring_out(root, GOLD if f < 2 else VIOLET, 1.5, 2, 0.55, 0.15)


## Groundbreaker: the floor opens on the night in its three rings.
func _slam(root: Node3D, u, rec: Dictionary, r: float, center: float, middle: float) -> void:
	center = center if center > 0.0 else r * 0.364
	middle = middle if middle > 0.0 else r * 0.682
	var team: int = u.team if AbilityFx._ok(u) else Game.TEAM_NEUTRAL
	var floor_mat := AbilityFx.ground_decal(root, Vector3.ZERO, rec, r, Color(VIOLET[1] if f == 2 else GOLD[1]), "broken_rings")
	floor_mat.set_shader_parameter("inner", center / r)
	floor_mat.set_shader_parameter("middle", middle / r)
	floor_mat.set_shader_parameter("grown", f + 1)
	floor_mat.set_shader_parameter("team_color", Game.team_color(team))
	floor_mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(team) else 0.0)
	root.create_tween().tween_method(func(v: float) -> void: floor_mat.set_shader_parameter("fade", v), 1.0, 0.0, 1.5).set_ease(Tween.EASE_IN)
	_slabs(root, 8, center * 0.8, Vector3(0.6, 1.05, 0.55), 1.0)
	_slabs(root, 12, middle * 0.92, Vector3(0.5, 0.7, 0.5), 0.9, 0.07)
	_slabs(root, 16, r * 0.94, Vector3(0.42, 0.42, 0.42), 0.8, 0.14)
	_hoop(root, center, 0.28, 0.32, HOT)
	_hoop(root, middle, 0.22, 0.36, GOLD, 0.07)
	_hoop(root, r, 0.17, 0.4, GOLD, 0.14)
	_dust(root, 12, center * 0.8, 1.1, 4.4, 0.85)
	_toss(root, 14 + 6 * f, Vector3(0, 0.3, 0), 4.2, 5.2, 0.28, 0.95)
	if f == 1:
		for k in 3:
			var spots := []
			for i in 5:
				var a := TAU * (k / 3.0 + 0.055 * i)
				spots.append(Vector3(sin(a), 0, cos(a)) * (middle * (0.95 if i % 2 else 1.22)) + Vector3(0, 0.5 + 0.35 * RiseFx.odd(i * 3 + k), 0))
			_chart(root, spots, 0.38, 1.0, 0.2, 0.08)
	elif f == 2:
		Orbits.disc(root, Vector3(0, 0.2, 0), middle, 0.9, Orbits.FLAT, Orbits.LEAP, {"opens": 0.2, "rate": 4.5, "power": 0.8})
		Orbits.bend(root, Vector3(0, 0.9, 0), 2.0, 0.35)


# ----------------------------------------------- what stays while it lasts

## Keep Walking: small worlds, or stars, on rings round the hull.
func _plates(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	Siege.while_on(look, "orrery", kit.walk_left > 0.0 and seen, kit.c, func(root: Node3D) -> void:
		var rows := []
		for i in 1 + f:
			rows.append([1.05 + 0.10 * i, 1.25, 0.05 * i, Vector3(0.24 * (1 if i % 2 == 0 else -1), 0, 0.20 * (i - 1))])
		Orbits.hoops(root, GOLD if f < 2 else VIOLET, rows, HandShots.FLIGHT, Vector2.ONE, 0.10, {"beads": 5.0, "bead_speed": 0.8})
		var n := 5 + 2 * f
		PropFx.play(root, Orbits.star(0 if f < 2 else 2), n, HandShots.FLIGHT, 2.6, func(i: int, t: float) -> Transform3D:
			var row: Array = rows[i % rows.size()]
			var a := TAU * i / n + t * (1.6 if i % 2 == 0 or f == 0 else -1.3)
			var at: Vector3 = Basis.from_euler(row[3]) * Vector3(sin(a) * row[0], 0, cos(a) * row[0])
			return Transform3D(Orbits.FACING * Basis(Vector3.BACK, t * 1.5 + i) * Basis.from_scale(Vector3.ONE * 0.30 * minf(t * 6.0, 1.0)), at + Vector3(0, 1.25, 0)), {"glow": 2.0}))


func range_look() -> Array:
	return [WHITE if f == 2 else GOLD, {"taper": 0.0, "beads": 24.0, "bead_speed": 0.4, "bead_power": 1.2}]


func beam_colors() -> Array:
	return [["6E5A22", "F0D690", "FFFBEA"], ["6E4A14", "FFD27C", "FFF8E4"], ["4A32A0", "C6AEFF", "FFFDF4"]][f]


func line_color() -> Color:
	return Color(GOLD[1]) if f < 2 else Color("C9B0FF")


## No Retreat: star trails turn overhead for as long as it holds its aim.
func _beam(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	super(kit, look, seen)
	Siege.while_on(look, "trails", kit.planted() and seen, kit.c, func(root: Node3D) -> void:
		var n := 5 + 2 * f
		for part in 2:
			var arcs := []
			for i in n:
				if i % 2 == part:
					arcs.append([Transform3D(Basis(Vector3.RIGHT, 0.30) * Basis(Vector3.UP, TAU * RiseFx.odd(i * 7)) * Basis.from_scale(Vector3(0.28 + 0.17 * i, 1, 0.28 + 0.17 * i)), Vector3(0, 2.75, -0.2)), 0.05 * i, 0.09])
			StrandFx.up(root, StrandFx.arc(2.3 if part == 0 else 1.7), GOLD if part == 0 else [WHITE, WHITE, VIOLET][f], arcs, HandShots.FLIGHT, {"spin": 0.35, "swell": Vector2(1.0, 1.0), "strength": 0.8})
		PropFx.play(root, Orbits.star(2), 1, HandShots.FLIGHT, 3.5, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Orbits.FACING * Basis.from_scale(Vector3.ONE * (0.24 + 0.03 * f + 0.02 * sin(t * 4.0)) * minf(t * 5.0, 1.0)), Vector3(0, 2.75, -0.2)), {"glow": 2.2}))


# ------------------------------------------------- recall and death

## The star has taken it: its light is drawn back up, and one more small star
## stands up there for a moment.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var high := Vector3(0, 3.4 * sc, 0)
	RayFx.light(root, WHITE, [[Vector3(0, 0.05, 0), high, 0.75 * sc, 0.0]], 0.5, {"foot": 0.05, "tip": 0.85, "taper": 0.7, "flow": 4.0, "power": 0.8})
	E.ring_out(root, GOLD if f < 2 else VIOLET, (1.3 + 0.2 * f) * sc, 1 + f, 0.5, 0.12)
	_dust(root, 7, 0.35 * sc, 0.55 * sc, 1.6, 0.6)
	MomentKit.later(root, 0.22, func() -> void:
		Orbits.rays(root, WHITE, high, 8 + 2 * f, (0.9 + 0.2 * f) * sc, 0.2, 0.5)
		if f == 1:
			_chart(root, [high + Vector3(-1.1, 0.1, 0) * sc, high + Vector3(-0.55, -0.35, 0) * sc, high, high + Vector3(0.5, 0.3, 0) * sc, high + Vector3(1.15, -0.1, 0) * sc], 0.26, 1.1, 0.2)
		else:
			_toss(root, 6 + 3 * f, high, 1.2, 0.5, 0.18, 0.9)
		if f == 2:
			Orbits.disc(root, high, 1.0 * sc, 0.9, Orbits.FACING, Orbits.LEAP, {"opens": 0.2, "rate": 5.0}))
	return true


## The lamp goes out star by star, the barrel is down at about 0.7 s, and when
## it is gone a line of morning light runs along the ground.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 4 + f:
		MomentKit.later(root, 0.12 + 0.2 * i, func() -> void:
			Orbits.stars(root, Vector3(0.25 - 0.12 * i, 0.95 - 0.09 * i, 0.4) * sc, Color(GOLD[1]), 3, 1.0, 0.14, 0.5))
	MomentKit.later(root, 0.7, func() -> void:
		_dust(root, 11, 0.7 * sc, 0.8 * sc, 1.8, 0.85)
		_hoop(root, 1.4 * sc, 0.16, 0.45, FIRE))
	MomentKit.later(root, 1.56, func() -> void:
		var wide := 2.6 * sc
		RayFx.light(root, ["C8782A", "FFD9A0", "FFFBEF"], [[Vector3(-wide * 0.5, 0.14, 0), Vector3(wide, 0, 0), 0.24 * sc, 0.0], [Vector3(-wide * 0.36, 0.2, 0), Vector3(wide * 0.72, 0, 0), 0.75 * sc, 0.05]], 1.0, {"foot": 0.5, "tip": 0.5, "taper": 0.0, "flow": 0.0, "boil": 0.0, "power": 0.75})
		var up := []
		for i in 5 + 2 * f:
			var x := ((i + 0.5) / (5 + 2 * f) - 0.5) * 1.5 * sc
			up.append([Vector3(x, 0.3, 0.2 * (RiseFx.odd(i) - 0.5)), Vector3(x * 1.1, (1.6 + 1.2 * RiseFx.odd(i * 5)) * sc, 0), 0.06 * i])
		M.taut(root, GOLD if f < 2 else VIOLET, up, 0.6, 0.08, {"draw_time": 0.35, "beads": 2.0, "bead_speed": 2.0}))
	return true
