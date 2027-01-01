extends "res://visuals/fx_kits/glass.gd"
## Thousand Cuts' effects: petals of thin glass and long bright cuts. A clear
## ball gown's blue at first, crystal petals in lilac at level 6, and every
## color of a church window at level 12, with more petals and cuts each time.
## Reach, width and timing are Glass's own.

## Seconds after death when the glass breaks, and when the slipper stops rocking.
const BREAK := 0.3
const AFTER := 1.55
## Glow, body and heart of a cut, by form.
const CUT := [["3E7CD8", "BFE4FF", "FFFFFF"], ["8238C0", "EBB4FF", "FFFFFF"], ["3A62D8", "B8DCFF", "FFFFFF"]]
## Petal paints: how many a form has is how many colors fly.
const PETALS := [["CBEBFF", "8CC4F4"], ["F6D8FF", "BE9CF4", "FFFFFF"], ["3E7BE8", "9A4FE0", "E860B8", "F2B23C", "2FB4D8"]]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## `count` petals, each placed by move(i, t); they share out the form's colors.
static func _petals(root: Node3D, f: int, count: int, life: float, reach: float, move: Callable) -> void:
	var paints: Array = PETALS[f]
	var kinds := mini(paints.size(), count)
	for k in kinds:
		var mine := (count - k + kinds - 1) / kinds
		PropFx.play(root, petal(paints[k]), mine, life, reach, func(i: int, t: float) -> Transform3D: return move.call(i * kinds + k, t), {"glow": 1.0, "rough": 0.12})


## Petals thrown off `at` that turn over as they come down.
static func _shed(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0) -> void:
	_petals(root, f, count, life + delay, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE)


## A flower of petals standing round `root`, `r` wide, that opens as it comes up.
static func _flower(root: Node3D, f: int, count: int, r: float, size: float, open: float, life: float, delay := 0.0, turn := 0.0) -> void:
	_petals(root, f, count, life + delay, r + size + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		var up := PropFx.pop(t, life, 0.14, 0.2)
		if up <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + turn
		var lean := open * smoothstep(0.0, 0.3, t)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(1, 1, 1) * size * up), Vector3(sin(a) * r, 0.03, cos(a) * r)))


## Long thin cuts: `lines` are [middle, the way it runs (its whole length), delay].
static func _cuts(root: Node3D, f: int, lines: Array, width: float, life: float) -> void:
	var rays := []
	for l: Array in lines:
		for s in [-0.5, 0.5]:
			rays.append([l[0], l[1] * s, width, l[2]])
	RayFx.light(root, CUT[f], rays, life, {"boil": 0.05, "tip": 0.95, "taper": 0.9, "foot": 0.0, "flow": 1.0, "open_by": 0.06})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"slipstream":
			_flower(root, f, 7 + 2 * f, 0.4 * sc, 0.75 * sc, 0.9, 0.5)
			_shed(root, f, 6 + 3 * f, Vector3(0, 0.8, 0) * sc, 2.4, 2.4, 0.26 * sc, 0.8)
		"shatterpoint":
			_flower(root, f, 8 + 2 * f, 0.45 * sc, 0.95 * sc, 0.45, 0.5)
		"thousand_edges":
			_flower(root, f, 9 + 3 * f, 0.55 * sc, 1.3 * sc, 0.5, 0.75)
			_flower(root, f, 7, 0.3 * sc, 1.7 * sc, 0.2, 0.7, 0.05, 0.3)
			StrokeFx.sweep(root, CUT[f], 5.0, 0.2, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.5 * sc, 0.0, 0.2), 0.0], [StrokeFx.at(Vector3(0, 1.2, 0) * sc, 1.25 * sc, 2.0, -0.25, true), 0.05]], 0.4)
		_:
			_flower(root, f, 5 + f, 0.35 * sc, 0.55 * sc, 0.8, 0.4)
			StrokeFx.sweep(root, CUT[f], 3.0, 0.16, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.05 * sc, 0.6, 0.35), 0.0]], 0.3)


## Shatter: a closed bud of glass stands where it will go off.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	_flower(tel, f, 7 + 2 * f, area.radius * 0.28, minf(area.radius * 0.7, 1.4), -0.25, maxf(area.delay, 0.1) + 0.1)


## It opens to its real edge in one beat, and cracks from side to side.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	_flower(root, f, 9 + 2 * f, r * 0.42, r * 0.5, 1.25, 0.6)
	_flower(root, f, 7 + 2 * f, r * 0.2, r * 0.55, 0.75, 0.6, 0.03, 0.3)
	if f > 0:
		_flower(root, f, 12 + 3 * f, r * 0.66, r * 0.33, 1.35, 0.55, 0.05, 0.15)
	var lines := []
	for i in 4 + 2 * f:
		var a := PI * i / (4 + 2 * f) + 0.3
		lines.append([Vector3(0, 0.35 + 0.12 * i, 0) + Vector3(sin(a * 3.0), 0, cos(a * 3.0)) * r * 0.12, Vector3(cos(a), 0.12 * (i % 3 - 1), sin(a)) * r * 1.85, 0.02 * i])
	_cuts(root, f, lines, 0.2, 0.4)
	_shed(root, f, 18 + 9 * f, Vector3(0, 0.6, 0), 3.8, 4.8, 0.32, 0.95, 0.1)
	StrokeFx.sweep(root, CUT[f], 5.8, 0.10, [[StrokeFx.at(Vector3(0, 0.4, 0), r * 0.95), 0.02]], 0.45)


## Slipstream: a waltz turn at every step. Petals stand where the skirt was, and
## one long cut runs beside them.
func dash(u, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		_flower(root, f, 5 + f, 0.25 * sc, 0.6 * sc, 1.0, 0.5, 0.0, n * 0.7)
		var side := way.cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4) * sc
		_cuts(root, f, [[side + Vector3(0, 0.9 + 0.25 * (n % 3), 0) * sc, way * 2.0 + Vector3(0, 0.3 * (n % 3 - 1), 0), 0.0]], 0.13, 0.35)
		_shed(root, f, 2 + 2 * f, side + Vector3(0, 0.9, 0), 1.4, 1.8, 0.24, 0.7, 0.15), 1.1)
	var lead := AbilityFx.Follow.new()
	lead.target = u
	lead.offset = Vector3(0, 0.95 * sc, 0)
	lead.until_not_dashing = true
	lead.max_time = 1.5
	lead.face_motion = true
	lead.linger = 0.1
	if AbilityFx.spawn_into_world(lead, u.global_position + lead.offset):
		RayFx.light(lead, CUT[f], [[Vector3(0.28, 0.25, 0) * sc, Vector3(0, 0, -2.2), 0.2, 0.0], [Vector3(-0.28, 0.1, 0) * sc, Vector3(0, 0, -2.2), 0.2, 0.0]],
			60.0, {"flow": 12.0, "tip": 0.9, "taper": 0.9, "foot": 0.05})
	return true


## One long petal, edge first, or a wall of them as wide as the ability.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	if rec.shape == "edge_storm":
		_wall(node, f, w)
		return
	var count := 1 + 2 * f
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	_petals(node, f, count, 60.0, 3.0, func(i: int, t: float) -> Transform3D:
		var side := 0.0 if i == 0 else (w * 0.5 if i % 2 == 1 else -w * 0.5) * (1.0 + 0.3 * ((i - 1) / 2))
		var back := 0.0 if i == 0 else 0.5 + 0.35 * ((i - 1) / 2)
		return Transform3D(Basis(Vector3.BACK, t * 9.0 + i) * flat * Basis.from_scale(Vector3(w * 1.1, w * 3.4, w * 1.1) * (1.0 if i == 0 else 0.62)), Vector3(side, 0, -back - w * 1.6)))
	RayFx.light(node, CUT[f], [[Vector3(0, 0, w * 0.9), Vector3(0, 0, -3.6), w * 0.55, 0.0]], 60.0, {"flow": 8.0, "tip": 0.9, "taper": 0.9, "foot": 0.05})
	TrackFx.shot(node, 1.2, func(root: Node3D, _way: Vector3, _n: int) -> void:
		_shed(root, f, 1 + f, Vector3(0, 0.9, 0), 0.7, 0.8, 0.2, 0.6), 0.8)


func _wall(node: Node3D, f: int, w: float) -> void:
	var count := clampi(int(w * 8.0), 14, 26) + 5 * f
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	_petals(node, f, count, 60.0, w + 3.0, func(i: int, t: float) -> Transform3D:
		var x := ((i + 0.5) / count - 0.5) * w * 0.96
		var at := Vector3(x, 0.75 * (RiseFx.odd(i * 5 + 1) - 0.45) + 0.06 * sin(t * 8.0 + i), -1.7 * RiseFx.odd(i * 7 + 3) - absf(x) * 0.35)
		return Transform3D(Basis(Vector3.UP, (RiseFx.odd(i * 11) - 0.5) * 0.4) * Basis(Vector3.BACK, t * (4.0 + 4.0 * RiseFx.odd(i)) + i) * flat * Basis.from_scale(Vector3(0.42, 0.95, 0.42) * (0.75 + 0.55 * RiseFx.odd(i * 3))), at))
	var tails := []
	for i in 7 + 2 * f:
		var x := ((i + 0.5) / (7 + 2 * f) - 0.5) * w * 0.94
		tails.append([Vector3(x, 0.5 * (RiseFx.odd(i * 5) - 0.4), 0.3 - absf(x) * 0.3), Vector3(0, 0, -2.8), 0.17, 0.0])
	RayFx.light(node, CUT[f], tails, 60.0, {"flow": 12.0, "tip": 0.9, "taper": 0.9, "foot": 0.05})
	TrackFx.shot(node, 1.15, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var lines := []
		for s in [-1.0, 1.0]:
			lines.append([side * s * w * 0.42 * (0.6 + 0.4 * RiseFx.odd(n * 3 + int(s))) + Vector3(0, 0.15, 0), way * 1.5 + Vector3(0, 0.25, 0), 0.0])
		_cuts(root, f, lines, 0.14, 0.4)
		_shed(root, f, 2 + 2 * f, Vector3(0, 0.6, 0), w * 0.6, 2.4, 0.26, 0.7), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	var many: int = {"thousand_edges": 3, "shatterpoint": 1}.get(rec.ground, 2)
	var lines := []
	for i in many + f:
		var a := PI * (i + 0.35) / (many + f) + 0.25
		lines.append([Vector3(0, 0, 0.15), Vector3(cos(a), sin(a), 0) * 3.0 * sc, 0.035 * i])
	_cuts(root, f, lines, 0.17 * sc, 0.32)
	_petals(root, f, 5 + 3 * f, 0.8, 4.0, func(i: int, t: float) -> Transform3D:
		var at := PropFx.thrown(i, 5 + 3 * f, t, Vector3(0, 0.95, 0) * sc, 2.4, 2.6, 0.30 * sc, 0.75)
		at.origin.y -= 0.95 * sc
		return at)


## Refraction: one clean cut goes through them, and the color it leaves fans
## out on the far side.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc := AbilityFx._scale(target)
	var away: Vector3 = target.global_position - u.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	var chest := Vector3(0, 1.05 * sc, 0)
	_cuts(root, f, [[chest, away * 3.4 * sc, 0.0]], 0.22 * sc, 0.4)
	var many := 3 + 2 * f
	_petals(root, f, many, 0.75, 4.0, func(i: int, t: float) -> Transform3D:
		var a := (float(i) / (many - 1) - 0.5) * 1.5 * smoothstep(0.0, 0.18, t)
		var way := away.rotated(Vector3.UP, a) + Vector3(0, 0.35, 0)
		return Transform3D(RiftFx.turned(way.normalized()) * Basis.from_scale(Vector3.ONE * 0.95 * sc * PropFx.pop(t, 0.75, 0.1, 0.25)), chest + way * (0.25 + 0.5 * t)))
	return true


## Basic attack: one thin cut across them, two from level 12, and a petal or
## two off the hem.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	var cuts := [[SlashFx.at(0.0, reach, 0.0, 0.35), 0.0, 1.0]]
	if f == 2:
		cuts.append([SlashFx.at(0.05, reach, 0.0, -0.45), 0.05, -1.0])
	SlashFx.cut(pivot, CUT[f], 1.9, cuts, 0.24, {"swell": Vector2(0.9, 1.0), "body": 0.35})
	_cuts(pivot, f, [[Vector3(0, 0, reach), Vector3(1.9, 0.6, 0), 0.05]], 0.11, 0.2)
	_shed(pivot, f, 2 + 2 * f, Vector3(0, 0, reach), 1.2, 1.2, 0.2, 0.55)
	return true


## The clock has struck and there is only a slipper: twelve strokes of light
## stand round it, and go out one after another.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	var strokes := []
	for i in 12:
		var a := -TAU * i / 12.0
		var way := Vector3(sin(a), 0, -cos(a))
		strokes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(1, (0.42 if i % 3 == 0 else 0.25) * sc, 1)), way * 0.95 * sc + Vector3(0, 0.08, 0)), 0.05 * i, 0.12])
	StrandFx.up(root, StrandFx.line(), CUT[f], strokes, 0.7, {"taper": 0.0})
	_shed(root, f, 7 + 4 * f, Vector3(0, 0.9, 0) * sc, 1.4, 2.6, 0.26 * sc, 1.1)
	return true


## All of it breaks at BREAK but the slipper. When that lies still the last pieces settle round it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, BREAK, func() -> void:
		_shed(root, f, 14 + 8 * f, Vector3(0, 1.0, 0) * sc, 2.2, 3.0, 0.34 * sc, 1.2)
		_cuts(root, f, [[Vector3(0, 1.1, 0) * sc, Vector3(2.6, 0.9, 0) * sc, 0.0], [Vector3(0, 1.0, 0) * sc, Vector3(-2.2, 1.6, 0.3) * sc, 0.06]], 0.18 * sc, 0.4))
	MomentKit.later(root, AFTER, func() -> void:
		StrandFx.up(root, StrandFx.hoop(), CUT[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.6 * sc), Vector3(0, 0.06, 0)), 0.0, 0.09]], 0.8, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
		_flower(root, f, 5 + 2 * f, 0.35 * sc, 0.32 * sc, 1.4, 0.9))
	return true


# ----------------------------------------------------------------- shapes

## One curved glass petal a unit tall from its foot, bright along its rim.
static func petal(hex: String) -> ArrayMesh:
	return PropFx.made("cuts_petal_" + hex, func(st: SurfaceTool) -> void:
		var body := PropFx.paint(hex, 0.45)
		var vein := PropFx.paint(Color(hex).lerp(Color.WHITE, 0.45).to_html(false), 0.7)
		var rim := PropFx.paint("FFFFFF", 1.1)
		var rows := [[0.0, 0.03], [0.25, 0.15], [0.55, 0.23], [0.82, 0.16], [1.0, 0.0]]
		var spot := func(row: Array, side: float) -> Vector3:
			return Vector3(row[1] * side, row[0], 0.16 * row[0] * row[0] - 0.9 * pow(absf(row[1] * side), 2.0))
		for k in rows.size() - 1:
			for s in [-1.0, 1.0]:
				PropFx.face(st, [spot.call(rows[k], 0.0), spot.call(rows[k + 1], 0.0), spot.call(rows[k + 1], s * 0.8), spot.call(rows[k], s * 0.8)], vein if s > 0.0 else body)
				PropFx.face(st, [spot.call(rows[k], s * 0.8), spot.call(rows[k + 1], s * 0.8), spot.call(rows[k + 1], s), spot.call(rows[k], s)], rim))


## A closed flower on a long cut marks where the petal stuck.
func stuck(root: Node3D, rec: Dictionary, way: Vector3, life: float) -> void:
	var f := _f(rec)
	var hang := Node3D.new()
	hang.position = Vector3(0, 0.8, 0)
	hang.basis = RiftFx.turned((Vector3(0, 0.75, 0) - way).normalized())
	root.add_child(hang)
	_flower(hang, f, 5 + f, 0.1, 1.0, 0.18, life)
	_cuts(root, f, [[Vector3(0, 0.9, 0), (Vector3(0, 0.75, 0) - way).normalized() * 2.2, 0.0]], 0.16, life)


## It opens all at once.
func pulled(root: Node3D, rec: Dictionary, r: float) -> void:
	var f := _f(rec)
	_flower(root, f, 9 + 2 * f, r * 0.3, r * 0.7, 1.25, 0.5)
	_shed(root, f, 10 + 4 * f, Vector3(0, 0.9, 0), 2.8, 3.0, 0.28, 0.8)
	StrokeFx.sweep(root, CUT[f], 6.0, 0.14, [[StrokeFx.at(Vector3(0, 0.9, 0), r), 0.0]], 0.35)
