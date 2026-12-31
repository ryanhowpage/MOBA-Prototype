extends "res://visuals/fx_kits/tardigrade.gd"
## Kaiju (Tardigrade): small things show how big he is. In the rubber suit he
## knocks over cardboard houses; the real one cracks the street and bends its
## lamp posts; the King Of Monsters breathes amber light, and rings of tiny lit
## towers ride his shock waves. He never grows. Presentation only.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Rock := preload("res://visuals/fx_kits/skins/fire_rock.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const AMBER := ["7A4408", "FFB836", "FFF4D0"]
const CARD := ["7A5A30", "E0B878", "FFF2D8"]
const SEAM := ["2A2420", "5A4E44", "C8A868"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/tardigrade_kaiju.gdshader")


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _light(f: int) -> Array:
	return AMBER if f == 3 else CARD


# ---------------------------------------------------------------- the city

## A cardboard house or shop one unit tall: folded edges, painted windows, and
## a flap at the back that never held.
static func house(kind: int) -> ArrayMesh:
	return PropFx.made("kaiju_house%d" % kind, func(st: SurfaceTool) -> void:
		var card := PropFx.paint(["C89A60", "D8B27C", "BC8C58"][kind])
		var edge := PropFx.paint("EBCF9E")
		var ink := PropFx.paint("5A4028")
		var wide: float = [0.62, 0.5, 0.78][kind]
		var tall: float = [0.62, 0.92, 0.5][kind]
		PropFx.box(st, Vector3(0, tall * 0.5, 0), Vector3(wide, tall, 0.5), card)
		for x: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(x * wide * 0.5, tall * 0.5, 0.25), Vector3(0.025, tall, 0.025), edge)
		if kind == 1:
			PropFx.box(st, Vector3(0, tall, 0), Vector3(wide + 0.08, 0.06, 0.58), edge)
		else:
			for s: float in [1.0, -1.0]:
				PropFx.face(st, [Vector3(wide * 0.58, tall - 0.04, s * 0.32), Vector3(wide * 0.58, 1.0 - 0.1 * kind, 0), Vector3(-wide * 0.58, 1.0 - 0.1 * kind, 0), Vector3(-wide * 0.58, tall - 0.04, s * 0.32)] if s > 0.0 else
					[Vector3(-wide * 0.58, tall - 0.04, s * 0.32), Vector3(-wide * 0.58, 1.0 - 0.1 * kind, 0), Vector3(wide * 0.58, 1.0 - 0.1 * kind, 0), Vector3(wide * 0.58, tall - 0.04, s * 0.32)], PropFx.paint(["8E6A9C", "8E6A9C", "7C94A0"][kind]))
			for x: float in [-1.0, 1.0]:
				PropFx.face(st, [Vector3(x * wide * 0.5, tall, -0.25 * x), Vector3(x * wide * 0.5, tall, 0.25 * x), Vector3(x * wide * 0.5, 0.96 - 0.1 * kind, 0)], card)
		var rows := 3 if kind == 1 else 1
		for j in rows:
			for i in 2:
				for z: float in [0.255, -0.255]:
					PropFx.box(st, Vector3((i - 0.5) * wide * 0.52, tall * (0.62 if rows == 1 else 0.32 + 0.22 * j), z), Vector3(wide * 0.26, 0.15, 0.012), ink)
					PropFx.box(st, Vector3((i - 0.5) * wide * 0.52, tall * (0.62 if rows == 1 else 0.32 + 0.22 * j), z * 1.02), Vector3(wide * 0.18, 0.1, 0.012), PropFx.paint("FFE6A0", 0.25))
		PropFx.box(st, Vector3(0, 0.1, 0.258), Vector3(0.13, 0.2, 0.012), ink))


## A piece of street standing on end: asphalt, its curb and a yellow line.
static func street() -> ArrayMesh:
	return PropFx.made("kaiju_street", func(st: SurfaceTool) -> void:
		var pts := PackedVector2Array([Vector2(-0.46, 0), Vector2(0.44, 0), Vector2(0.5, 0.46), Vector2(0.32, 0.72), Vector2(0.4, 0.9), Vector2(0.05, 1.0), Vector2(-0.2, 0.84), Vector2(-0.5, 0.7)])
		PropFx.sheet(st, pts, 0.2, PropFx.paint("565860"), Vector3.ZERO, PropFx.paint("8A8078"))
		PropFx.box(st, Vector3(0, 0.44, 0.0), Vector3(0.07, 0.72, 0.215), PropFx.paint("F2C44A", 0.2))
		PropFx.box(st, Vector3(-0.42, 0.34, 0.03), Vector3(0.1, 0.62, 0.26), PropFx.paint("B8B4AC")))


## A dark tower one unit tall with lit windows on every side.
static func tower(kind: int) -> ArrayMesh:
	return PropFx.made("kaiju_tower%d" % kind, func(st: SurfaceTool) -> void:
		var wall := PropFx.paint(["2A2630", "38323C", "241F26"][kind])
		var wide: float = [0.34, 0.46, 0.3][kind]
		var tall: float = [0.9, 0.66, 1.0][kind]
		PropFx.box(st, Vector3(0, tall * 0.5, 0), Vector3(wide, tall, wide), wall, 0.94)
		PropFx.box(st, Vector3(0, tall, 0), Vector3(wide * 0.6, 0.06, wide * 0.6), PropFx.paint("5A4C40"))
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			for i in 3:
				for j in 6:
					if (i * 7 + j * 3 + side + kind) % 4 == 0:
						continue
					var at := turn * Vector3((i - 1) * wide * 0.29, tall * (0.12 + 0.14 * j), wide * 0.495)
					var size := Vector3(wide * 0.17, tall * 0.07, 0.02)
					PropFx.box(st, at, Vector3(size.x, size.y, 0.02) if side % 2 == 0 else Vector3(0.02, size.y, size.x), PropFx.paint("FFC24A" if (i + j) % 3 > 0 else "FFF0C4", 1.0)))


## Houses in a ring `r` wide that stand up, are shaken, and fall over outward.
static func topple(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0, wait := 0.16, turn := 0.0) -> void:
	for kind in mini(3, count):
		var n := ceili(float(count - kind) / 3.0)
		PropFx.play(root, house(kind), n, life + delay, r + size * 2.0, func(k: int, t: float) -> Transform3D:
			var i := k * 3 + kind
			var s := t - delay - 0.03 * RiseFx.odd(i * 5)
			if s <= 0.0 or t >= life + delay:
				return PropFx.GONE
			var a := turn + TAU * (i + 0.3 * RiseFx.odd(i * 3)) / count
			var up := clampf(s / 0.09, 0.0, 1.0)
			var u := clampf((s - wait - 0.05 * RiseFx.odd(i)) / 0.3, 0.0, 1.0)
			var fall := u * u * 1.52
			if u >= 1.0:
				fall -= 0.22 * absf(sin((s - wait - 0.3) * 13.0)) * exp(-(s - wait - 0.3) * 9.0)
			var way := Vector3(sin(a), 0, cos(a))
			var big := size * (0.85 + 0.3 * RiseFx.odd(i * 7)) * up * clampf((life + delay - t) / 0.18, 0.001, 1.0)
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, fall + 0.06 * sin(s * 50.0) * (1.0 - u)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), way * (r + 0.24 * size * u) + Vector3(0, 0.05 * u, 0)))


## Lamp posts that lean over as the street gives way, still lit.
static func posts(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0, turn := 0.4) -> void:
	PropFx.play(root, W.lamp(), count, life + delay, r + size * 1.5, func(i: int, t: float) -> Transform3D:
		var s := t - delay
		if s <= 0.0:
			return PropFx.GONE
		var a := turn + TAU * i / count
		var lean := 0.25 + (0.5 + 0.35 * RiseFx.odd(i * 3)) * smoothstep(0.05, 0.4, s) + 0.08 * sin(s * 16.0) * exp(-s * 4.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(s, life, 0.1, 0.2)), Vector3(sin(a), 0, cos(a)) * r), {"glow": 2.0})


## The skyline as a wave: rings of tiny lit towers that jump up one after the
## other, from the middle out to `r`.
static func skyline(root: Node3D, r: float, rows: int, size: float, secs := 0.4, delay := 0.0, from := 0.35) -> void:
	for kind in 3:
		var n := rows * 5
		PropFx.play(root, tower(kind), n, delay + secs + 0.45, r + size * 1.5, func(k: int, t: float) -> Transform3D:
			var row := k / 5
			var share := (row + 1.0) / rows
			var s := t - delay - secs * (row + 0.15 * RiseFx.odd(k * 3)) / rows
			if s <= 0.0 or s >= 0.45:
				return PropFx.GONE
			var a := TAU * ((k % 5) + kind / 3.0 + 0.5 * (row % 2) / 3.0) / 5.0
			var up := sin(PI * pow(s / 0.45, 0.6))
			var near := 1.0 - 0.35 * maxf(cos(a), 0.0)
			var far := r * lerpf(from, 0.94, share) if rows > 1 else r
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(size, maxf(size * up * near * (0.8 + 0.4 * RiseFx.odd(k * 7 + kind)), 0.001), size)), Vector3(sin(a), 0, cos(a)) * far), {"glow": 2.2})


## Cracks running out over the street; amber shows in them in the last form.
static func cracks(root: Node3D, f: int, n: int, r0: float, r1: float, life: float, delay := 0.0) -> void:
	Rock.crack(root, Rock.star(n, r0, r1, delay, 0.3), life, 0.2 if f == 3 else 0.15, AMBER if f == 3 else SEAM)


## What stands up and breaks where he comes down.
static func smash(root: Node3D, f: int, r: float, size: float, life: float, count := 9) -> void:
	match f:
		1:
			topple(root, count, r, size, life)
		2:
			Wild.stand(root, street(), Wild.ring(count, r, Vector3.ONE * size, 0.65), life, {}, 0.0, 0.1)
			posts(root, maxi(count / 3, 2), r * 1.1, size * 1.25, life, 0.02)
			cracks(root, f, count - 2, r * 0.3, r * 1.25, life)
		3:
			Wild.stand(root, street(), Wild.ring(maxi(count - 2, 4), r, Vector3.ONE * size, 0.7), life, {}, 0.0, 0.1)
			skyline(root, r * 1.15, 1, size * 1.1, 0.1, 0.05)
			cracks(root, f, count, r * 0.2, r * 1.3, life)


## His breath: a wide beam of amber light from his mouth, along +Z of `root`
## turned to `way`.
static func breath(root: Node3D, at: Vector3, way: Vector3, far: float, wide: float, life: float, delay := 0.0) -> void:
	RayFx.light(root, AMBER, [[at, way * far, wide, delay]], life, {"flow": -7.0, "tip": 1.5, "foot": 0.25, "taper": 0.0, "boil": 0.5})


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, Color("5C5650"), Color("CFC6B8"), puffs, life, thick)


func _crumbs(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), Color("4A4644"), Color("A8A098"), count, at, {"size": 0.12, "heat": 0.0, "out": 2.2, "up": 3.6, "gravity": 12.0, "life": 0.8, "rough": 0.95, "metal": 0.0}.merged(opts, true))


## What flies: cardboard, bits of street, or lit windows.
func _bits(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8) -> void:
	if f == 1:
		Wild.scatter(root, house(count % 3), maxi(count / 2, 1), at, out, up, size * 1.5, life)
		Wild.scatter(root, house(1), maxi(count / 3, 1), at, out * 0.7, up * 1.1, size * 1.2, life)
		return
	Wild.scatter(root, street(), maxi(count / 2, 1), at, out, up, size * 1.3, life)
	_crumbs(root, count, at, {"out": out, "up": up, "size": size * 0.7, "life": life})
	if f == 3:
		TossFx.fling(root, RiseFx.rock(), Color("FFB836"), Color("FFF0C4"), count, at, {"size": size * 0.4, "heat": 1.6, "out": out * 1.2, "up": up, "life": life})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	match rec.ground:
		"claw_rake":
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.75, 2.0, 0.6), 0.6, 0.45)
			smash(root, f, 0.85 * sc, 0.5 * sc, 0.6, 6)
		"wet_ring":
			# He drinks: a hydrant's worth of water, and the block shakes.
			_drops(root, 9, Vector3(0, 0.9 * sc, 0), {"out": 1.6, "up": 2.8})
			W.hoops(root, _light(f), 1.0 * sc, 0.7, Vector2(1.3, 0.8), 0.16, [0.1, 0.4 * sc])
		"belly_print":
			_dust(root, PuffFx.ring(8, 0.55 * sc, 0.8, 1.6, 0.9), 0.6)
			_bits(root, f, 6, Vector3(0, 0.15, 0), 2.2, 4.2, 0.2 * sc)
		"roll_track":
			_dust(root, PuffFx.ring(12, 0.75 * sc, 1.0, 2.8, 0.7), 0.8)
			W.hoops(root, _light(f), 1.0 * sc, 0.45, Vector2(1.5, 0.75), 0.24, [0.12])
			smash(root, f, 0.95 * sc, 0.55 * sc, 0.7, 8)
		_:
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.8, 1.2, 0.8), 0.7)


func _drops(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, drop(), Color("7E8C8C"), Color("F2F6F0"), count, at, {"size": 0.17, "heat": 0.3, "out": 1.8, "up": 2.8, "gravity": 9.0, "life": 0.75, "rough": 0.1, "metal": 0.0, "spin": 0.5}.merged(opts, true))


func puddle_color() -> Color:
	return Color(Color("8FA09E"), 0.5)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if not is_instance_valid(u):
		return
	var f := _f(rec)
	if rec.ground == "claw_rake" and f == 3:
		var way := AbilityFx.aim_dir(ev, u)
		breath(root, Vector3(0, 0.95, 0) + way * 0.6, way, 2.4, 0.75, 0.32)
	if rec.ground != "wet_ring":
		return
	var life := maxf(float(ev.get("dur", 0.0)), 2.0)
	var on := AbilityFx.attach_root(u, life + 0.6)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	var hoops := []
	for i in int(life / 0.5):
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3(0, 0.1, 0)), 0.5 * i, 0.16 * sc])
	StrandFx.up(on, StrandFx.hoop(), _light(f), hoops, 0.9, {"climb": 1.7, "swell": Vector2(1.05, 0.7), "taper": 0.0, "beads": 6.0, "bead_speed": 0.6, "strength": 0.75})
	# The neighborhood hops with every gulp, or lights up with it.
	for i in int(life / 0.5):
		if f == 3:
			skyline(on, 1.05 * sc, 1, 0.5 * sc, 0.05, 0.5 * i)
		elif i % 2 == 0:
			if f == 1:
				topple(on, 5, 1.0 * sc, 0.42 * sc, 0.9, 0.5 * i, 0.35, 0.5 * i)
			else:
				posts(on, 4, 0.98 * sc, 0.72 * sc, 0.95, 0.5 * i, 0.5 * i)


## Belly Flop's shield: the houses he wears, the street, or a lit skyline.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	if f == 1:
		for k in 3:
			W.wear(root, house(k), 3, 1.0 * sc, 0.62 * sc, 0.4, TAU * k / 9.0, 0.02)
	elif f == 2:
		W.wear(root, street(), 7, 1.0 * sc, 0.72 * sc, 0.3)
		W.wear(root, W.lamp(), 3, 1.08 * sc, 0.8 * sc, 0.3, 0.2)
	else:
		for k in 3:
			W.wear(root, tower(k), 4, 1.02 * sc, 0.78 * sc, 0.3, TAU * k / 12.0)
	StrandFx.up(root, StrandFx.hoop(), _light(f), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.1 * sc, 0)), 0.1, 0.12]], life, {"taper": 0.0, "beads": 5.0, "bead_speed": 0.8, "strength": 0.7})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	if rec.ground == "claw_rake":
		_scratches(root, Color("FFD070") if f == 3 else Color("F4E2BC"), 1.35 * sc, Engine.get_process_frames() % 2 == 0)
	_bits(root, f, 4, Vector3.ZERO, 1.9, 2.4, 0.15 * sc, 0.65)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	var r: float = area.radius
	match rec.ground:
		"belly_print":
			smash(root, f, r * 0.62, r * 0.3, 0.95, 10)
			_dust(root, PuffFx.ring(16, r * 0.55, r * 0.45, r * 1.8, 0.5), 0.85, 0.5)
			_bits(root, f, 8, Vector3(0, 0.2, 0), r * 1.3, 4.6, 0.2)
			if f == 3:
				skyline(root, r, 3, r * 0.26, 0.3)
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.4, 0.07)
		"roll_track":
			W.hoops(root, _light(f), r, 0.6, Vector2(0.18, 1.0), 0.38, [0.12, 0.46, 0.8])
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.5, 0.08)
			_dust(root, PuffFx.ring(18, r * 0.5, r * 0.42, r * 1.7, 1.2), 1.0, 0.5)
			_bits(root, f, 12, Vector3(0, 0.3, 0), r * 1.3, 6.2, 0.24, 1.0)
			if f == 1:
				topple(root, 9, r * 0.42, r * 0.28, 0.95)
				topple(root, 15, r * 0.78, r * 0.26, 0.95, 0.07)
			elif f == 2:
				smash(root, f, r * 0.45, r * 0.3, 0.95, 9)
				posts(root, 7, r * 0.82, r * 0.4, 0.95, 0.06)
				cracks(root, f, 11, r * 0.4, r * 0.96, 1.0, 0.03)
			else:
				cracks(root, f, 12, r * 0.15, r * 0.96, 1.0)
				skyline(root, r, 5, r * 0.27, 0.45)
				RayFx.light(root, AMBER, [RayFx.column(Vector3.ZERO, 1.1, 5.0)], 0.4, {"flow": -8.0, "tip": 0.2})


func moment(what: String, ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	match what:
		"grab":
			var life := float(ev.get("dur", 1.25))
			var on: Node3D = AbilityFx.attach_root(target, life + 0.3) if target != null else root
			if on == null:
				return
			var sc := AbilityFx._scale(target) if target != null else 1.0
			RiseFx.up(on, claw(), Color("3E3A38"), Color("F2E8D4"), _claw_ring(8, 0.95 * sc, 0.02, 0.55 * sc), life, 0.12)
			StrandFx.up(on, StrandFx.hoop(), _light(f), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.1, 0)), 0.0, 0.26]], life, {"swell": Vector2(1.35, 1.0), "taper": 0.0, "beads": 8.0, "bead_speed": -0.8})
			smash(on, f, 1.15 * sc, 0.42 * sc, life, 7)
		"passive":
			_dust(root, PuffFx.ring(14, 0.7, 0.8, 1.9, 0.3), 1.0)
			_crumbs(root, 14, Vector3(0, 1.0, 0), {"out": 1.1, "up": 1.2, "ring": 0.6, "life": 0.9})
			smash(root, f, 1.05, 0.5, 1.1, 8)
			if f == 3:
				StrandFx.up(root, StrandFx.hoop(), AMBER, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, 0.12, 0)), 0.0, 0.26]], 0.6, {"swell": Vector2(1.4, 0.4), "taper": 0.0})
		"uncurl":
			_bits(root, f, 10, Vector3(0, 0.7, 0), 3.2, 4.2, 0.22, 0.9)
			_drops(root, 8, Vector3(0, 0.8, 0), {"up": 4.0})
			W.hoops(root, _light(f), 1.3, 0.7, Vector2(0.4, 1.3), 0.24, [0.15, 0.55, 0.95])
			if f == 3:
				skyline(root, 1.7, 2, 0.5, 0.2)


func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	if rec.ground == "claw_rake":
		WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
			SkinKit.painting = null
			var s := 1.0 if n % 2 == 0 else -1.0
			_dust(root, PuffFx.ring(3, 0.25, 0.6, 0.8, 0.5), 0.6, 0.4)
			_print(root, f, way.cross(Vector3.UP) * 0.3 * s, way, 0.9), 1.4)
	return true


## A footprint: a flattened house, or a crack in the road that may glow.
static func _print(root: Node3D, f: int, at: Vector3, way: Vector3, life: float) -> void:
	if f == 1:
		topple(root, 1, 0.3, 0.42, life, 0.0, 0.02, atan2(way.x, way.z) + PI)
		return
	var lines := []
	for i in 4:
		var d := way.rotated(Vector3.UP, 0.8 * (i - 1.5) + 0.2)
		lines.append([at + d * 0.08, at + d * (0.42 + 0.14 * RiseFx.odd(i * 3)), 0.0])
	Rock.crack(root, lines, life, 0.1, AMBER if f == 3 else SEAM)


## The ball's trail: a flattened street, and the lights that went on in it.
func roll_dust(at: Vector3, way: Vector3, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.4)
	if root == null:
		return
	var side := Vector3(-way.z, 0.0, way.x)
	_dust(root, [[side * 0.35 - way * 0.4 + Vector3(0, 0.2, 0), side * 1.3 - way * 1.3 + Vector3(0, 0.8, 0), 0.72, 0.0], [side * -0.35 - way * 0.4 + Vector3(0, 0.2, 0), side * -1.3 - way * 1.3 + Vector3(0, 0.8, 0), 0.72, 0.03]], 0.8, 0.5)
	_crumbs(root, 3, Vector3(0, 0.1, 0), {"aim": -way + Vector3.UP * 0.8, "size": 0.1})
	var yaw := atan2(way.x, way.z)
	if f == 1:
		topple(root, 2, 0.62, 0.5, 1.1, 0.0, 0.03, yaw + PI * 0.5)
		return
	var tiles := []
	for s: float in [-1.0, 1.0]:
		tiles.append([Transform3D(Basis(Vector3.UP, yaw + s * PI * 0.5) * Basis(Vector3.RIGHT, 0.75) * Basis.from_scale(Vector3.ONE * 0.46), side * s * 0.5), 0.0])
	Wild.stand(root, street(), tiles, 1.0, {}, 0.0, 0.08)
	if f == 3:
		Rock.crack(root, [[-way * 0.4, way * 0.4, 0.0], [side * 0.25, side * 0.8, 0.02], [side * -0.25, side * -0.8, 0.02]], 1.0, 0.16, AMBER)
		var lights := []
		for s: float in [-1.0, 1.0]:
			lights.append([Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * 0.5), side * s * 0.85), 0.04])
		Wild.stand(root, tower(1), lights, 0.9, {"glow": 2.2}, 0.0, 0.1)


func timer_ring(radius: float) -> MeshInstance3D:
	var ring := super(radius)
	ring.material_override.set_shader_parameter("lit", Color("FFD070"))
	ring.material_override.set_shader_parameter("spent", Color("3C2C14"))
	return ring


## Basic attack: a heavy paw, and something small that was in the way.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 0.9, 2.0)
	var cuts := []
	for i in 3:
		cuts.append([StrokeFx.at(Vector3(0, 0.18 * (i - 1), 0), reach * (1.0 - 0.07 * absf(i - 1)), 0.0, 0.5), 0.02 * i])
	StrokeFx.sweep(pivot, AMBER if f == 3 else ["4A423A", "D8CCB4", "FFFAEC"], 1.7, 0.14, cuts, 0.27)
	_bits(pivot, f, 4, Vector3(0, 0, reach), 1.8, 2.2, 0.13, 0.6)
	return true


## Only the plates showed above the water, and then nothing did: rings run out
## over the place, and the sea is flat again.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	W.hoops(root, ["4A5858", "C8D4CC", "FAFFF8"], 1.5 * sc, 1.1, Vector2(0.15, 1.0), 0.13, [0.08, 0.09])
	_drops(root, 7, Vector3(0, 0.1, 0), {"out": 0.9, "up": 2.2, "ring": 0.3})
	if _f(rec) == 3:
		StrandFx.up(root, StrandFx.hoop(), AMBER, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.07, 0)), 0.0, 0.2]], 0.9, {"swell": Vector2(1.0, 0.2), "taper": 0.0, "strength": 0.6})
	return true


## He falls beside his city, not on it. Dust when he is down, and when his body
## goes one small house stands there with its light on.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	_dust(root, PuffFx.ring(12, 0.8 * sc, 0.9 * sc, 1.8, 0.4, 0.95), 1.0, 0.5)
	MomentKit.later(root, 0.97, func() -> void:
		SkinKit.painting = null
		_crumbs(root, 8, Vector3(0, 0.1, 0), {"out": 1.6, "up": 2.0, "ring": 0.7 * sc})
		if f > 1:
			cracks(root, 2, 7, 0.3 * sc, 1.4 * sc, 2.0))
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		SkinKit.painting = null
		_dust(root, PuffFx.ring(9, 0.6 * sc, 0.9 * sc, 0.8, 0.4), 1.0, 0.55)
		Wild.stand(root, house(0) if f == 1 else tower(1), [[Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3.ONE * 0.7 * sc), Vector3(0.1, 0, 0)), 0.15]], 1.5, {"glow": 2.4}, 0.0, 0.25)
		AbilityFx.flash(root, Vector3(0.1, 0.35 * sc, 0.2), Color("FFD070"), 0.8, 1.0))
	return true
