extends "res://visuals/fx_kits/bivouac.gd"
## Last Campfire (Bivouac): firelight, and the shadow animals that jump out of
## it. A hare to begin with, the whole forest by the second form, and in the
## third the bear came to listen. Presentation only.

const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
## Outer glow, body and heart of the fire.
const FIRE := ["C2780E", "FFBE48", "FFF3CC"]
const EMBER := "FFC25A"
const SMOKE := [Color("6A6072"), Color("C9BCC0")]
## Who tells the story with them, by form.
const CAST := [["hare", "owl"], ["hare", "stag", "owl", "wolf"], ["wolf", "stag", "owl", "bear"]]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/bivouac_last_campfire.gdshader")
	motes = false


static func _shade(kind: String) -> ArrayMesh:
	return Heroes.shadow(kind)


## A small fire that flares up at `at` and burns down.
static func _fire(root: Node3D, count: int, r: float, wide: float, tall: float, life: float, delay := 0.0) -> void:
	FlameFx.light(root, FIRE, FlameFx.ring(count, r, wide, tall, delay), life)


static func _embers(root: Node3D, count: int, at: Vector3, r: float, up: float, life: float, delay := 0.0) -> void:
	Heroes.glitter(root, EMBER, count, at, r, up, 0.09, life, delay)


## Every animal of this form leaps out of the light.
static func _leap(root: Node3D, f: int, count: int, near: float, far: float, size: float, high: float, secs: float, delay := 0.0) -> void:
	var kinds: Array = CAST[f]
	for k in kinds.size():
		var runs := []
		var all := Heroes.outward(count, near, far, high, secs, delay)
		for i in all.size():
			if i % kinds.size() == k:
				var run: Array = all[i]
				if kinds[k] == "owl":
					run[1] += Vector3(0, 1.3, 0) * size
				runs.append(run)
		if not runs.is_empty():
			Heroes.chase(root, _shade(kinds[k]), runs, size * (1.25 if kinds[k] == "bear" else 1.0), 1.0 if kinds[k] == "owl" else 2.0)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	match rec.ground:
		"seal":
			_fire(root, 5, 0.45 * sc, 0.5 * sc, 0.8 * sc, 0.4)
			_embers(root, 9, Vector3(0, 0.6, 0) * sc, 0.8 * sc, 1.0, 0.7)
		"patchwork":
			Heroes.hoops(root, FIRE, 1.0 * sc, 0.25 * sc, 2 + f, 0.6, 1.0)
			_embers(root, 12, Vector3(0, 0.5, 0) * sc, 0.9 * sc, 1.4 * sc, 0.9)
		"bounce":
			_fire(root, 6, 0.4 * sc, 0.55 * sc, 0.9 * sc, 0.4)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 2.4, 0.5), 0.6, 0.35)
		"canvas":
			# "Gather round." The fire jumps up and the whole story runs out of it.
			_fire(root, 9, 0.8 * sc, 0.8 * sc, 1.9 * sc, 0.8)
			_leap(root, f, 4 + 2 * f, 0.5 * sc, 3.0 * sc, 0.95 * sc, 0.6 * sc, 0.95)
			_embers(root, 22, Vector3(0, 0.6, 0) * sc, 1.6 * sc, 2.2 * sc, 1.2)
		"valve":
			# The lamp burns down.
			PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0, 1.4, 0.1) * sc, Vector3(0.1, 1.1, 0), 0.4 * sc, 0.0], [Vector3(0.1, 1.5, 0.1) * sc, Vector3(-0.1, 1.3, 0), 0.32 * sc, 0.1]], 0.8, 0.35, {"rise": 0.5})
			_embers(root, 6, Vector3(0, 1.2, 0) * sc, 0.5 * sc, -0.8, 0.8)
		_:
			# Warm again: light round them, and somebody small runs a lap.
			Heroes.hoops(root, FIRE, 0.75 * sc, 0.3 * sc, 3, 0.65, 0.6, 0.18, Vector2(0.8, 1.15))
			_embers(root, 10, Vector3(0, 0.5, 0) * sc, 0.8 * sc, 1.2 * sc, 0.8)
			_circle(root, CAST[f][0], 2 + f, 0.95 * sc, 0.05, 0.5 * sc, 0.8, 1.4)


## Shadow animals running laps round `root`, each showing its side to the camera.
static func _circle(root: Node3D, kind: String, count: int, r: float, high: float, size: float, life: float, lap: float) -> void:
	PropFx.play(root, _shade(kind), count, life, r + high + size + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (float(i) / count + t / lap)
		var beat := absf(sin(t * 6.5 + i))
		var facing := cos(a)
		var side := signf(facing) * maxf(absf(facing), 0.25)
		var s := maxf(PropFx.pop(t - 0.04 * i, life - 0.04 * i, 0.15, 0.25), 0.001) * size
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.25 * cos(t * 6.5 + i) * signf(facing)) * Basis.from_scale(Vector3(side * s, s, s)), Vector3(sin(a) * r, high + 0.22 * size * beat, cos(a) * r)), {"glow": 1.6, "rough": 0.9})


## What Bivouac's own effects (visuals/bivouac_fx.gd) ask for: `thing.what`
## says which of them it is.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	if thing is BivouacFx.DomeFx:
		_tent(root, thing.radius, f)
		return true
	if thing is BivouacFx.HexShell:
		_blanket(thing, f)
		return true
	if not thing is Dictionary:
		return false
	match thing.get("what", ""):
		"stream":
			_run(root, thing.length, thing.width, thing.secs, f)
		"crust":
			_circle(root, CAST[f][0], 2 + f, 0.6 * thing.sc, 0.02, 0.42 * thing.sc, thing.secs, 1.6)
			Heroes.hoops(root, FIRE, 0.62 * thing.sc, 0.08, 1, thing.secs, 0.0, 0.16, Vector2(1.0, 1.0))
			_embers(root, 8, Vector3(0, 0.2, 0), 0.6 * thing.sc, 0.7, thing.secs)
		"panel":
			PropFx.play(root, _shade("owl"), 1, 2.0, 1.5, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3(1.0 + 0.2 * sin(t * 16.0), 1, 1) * 0.8), Vector3(0, -0.2, 0)), {"glow": 1.6, "rough": 0.9})
			_embers(root, 8, Vector3.ZERO, 0.5, 0.4, 1.0)
		"landing":
			_land(root, thing.radius, f)
		_:
			return false
	return true


## Burst Seal: the light is thrown down the line and the animals run in it.
func _run(root: Node3D, length: float, width: float, secs: float, f: int) -> void:
	var glow := []
	var n := int(length * 2.2)
	for i in n:
		var u := (i + 0.5) / n
		glow.append([Vector3((RiseFx.odd(i * 3) - 0.5) * width * 0.75, 0, u * length), 0.42 + 0.2 * RiseFx.odd(i), 0.55 + 0.5 * RiseFx.odd(i * 7), 0.22 * u])
	FlameFx.light(root, FIRE, glow, 0.42, Vector2(width, length))
	var kinds: Array = CAST[f]
	for k in kinds.size():
		var side := (k - (kinds.size() - 1) * 0.5) / maxf(kinds.size() - 1, 1.0) * width * 0.6
		var up := 0.9 if kinds[k] == "owl" else 0.05
		_along(root, kinds[k], Vector3(side, up, 0.4), Vector3(side, up, length - 0.4), 0.04 * k, 0.62, width * (0.9 + 0.12 * f) * (1.2 if kinds[k] == "bear" else 1.0))
	# What stays is a bed of embers, until the slow is over.
	var bed := []
	for i in n:
		var u := (i + 0.5) / n
		bed.append([Vector3((RiseFx.odd(i * 5 + 2) - 0.5) * width * 0.85, 0, u * length), i * 2.0, 0.22 + 0.16 * RiseFx.odd(i * 11), 0.25 * u])
	Heroes.prints(root, _coal(), bed, secs, 1.4)


## A shadow running down +Z of `root`, wherever that points in the world.
static func _along(root: Node3D, kind: String, from: Vector3, to: Vector3, delay: float, secs: float, size: float) -> void:
	var turn := root.global_basis.orthonormalized() if root.is_inside_tree() else root.basis.orthonormalized()
	var back := turn.inverse()
	var way := turn * (to - from)
	var facing := -1.0 if way.x < 0.0 else 1.0
	PropFx.play(root, _shade(kind), 1, delay + secs, to.length() + 2.0, func(_i: int, t: float) -> Transform3D:
		var k := (t - delay) / secs
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var beat := absf(sin(PI * k * 3.0))
		var s := size * clampf(minf(k * 7.0, (1.0 - k) * 5.0), 0.02, 1.0)
		return Transform3D(back * Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.3 * facing * cos(PI * fposmod(k * 3.0, 1.0))) * Basis.from_scale(Vector3(facing * s * (0.86 + 0.26 * beat), s, s)), from.lerp(to, k) + Vector3(0, 0.3 * beat * size, 0)), {"glow": 1.6, "rough": 0.9})


## A glowing coal lying on the deck.
static func _coal() -> ArrayMesh:
	return PropFx.made("camp_coal", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.5, -0.02, PropFx.paint("4A3426")], [0.42, 0.08, PropFx.paint("FFB040", 0.9)], [0.0, 0.12, PropFx.paint("FFB040", 0.9)]], 6))


## Patch: a story blanket held round the ally. Its squares go as the shield does.
func _blanket(shell, f: int) -> void:
	var sc := AbilityFx._scale(shell.target)
	const CLOTH := ["C98A3A", "4B5A9C", "E8C98A", "6A4A86"]
	for row in 2:
		for i in 6:
			var a := TAU * (i + 0.5 * row) / 6.0
			var out := Vector3(sin(a), 0, cos(a))
			var p := MeshInstance3D.new()
			p.mesh = BoxMesh.new()
			p.mesh.size = Vector3(0.66, 0.56, 0.02) * sc
			p.material_override = BivouacFx._quilt_mat(Color(Color(CLOTH[(i + row * 2) % 4]), shell.PLATE_ALPHA))
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.transform = Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, 0.1), out * 0.78 * sc + Vector3(0, (0.48 + 0.6 * row) * sc, 0))
			shell.add_child(p)
			shell._plates.append(p)
	StrandFx.up(shell, StrandFx.hoop(), FIRE, [[Transform3D(Basis.from_scale(Vector3(0.82, 1, 0.82) * sc), Vector3(0, 0.76 * sc, 0)), 0.0, 0.12 * sc], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 1.4 * sc, 0)), 0.05, 0.12 * sc]], shell.secs + 0.6, {"taper": 0.0, "strength": 0.8})
	_circle(shell, CAST[f][-1], 1 + f, 1.05 * sc, 0.45 * sc, 0.5 * sc, shell.secs, 3.0)


## Bounce: they land like a log on a fire. In the third form it's two paws.
func _land(root: Node3D, r: float, f: int) -> void:
	_fire(root, 10, r * 0.42, 0.8, 1.3 + 0.2 * f, 0.6)
	Heroes.hoops(root, FIRE, r * 0.95, 0.12, 2, 0.5, 0.0, 0.26, Vector2(0.15, 1.0))
	_leap(root, f, 4 + f, r * 0.25, r * 0.95, 0.85, 0.5, 0.65, 0.04)
	_embers(root, 24, Vector3(0, 0.4, 0), r * 0.9, 1.7, 0.95)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(10, r * 0.4, 0.8, r * 1.2, 0.5), 0.75, 0.35)
	if f == 2:
		Heroes.prints(root, Heroes.paw(EMBER), [[Vector3(-0.42 * r, 0, 0.05), 0.2, r * 0.8, 0.0], [Vector3(0.42 * r, 0, 0.05), -0.2, r * 0.8, 0.0]], 0.95, 1.4)


## Inflate: the tent is lit from inside and the story walks round its wall.
func _tent(canvas: Node3D, r: float, f: int) -> void:
	var kinds: Array = CAST[f]
	const LAP := 9.0
	var each := 2 if f < 2 else 1
	for k in kinds.size():
		var kind: String = kinds[k]
		var size := r * (0.21 if kind in ["hare", "owl"] else 0.28) * (1.3 if kind == "bear" else 1.0)
		var e := 0.78 if kind == "owl" else 0.24
		PropFx.play(canvas, _shade(kind), each, 1e4, r + 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * ((k + float(i) * kinds.size()) / (kinds.size() * each) + t / LAP)
			var out := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
			var on := Vector3(cos(a), 0, -sin(a))
			var up := out.cross(on)
			var beat := sin(t * 5.0 + k)
			var s := size * maxf(smoothstep(0.1, 0.5, t), 0.001)
			return Transform3D(Basis(on * s, up * s * (1.0 + 0.05 * beat), out * s), out * r * 1.03 + up * 0.06 * absf(beat)), {"glow": 1.2, "rough": 0.9})
	# The fire in the middle, seen through the smoke hole, and its light on the rim.
	_embers(canvas, 10, Vector3(0, r, 0), 0.5, 1.4, 3.0)
	StrandFx.up(canvas, StrandFx.hoop(), FIRE, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 1.0), Vector3(0, 0.1, 0)), 0.15, 0.24], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.30), Vector3(0, r * 0.98, 0)), 0.2, 0.2]], 1e4, {"taper": 0.0, "beads": 9.0, "bead_speed": 0.3, "strength": 0.8})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	HandShots.burst(root, FIRE, 6, 0.9 * sc, 0.2, 0.28, 0.0)
	_embers(root, 10, Vector3.ZERO, 0.9 * sc, 0.9, 0.7)
	Heroes.chase(root, _shade(CAST[f][0]), [[Vector3(-0.5, -0.5, 0.3) * sc, Vector3(1.0, 0.0, 0.3) * sc, 0.4, 0.0, 0.45]], 0.6 * sc, 1.0)


func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	FlameFx.light(node, FIRE, [[Vector3(0, 0, 0.1), w * 0.9, w * 2.2, 0.0, Vector3.FORWARD], [Vector3(0.1, 0, 0), w * 0.6, w * 1.6, 0.0, Vector3.FORWARD]], 2.5)


## The hop leaves sparks and a little smoke.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var t := PuffFx.trail(u, SMOKE[0], SMOKE[1], 0.6)
	if t != null:
		t.size = 0.4
		t.count = 1
		t.thick = 0.3
		t.dashing = true
	TrackFx.dash(u, 0.6, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		_embers(root, 6, Vector3(0, 0.8, 0), 0.45, 0.7, 0.8), 0.9)
	return true


## They were carried up asleep. The dark closes in kindly behind them: the last
## coals go out, and every animal turns for home.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.35 * sc, 0.6 * sc, 0.4, 1.2), 1.4, 0.4, {"rise": 0.7, "drag": 2.0})
	_embers(root, 20 + 5 * f, Vector3(0, 0.4, 0) * sc, 1.0 * sc, 2.6 * sc, 1.5)
	Heroes.hoops(root, FIRE, 1.5 * sc, 0.1, 1, 1.1, 0.0, 0.2, Vector2(1.1, 0.12))
	_leap(root, f, 3 + f, 0.5 * sc, 2.4 * sc, 0.75 * sc, 0.4 * sc, 1.2, 0.05)
	return true


## The fire burns down. The bear is already lying round them, so only the light
## goes: a last few embers, and one hare that sits a moment before it leaves.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_fire(root, 4, 0.5 * sc, 0.35 * sc, 0.5 * sc, 0.8, 0.1)
	# They sit down hard at 0.46 s, and have tipped over by 1.42.
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.45 * sc, 0.4 * sc, 1.1, 0.3, 0.44), 0.7, 0.35, {"drag": 3.0})
	_embers(root, 12, Vector3(0, 0.4, 0) * sc, 0.8 * sc, 1.3 * sc, 1.1, 0.44)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.6 * sc, 0.35 * sc, 0.7, 0.25, 1.32), 0.7, 0.3, {"drag": 3.0})
	MomentKit.later(root, 1.57, func() -> void:
		SkinKit.painting = null
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.4 * sc, 0.55 * sc, 0.3, 0.9), 1.3, 0.4, {"rise": 0.6, "drag": 2.0})
		_embers(root, 18, Vector3(0, 0.15, 0) * sc, 0.9 * sc, 1.9 * sc, 1.3)
		Heroes.chase(root, _shade("hare"), [[Vector3(-0.1, 0, 0.2) * sc, Vector3(2.4, 0, -0.5) * sc, 0.45 * sc, 0.3, 1.0]], 0.7 * sc, 3.0)
		if Heroes.form(rec) > 0:
			Heroes.chase(root, _shade("owl"), [[Vector3(-0.2, 0.8, -0.2) * sc, Vector3(-1.9, 3.0, -0.8) * sc, 0.1, 0.2, 1.1]], 0.75 * sc, 1.0))
	return true
