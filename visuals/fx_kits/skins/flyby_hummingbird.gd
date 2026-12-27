extends "res://visuals/fx_kits/skins/flights.gd"
## Hummingbird: no thrusters at all, only wings too fast to see. She leaves a
## blossom printed wherever she pushes off, gold nectar where she has been
## drinking, and ties a figure eight round whoever she means to throw.

const GOLD := ["C98A24", "FFDF9A", "FFFCEC"]
const BLUR := ["8E7CC0", "EADFFF", "FFFFFF"]
const NECTAR := [Color("D8942C"), Color("FFD67A"), Color("FFF6D8")]
const FINE := "FFE08A"
## A blossom at its heel and at its tip.
const HEEL := Color("B45AA8")
const PETAL := Color("FFE9F2")
const HEART := Color("FFD76E")
const HAZE := [Color("CFA860"), Color("FFF3D6")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/flyby_hummingbird.gdshader")


static func plume() -> ArrayMesh:
	return Night.feather("C4A4EC", "FFE2A0", "", 0.95)


func _specks(root: Node3D, count: int, at: Vector3, r: float, up: float, life := 0.9) -> void:
	Night.motes(root, FINE, count, at, r, up, 0.11, life)


func _haze(root: Node3D, puffs: Array, life: float, thick := 0.28) -> void:
	PuffFx.burst(root, HAZE[0], HAZE[1], puffs, life, thick, {"glow": 0.3})


func _plumes(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.4, life := 1.0) -> void:
	Night.drift(root, plume(), count, at, out, up, size * 1.35, life)


func _drops(root: Node3D, at: Vector3, size: float, count := 10) -> void:
	Sea.splash(root, NECTAR, at, size, count)


## A blossom pressed into the floor, open in a blink and gone petal by petal.
func _print(root: Node3D, size: float, life: float, delay := 0.0, at := Vector3.ZERO, turn := 0.0) -> void:
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, GrowFx.flower(at, size, 6, 1.42, delay, turn), life, {"soft": true, "glow": 0.4, "veins": 1.3, "open_time": 0.16, "sprout": 0.04, "sway": 0.0, "heart": Color(HEART, 0.9), "solid": 0.8})
	OrbFx.hang(root, OrbFx.SUN, GOLD, [[at + Vector3(0, 0.12, 0), 0.13 * size, delay, 0.0]], maxf(life - 0.1, 0.2), {"reach": 2.6, "boil": 0.0, "power": 0.6})


## Her wings as the eye sees them: four fans of blur, `r` long, at her shoulders.
func _wings(root: Node3D, r: float, life: float, at := Vector3(0, 1.15, -0.1), delay := 0.0) -> void:
	var fans := []
	for s in [-1.0, 1.0]:
		for k in 3:
			fans.append([Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, -0.45 + 0.45 * k) * Basis.from_scale(Vector3(0.62, 1, 1) * (r - 0.12 * k)), at), delay + 0.02 * k, 0.24])
	StrandFx.up(root, StrandFx.arc(1.5), BLUR, fans, life, {"wisp": 0.5, "strength": 0.6, "taper": 0.8})


func blow(f: Node3D, reach: float) -> void:
	# A dart of the bill and the wings blurring behind it.
	RayFx.light(f, GOLD, [[Vector3(0, 0.1, 0.2), Vector3(0, 0, reach), 0.42, 0.0]], 0.24, {"flow": 14.0, "foot": 0.3, "tip": 0.2, "taper": 0.9})
	SlashFx.cut(f, GOLD, 2.2, [[SlashFx.at(0.0, reach, 0.0, 0.5), 0.0, 1]], 0.26)


func blown(root: Node3D) -> void:
	_drops(root, Vector3.ZERO, 0.6, 8)
	_plumes(root, 2, Vector3.ZERO, 0.8, 0.4, 0.32, 0.7)
	AbilityFx.flash(root, Vector3.ZERO, HEART, 0.7, 0.15)


func off(f: Node3D, heavy: bool) -> void:
	var sc := 1.3 if heavy else 1.0
	_print(f, 0.95 * sc, 1.1)
	_haze(f, PuffFx.ring(6, 0.4, 0.42 * sc, 1.6 * sc, 0.4), 0.45)
	_plumes(f, 4 + 3 * int(heavy), Vector3(0, 0.9, -0.1), 1.0 * sc, 0.5, 0.42)
	_specks(f, 10, Vector3(0, 0.5, 0), 0.7 * sc, 0.8)


func ride(f: Node3D, key: String) -> void:
	_wings(f, 1.25 if key == "flyby:R" else 1.05, 0.9, Vector3(0, 0.2, -0.1))
	# A thread of nectar light from her throat, looping as she goes.
	StrandFx.up(f, StrandFx.helix(1.6, 1.0), GOLD, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.30, 2.2, 0.30)), Vector3(0, 0.1, 0.4)), 0.0, 0.15]], 0.9, {"spin": 8.0, "draw_time": 0.08, "taper": 0.8, "strength": 0.9})


func step_(f: Node3D, n: int, far: float, key: String) -> void:
	var lines := []
	for s in [-1.0, 1.0]:
		lines.append(PilotFx.span(Vector3(0.55 * s, 1.35 + 0.12 * s * float(n % 2), -far), Vector3(0.55 * s, 1.35 - 0.12 * s * float(n % 2), far), 0.0, 0.10))
	StrandFx.up(f, StrandFx.line(), BLUR, lines, 0.45, {"taper": 0.0, "wisp": 0.5, "strength": 0.7})
	StrandFx.up(f, StrandFx.line(), GOLD, [PilotFx.span(Vector3(0, 0.95, -far), Vector3(0, 0.95, far), 0.0, 0.16)], 0.6, {"taper": 0.0, "wisp": 0.3})
	_specks(f, 7, Vector3(0, 0.95, 0), 0.6, -0.8, 1.0)
	if n % 2 == 1:
		_plumes(f, 1, Vector3(0, 1.1, 0), 0.4, 0.1, 0.36)
	if n % 2 == 0 or key == "flyby:E":
		_drops(f, Vector3(0, 0.5, 0), 0.42, 4)


func wears(on: Node3D, i: int, secs: float) -> void:
	var life := secs if i == 2 else 0.4
	_wings(on, [0.85, 1.05, 1.3][i], life)
	if i == 2:
		AbilityFx.particles(on, {"tex": "dot", "col": Color(1.7, 1.3, 0.6), "amount": 20, "life": 0.7, "speed": 0.6, "spread": 180.0, "size": 0.10, "sphere": 0.35, "pos": Vector3(0, 1.0, -0.1), "world": true, "gravity": Vector3(0, -1.2, 0)})


func stage(f: Node3D, i: int) -> void:
	_print(f, 0.60 + 0.24 * i, 0.95, 0.0, Vector3.ZERO, 0.4 * i)
	StrandFx.up(f, StrandFx.hoop(), BLUR, [[Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 0.3 * i)), Vector3(0, 1.0, 0)), 0.0, 0.2]], 0.35, {"swell": Vector2(0.4, 1.1), "taper": 0.0, "wisp": 0.5})
	_haze(f, PuffFx.ring(5 + i, 0.4, 0.36, 1.6 + 0.6 * i, 0.3), 0.45)
	_plumes(f, 2 + i, Vector3(0, 1.1, -0.1), 0.9, 0.4, 0.38)


func burn(f: Node3D) -> void:
	# She backs out of the flower: it bursts open in front of her, full of nectar.
	var open := Node3D.new()
	open.position = Vector3(0, 0.15, 1.35)
	f.add_child(open)
	GrowFx.up(open, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(8, 0.22, Vector3(0.95, 1.55, 1.0), 0.95, 0.0, 0.05), 0.9, {"soft": true, "glow": 0.4, "veins": 1.3, "shut": 0.1, "open_time": 0.2, "sprout": 0.05, "sway": 0.0, "heart": Color(HEART, 0.9), "solid": 0.8})
	OrbFx.hang(open, OrbFx.SUN, GOLD, [[Vector3(0, 0.3, 0), 0.26, 0.05, 0.0]], 0.6, {"reach": 2.8, "boil": 0.1, "power": 0.9})
	_drops(open, Vector3(0, 0.5, 0), 1.0, 16)
	StrandFx.up(f, StrandFx.arc(1.8), GOLD, [[Transform3D(Basis.from_scale(Vector3(2.4, 1, 2.4)), Vector3(0, 0.3, 0)), 0.02, 0.26]], 0.45, {"swell": Vector2(0.3, 1.0), "wisp": 0.3})
	var puffs := []
	for i in 7:
		var a := (i - 3) * 0.32
		puffs.append([Vector3(sin(a) * 0.8, 0.3, 1.0), Vector3(sin(a) * 2.4, 0.6, cos(a) * 2.6), 0.55, 0.03])
	_haze(f, puffs, 0.55)


func shield(on: Node3D, sc: float, secs: float) -> void:
	GrowFx.up(on, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(7, 0.62 * sc, Vector3(0.95, 1.35, 1.0) * sc, 0.16, 0.0, 0.03), secs, {"soft": true, "glow": 0.35, "veins": 1.2, "shut": 0.9, "open_time": 0.25, "sway": 0.0, "solid": 0.42, "heart": Color(HEART, 0.8)})
	StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis(Vector3.RIGHT, 0.22) * Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 1.1 * sc, 0)), 0.05, 0.15]], secs, {"beads": 3.0, "bead_speed": 1.6, "bead_power": 1.3, "taper": 0.0, "swell": Vector2(1.5, 1.0)})


func shield_off(at: Node3D, sc: float) -> void:
	_drops(at, Vector3(0, 0.9 * sc, 0), 0.9 * sc, 12)
	_haze(at, PuffFx.ring(6, 0.6 * sc, 0.4 * sc, 1.6, 0.6), 0.45)
	GrowFx.up(at, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(7, 0.55 * sc, Vector3(0.95, 1.3, 1.0) * sc, 1.35, 0.0, 0.03), 0.6, {"soft": true, "glow": 0.4, "veins": 1.2, "shut": 0.2, "open_time": 0.18, "sprout": 0.02, "sway": 0.0, "solid": 0.8, "heart": Color(HEART, 0.9)})


func passed(f: Node3D, sc: float) -> void:
	# The bill goes in and out again.
	RayFx.light(f, GOLD, [[Vector3(0, 0.05, -0.9) * sc, Vector3(0, 0, 2.0) * sc, 0.45, 0.0]], 0.25, {"flow": 14.0, "foot": 0.3, "tip": 0.2, "taper": 0.9})
	_drops(f, Vector3.ZERO, 0.75 * sc, 9)
	_plumes(f, 2, Vector3.ZERO, 0.8, 0.4, 0.36)
	_wings(f, 0.9 * sc, 0.3, Vector3(0, 0.25, 0.4))


func assist(f: Node3D) -> void:
	# A sip: a loop of gold drawn out of them, and it goes with her.
	var pts := FlybyFx._sling(0.85, 0.0)
	StrandFx.up(f, StrandFx.strip(pts), GOLD, [[Transform3D.IDENTITY, 0.0, 0.24]], 0.65, {"draw_time": 0.2, "beads": 4.0, "bead_speed": 2.0, "wisp": 0.25})
	StrandFx.up(f, StrandFx.strip(FlybyFx._sling(1.05, 0.16)), BLUR, [[Transform3D.IDENTITY, 0.03, 0.14]], 0.5, {"draw_time": 0.2, "wisp": 0.5})
	_specks(f, 14, Vector3(0, 1.0, 0), 0.8, 0.7)
	_print(f, 0.62, 0.9)


func carries(spin: Node3D) -> void:
	OrbFx.hang(spin, OrbFx.SUN, GOLD, [[Vector3(0, 0, 0.82), 0.11, 0.0, 0.0]], 5.0, {"reach": 2.6, "boil": 0.0, "power": 0.8})
	StrandFx.up(spin, StrandFx.arc(1.7), GOLD, [[Transform3D(Basis(Vector3.UP, -0.85) * Basis.from_scale(Vector3.ONE * 0.82), Vector3.ZERO), 0.0, 0.15]], 5.0, {"wisp": 0.3})


func spends(f: Node3D) -> void:
	SlashFx.cut(f, GOLD, 2.4, [[SlashFx.at(1.0, 1.35, 0.0, 0.45), 0.0, 1]], 0.35)
	_drops(f, Vector3(0, 1.0, 0.1), 1.1, 14)
	_plumes(f, 4, Vector3(0, 1.0, 0), 1.2, 0.5, 0.4)
	_haze(f, PuffFx.ring(6, 0.3, 0.42, 1.6, 0.5), 0.4)


## A figure eight as wide as her orbit, leaning back so the camera reads it.
static func _eight(r: float) -> Array:
	var out := []
	for i in 65:
		var a := TAU * i / 64.0
		out.append(Vector3(r * 1.25 * sin(a), 1.15 + 0.55 * sin(2.0 * a), 0.10 * cos(a) * r - 0.35 * sin(2.0 * a)))
	return out


func loop(up: Node3D, r: float, _ring: Array, _path: Array, secs: float) -> void:
	var eight := _eight(r)
	StrandFx.up(up, StrandFx.strip(eight), GOLD, [[Transform3D.IDENTITY, 0.0, 0.30]], secs + 0.45, {"draw_time": secs * 0.75, "taper": 0.0, "beads": 5.0, "bead_speed": 2.4, "bead_power": 1.4})
	RibbonFx.strands(up, BLUR, [eight], 0.42, secs * 0.8, 0.2, 0.25)
	_print(up, r * 0.62, secs + 0.45)
	_specks(up, 22, Vector3(0, 1.1, 0), r, 0.4, secs + 0.4)
	_plumes(up, 5, Vector3(0, 1.2, 0), r * 0.8, 0.4, 0.4)


func kick(f: Node3D, far: float, secs: float) -> void:
	AbilityFx.flash(f, Vector3(0, 0.95, 0), HEART, 1.5, 0.18)
	SlashFx.cut(f, GOLD, 3.0, [[SlashFx.at(0.9, 1.6, 0.0, 0.3), 0.0, 1]], 0.4)
	_drops(f, Vector3(0, 0.9, 0.2), 1.4, 18)
	_plumes(f, 10, Vector3(0, 1.0, 0), 2.0, 0.8, 0.48, 1.1)
	_wings(f, 1.5, 0.35)
	_haze(f, PuffFx.ring(9, 0.5, 0.5, 2.4, 0.6), 0.5)
	if far > 0.3:
		StrandFx.up(f, StrandFx.line(), GOLD, [PilotFx.span(Vector3(0, 0.1, 0), Vector3(0, 0.1, far), 0.0, 0.14)], secs + 0.3, {"draw_time": 0.1, "beads": 5.0, "bead_speed": 3.0})


func mark(at: Node3D, secs: float) -> void:
	StrandFx.up(at, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.1, 0)), 0.0, 0.16]], secs + 0.3, {"swell": Vector2(1.7, 0.8), "taper": 0.0})
	GrowFx.shine(at, HEART, 0.8, secs + 0.4, 0.45)


func flung(ride_: Node3D, secs: float) -> void:
	RayFx.light(ride_, GOLD, [[Vector3(0, 0, 0.4), Vector3(0, 0.15, -3.4), 1.9, 0.0]], secs + 0.4, {"flow": 13.0, "foot": 0.06, "tip": 0.8, "taper": 0.8, "power": 0.75})
	StrandFx.up(ride_, StrandFx.helix(2.0, 1.0), BLUR, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.7, 3.0, 0.7)), Vector3(0, 0, 0.4)), 0.0, 0.16]], secs + 0.4, {"spin": 10.0, "draw_time": 0.1, "taper": 0.8, "wisp": 0.4})
	AbilityFx.particles(ride_, {"tex": "dot", "col": Color(1.7, 1.3, 0.6), "amount": 26, "life": 0.6, "speed": 1.0, "spread": 180.0, "size": 0.12, "sphere": 0.35, "world": true, "gravity": Vector3(0, -1.5, 0)})


func flung_step(root: Node3D, n: int) -> void:
	_plumes(root, 2, Vector3(0, 1.0, 0), 0.6, 0.2, 0.42, 0.95)
	if n % 2 == 0:
		_print(root, 0.42, 0.9)


func crash(f: Node3D, wall: bool) -> void:
	var sc := 1.35 if wall else 1.0
	AbilityFx.flash(f, Vector3(0, 0.6, 0), HEART, 1.5 * sc, 0.18)
	_print(f, 1.45 * sc, 1.4)
	GrowFx.up(f, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(6, 0.5 * sc, Vector3(0.7, 0.95, 0.8) * sc, 0.75, 0.05, 0.1, 0.5), 0.9, {"soft": true, "glow": 0.4, "veins": 1.3, "open_time": 0.15, "sprout": 0.04, "sway": 0.0, "heart": Color(HEART, 0.9), "solid": 0.8})
	_drops(f, Vector3(0, 0.3, 0), 1.5 * sc, 20)
	_haze(f, PuffFx.ring(10, 0.5 * sc, 0.65 * sc, 2.3 * sc, 0.7), 0.6, 0.36)
	_plumes(f, 6, Vector3(0, 0.8, 0), 1.6 * sc, 0.8, 0.44, 1.2)
	if wall:
		StrandFx.up(f, StrandFx.hoop(), GOLD, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 1.0, 0.5)), 0.0, 0.32]], 0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})
		_drops(f, Vector3(0, 1.1, 0.4), 1.2, 14)


func bowled(root: Node3D) -> void:
	_drops(root, Vector3(0, 0.8, 0), 0.8, 9)
	_plumes(root, 3, Vector3(0, 1.0, 0), 1.0, 0.5, 0.38)
	_haze(root, PuffFx.ring(6, 0.4, 0.45, 1.6, 0.6), 0.45)


# ------------------------------------------------------- recall and death

## The bud has dropped away through the floor with her inside it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	form = 1
	_haze(root, PuffFx.ring(8, 0.4 * sc, 0.5 * sc, 1.0, 0.3), 0.8)
	_print(root, 0.9 * sc, 1.5)
	_specks(root, 26, Vector3(0, 0.2, 0), 0.7 * sc, 1.9, 1.6)
	Night.drift(root, plume(), 1, Vector3(0, 2.0 * sc, 0), 0.3, 0.1, 0.5 * sc, 2.4)
	return true


## Her wings slow; a feather or two comes off them. When she has gone, the last
## of the nectar light goes up from under her wing.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_wings(root, 0.95 * sc, 0.4, Vector3(0, 1.15, -0.1) * sc)
	MomentKit.later(root, 0.45, func() -> void: _plumes(root, 3, Vector3(0, 1.1, 0) * sc, 0.8, 0.2, 0.40 * sc, 1.4))
	MomentKit.later(root, Night.REST, func() -> void:
		_haze(root, PuffFx.ring(7, 0.5 * sc, 0.5 * sc, 0.7, 0.2), 0.9)
		_specks(root, 30, Vector3(0, 0.2, 0), 0.8 * sc, 1.8, 1.5)
		_plumes(root, 4, Vector3(0, 0.3, 0) * sc, 0.7, 0.7, 0.38 * sc, 1.3))
	return true
