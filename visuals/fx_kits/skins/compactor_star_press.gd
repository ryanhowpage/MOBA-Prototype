extends "res://visuals/fx_kits/compactor.gd"
## Star Press (Compactor, Flagship): stars are pulled in as long threads,
## pressed flat and spat out as glowing cubes. Form 1 has one star and a lot of
## dust, form 2 a small galaxy, form 3 presses diamonds between black and gold.

const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
const M := preload("res://visuals/fx_kits/skins/myths.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["B87A1C", "FFCF6A", "FFFAE8"]
const VIOLET := ["4E2EA8", "9A74F0", "EEE6FF"]
const VEIL := [Color("2C2440"), Color("A898D0")]
const PLATE := [["dusk", "2E3038", "6A6E7C", "FFD27A", 0.5], ["enamel", "35205E", "D2A04A", "FFE6B0", 0.6], ["works", "17161C", "FFCB52", "EAF2FF", 0.9]]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/compactor_star_press.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.star_cube(_f(rec)), Presses.SHINE, 0.62) if thing == "cube" else super(thing, team_col, rec)


func _bit(_i: int, rec: Dictionary) -> Node3D:
	return Presses.solid(Orbits.star(0) if _f(rec) < 2 else Presses.diamond(), Presses.SHINE, 1.5)


## Threads of starlight drawn from `r` around into `at`, each with its star.
static func _threads(root: Node3D, f: int, at: Vector3, r: float, life: float, delay := 0.0) -> void:
	var gold := []
	var violet := []
	var n := 5 + 2 * f
	for i in n:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 3)) / n
		var from := at + Vector3(cos(a) * r, (RiseFx.odd(i * 7) - 0.35) * 0.9 * r, sin(a) * r * 0.9)
		(violet if f > 0 and i % 2 else gold).append([from, at, delay + 0.03 * i])
	var look := {"draw_time": life * 0.45, "beads": 2.0, "bead_speed": 3.0}
	M.taut(root, GOLD, gold, life - 0.03 * n - delay, 0.13 + 0.03 * f, look)
	if not violet.is_empty():
		M.taut(root, VIOLET, violet, life - 0.03 * n - delay, 0.13 + 0.03 * f, look)
	Orbits.swallowed(root, at, r, n + 2, 0.24 + 0.04 * f, life, 0.35 * r, 0.12)


## The flat flash of a star that has just been pressed.
static func _pressed(root: Node3D, f: int, at: Vector3, r: float) -> void:
	Orbits.hoops(root, GOLD, [[r, at.y, 0.0]], 0.35, Vector2(0.2, 1.0), 0.3 + 0.06 * f)
	RayFx.light(root, GOLD, [[at - Vector3(r, 0, 0), Vector3(2.0 * r, 0, 0), 0.4 + 0.1 * f, 0.0]], 0.26, {"taper": 0.5, "foot": 0.5, "tip": 0.5, "flow": 0.0})
	Orbits.stars(root, at, Color(GOLD[1]), 8 + 5 * f, 3.4, 0.17, 0.6)


## What the press leaves: dust, then stars, then diamonds.
static func _spill(root: Node3D, f: int, at: Vector3, count: int, out: float, up: float, delay := 0.0, way := Vector3.ZERO) -> void:
	if f == 2:
		Presses.toss(root, Presses.diamond(), count, at, out, up, 0.24, 0.85, delay, Presses.SHINE, way)
	else:
		Presses.toss(root, Orbits.star(0 if f == 0 else 1), count, at, out, up, 0.26, 0.75, delay, {"glow": 1.9}, way)


static func _haze(root: Node3D, puffs: Array, life := 0.6, thick := 0.35) -> void:
	PuffFx.burst(root, VEIL[0], VEIL[1], puffs, life, thick, {"dense": 0.1, "glow": 0.25})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	var top := Vector3(0, 1.7 * sc, 0)
	match rec.ground:
		"pressed_square":
			_threads(root, f, Vector3(0, 0.9, 0.3) * sc, 1.5 * sc, 0.45)
		"open_hatch":
			_threads(root, f, Vector3(0, 0.9, 0.3) * sc, (1.7 + 0.2 * f) * sc, 0.6)
			E.ring_out(root, VIOLET if f > 0 else GOLD, 1.5 * sc, 1 + f, 0.5, 0.15)
			if f > 0:
				Orbits.disc(root, Vector3(0, 0.12, 0), 1.5 * sc, 0.8, Orbits.FLAT, Orbits.LEAP, {"opens": 0.2, "rate": -4.0})
		"toothed_doors":
			_haze(root, PuffFx.ring(5, 0.5 * sc, 0.7 * sc, 1.1, 0.5), 0.5)
		"press_zone":
			# The whole sky comes in.
			_threads(root, f, top, (2.2 + 0.3 * f) * sc, 0.8)
			_haze(root, PuffFx.ring(8, 0.7 * sc, 0.9 * sc, 1.4, 0.5), 0.8)
			if f > 0:
				Orbits.disc(root, top + Vector3(0, 0.5 * sc, 0), (0.8 + 0.25 * f) * sc, 0.95, Orbits.FLAT * Basis(Vector3.RIGHT, 0.25), Orbits.LEAP, {"opens": 0.25, "rate": -6.0, "power": 1.2})
		"bitten_ring":
			_threads(root, f, top, 1.2 * sc, 0.45)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"pressed_square":
			var way := AbilityFx.aim_dir(ev, u)
			var at := way * 0.9 * sc + Vector3(0, 0.85 * sc, 0)
			var face := Basis(Quaternion(Vector3.UP, way))
			var rings := []
			for i in 1 + f:
				rings.append([Transform3D(face * Basis.from_scale(Vector3(0.75, 1, 0.75) * sc * (1.0 - 0.18 * i)), at + way * 0.35 * i), 0.03 * i, 0.26])
			StrandFx.up(root, StrandFx.hoop(), GOLD, rings, 0.32, {"swell": Vector2(0.4, 1.3), "taper": 0.0})
			_spill(root, f, at, 6 + 3 * f, 0.9, 1.8, 0.0, way * 4.4)
			AbilityFx.flash(root, at, Color(GOLD[1]), (0.8 + 0.15 * f) * sc, 0.16)
		"press_zone":
			var on := AbilityFx.attach_root(u, 0.6)
			if on == null:
				return
			GearFx.tie(on)
			var small := Presses.star_cube(f)
			PropFx.play(on, small, 6, 0.58, 3.0 * sc, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 6.0 + t * 7.0
				var s := PropFx.pop(t, 0.58)
				return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * maxf(s, 0.001) * (0.18 + 0.03 * f) * sc), Vector3(sin(a) * 0.95, 2.15 + 0.4 * t, cos(a) * 0.95) * sc), Presses.SHINE)
			StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 2.2 * sc, 0)), 0.0, 0.14 + 0.04 * f]], 0.55, {"taper": 0.0, "beads": 6.0, "bead_speed": 2.0})


## A cube of starlight, end over end, on a thread that wears thin.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	var roll := Tumble.new()
	roll.scale = Vector3.ONE * w / CompactorCubeFx.WIDE * 0.95
	node.add_child(roll)
	roll.add_child(model("cube", Color.WHITE, rec))
	AbilityFx.particles(node, {"tex": "star", "col": Color(1.7, 1.35, 0.7) if f != 1 else Color(1.3, 1.05, 1.9), "size": 0.12 + 0.02 * f, "amount": 12 + 5 * f, "life": 0.45, "ring": [0.05, 0.35],
		"dir": Vector3(0, 0.1, -1), "spread": 25.0, "speed": 2.0})
	if f > 0:
		RayFx.light(node, GOLD if f == 2 else VIOLET, [[Vector3.ZERO, Vector3(0, 0, -1.6 - 0.3 * f), 0.5 * w, 0.0]], HandShots.FLIGHT, {"taper": 0.8, "tip": 0.7, "flow": 5.0, "power": 0.6})


## The doors slam with everything between them drawn out into threads first.
func cone(at_cone, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var far: float = at_cone.length
	var half := deg_to_rad(float(at_cone.angle) * 0.5)
	var row: Array = PLATE[f]
	Presses.snap(root, at_cone, Presses.jaw(row[0], row[1], row[2], row[3], row[4]), Presses.SHINE)
	var gold := []
	var violet := []
	var n := 7 + 2 * f
	for i in n:
		var a := (i / (n - 1.0) - 0.5) * 1.8 * half
		var way := Vector3(sin(a), 0, cos(a))
		(violet if i % 2 else gold).append([way * far * (0.8 + 0.16 * RiseFx.odd(i * 3)) + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), Vector3(0, 0.8, 0.3), 0.01 * i])
	var look := {"draw_time": 0.16, "beads": 2.0, "bead_speed": 4.0}
	M.taut(root, GOLD, gold, 0.36, 0.13 + 0.03 * f, look)
	M.taut(root, VIOLET, violet, 0.36, 0.13 + 0.03 * f, look)
	StrandFx.up(root, StrandFx.line(), GOLD, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far * 0.95, 1)), Vector3(0, 0.6, 0.2)), 0.13, 0.32 + 0.08 * f]], 0.3)
	for i in 3:
		_spill(root, f, Vector3(0, 0.5, far * (0.3 + 0.25 * i)), 2 + f, 2.2, 3.4, 0.13)
	var puffs := []
	for i in 9:
		var a := (i / 8.0 - 0.5) * 2.0 * half
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * far * (0.6 + 0.3 * RiseFx.odd(i * 3)) + Vector3(0, 0.2, 0), -way * far * 2.2, 0.85, 0.02 * (i % 4)])
	_haze(root, puffs, 0.5)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	match rec.ground:
		"pressed_square":
			_pressed(root, f, Vector3.ZERO, (0.9 + 0.12 * f) * sc)
			_spill(root, f, Vector3.ZERO, 6 + 3 * f, 3.0, 3.4)
		"toothed_doors":
			_pressed(root, f, Vector3.ZERO, 0.8 * sc)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.get("cue", "") != "shielded":
		return false
	var f := _f(rec)
	var row: Array = PLATE[f]
	RiseFx.up(root, RiseFx.plate(), Color(row[1]), Color(row[2]), RiseFx.ring(6, 0.85 * sc, Vector3(0.75, 0.8, 0.75) * sc, 0.12), 0.5, 0.35, 0.8)
	Orbits.stars(root, Vector3(0, 0.6, 0), Color(GOLD[1]), 8 + 4 * f, 2.4, 0.15, 0.6)
	return true


## Pressed stars keep watch over whoever has the shield.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := _f(rec)
	var n := 5 + f
	PropFx.play(root, Presses.star_cube(f), n, life, 2.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n + t * 1.5
		return Transform3D(Basis(Vector3(0.3, 1, 0.1).normalized(), t * 2.0 + i) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life), 0.001) * 0.22 * sc), Vector3(sin(a), 0.85 + 0.12 * sin(t * 2.0 + i * 2.0), cos(a)) * sc), Presses.SHINE)
	StrandFx.up(root, StrandFx.hoop(), VIOLET if f == 1 else GOLD, [[Transform3D(Basis.from_scale(Vector3(1, 1, 1) * sc), Vector3(0, 0.85 * sc, 0)), 0.05, 0.08]], life - 0.05, {"taper": 0.0, "beads": 5.0})


## One heavy blow of the press: a flash gone flat under the hand.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	E.chop(root, GOLD, reach, 0.32, 1 if f == 0 else 2)
	if f > 0:
		E.chop(root, VIOLET, reach * 0.88, 0.3, 1, 0.2)
	var at := Vector3(0, -0.15, reach)
	StrandFx.up(root, StrandFx.sign_of("press_square", [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]), GOLD, [[Transform3D(Orbits.FACING * Basis.from_scale(Vector3.ONE * (0.6 + 0.1 * f)), at), 0.06, 0.16]], 0.24, {"swell": Vector2(1.5, 0.8), "taper": 0.0})
	Orbits.stars(root, at, Color(GOLD[1]), 4 + 3 * f, 2.6, 0.14, 0.4)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0
	var body = u.model if AbilityFx._ok(u) and "model" in u else null
	var top := Vector3(0, 1.75 * sc, 0)
	match what:
		"passive", "q_eat":
			if body != null and body.has_method("chew"):
				body.chew()
			var from := Vector3(float(ev.get("px", root.global_position.x)), 0.5, float(ev.get("pz", root.global_position.z)))
			_feed(u, from, what == "q_eat", int(ev.get("n", 1)), rec)
			MomentKit.later(root, 0.32, func() -> void: _pressed(root, f, top, 0.7 * sc))
			if what == "passive":
				_ticks(u, 3 + 3 * int(ev.get("n", 1)))
		"r_mark":
			_mark(target, float(ev.get("dur", 0.5)), f)
		"r_press":
			if body != null and body.has_method("press"):
				body.press()
			_pressed(root, f, Vector3(0, 1.0 * sc, 0), (1.5 + 0.25 * f) * sc)
			_spill(root, f, Vector3(0, 1.2 * sc, 0), 8 + 5 * f, 3.0, 4.2)
			_haze(root, PuffFx.ring(9, 0.7 * sc, 0.85 * sc, 2.4, 0.4), 0.55)
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), Color(GOLD[1]), (1.3 + 0.2 * f) * sc, 0.2)
			if f == 2:
				RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.9 * sc, 7.0)], 0.4, {"taper": 0.6, "tip": 0.8, "power": 0.8})
		"w_out":
			E.ring_out(root, VIOLET if f > 0 else GOLD, 1.4 * sc, 1 + f, 0.45, 0.2)
			_spill(root, f, Vector3(0, 0.8 * sc, 0), 6 + 3 * f, 2.4, 3.2)
			_haze(root, PuffFx.ring(8, 0.4 * sc, 0.8 * sc, 2.0, 0.5), 0.6)
		"r_out", "r_rescue":
			var big := what == "r_rescue"
			_spill(root, f, Vector3(0, 1.0 * sc, 0), (12 if big else 7) + 5 * f, 3.6 if big else 2.8, 5.0 if big else 3.8)
			_haze(root, PuffFx.ring(11, 0.5 * sc, 1.1 * sc, 3.0, 0.7), 0.75)
			E.ring_out(root, GOLD, (2.2 if big else 1.6) * sc, 2 + f, 0.5, 0.3)
			if big:
				Orbits.rays(root, GOLD, Vector3(0, 1.0 * sc, 0), 8 + 2 * f, 2.2 * sc, 0.36, 0.4)
				AbilityFx.flash(root, Vector3(0, 1.1 * sc, 0), Color("FFF4D0"), 2.2 * sc, 0.3)


## Four plates of the press shut round their feet while their light is drawn
## up out of them.
func _mark(t, life: float, f: int) -> void:
	var on := AbilityFx.attach_root(t, life + 0.06)
	if on == null:
		return
	GearFx.tie(on)
	var row: Array = PLATE[f]
	Presses.closing(on, Presses.press_plate(row[0], row[1], row[2], row[3], row[4]), life, 0.5 + 0.1 * f, Presses.SHINE)
	var lines := []
	for i in 4 + 2 * f:
		var a := TAU * i / (4 + 2 * f)
		lines.append([Vector3(cos(a) * 1.3, 0.1, sin(a) * 1.3), Vector3(0, 2.7, 0), 0.02 * i])
	M.taut(on, VIOLET if f == 1 else GOLD, lines, life - 0.1, 0.12, {"draw_time": life * 0.5, "beads": 2.0, "bead_speed": 3.0})
	StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6)), Vector3(0, 0.1, 0)), 0.0, 0.24]], life, {"swell": Vector2(1.1, 0.45), "taper": 0.0})


# ------------------------------------------------- recall and death

## The whole night, pressed to one cube, has just shot up: its trail stands a
## moment, it winks out high above, and what was too small to press comes down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 0.05, 0), (0.45 + 0.12 * f) * sc, 7.0 + f)], 0.5 + 0.08 * f, {"foot": 0.05, "tip": 0.8, "taper": 0.5, "flow": 4.0})
	E.ring_out(root, GOLD, (1.4 + 0.25 * f) * sc, 1 + f, 0.5, 0.12)
	_haze(root, PuffFx.ring(8, 0.35 * sc, 0.6 * sc, 1.8, 0.4), 0.6)
	if f > 0:
		Orbits.disc(root, Vector3(0, 0.12, 0), 1.2 * sc, 0.7, Orbits.FLAT, Orbits.LEAP, {"opens": 0.15, "rate": 5.0})
	MomentKit.later(root, 0.24, func() -> void:
		var high := Vector3(0, 3.6 * sc, 0)
		Orbits.rays(root, GOLD, high, 6 + 2 * f, (1.0 + 0.25 * f) * sc, 0.26, 0.4)
		AbilityFx.flash(root, high, Color(GOLD[2]), (0.9 + 0.2 * f) * sc, 0.22)
		_spill(root, f, high, 5 + 3 * f, 1.3, 0.6)
		Orbits.stars(root, high, Color(GOLD[1]), 8 + 5 * f, 2.2, 0.16, 0.9))
	return true


## The doors burst, it sits down with a thud at 0.69 s, the furnace is out by
## 1.1, and one diamond lands in front of it at 1.26 and lies still at 1.5.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	var front := Presses.looking(root) * Vector3(0.14, 0.06, 0.98) * sc
	var way := Vector3(front.x, 0, front.z).normalized()
	_spill(root, f, Vector3(0, 0.9 * sc, 0) + way * 0.5 * sc, 5 + 3 * f, 1.4, 2.4, 0.06, way * 1.8)
	_haze(root, [[way * 0.6 * sc + Vector3(0, 0.8 * sc, 0), way * 1.8, 0.7 * sc, 0.05], [way * 0.6 * sc + Vector3(0, 1.0 * sc, 0), way * 1.3 + Vector3(0, 0.6, 0), 0.6 * sc, 0.12]], 0.7)
	MomentKit.later(root, 0.69, func() -> void:
		_haze(root, PuffFx.ring(12, 0.7 * sc, 0.9 * sc, 2.2, 0.35), 0.9, 0.5)
		Orbits.hoops(root, VIOLET if f == 1 else GOLD, [[1.6 * sc, 0.08, 0.0]], 0.45, Vector2(0.4, 1.0), 0.22)
		Orbits.stars(root, Vector3(0, 0.3, 0), Color(GOLD[1]), 6 + 4 * f, 2.6, 0.15, 0.6))
	MomentKit.later(root, 1.24, func() -> void:
		Orbits.hoops(root, GOLD, [[0.65 * sc, 0.06, 0.0], [0.4 * sc, 0.08, 0.1]], 0.45, Vector2(0.15, 1.0), 0.14)
		Orbits.rays(root, GOLD, front + Vector3(0, 0.12, 0), 6, 0.8 * sc, 0.2, 0.35))
	# When the bin goes, the stars it let out go home.
	MomentKit.later(root, 1.6, func() -> void:
		var up := []
		for i in 5 + 2 * f:
			var a := TAU * (i + 0.5 * RiseFx.odd(i * 5)) / (5 + 2 * f)
			var at := Vector3(sin(a), 0, cos(a)) * (0.5 + 0.5 * RiseFx.odd(i * 3)) * sc + Vector3(0, 0.7 + 0.8 * RiseFx.odd(i * 7), 0) * sc
			up.append([at, at + Vector3(0, 2.4 + RiseFx.odd(i), 0) * sc, 0.05 * i])
		M.taut(root, VIOLET if f == 1 else GOLD, up, 0.6, 0.10 + 0.02 * f, {"draw_time": 0.35, "beads": 2.0, "bead_speed": 3.0})
		_haze(root, PuffFx.ring(8, 0.5 * sc, 0.8 * sc, 0.8, 0.8), 0.9)
		if f == 2:
			PropFx.play(root, Presses.diamond(), 1, 0.9, 2.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, 3.0 * t) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 0.9), 0.001) * 0.3 * sc), front + Vector3(0, 0.12, 0)), Presses.SHINE))
	return true
