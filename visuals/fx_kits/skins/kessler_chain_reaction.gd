extends "res://visuals/fx_kits/kessler.gd"
## Chain Reaction (Kessler, Flagship): scrap that hits scrap that hits scrap.
## Form 1 throws one satellite and the loose bolt, form 2 a swarm of bright
## scrap, form 3 whole blocks of the ring city. Every strike sets off one more
## than the last form's. The reach, timing and warnings are Kessler's own.

const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
## Halo, body and heart of the light, by form.
const LIGHT := [["2A7C96", "7FDCF0", "F4FDFF"], ["A8701A", "FFC24A", "FFF6DC"], ["A87E2A", "FFD98A", "FFFBEE"]]
const SMOKE := [Color("4A4238"), Color("D8CBB4")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orbits_ground.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


static func _dust(root: Node3D, count: int, r: float, size: float, out: float, delay := 0.0) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(count, r, size, out, 0.6, delay), 0.7, 0.35)


## One strike sets off the next, round the middle: `f` + 2 of them.
static func _clash(root: Node3D, f: int, r: float, size: float, high := 0.4, gap := 0.09) -> void:
	for i in f + 2:
		var a := i * 2.39996 + 0.5
		var at := Vector3(cos(a), 0, sin(a) * 0.8) * r * (0.0 if i == 0 else 0.55) + Vector3(0, high, 0)
		Orbits.throw(root, 7 + 3 * f - i, at, 3.0 + 0.7 * f, 3.6, size * (1.0 - 0.1 * i), 0.75, gap * i, f == 2)
		Orbits.rays(root, LIGHT[f], at, 6, r * 0.62, 0.24, 0.26, gap * i)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	var kind := "city" if f == 2 else "scrap"
	match rec.ground:
		"crater":
			Orbits.throw(root, 5 + 4 * f, Vector3(0, 1.0 * sc, 0), 1.6, 4.6, 0.22 * sc, 0.6)
			Orbits.hoops(root, LIGHT[f], [[1.1 * sc, 0.4 * sc, 0.0]], 0.4, Vector2(0.25, 1.0), 0.2)
		"debris_belt":
			Orbits.ring(root, kind, [5, 11, 9][f], 1.05 * sc, 0.55 * sc, 0.32 * sc, 0.8, 7.0, {"from": 0.4, "to": 1.6})
			Orbits.hoops(root, LIGHT[f], [[1.3 * sc, 0.3 * sc, 0.0]], 0.5, Vector2(0.3, 1.0), 0.22)
		"clear_orbit":
			Orbits.hoops(root, LIGHT[f], [[1.2 * sc, 1.1 * sc, 0.0], [1.0 * sc, 1.5 * sc, 0.07]].slice(0, 1 + mini(f, 1)), 0.4, Vector2(1.2, 0.5), 0.18)
		"chain":
			# The one loose bolt goes round her once, and everything follows it.
			Orbits.ring(root, "bolt", 1, 1.2 * sc, 1.3 * sc, 0.62 * sc, 0.8, 8.5, {"from": 0.3, "rough": 0.0})
			Orbits.ring(root, kind, [8, 16, 15][f], 1.45 * sc, 0.9 * sc, 0.34 * sc, 0.95, 7.0, {"from": 0.3, "to": 1.7, "tip": Vector3(0.25, 0, 0.1)})
			if f > 0:
				Orbits.ring(root, "scrap", 10, 1.0 * sc, 1.5 * sc, 0.22 * sc, 0.9, -8.0, {"from": 0.4, "to": 1.9, "tip": Vector3(-0.3, 0, 0.2)})
			Orbits.hoops(root, LIGHT[f], [[2.0 * sc, 0.2, 0.0], [1.6 * sc, 1.3 * sc, 0.06, Vector3(0.3, 0, 0)], [1.3 * sc, 1.6 * sc, 0.12, Vector3(-0.3, 0, 0.2)]].slice(0, f + 1), 0.55, Vector2(0.2, 1.0), 0.26)
		_:
			# Cascade: one more piece joins the ring.
			Orbits.ring(root, "bolt" if f == 0 else kind, 1 + f, 0.98 * sc, 1.15 * sc, (0.36 if f == 0 else 0.34) * sc, 0.8, 7.0, {"from": 2.6, "to": 0.7, "rough": 0.0})
			Orbits.hoops(root, LIGHT[f], [[0.98 * sc, 1.12 * sc, 0.0]], 0.5, Vector2(1.6, 0.95), 0.14)
			Orbits.rays(root, LIGHT[f], Vector3(0, 1.1 * sc, 0), 4 + f, 0.7 * sc, 0.14, 0.22, 0.2)


## The satellite comes down on the spot; later its swarm, and then a whole
## block of the city with it.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var secs := maxf(area.delay, 0.05)
	var from := Vector3(-1.5, 6.6, -2.4)
	var fall := Node3D.new()
	tel.add_child(fall)
	fall.position = from
	if f == 2:
		PropFx.play(fall, Orbits.block(1), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis.from_euler(Vector3(1.4 * t / secs, 2.0 * t / secs, 0.6)) * Basis.from_scale(Vector3.ONE * 1.75), Vector3.ZERO), {"rough": 0.4})
	else:
		var hulk := _satellite(1.25)
		hulk.material_override.emission = Color(LIGHT[f][1])
		fall.add_child(hulk)
		hulk.create_tween().tween_property(hulk, "rotation", Vector3(2.2, 3.1, 1.3), secs)
	if f > 0:
		var swarm := Node3D.new()
		fall.add_child(swarm)
		Orbits.ring(swarm, "scrap", 8 + 4 * f, 0.95, 0.0, 0.3, 60.0, 8.0, {"from": 1.0, "rough": 0.3, "tip": Vector3(0.6, 0, 0.3)})
	var back := from.normalized()
	RayFx.light(fall, LIGHT[f], [[Vector3.ZERO, back * 3.4, 0.7 + 0.15 * f, 0.0], [Vector3(0.25, 0, 0), back * 2.2, 0.35, 0.0], [Vector3(-0.25, 0, 0), back * 2.5, 0.35, 0.0]], 60.0, {"flow": 9.0, "tip": 0.9, "taper": 0.7})
	fall.create_tween().tween_property(fall, "position", Vector3(0, 0.35, 0), secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	_clash(root, f, r, 0.36)
	_dust(root, 10, r * 0.42, r * 0.45, 4.0)
	Orbits.hoops(root, LIGHT[f], [[r * 0.95, 0.2, 0.0], [r * 0.7, 0.3, 0.09], [r * 0.5, 0.4, 0.18]].slice(0, f + 1), 0.45, Vector2(0.15, 1.0), 0.32)
	if f == 2:
		# Towers of the fallen block stand in the crater for a moment.
		PropFx.play(root, Orbits.block(2), 5, 0.95, r + 2.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 5.0 + 0.4
			var s := maxf(PropFx.pop(t, 0.95, 0.1, 0.25), 0.0001)
			return Transform3D(Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, 0.5 + 0.3 * RiseFx.odd(i)) * Basis.from_scale(Vector3(1.0, s, 1.0) * 0.8), Vector3(cos(a), 0, sin(a)) * r * 0.55 + Vector3(0, 0.2, 0)))
	AbilityFx.flash(root, Vector3(0, 0.6, 0), Color(LIGHT[f][1]), r * 0.7, 0.18)


func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	if f == 2:
		# The ring city, turning on the deck.
		Orbits.ring(zone, "city", 15, r * 0.8, 0.42, r * 0.33, secs, 0.75, {"from": 0.5, "rough": 0.02})
		Orbits.ring(zone, "scrap", 14, r * 0.5, 0.7, 0.3, secs, -2.0, {"from": 0.4, "rough": 0.3})
	else:
		Orbits.ring(zone, "scrap", [9, 24][f], r * 0.8, 0.7, 0.42, secs, 1.7, {"from": 0.3, "rough": 0.18})
		BeltFx.ring(zone, _hulk(), METAL, Color(LIGHT[f][1]), [3, 2][f], r * 0.6, secs, {"speed": 1.7, "from": 0.3, "open": 0.5, "size": 0.7, "high_at": 0.95, "spin": 0.9, "glow": 0.6})
		Orbits.ring(zone, "bolt", 1, r * 0.4, 0.6, 0.55, secs, -2.6, {"from": 0.2, "rough": 0.0})
	Orbits.hoops(zone, LIGHT[f], [[r * 0.8, 0.3, 0.0], [r * 0.52, 0.45, 0.0]], secs, Vector2(0.8, 1.0), 0.16, {"spin": 1.7, "beads": 4.0, "bead_speed": 0.8, "strength": 0.7})


## Clear Orbit: a ring closes round the ally: panels, bright scrap, the city.
func help(_root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "clear_orbit":
		return false
	var f := _f(rec)
	var kit = src.get("abilities") if AbilityFx._ok(src) else null
	var secs := clampf(kit.E.duration, 0.8, 4.0) if kit is Dictionary and kit.get("E") != null else 2.5
	var on := OrbitFx.wear(u, "KesslerShield", secs, true)
	if on == null:
		return true
	if f == 2:
		Orbits.ring(on, "city", 9, 1.1 * sc, 0.95 * sc, 0.62 * sc, secs, 1.1, {"from": 2.6, "rough": 0.0, "tip": Vector3(0.16, 0, 0.06)})
	else:
		BeltFx.ring(on, _plate(), METAL.lightened(0.2), Color(LIGHT[f][1]), 6 + f, 1.0 * sc, secs, {"speed": 2.4, "from": 3.0, "open": 0.4, "size": 0.5 * sc, "high_at": 1.0 * sc, "rough_y": 0.1, "spin": 0.0, "tilt": 0.2, "glow": 0.8})
	Orbits.ring(on, "scrap", [4, 14, 10][f], 1.25 * sc, 1.1 * sc, 0.24 * sc, secs, -2.4, {"from": 2.6, "rough": 0.12, "tip": Vector3(-0.3, 0, 0.1)})
	Orbits.hoops(on, LIGHT[f], [[1.08 * sc, 1.05 * sc, 0.05, Vector3(0.2, 0, 0.1)], [1.22 * sc, 1.05 * sc, 0.12, Vector3(-0.3, 0, 0.2)]].slice(0, 1 + mini(f, 1)), secs, Vector2.ONE, 0.18, {"beads": 3.0, "bead_speed": 1.2, "strength": 0.7})
	if u != src and AbilityFx._ok(src):
		StrandFx.cord(src, u, 0.6, LIGHT[f], [], 0.36)
	return true


## Kessler Syndrome: the bolt leads, and everything it has hit so far follows.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is SignalHop:
		return false
	var f := _f(rec)
	var w := Wreck.new()
	w.hop = thing
	w.hulk = Node3D.new()
	w.add_child(w.hulk)
	if f == 0:
		var sat := _satellite(0.8)
		sat.material_override.emission = Color(LIGHT[f][1])
		w.hulk.add_child(sat)
	else:
		PropFx.play(w.hulk, Orbits.bolt() if f == 1 else Orbits.block(0), 1, 60.0, 2.0, func(_i: int, _t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * [0.8, 0.95, 1.15][f]), Vector3.ZERO))
	w.tail = Node3D.new()
	w.add_child(w.tail)
	RayFx.light(w.tail, LIGHT[f], [[Vector3.ZERO, Vector3(0, 0, 3.0 + 0.4 * f), 0.9, 0.0], [Vector3(0.2, 0.1, 0), Vector3(0, 0, 2.0), 0.45, 0.0]], 60.0, {"flow": 9.0, "tip": 0.9, "taper": 0.7, "foot": 0.05})
	var belt := Node3D.new()
	w.add_child(belt)
	Orbits.ring(belt, "scrap", [5, 15, 15][f], 0.8 + 0.1 * f, 0.0, 0.26, 60.0, 9.0, {"from": 1.0, "rough": 0.3, "tip": Vector3(0.5, 0, 0.2)})
	root.add_child(w)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	match rec.ground:
		"chain":
			_clash(root, f, 1.5 * sc, 0.32 * sc, 0.0, 0.08)
			_dust(root, 7, 0.35, 0.8, 2.6)
			for i in f + 1:
				Orbits.hoops(root, LIGHT[f], [[1.5 * sc, 0.0, 0.07 * i, Vector3(0.7, 0, 0.7 - 1.0 * i)]], 0.4, Vector2(0.15, 1.0), 0.28)
		"crater", "clear_orbit", "debris_belt":
			Orbits.throw(root, 5 + 3 * f, Vector3.ZERO, 2.4, 2.8, 0.2 * sc, 0.55)
			Orbits.rays(root, LIGHT[f], Vector3.ZERO, 5, 0.8 * sc, 0.16, 0.22)


## Basic attack: the bolt, with more and more scrap on its heels.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	PropFx.play(node, Orbits.bolt(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 16.0) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.42 + 0.04 * f)), Vector3.ZERO), {"glow": 1.9})
	for k in [1, 2, 3].slice(0, 1 + f):
		PropFx.play(node, Orbits.scrap(k), 1, HandShots.FLIGHT, 1.6, func(_i: int, t: float) -> Transform3D:
			var a: float = t * 13.0 + TAU * k / 3.0
			return Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), t * 14.0 + k) * Basis.from_scale(Vector3.ONE * 0.17), Vector3(cos(a) * 0.15, sin(a) * 0.15, -0.28 - 0.16 * k)))
	HandShots.streak(node, LIGHT[f], 1.0 + 0.1 * f, 0.22)


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, LIGHT[_f(rec)], 0.24, 0.24, 0.0)
	HandShots.burst(at, LIGHT[_f(rec)], 5, 0.35, 0.09, 0.16)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	Orbits.throw(root, 4 + 2 * f, Vector3.ZERO, 2.4, 2.4, 0.17, 0.5)
	for i in f + 1:
		Orbits.rays(root, LIGHT[f], Vector3(0.22 * (i % 2) - 0.1 * i, 0.12 * i, 0), 5, 0.5, 0.12, 0.2, 0.07 * i)


## The ring that closed round her goes on up, turning, and docks with the sky.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	PropFx.play(root, Orbits.block(1) if f == 2 else (Orbits.scrap(1) if f == 1 else Orbits.scrap(4)), 9, 1.0, 12.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 9.0 + 2.6 * t
		var s := 0.3 * sc * clampf((1.0 - t) / 0.35, 0.0, 1.0)
		if s <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, PI / 2.0 - a) * Basis.from_scale(Vector3.ONE * s), Vector3(cos(a) * 0.55 * sc, (1.95 + 1.2 * t + 6.0 * t * t) * sc, sin(a) * 0.55 * sc)))
	Orbits.hoops(root, LIGHT[f], [[0.6 * sc, 1.95 * sc, 0.0]], 0.8, Vector2(1.0, 0.8), 0.16, {"climb": 5.0 * sc})
	Orbits.rays(root, LIGHT[f], Vector3(0, 1.95 * sc, 0), 6, 0.8 * sc, 0.14, 0.3)
	return true


## One hit at 0.45 s sets the scrap off. The model's own pieces and its bolt do
## the rest, and when she is gone the scrap slides on over the deck.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 0.45, func() -> void:
		Orbits.rays(root, LIGHT[f], Vector3(0, 1.1 * sc, 0), 6, 0.8 * sc, 0.14, 0.24)
		Orbits.throw(root, 4 + 3 * f, Vector3(0, 1.1 * sc, 0), 1.8, 2.0, 0.17 * sc, 0.7, 0.0, f == 2))
	MomentKit.later(root, 0.98, func() -> void: _dust(root, 6, 0.4 * sc, 0.55 * sc, 1.2))
	MomentKit.later(root, 1.62, func() -> void:
		Orbits.ring(root, "scrap", 7 + 3 * f, 0.75 * sc, 0.12, 0.18 * sc, 1.1, 0.6, {"from": 0.95, "to": 1.9, "rough": 0.3})
		Orbits.hoops(root, LIGHT[f], [[1.4 * sc, 0.12, 0.0]], 0.8, Vector2(0.4, 1.0), 0.14))
	return true
