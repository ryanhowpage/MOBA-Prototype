extends "res://visuals/fx_kits/torpor.gd"
## Porch Light: a warm lamp left on for somebody, and the small brown moths that
## come to it. Sleep is the lamp clicking off. Every width, range and time is
## Torpor's own.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Halo, body and heart of lamplight.
const LAMP := ["C77A1C", "FFD58C", "FFF8E2"]
## Body, second paint and light of a moth.
const BROWN := ["6E5038", "E2C8A0", "FFD990"]
const DUST := [Color("A8875C"), Color("FFEBC4")]
const FINE := "FFDD9A"
const GLOW := Color("FFD08A")
const LINEN := Color("9A6A34")
const LINEN_TIP := Color("FFEBC8")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/torpor_porch_light.gdshader")


## The porch lamp, 1 m tall, hanging by its ring: a tin hood over a glass jar.
static func lamp_mesh(on := true) -> ArrayMesh:
	return PropFx.made("porch_lamp_%s" % on, func(st: SurfaceTool) -> void:
		var tin := PropFx.paint("5C4632", 0.05)
		var brass := PropFx.paint("C89A54", 0.2)
		var glass := PropFx.paint("FFE2A2" if on else "6F6252", 1.0 if on else 0.0)
		PropFx.lathe(st, [[0.0, -0.48, brass], [0.13, -0.46, brass], [0.15, -0.38, glass], [0.23, -0.22, glass], [0.23, 0.0, glass], [0.15, 0.12, glass], [0.12, 0.14, tin]], 12)
		PropFx.lathe(st, [[0.36, 0.06, brass], [0.36, 0.10, tin], [0.24, 0.24, tin], [0.09, 0.32, brass], [0.06, 0.38, brass], [0.0, 0.39, brass]], 14)
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			PropFx.box(st, Vector3(cos(a) * 0.25, -0.14, sin(a) * 0.25), Vector3(0.025, 0.46, 0.025), tin)
		for i in 10:
			var a := TAU * i / 10.0
			PropFx.box(st, Vector3(cos(a) * 0.075, 0.45 + sin(a) * 0.075, 0), Vector3(0.05, 0.05, 0.03), brass))


## A lamp of light with no tin round it, and the pool it throws on the deck.
func _light(root: Node3D, at: Vector3, size: float, pool: float, life: float, delay := 0.0) -> void:
	OrbFx.hang(root, OrbFx.SUN, LAMP, [[at, size, delay, 0.0]], life, {"dawn": 0.10, "dusk": 0.05, "reach": 2.8, "boil": 0.1, "power": 0.9})
	if pool > 0.0:
		GrowFx.shine(root, GLOW, pool, life + delay, 0.9)


func _dust(root: Node3D, puffs: Array, life: float, thick := 0.32, look := {}) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"glow": 0.3}.merged(look, true))


func _specks(root: Node3D, count: int, at: Vector3, r: float, up: float, life := 1.2, delay := 0.0) -> void:
	Night.motes(root, FINE, count, at, r, up, 0.10, life, delay)


func _circle(root: Node3D, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float) -> void:
	FlockFx.circle(root, Night.moth(), BROWN, count, r, high, deep, size, lap, life, {"flap": 1.0, "tail": 0.0, "strength": 0.25})


func _scatter(root: Node3D, count: int, at: Vector3, far: float, up: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.moth(), BROWN, Night.away(count, at, far, up, secs), size, {"flap": 1.0, "tail": 0.0, "strength": 0.25})


## The lamp swings over `at`, burns for `lit` seconds, clicks off and hangs there
## dark for the rest of `life`.
func _click(root: Node3D, at: Vector3, size: float, lit: float, life: float) -> void:
	var swing := func(t: float, on: bool) -> Transform3D:
		if (t < lit) != on:
			return PropFx.GONE
		var k := PropFx.pop(t, life, 0.14, 0.2)
		# The click is a small jerk of the pull chain.
		var tug := 0.10 * exp(-9.0 * maxf(t - lit, 0.0)) * float(t >= lit)
		return Transform3D(Basis(Vector3.BACK, 0.28 * exp(-1.8 * t) * sin(t * 7.0)) * Basis.from_scale(Vector3.ONE * size * maxf(k, 0.001)), at - Vector3(0, tug * size, 0))
	for on: bool in [true, false]:
		PropFx.play(root, lamp_mesh(on), 1, life, at.length() + size, func(_i: int, t: float) -> Transform3D: return swing.call(t, on), {"glow": 1.5}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	OrbFx.hang(root, OrbFx.SUN, LAMP, [[at - Vector3(0, 0.12 * size, 0), 0.24 * size, 0.0, 0.0]], lit, {"dawn": 0.12, "dusk": 0.03, "reach": 3.0, "boil": 0.1, "power": 0.8})


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"wingbeat":
			_dust(root, PuffFx.ring(6, 0.5 * sc, 0.5 * sc, 1.4, 0.7), 0.55)
			_light(root, Vector3(0, 1.3, 0.35) * sc, 0.16 * sc, 1.3 * sc, 0.5)
		"cocoon":
			_light(root, Vector3(0, 1.3, 0.3) * sc, 0.16 * sc, 1.4 * sc, 0.8)
			_circle(root, 5, 0.9 * sc, 1.4 * sc, 0.7 * sc, 0.42 * sc, 0.9, 0.8)
		"drift":
			_light(root, Vector3(0, 0.6, 0) * sc, 0.14 * sc, 1.5 * sc, 0.6)
			_scatter(root, 7, Vector3(0, 0.8, 0) * sc, 1.6 * sc, 0.9 * sc, 0.42 * sc, 0.75)
			_dust(root, PuffFx.ring(7, 0.4 * sc, 0.55 * sc, 1.5, 0.6), 0.6)
		"long_winter":
			_click(root, Vector3(0, 3.5, 0) * sc, 0.95 * sc, 1.0, 1.25)
			GrowFx.shine(root, GLOW, 1.8 * sc, 1.3, 1.0)
			_circle(root, 9, 1.1 * sc, 2.4 * sc, 1.5 * sc, 0.45 * sc, 0.8, 1.2)
			_specks(root, 22, Vector3(0, 1.6, 0) * sc, 1.1 * sc, 1.0, 1.3)
		_:
			_light(root, Vector3(0, 1.3, 0.3) * sc, 0.14 * sc, 1.1 * sc, 0.45)
			_specks(root, 8, Vector3(0, 1.1, 0) * sc, 0.6 * sc, 0.5, 0.8)


## Wingbeat: her wings clap and the lamplight goes with them, a warm gust full of
## moths and their dust.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	var pieces := []
	for s in [-1.0, 1.0]:
		for i in 2:
			var lean := Basis(Vector3.BACK, -s * (0.62 + 0.72 * i))
			pieces.append([Transform3D(lean * Basis.from_scale(Vector3(1.15, 1.0 - 0.24 * i, 1.0) * 1.85), Vector3(s * 0.12, 0.75, -0.1)), 0.02 * i, 1.05])
	GrowFx.up(root, GrowFx.petal(), LINEN, LINEN_TIP, pieces, 0.55, {"soft": true, "glow": 0.5, "veins": 0.8, "shut": -0.95, "open_at": 0.02, "open_time": 0.16, "sprout": 0.08, "heart": Color(GLOW, 0.85), "sway": 0.0, "solid": 0.7})
	var puffs := []
	for i in 20:
		var odd := RiseFx.odd(i * 3 + 1)
		var a := half * 0.86 * (2.0 * RiseFx.odd(i * 7 + 2) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * (0.6 + far * 0.62 * odd) + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), way * far * (1.55 - 0.9 * odd) + Vector3(0, 0.4, 0), 0.6 + 0.55 * odd, 0.05 + 0.10 * odd])
	_dust(root, puffs, 0.75, 0.3, {"drag": 3.2})
	var runs := []
	for i in 9:
		var a := half * 0.85 * (2.0 * (i + 0.5) / 9.0 - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		var from := way * 0.7 + Vector3(0, 0.8 + 0.6 * RiseFx.odd(i * 3), 0)
		var to := way * far * (0.6 + 0.32 * RiseFx.odd(i * 5)) + Vector3(0, 0.9 + 0.9 * RiseFx.odd(i * 7), 0)
		runs.append([from, (from + to) * 0.5 + way.cross(Vector3.UP) * (RiseFx.odd(i * 11) - 0.5) * 0.8, to, 0.03 * RiseFx.odd(i), 0.6 + 0.25 * RiseFx.odd(i * 13)])
	FlockFx.fly(root, Night.moth(), BROWN, runs, 0.46, {"flap": 1.0, "tail": 0.0, "strength": 0.25})
	# Three pools of lamplight running out along the deck.
	for i in 3:
		var pool := Node3D.new()
		pool.position = Vector3(0, 0, far * (0.28 + 0.26 * i))
		root.add_child(pool)
		GrowFx.shine(pool, GLOW, far * (0.10 + 0.065 * i), 0.75 + 0.1 * i, 0.8)
	var arcs := []
	for i in 3:
		arcs.append([Transform3D(Basis.from_scale(Vector3(far, 1, far) * (0.95 - 0.17 * i)), Vector3(0, 0.4 + 0.2 * i, 0)), 0.03 + 0.05 * i, 0.26 - 0.05 * i])
	StrandFx.up(root, StrandFx.arc(half * 1.9), LAMP, arcs, 0.5, {"swell": Vector2(0.18, 1.0), "wisp": 0.55, "strength": 0.7})
	return true


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "drift":
		_light(root, Vector3(0, 0.5, 0) * sc, 0.12 * sc, 1.3 * sc, 0.6)
		_scatter(root, 5, Vector3(0, 0.6, 0) * sc, 1.3 * sc, 0.8 * sc, 0.4 * sc, 0.7)
		return true
	if rec.get("cue", "") == "healed":
		_home(root, sc)
		return true
	if AbilityFx._ok(src) and src != u:
		var line := StrandFx.cord(src, u, 0.65, LAMP, [], 0.14)
		if line != null:
			line.sag = 0.35
	_specks(root, 12, Vector3(0, 0.9, 0) * sc, 0.8 * sc, 0.4, 1.0)
	AbilityFx.aura(u, rec, float(rec.get("dur", 3.0)))
	return true


## Cocoon: she folds them into a paper lampshade with the light left on inside,
## and the moths go round it.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "cocoon":
		return
	root.set_meta("cocoon", true)
	GrowFx.up(root, GrowFx.petal(), LINEN, LINEN_TIP, GrowFx.ring(7, 0.80 * sc, Vector3(1.15, 1.85, 1.0) * sc, -0.14, 0.0, 0.03), life, {"soft": true, "glow": 0.5, "veins": 1.6, "shut": 0.9, "open_time": 0.35, "sway": 0.0, "solid": 0.36, "heart": Color(GLOW, 0.9)})
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3(1, 1, 1) * [0.86, 0.94, 0.62][i] * sc), Vector3(0, [0.18, 0.9, 1.72][i], 0) * sc), 0.08 * i, 0.07 * sc])
	StrandFx.up(root, StrandFx.hoop(), LAMP, hoops, life, {"taper": 0.0, "draw_time": 0.3, "strength": 0.75})
	OrbFx.hang(root, OrbFx.SUN, LAMP, [[Vector3(0, 2.0 * sc, 0), 0.10 * sc, 0.1, 0.0]], life, {"reach": 2.8, "boil": 0.1, "power": 0.7})
	GrowFx.shine(root, GLOW, 1.7 * sc, life, 1.0)
	_circle(root, 7, 1.15 * sc, 1.4 * sc, 1.2 * sc, 0.42 * sc, 2.2, life)


## The shade opens and the light comes up warm.
func _home(root: Node3D, sc: float) -> void:
	_light(root, Vector3(0, 1.2, 0) * sc, 0.30 * sc, 2.0 * sc, 0.65)
	_scatter(root, 7, Vector3(0, 1.0, 0) * sc, 1.5 * sc, 1.8 * sc, 0.42 * sc, 0.9)
	_specks(root, 22, Vector3(0, 0.5, 0) * sc, 0.8 * sc, 1.7, 1.1)


## Woken with a start: the light snaps on and the moths bolt.
func _start(root: Node3D, sc: float, u = null) -> void:
	if u != null:
		for n in u.get_children():
			if n.has_meta("cocoon"):
				n.queue_free()
	_light(root, Vector3(0, 1.6, 0) * sc, 0.22 * sc, 1.4 * sc, 0.3)
	_scatter(root, 9, Vector3(0, 1.4, 0) * sc, 2.0 * sc, 1.2 * sc, 0.42 * sc, 0.6)
	_dust(root, PuffFx.ring(7, 0.4 * sc, 0.45 * sc, 2.4, 0.8), 0.5, 0.4)


## Drift: a row of pools of lamplight left behind her, a moth or two in each.
func dash(u, _rec: Dictionary) -> bool:
	return WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		_dust(root, PuffFx.ring(4, 0.5, 0.5, 0.4, 0.2), 0.8, 0.24)
		_specks(root, 10, Vector3(0, 1.2, 0), 0.9, -0.9)
		if n % 2 == 0:
			_light(root, side * 0.35 + Vector3(0, 0.55, 0), 0.11, 1.2, 0.85)
			_circle(root, 2, 0.55, 0.8, 0.5, 0.40, 0.9, 1.0), 1.25) != null


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "long_winter":
		return
	_light(root, Vector3(0, 0.3, 0), 0.10 * sc, 0.9 * sc, 0.4)
	_specks(root, 10, Vector3(0, 0.3, 0), 0.7 * sc, 0.4, 0.8)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if target != null and what in ["wake", "w_mend", "w_break"]:
		var sc := AbilityFx._scale(target)
		match what:
			"wake":
				_start(root, sc)
			"w_mend":
				_home(root, sc)
			"w_break":
				_start(root, sc, target)
		return
	super(what, ev, u, target, root, rec)


# ------------------------------------------------------------ Long Winter

func gather(at: Node3D, r: float, secs: float) -> void:
	if secs <= 0.0:
		return
	GrowFx.shine(at, GLOW, r * 0.9, secs + 0.5, 0.7)
	_specks(at, 26, Vector3(0, 2.6, 0), r * 0.9, -1.4, secs + 0.4)
	_circle(at, 6, r * 0.45, 1.4, 1.0, 0.45, 1.6, secs + 0.3)


## Light from a window lying across the floor (the ground pattern), and moth dust
## coming down through it like snow.
func fall(root: Node3D, r: float, life: float) -> void:
	GrowFx.shine(root, GLOW, r * 0.92, life, 1.0)
	VeilFx.raise(root, ["B07C38", "FFE6B8", "FFFFFF"], r * 0.97, 2.0, life + 0.3, {"spin": 0.3, "climb": -0.4, "cover": 0.24, "thick": 0.4, "flare": -0.05, "glow": 0.12, "grain": Vector2(2.0, 1.2)})
	_dust(root, PuffFx.ring(12, r * 0.6, 0.8, 1.6, 0.3), 1.2, 0.26)
	var at := 0.0
	while at < life - 0.5:
		Night.motes(root, FINE, 42, Vector3(0, 3.1, 0), r * 0.93, -2.9, 0.12, 2.0, at)
		at += 0.7
	_circle(root, 12, r * 0.62, 1.7, 1.4, 0.5, 2.6, life)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_dust(root, PuffFx.disc(10, area.radius * 0.8, 1.2, 1.0), 1.0, 0.3)
	_specks(root, 40, Vector3(0, 2.0, 0), area.radius * 0.9, -1.6)


# -------------------------------------------------------------- Wing Dust

## The lamp over their head clicks off, and they sleep.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	_specks(root, 22, Vector3(0, 1.8, 0) * sc, 1.0 * sc, -1.0, 1.3)
	_click(root, Vector3(0, 3.45, 0) * sc, 0.95 * sc, 0.42, 1.3)
	var after := Node3D.new()
	after.position.y = 2.75 * sc
	root.add_child(after)
	StrandFx.up(after, StrandFx.sign_of("shut_eye", LID, false), LAMP, [[StrandFx.facing(Vector3(0, 0, 0.5), 0.9 * sc), 0.45, 0.12 * sc]], 0.95, {"taper": 0.0, "draw_time": 0.2})
	return true


## Each dust on an enemy: one of the brown moths.
func settled(_rec: Dictionary) -> Node3D:
	var out := Node3D.new()
	_circle(out, 1, 0.12, 0.0, 0.0, 0.5, 1.4, 60.0)
	return out


# ----------------------------------------------------------- basic attack

## Basic attack: a small light with two moths round it that won't let it go.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	OrbFx.hang(node, OrbFx.SUN, LAMP, [[Vector3.ZERO, 0.13, 0.0, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "reach": 2.8, "boil": 0.1, "power": 1.0})
	_circle(node, 2, 0.30, 0.0, 0.2, 0.34, 0.45, HandShots.FLIGHT)
	HandShots.threads(node, LAMP, 3, 0.09, 1.0, 0.11, {"wisp": 0.45})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.6, 1.25, 0.7), "sphere": 0.12, "amount": 9, "life": 0.5, "speed": 0.25, "spread": 180.0, "size": 0.07, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, LAMP, 0.30, 0.26)
	_dust(f, HandShots.puffs(4, 0.22, 0.7, 1.2), 0.35)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_light(root, Vector3.ZERO, 0.16, 0.0, 0.25)
	_scatter(root, 2, Vector3.ZERO, 0.9, 0.9, 0.32, 0.5)
	_specks(root, 8, Vector3.ZERO, 0.5, 0.2, 0.7)
	HandShots.burst(root, LAMP, 6, 0.45, 0.10, 0.24, -0.6)
