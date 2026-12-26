extends "res://visuals/fx_kits/shear.gd"
## Severed Thread's effects: threads pulled tight, and one clean snip. Every
## cut draws its threads first and then goes through them. The threads get more
## and the stars come out with each form. Reach, timing and warnings are Shear's own.

const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const THREAD := ["7A3FD6", "C795FF", "FFFFFF"]
const STAR := ["B98A2E", "FFE08A", "FFFFFF"]
const SILVER := Color("9C93B8")
const EDGE := Color("F4EEFF")
const GILT := Color("C08A2A")
const GILT_LIT := Color("FFE9A8")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/shear_severed_thread.gdshader")
	motes = false


func _form(by) -> int:
	return Myths.form("shear", by)


## Cut ends of thread, flying and curling away.
func _ends(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var curl := RiseFx.cut("thread_end", PackedVector2Array([Vector2(-0.03, 0.0), Vector2(-0.12, 0.30), Vector2(-0.02, 0.60), Vector2(-0.08, 1.0), Vector2(0.03, 0.60), Vector2(-0.06, 0.30), Vector2(0.03, 0.0)]), 0.05)
	TossFx.fling(root, curl, Color("A673F2"), Color("E6D0FF"), count, at, {"size": 0.38, "out": 2.6, "up": 3.0, "life": 0.9, "gravity": 5.0, "drag": 1.2, "heat": 1.0, "metal": 0.0}.merged(opts, true))


func _stars(root: Node3D, count: int, ring: float, at := Vector3(0, 0.4, 0), opts := {}) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.8, 1.45, 0.8), "size": 0.10, "amount": count, "life": 0.9, "ring": [ring * 0.5, ring],
		"dir": Vector3.UP, "spread": 60.0, "speed": 1.6, "gravity": Vector3(0, -0.6, 0), "pos": at, "once": true}.merged(opts, true))


func _snip(root: Node3D, at: Vector3, size: float, roll: float, life: float, f: int) -> void:
	Myths.snip(root, at, size, roll, life, SILVER if f < 3 else GILT, EDGE if f < 3 else GILT_LIT)


## Threads from points on a ring to one point: what the scissors are about to cut.
func _gather(root: Node3D, count: int, r: float, high: float, to: Vector3, life: float) -> void:
	var lines := []
	for i in count:
		var a := TAU * i / count + 0.4
		lines.append([Vector3(sin(a) * r, high * RiseFx.odd(i * 3), cos(a) * r), to, 0.015 * i])
	Myths.taut(root, THREAD, lines, life, 0.08)


## A star polygon strung across a circle, `skip` points at a time.
func _web(root: Node3D, r: float, points: int, skip: int, high: float, life: float, colors: Array, width := 0.09) -> void:
	var lines := []
	for i in points:
		var a := TAU * i / points
		var b := TAU * (i + skip) / points
		lines.append([Vector3(sin(a) * r, high, cos(a) * r), Vector3(sin(b) * r, high, cos(b) * r), 0.008 * i])
	Myths.taut(root, colors, lines, life, width)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"cut_line":
			_gather(root, 9, 1.4 * sc, 1.8 * sc, Vector3(0, 1.2 * sc, 0), 0.5)
		"saw_ring":
			_gather(root, 5, 0.9 * sc, 0.6 * sc, Vector3(0, 0.9 * sc, 0), 0.3)
		"torch_scar", "molten_run":
			_ends(root, 7, Vector3(0, 0.8 * sc, 0))
			StrandFx.up(root, StrandFx.helix(1.6), THREAD, [[Transform3D(Basis.from_scale(Vector3(0.7, 1.5, 0.7) * sc), Vector3.ZERO), 0.0, 0.10]], 0.5, {"spin": 4.0})
		_:
			StrandFx.up(root, StrandFx.helix(2.0), THREAD, [[Transform3D(Basis.from_scale(Vector3(0.62, 1.3, 0.62) * sc), Vector3.ZERO), 0.0, 0.08]], 0.6, {"spin": 3.0})
			_ends(root, 3, Vector3(0, 0.9 * sc, 0))


## Finishing Cut: the scissors open over their head, big and bright.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "cut_line":
		return
	var sc := AbilityFx._scale(u)
	var f := _form(u)
	_snip(root, AbilityFx.aim_dir(ev, u) * 0.3 * sc + Vector3(0, 2.2 * sc, 0), (0.85 + 0.12 * f) * sc, 0.0, 0.55, f)
	if f > 1:
		_stars(root, 8 * f, 0.9 * sc, Vector3(0, 1.8 * sc, 0))


## Spin Cut: a web of threads is strung across the circle, and one sweep of the
## blades goes through all of it.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var f := _form(area)
	_web(root, r * 0.90, 6 + 2 * f, 2 + f, 0.45, 0.30, THREAD)
	if f > 2:
		_web(root, r * 0.62, 8, 3, 0.62, 0.34, STAR, 0.06)
	var steel: Array = ["6E5AA8", "D9C8FF", "FFFFFF"] if f < 3 else ["A8782A", "FFD77A", "FFFFFF"]
	SlashFx.cut(root, steel, 4.4, [[SlashFx.at(0.55, r * 0.95, 0.0, 0.05), 0.05, 1.0], [SlashFx.at(0.60, r * 0.80, PI, -0.05), 0.09, 1.0]], 0.34, {"body": 0.30})
	StrandFx.up(root, StrandFx.hoop(), THREAD, [[Transform3D(Basis.from_scale(Vector3(r * 0.92, 1, r * 0.92)), Vector3(0, 0.10, 0)), 0.05, 0.12]], 0.4)
	_ends(root, 10 + 5 * f, Vector3(0, 0.5, 0), {"out": r * 1.5, "ring": r * 0.5, "delay": 0.12})
	if f > 1:
		_stars(root, 10 * f, r * 0.8)


## Both blades shut on a thread strung in front of the target.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := int(rec.get("skin_form", 1))
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	var steel: Array = ["6C5C96", "CDBDF2", "FFFFFF"] if f < 3 else STAR
	SlashFx.cut(pivot, steel, 1.2, [[SlashFx.at(0.0, reach, 0.0, 0.45), 0.0, 1.0], [SlashFx.at(0.0, reach, 0.0, -0.45), 0.0, -1.0]], 0.24, {"swell": Vector2(0.85, 1.0), "body": 0.55})
	Myths.taut(pivot, THREAD, [[Vector3(-0.6, 0.35, reach), Vector3(0.6, -0.25, reach), 0.0]], 0.16, 0.09)
	_ends(pivot, 1 + f, Vector3(0, 0, reach), {"delay": 0.08, "size": 0.28, "out": 1.6, "up": 1.6, "life": 0.5})
	return true


## A stitch across the body, pulled tight and cut.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, src) -> void:
	var big: bool = rec.ground == "cut_line"
	var f := _form(src)
	var k := (1.5 if big else 0.95) * sc
	var way := Vector3(0.80, 0.58, 0.1).normalized()
	Myths.taut(root, THREAD, [[-way * k, way * k, 0.0]], 0.28, 0.13)
	var cross_ := Vector3(-0.58, 0.80, 0.1).normalized() * 0.26 * k
	var ties := []
	for i in 5:
		var at := way * k * (-0.7 + 0.35 * i)
		ties.append([at - cross_, at + cross_, 0.02 * i])
	Myths.taut(root, THREAD, ties, 0.30, 0.08)
	_ends(root, 9 if big else 5, Vector3.ZERO, {"delay": 0.12})
	if big:
		_snip(root, Vector3(0, 0.1, 0.45) * sc, 1.05 * sc, 0.55, 0.50, f)
		_gather(root, 6 + 2 * f, 1.7 * sc, 0.8 * sc, Vector3.ZERO, 0.24)
		if f > 1:
			_stars(root, 8 * f, 0.7 * sc, Vector3.ZERO, {"speed": 3.0})


## The loaded cut: threads wound round them, waiting, with a needle's glint.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(2.5, 0.9), THREAD, [[Transform3D(Basis.from_scale(Vector3(0.85, 1.2, 0.85) * sc), Vector3(0, 0.15, 0)), 0.0, 0.07]], life, {"spin": 1.6})
	StrandFx.up(root, StrandFx.helix(2.5, 0.9), STAR, [[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.95, 1.1, 0.95) * sc), Vector3(0, 0.15, 0)), 0.1, 0.05]], life, {"spin": -1.2})


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	# Mended: stitches run up the body.
	StrandFx.up(root, StrandFx.helix(1.5, 0.8), THREAD, [[Transform3D(Basis.from_scale(Vector3(0.6, 1.7, 0.6) * sc), Vector3.ZERO), 0.0, 0.10]], 0.6, {"climb": 0.4})
	return false


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var ram: bool = rec.ground == "molten_run"
	var f := _form(u)
	var lead := WakeFx.lead(u, 0.9 * sc)
	if lead != null:
		# A needle out in front, its threads drawn after it.
		var needle := AbilityFx._cyl(0.05 * sc, 1.5 * sc)
		needle.top_radius = 0.006
		AbilityFx._mesh(lead, needle, DarkRelay.glow_mat(EDGE if f < 3 else GILT_LIT, 1.4), Vector3(-0.3 * sc if not ram else 0.0, 0, 1.0 * sc), Vector3(90, 0, 0))
		var paths := []
		for i in (3 if not ram else 5) + f:
			var a := TAU * i / 5.0
			var pts := []
			for k in 13:
				var t := k / 12.0
				var wide := (0.15 + (0.75 if ram else 0.35) * t) * sc
				pts.append(Vector3(cos(a + t * 3.0) * wide, sin(a + t * 3.0) * wide, (0.9 - 3.2 * t) * sc))
			paths.append(pts)
		RibbonFx.strands(lead, THREAD, paths, 0.13, 0.05, 60.0, 0.1)
		if ram:
			# Threads stretched across the way ahead, snapping on the blades.
			for s: float in [-1.0, 1.0]:
				SlashFx.cut(lead, ["6E5AA8", "D9C8FF", "FFFFFF"] if f < 3 else ["A8782A", "FFD77A", "FFFFFF"], 1.2, [[SlashFx.at(0.0, 1.1 * sc, 0.35 * s, 0.5 * s), 0.0, 1.0]], 0.9, {"body": 0.25})
		if f > 1:
			_stars(lead, 14 * f, 0.6 * sc, Vector3.ZERO, {"once": false, "world": true, "life": 0.6})
	WakeFx.behind(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		# It sews the deck shut behind them: a seam with cross stitches.
		var up := Vector3(0, 0.06, 0)
		Myths.taut(root, THREAD, [[-way * 0.42 + up, way * 0.42 + up, 0.0], [side * 0.30 - way * 0.14 + up, -side * 0.30 + way * 0.14 + up, 0.05], [side * 0.30 + way * 0.26 + up, -side * 0.30 + way * 0.50 + up, 0.08]], 0.9, 0.10)
		if n % 2 == 0:
			_ends(root, 3, Vector3(0, 0.4, 0), {"out": 1.6, "size": 0.28})
		if ram:
			Myths.taut(root, THREAD, [[side * 0.9 + Vector3(0, 0.05, 0), way * 0.3 + Vector3(0, 1.1, 0), 0.0], [-side * 0.9 + Vector3(0, 0.05, 0), way * 0.3 + Vector3(0, 1.1, 0), 0.02]], 0.35, 0.08))
	return true


## Molten Rush's seam: a row of stitches that glows for as long as it hurts.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = zone.a.distance_to(zone.b)
	var half: float = zone.width * 0.5
	var f := _form(zone)
	var n := maxi(int(far / 0.55), 2)
	var seam := []
	var ties := []
	var tongues := []
	for i in n + 1:
		var z := far * (float(i) / n - 0.5)
		seam.append(Vector3(half * 0.12 * (RiseFx.odd(i * 3) - 0.5), 0.06, z))
		if i < n:
			var y := Vector3(0, 0.07, z + far * 0.5 / n)
			var lean := far * 0.22 / n
			ties.append([y + Vector3(half * 0.72, 0, -lean), y + Vector3(-half * 0.72, 0, lean), 0.02 * i])
			# Where each stitch goes in, its thread stands up a little and burns.
			for s: float in [-1.0, 1.0]:
				tongues.append([y + Vector3(half * 0.72 * s, -0.05, -lean * s), 0.26, 0.42 + 0.35 * RiseFx.odd(i * 5 + int(s)), 0.0])
	StrandFx.up(root, StrandFx.strip(seam), THREAD, [[Transform3D.IDENTITY, 0.0, 0.26]], zone.duration)
	Myths.taut(root, THREAD if f < 3 else STAR, ties, zone.duration, 0.12)
	var fire := FlameFx.light(root, THREAD, tongues, 60.0, Vector2.ZERO, false)
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.5, 1.2, 1.9), "size": 0.08, "amount": clampi(int(far * 3.0), 8, 30), "life": 0.9,
		"box": Vector3(half * 0.6, 0.05, far * 0.5), "dir": Vector3.UP, "spread": 20.0, "speed": 0.9, "gravity": Vector3(0, 0.6, 0)})
	var burn := Burn.new()
	burn.zone = zone
	burn.fire = fire
	root.add_child(burn)
	return true


## The thread at the waist goes taut, takes them up, and is cut below.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The thread has reeled Shear in: its end whips up after them, shedding stars.
	Myths.taut(root, THREAD, [[Vector3(0, 1.7 * sc, 0), Vector3(0, 5.0 * sc, 0), 0.0]], 0.35, 0.16)
	Myths.taut(root, THREAD, [[Vector3(0, 3.0 * sc, 0), Vector3(0, 6.0 * sc, 0), 0.18]], 0.35, 0.12)
	_ends(root, 9, Vector3(0, 1.8 * sc, 0), {"delay": 0.05, "up": 2.0})
	_stars(root, 26, 0.8 * sc, Vector3(0, 1.8 * sc, 0))
	return true


## Every string that held them lets go at once.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The strings are cut (0.13) and drop slack on the floor (0.99 to 1.14); stars
	# are left where the heap was.
	var lines := []
	for i in 5:
		var x := (-0.6 + 0.3 * i) * sc
		lines.append([Vector3(x * 0.8, 1.0 * sc, 0), Vector3(x * 1.4, 4.4 * sc, -0.4), 0.0])
	Myths.taut(root, THREAD, lines, 0.22, 0.09)
	Myths.snip(root, Vector3(0, 2.7 * sc, 0.2), 1.0 * sc, PI * 0.5, 0.42, GILT, GILT_LIT, 0.09)
	_ends(root, 14, Vector3(0, 2.4 * sc, 0), {"delay": 0.14, "up": 0.6, "life": 1.1})
	_ends(root, 8, Vector3(0, 0.4 * sc, 0), {"delay": 1.58, "up": 1.6, "out": 1.6, "life": 0.9})
	_stars(root, 22, 0.8 * sc, Vector3(0, 0.3, 0), {"delay": 1.55, "life": 1.2, "speed": 0.8, "gravity": Vector3(0, 0.5, 0)})
	return true
