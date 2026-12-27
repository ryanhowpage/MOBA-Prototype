extends "res://visuals/fx_kits/skins/flights.gd"
## Ugly Duckling: splashes and fluff at first. Then the water lies still enough
## for ripples, and the feathers are white. At the last a pond of stars opens
## under every landing, and gold feathers come down on it.

const DOWN := [Color("C2AC84"), Color("FFF3D2")]
const SILVER := ["8A86A8", "E8E8F6", "FFFFFF"]
const GOLD := ["C08428", "FFE0A0", "FFFBEA"]
const FINE := "FFE8B0"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/flyby_ugly_duckling.gdshader")


## The pond: plain water, still water, and the night sky in it.
func _water() -> Array:
	return [[Color("7E7890"), Color("CFCBDC"), Color("FFFFFF")], [Color("6E6A8C"), Color("CDCBE4"), Color("FFFFFF")], [Color("2E2160"), Color("8E7ED0"), Color("FFF2CC")]][form - 1]


func _light() -> Array:
	return [SILVER, SILVER, GOLD][form - 1]


func _plume(gold := false) -> ArrayMesh:
	return Night.feather("E3A94C", "FFF0C0", "", 0.95) if gold else Night.feather("D8CDE6", "FFFFFF", "", 0.75)


## A tuft of a duckling's down, three soft barbs, for form 1.
static func _tuft() -> ArrayMesh:
	return PropFx.made("duckling_tuft", func(st: SurfaceTool) -> void:
		for i in 5:
			var b := Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.RIGHT, 0.55 + 0.2 * (i % 2))
			var c := PropFx.paint("FFE7AE" if i % 2 == 0 else "E8CD94", 0.5)
			for s in [1.0, -1.0]:
				PropFx.face(st, [Vector3.ZERO, b * Vector3(0.13 * s, 0.32, 0), b * Vector3(0, 0.55, 0.04)], c))


## What comes off her: fluff, white feathers, then white and gold.
func _sheds(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.4, life := 1.1) -> void:
	match form:
		1:
			Night.drift(root, _tuft(), count + 2, at, out * 0.8, up, size * 0.62, life * 0.9)
			PuffFx.burst(root, DOWN[0], DOWN[1], [[at, Vector3(0.5, 0.5, 0), 0.34, 0.0], [at, Vector3(-0.5, 0.4, 0.2), 0.3, 0.02]], 0.45, 0.4, {"glow": 0.3})
		2:
			Night.drift(root, _plume(), count + 1, at, out, up, size, life)
		_:
			Night.drift(root, _plume(), count, at, out, up, size, life)
			Night.drift(root, _plume(true), maxi(count - 1, 2), at + Vector3(0, 0.3, 0), out * 1.1, up * 1.2, size * 1.05, life * 1.15)


func _splash(root: Node3D, at: Vector3, size: float, count := 12) -> void:
	Sea.splash(root, _water(), at, size * [1.0, 0.8, 0.9][form - 1], count)


## The water she lands on, `r` wide. Ripples from form 2, stars in it at form 3.
func _pond(root: Node3D, r: float, life: float, delay := 0.0) -> void:
	if form == 1:
		_splash(root, Vector3(0, 0.1, 0), 0.9 * r, 12)
		Sea.pool(root, _water(), r * 0.75, life * 0.7)
		return
	Sea.pool(root, _water(), r, life)
	var rings := []
	for i in 2 + int(form == 3):
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * (0.95 - 0.12 * i)), Vector3(0, 0.09, 0)), delay + 0.11 * i, 0.13 - 0.02 * i])
	StrandFx.up(root, StrandFx.hoop(), _light(), rings, minf(life, 1.0), {"taper": 0.0, "swell": Vector2(0.12, 1.0), "draw_time": 0.02, "strength": 0.8})
	if form < 3:
		return
	# The stars lie on the water, each with its own small light.
	PropFx.play(root, star(), 9, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := i * 2.39996 + 0.7
		var far := r * 0.82 * sqrt((i + 0.6) / 9.0)
		var k := smoothstep(0.03 * i, 0.03 * i + 0.18, t) * smoothstep(life, life - 0.3, t) * (0.75 + 0.25 * sin(t * 6.0 + i * 1.9))
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * (0.15 + 0.12 * RiseFx.odd(i * 3)) * maxf(k, 0.001)), Vector3(sin(a) * far, 0.12, cos(a) * far)), {"glow": 2.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Night.motes(root, FINE, 10, Vector3(0, 0.15, 0), r * 0.8, 1.1, 0.09, minf(life, 1.3))


## A four-pointed star lying flat, 1 m across.
static func star() -> ArrayMesh:
	return PropFx.made("duckling_star", func(st: SurfaceTool) -> void:
		var c := PropFx.paint("FFF1C2", 1.0)
		for i in 4:
			var a := TAU * i / 4.0
			var tip := Vector3(sin(a), 0, cos(a)) * 0.5
			var l := Vector3(sin(a - PI / 4.0), 0, cos(a - PI / 4.0)) * 0.12
			var r := Vector3(sin(a + PI / 4.0), 0, cos(a + PI / 4.0)) * 0.12
			PropFx.face(st, [Vector3.ZERO, l, tip, r], c))


## A swan's wings of light opening behind her, from form 2.
func _wings(root: Node3D, size: float, life: float, at := Vector3(0, 1.15, -0.2)) -> void:
	if form < 2:
		return
	var key := "swan_gold" if form == 3 else "swan"
	var mesh := Night.bird_wing(key, ["F4E6C8", "FFFFFF"] if form == 3 else ["DCD6EA", "FFFFFF"], ["FFE0A0", "FFF6DC"] if form == 3 else ["F2EEF8", "FFFFFF"], "FFD98A" if form == 3 else "E6E0F0")
	Night.wings(root, mesh, at, size, life, 1.1, 0.12, 0.14)


func off(f: Node3D, heavy: bool) -> void:
	var sc := 1.25 if heavy else 1.0
	_pond(f, (0.9 + 0.15 * form) * sc, 1.1)
	_splash(f, Vector3(0, 0.1, -0.2), 0.9 * sc, 10)
	_sheds(f, 3 + form, Vector3(0, 0.9, -0.1), 1.1 * sc, 0.6)
	_wings(f, 1.25 * sc, 0.45)


func ride(f: Node3D, key: String) -> void:
	var c := _light()
	var wide := 1.0 if key == "flyby:R" else 0.8
	var lines := []
	for s in [-1.0, 1.0]:
		lines.append([Vector3(0.5 * s, 0.15, 0.0), Vector3(0.12 * s, 0.1, -1.5 - 0.4 * form), wide * (0.7 + 0.15 * form), 0.0])
	RayFx.light(f, c, lines, 0.9, {"flow": 9.0, "foot": 0.08, "tip": 0.8, "taper": 0.85, "power": 0.6})
	if form >= 2:
		StrandFx.up(f, StrandFx.arc(2.2), c, [[Transform3D(Basis.from_scale(Vector3(0.9 * wide, 1, 1.0)), Vector3(0, 0.1, -0.25)), 0.0, 0.2]], 0.9, {"wisp": 0.3})


func step_(f: Node3D, n: int, far: float, _key: String) -> void:
	# Her feet slap the water at first; later one wing tip only draws a line on it.
	if form == 1:
		_splash(f, Vector3(0.22 if n % 2 == 0 else -0.22, 0.08, 0), 0.62, 8)
		Sea.pool(f, _water(), 0.5, 0.7)
		if n % 2 == 1:
			_sheds(f, 1, Vector3(0, 0.9, 0), 0.6, 0.3, 0.36, 0.9)
		return
	var side := 0.5 if n % 2 == 0 else -0.5
	StrandFx.up(f, StrandFx.line(), _light(), [PilotFx.span(Vector3(0.5, 0.09, -far), Vector3(0.5, 0.09, far), 0.0, 0.10), PilotFx.span(Vector3(-0.5, 0.09, -far), Vector3(-0.5, 0.09, far), 0.0, 0.10)], 0.7, {"taper": 0.0, "wisp": 0.3})
	StrandFx.up(f, StrandFx.hoop(), _light(), [[Transform3D(Basis.from_scale(Vector3(0.55, 1, 0.55)), Vector3(side, 0.09, 0)), 0.0, 0.10]], 0.65, {"taper": 0.0, "swell": Vector2(0.15, 1.0), "strength": 0.8})
	_sheds(f, 1, Vector3(0, 1.1, 0), 0.7, 0.2, 0.38, 1.05)
	if form == 3:
		Sea.pool(f, _water(), 0.72, 0.95)
		Night.motes(f, FINE, 5, Vector3(0, 0.2, 0), 0.6, 0.9, 0.09, 0.9)


func wears(on: Node3D, i: int, secs: float) -> void:
	var life := secs if i == 2 else 0.45
	if form == 1:
		# She runs so hard that the water never settles.
		if i == 2:
			PilotFx.beat(on, 0.28, secs, 0.8, func(root: Node3D) -> void: Sea.splash(root, _water(), Vector3(0, 0.1, -0.2), 0.55, 7))
		return
	var fans := []
	for s in [-1.0, 1.0]:
		for k in 1 + i:
			fans.append([Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, -0.5 + 0.4 * k) * Basis.from_scale(Vector3(0.65, 1, 1) * (0.9 + 0.12 * i)), Vector3(0, 1.1, -0.1)), 0.02 * k, 0.2])
	StrandFx.up(on, StrandFx.arc(1.4), _light(), fans, life, {"wisp": 0.45, "strength": 0.65, "taper": 0.8})
	if form == 3 and i == 2:
		AbilityFx.particles(on, {"tex": "dot", "col": Color(1.7, 1.35, 0.7), "amount": 18, "life": 0.8, "speed": 0.5, "spread": 180.0, "size": 0.10, "sphere": 0.4, "pos": Vector3(0, 1.1, -0.2), "world": true, "gravity": Vector3(0, -0.8, 0)})


func stage(f: Node3D, i: int) -> void:
	_pond(f, 0.65 + 0.2 * i + 0.1 * form, 0.95)
	_splash(f, Vector3(0, 0.1, -0.2), 0.7 + 0.2 * i, 7 + 3 * i)
	_sheds(f, 1 + i, Vector3(0, 1.1, -0.1), 0.9, 0.5, 0.38)
	if i == 2:
		_wings(f, 1.35, 0.5)


func burn(f: Node3D) -> void:
	# She throws the pond at them.
	var water := _water()
	var ahead := Node3D.new()
	ahead.position = Vector3(0, 0, 1.3)
	f.add_child(ahead)
	_pond(ahead, 1.35, 1.0)
	for i in 5:
		var a := (i - 2) * 0.38
		Sea.splash(f, water, Vector3(sin(a) * 1.35, 0.15, cos(a) * 1.35), 1.15 - 0.12 * absf(i - 2.0), 8, 0.02 * absf(i - 2.0))
	StrandFx.up(f, StrandFx.arc(1.8), _light(), [[Transform3D(Basis.from_scale(Vector3(2.4, 1, 2.4)), Vector3(0, 0.3, 0)), 0.02, 0.28]], 0.45, {"swell": Vector2(0.3, 1.0), "wisp": 0.3})
	_sheds(f, 4 + form, Vector3(0, 0.9, 0.5), 1.5, 0.8)
	_wings(f, 1.6, 0.5)


func shield(on: Node3D, sc: float, secs: float) -> void:
	var mesh: ArrayMesh = [_tuft(), _plume(), _plume()][form - 1]
	# Feathers standing round her like a nest, turning.
	PropFx.play(on, mesh, 9, secs, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 9.0 + t * 1.5
		var k := PropFx.pop(t - 0.02 * i, secs, 0.18, 0.2)
		var size := (0.55 if form == 1 else 0.85) * sc * maxf(k, 0.001)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.25) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * 0.95, 0.85 + 0.22 * sin(t * 2.0 + i * 2.1), cos(a) * 0.95) * sc), {"glow": 1.1})
	var hoops := [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.12, 0)), 0.0, 0.12], [Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 1.35 * sc, 0)), 0.06, 0.13]]
	StrandFx.up(on, StrandFx.hoop(), _light(), hoops.slice(0, 1 if form == 1 else 2), secs, {"beads": 2.0, "bead_speed": 1.0, "taper": 0.0, "swell": Vector2(1.5, 1.0)})


func shield_off(at: Node3D, sc: float) -> void:
	_sheds(at, 7, Vector3(0, 1.0 * sc, 0), 1.8, 0.8, 0.45 * sc)
	_splash(at, Vector3(0, 0.2, 0), 0.9 * sc, 10)


func passed(f: Node3D, sc: float) -> void:
	_splash(f, Vector3(0, -0.3, 0), 0.75 * sc, 9)
	_sheds(f, 2, Vector3.ZERO, 0.9, 0.4, 0.38 * sc)
	if form >= 2:
		StrandFx.up(f, StrandFx.arc(2.4), _light(), [[Transform3D(Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.24]], 0.4, {"swell": Vector2(0.6, 1.1), "wisp": 0.3})


func assist(f: Node3D) -> void:
	StrandFx.up(f, StrandFx.strip(FlybyFx._sling(0.85, 0.0)), _light(), [[Transform3D.IDENTITY, 0.0, 0.16 + 0.04 * form]], 0.65, {"draw_time": 0.2, "wisp": 0.3})
	_sheds(f, 2 + form, Vector3(0, 1.1, 0), 0.9, 0.4, 0.38)
	_pond(f, 0.65 + 0.08 * form, 0.9)


## The feather she carries off.
func carries(spin: Node3D) -> void:
	var mesh: ArrayMesh = [_tuft(), _plume(), _plume(true)][form - 1]
	PropFx.play(spin, mesh, 1, 5.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, 0.4 * sin(t * 3.0)) * Basis.from_scale(Vector3.ONE * 0.46), Vector3(0, 0.05 * sin(t * 4.0), 0.82)), {"glow": 1.2})
	StrandFx.up(spin, StrandFx.arc(1.7), _light(), [[Transform3D(Basis(Vector3.UP, -0.85) * Basis.from_scale(Vector3.ONE * 0.82), Vector3.ZERO), 0.0, 0.13]], 5.0, {"wisp": 0.3})


func spends(f: Node3D) -> void:
	SlashFx.cut(f, _light(), 2.4, [[SlashFx.at(1.0, 1.35, 0.0, 0.45), 0.0, 1]], 0.35)
	_splash(f, Vector3(0, 0.8, 0.1), 1.0, 12)
	_sheds(f, 3 + form, Vector3(0, 1.1, 0), 1.3, 0.6)


func loop(up: Node3D, r: float, ring: Array, path: Array, secs: float) -> void:
	# She swims round them once and the whole pond turns with her.
	_pond(up, r * (0.95 + 0.06 * form), secs + 0.45)
	StrandFx.up(up, StrandFx.strip(ring), _light(), [[Transform3D.IDENTITY, 0.0, 0.14 + 0.03 * form]], secs + 0.4, {"taper": 0.0, "draw_time": secs * 0.8, "beads": 3.0, "bead_speed": 2.0})
	RibbonFx.strands(up, _light(), [path], 0.5 + 0.1 * form, secs * 0.85, 0.3, 0.3)
	if form == 1:
		PilotFx.beat(up, 0.1, secs, 0.8, func(root: Node3D) -> void: Sea.splash(root, _water(), Vector3(0, 0.1, 0), 0.8, 7))
	_sheds(up, 4 + 2 * form, Vector3(0, 1.0, 0), r, 0.7, 0.42)


func kick(f: Node3D, far: float, secs: float) -> void:
	AbilityFx.flash(f, Vector3(0, 0.95, 0), Color("FFF6DC"), 1.5, 0.18)
	SlashFx.cut(f, _light(), 3.0, [[SlashFx.at(0.9, 1.6, 0.0, 0.3), 0.0, 1]], 0.4)
	_splash(f, Vector3(0, 0.3, 0.2), 1.5, 18)
	_sheds(f, 6 + 2 * form, Vector3(0, 1.1, 0), 2.0, 0.9, 0.46, 1.2)
	_wings(f, 1.9, 0.6)
	if far > 0.3:
		StrandFx.up(f, StrandFx.line(), _light(), [PilotFx.span(Vector3(0, 0.1, 0), Vector3(0, 0.1, far), 0.0, 0.14)], secs + 0.3, {"draw_time": 0.1, "beads": 5.0, "bead_speed": 3.0})


func mark(at: Node3D, secs: float) -> void:
	StrandFx.up(at, StrandFx.hoop(), _light(), [
		[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.1, 0)), 0.0, 0.14],
		[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.1, 0)), secs * 0.4, 0.10]], secs + 0.2, {"swell": Vector2(0.4, 1.2), "taper": 0.0})
	if form == 3:
		Sea.pool(at, _water(), 0.95, secs + 0.4)


func flung(ride_: Node3D, secs: float) -> void:
	RayFx.light(ride_, _light(), [[Vector3(0, 0, 0.4), Vector3(0, 0.15, -2.6 - 0.4 * form), 1.5 + 0.2 * form, 0.0]], secs + 0.4, {"flow": 12.0, "foot": 0.06, "tip": 0.8, "taper": 0.8, "power": 0.7})
	AbilityFx.particles(ride_, {"tex": "dot", "col": Color(1.6, 1.4, 1.0) if form == 3 else Color(1.3, 1.3, 1.45), "amount": 24, "life": 0.55, "speed": 1.2, "spread": 180.0, "size": 0.12, "sphere": 0.35, "world": true, "gravity": Vector3(0, -3.0, 0)})


func flung_step(root: Node3D, n: int) -> void:
	_sheds(root, 1 + int(form > 1), Vector3(0, 1.0, 0), 0.6, 0.2, 0.42, 0.95)
	if form == 1 or n % 2 == 0:
		_splash(root, Vector3(0, 0.1, 0), 0.6, 6)
	if form == 3:
		Sea.pool(root, _water(), 0.6, 0.9)


func crash(f: Node3D, wall: bool) -> void:
	var sc := 1.3 if wall else 1.0
	AbilityFx.flash(f, Vector3(0, 0.5, 0), Color("FFF6DC"), 1.4 * sc, 0.18)
	_pond(f, (1.2 + 0.18 * form) * sc, 1.55)
	_splash(f, Vector3(0, 0.15, 0), 1.9 * sc, 24)
	_sheds(f, 5 + 2 * form, Vector3(0, 1.2, 0), 1.7 * sc, 1.0, 0.46, 1.5)
	if wall:
		Sea.splash(f, _water(), Vector3(0, 1.0, 0.45), 1.5, 16)
		StrandFx.up(f, StrandFx.hoop(), _light(), [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 1.0, 0.5)), 0.0, 0.3]], 0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


func bowled(root: Node3D) -> void:
	_splash(root, Vector3(0, 0.3, 0), 1.0, 11)
	_sheds(root, 3, Vector3(0, 1.0, 0), 1.1, 0.5)


# ------------------------------------------------------- recall and death

## She has gone, and so has the picture in the water: the pond closes over the
## place and one feather comes down on it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	form = rec.get("skin_form", 1)
	_pond(root, 1.15 * sc, 1.8)
	StrandFx.up(root, StrandFx.hoop(), _light(), [
		[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.1, 0)), 0.0, 0.12],
		[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.1, 0)), 0.25, 0.09]], 1.3, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "draw_time": 0.02})
	Night.drift(root, [_tuft(), _plume(), _plume(true)][form - 1], 2, Vector3(0, 2.2, 0) * sc, 0.4, 0.1, 0.5 * sc, 2.6)
	return true


## She has folded up like a swan at rest. The pond under her makes one ring, and
## then it is still.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	form = rec.get("skin_form", 1)
	var f_ := form
	Sea.pool(root, _water(), 1.35 * sc, 2.3)
	StrandFx.up(root, StrandFx.hoop(), _light(), [
		[Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4) * sc), Vector3(0, 0.1, 0)), 0.15, 0.12],
		[Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4) * sc), Vector3(0, 0.1, 0)), 0.75, 0.09]], 1.1, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "draw_time": 0.02, "strength": 0.7})
	MomentKit.later(root, 0.7, func() -> void:
		form = f_
		_sheds(root, 2, Vector3(0, 1.0, 0) * sc, 0.8, 0.2, 0.4 * sc, 1.4))
	MomentKit.later(root, Night.REST, func() -> void:
		form = f_
		_sheds(root, 3 + f_, Vector3(0, 0.3, 0) * sc, 0.7, 0.8, 0.4 * sc, 1.3)
		Night.motes(root, FINE, 12 * f_, Vector3(0, 0.2, 0), 0.9 * sc, 1.6, 0.10, 1.4)
		PuffFx.burst(root, DOWN[0], DOWN[1], PuffFx.ring(6, 0.4 * sc, 0.45 * sc, 0.6, 0.2), 0.9, 0.3, {"glow": 0.3}))
	return true
