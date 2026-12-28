extends "res://visuals/fx_kits/albedo.gd"
## Mirror Queen's effects: light that bounces from one hanging mirror to the
## next. Silver hand mirrors at first, dark glass in thorns at level 6, gilt
## windows on the night sky at level 12, with more mirrors each time. Reach,
## timing and warnings are Albedo's own.

## Seconds after death when the mirror breaks, and when the last pane lies still.
const BREAK := 0.3
const AFTER := 1.55
## Glow, body and heart of his light, by form.
const LIGHT := [["6E8FB8", "D6E6F8", "FFFFFF"], ["4A2E8C", "B7A0F0", "F6F0FF"], ["2A48C0", "8FB8FF", "FFF4D0"]]
const GILT := ["B8801E", "FFD27A", "FFF6DC"]

## The form being drawn, 0 to 2.
var now := 0


func _form(rec: Dictionary) -> void:
	now = clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Every pane of the kit in this form's light.
func _mirrors(root: Node3D, pieces: Array, life: float, look := {}, mesh: Mesh = null) -> PaneFx.Panes:
	return PaneFx.up(root, mesh if mesh != null else PaneFx.panel(), LIGHT[now], pieces, life, {"mirror": 0.9, "glass": 0.4}.merged(look, true))


## Mirrors standing in the air, `spots` as [where, the way it faces, height,
## delay]. They swing in, hang and fold away edge on.
func _hang(root: Node3D, spots: Array, life: float) -> void:
	var reach := 2.0
	for s: Array in spots:
		reach = maxf(reach, (s[0] as Vector3).length() + 1.5)
	PropFx.play(root, mirror(now), spots.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var u: float = t - s[3]
		if u <= 0.0 or u >= life:
			return PropFx.GONE
		var turn := (1.0 - smoothstep(0.0, 0.16, u)) * 1.5 + smoothstep(life - 0.16, life, u) * 1.5
		var sway := 0.05 * sin(u * 5.0 + i * 2.0)
		return Transform3D(PaneFx.facing(s[1]) * Basis(Vector3.UP, turn) * Basis(Vector3.BACK, sway) * Basis.from_scale(Vector3.ONE * float(s[2])), s[0] + Vector3(0, 0.04 * sin(u * 3.0 + i), 0)), {"glow": 1.1, "rough": 0.2, "metal": 0.25})


## One beam that runs along `path`, bouncing at every corner. A glint marks
## each bounce.
func _bounce(root: Node3D, path: Array, width: float, life: float, step := 0.035, delay := 0.0, colors := []) -> void:
	var rays := []
	var glints := []
	for i in path.size() - 1:
		rays.append([path[i], path[i + 1] - path[i], width, delay + step * i])
		glints.append([Transform3D(PaneFx.facing(Vector3(0, 0.5, 1)) * Basis(Vector3.BACK, i * 0.7) * Basis.from_scale(Vector3.ONE * width * 1.7), path[i + 1]), delay + step * (i + 1)])
	RayFx.light(root, LIGHT[now] if colors.is_empty() else colors, rays, life, {"boil": 0.15, "tip": 0.05, "open_by": 0.1})
	_mirrors(root, glints, life, {"unfold": 1.0, "mirror": 0.0, "edge": 1.4}, PaneFx.shard())


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_form(rec)
	match rec.ground:
		"flash_bulb":
			_mirrors(root, PaneFx.ring(4 + now, 0.6 * sc, Vector2(0.34, 0.5) * sc, -0.2, 0.0, 0.015), 0.35, {"gather": 0.4}, PaneFx.sail())
		"mirror_plate":
			_hang(root, _around(3 + now, 1.05 * sc, 1.35 * sc, 0.8 * sc, 0.03), 0.5)
		"step_in":
			# He leaves through a mirror, and it breaks behind him.
			_hang(root, [[Vector3(0, 1.0 * sc, 0), Vector3(0, 0.2, 1), 2.0 * sc, 0.0]], 0.3)
			_shatter(root, Vector3(0, 1.0 * sc, 0), 8 + 4 * now, 0.34 * sc, 0.3)
		"white_out":
			_hang(root, _around(5 + now, 1.15 * sc, 1.7 * sc, 1.0 * sc, 0.03), 0.7)
			_bounce(root, _star(5 + now, 1.1 * sc, 1.7 * sc), 0.16 * sc, 0.45)
			if now > 0:
				_mirrors(root, PaneFx.ring(8, 1.0 * sc, Vector2(0.62, 1.7) * sc, -0.12, 0.0, 0.015), 0.6, {"gather": 0.6}, PaneFx.sail())
		_:
			var at := []
			for i in 3 + now:
				var a := TAU * i / (3 + now)
				at.append([Transform3D(PaneFx.facing(Vector3(sin(a), 0.1, cos(a))) * Basis.from_scale(Vector3(0.6, 0.6, 1) * sc), Vector3(sin(a) * 0.6, 1.15, cos(a) * 0.6) * sc), 0.0])
			_mirrors(root, at, 0.4, {"unfold": 1.0}, PaneFx.disc())


## Mirrors in a ring `r` wide, `y` high, facing the middle.
func _around(count: int, r: float, y: float, size: float, step := 0.02) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * r + Vector3(0, y, 0), -way + Vector3(0, -0.15, 0), size, step * i])
	return out


## The path of a beam that bounces round `_around`'s mirrors, crossing the
## middle, and comes back to the first.
func _star(count: int, r: float, y: float) -> Array:
	var out := []
	# A stride of two closes a triangle after just three of six mirrors.
	var six := [0, 3, 1, 4, 2, 5, 0]
	var skip := 2 if count % 2 == 1 else (count / 2 - 1 if count > 4 else 1)
	for i in count + 1:
		var slot: int = six[i] if count == 6 else i * skip
		var a := TAU * (slot + 0.5) / count
		out.append(Vector3(sin(a) * r, y, cos(a) * r))
	return out


## Mirror Plate: the plates that ride round him are real mirrors, and from
## level 6 a beam runs from one to the next.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_form(rec)
	super(ev, u, root, rec)
	if rec.ground != "mirror_plate" or not AbilityFx._ok(u):
		return
	for on in u.get_children():
		if not on.has_meta("mirror_plates") or on.is_queued_for_deletion():
			continue
		for p in on.get_children():
			if p is Plates and p._panes != null:
				_dress_plates(p)


func _dress_plates(p: Plates) -> void:
	var f := now
	var big: float = p.big
	var life: float = p.life
	PropFx.play(p._panes, mirror(f), 3, life, 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 3.0
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 1.15 * big * PropFx.pop(t, life, 0.2, 0.2)), Vector3(sin(a), 0.86, cos(a)) * Vector3(1.06, 1.0, 1.06) * big), {"glow": 1.1, "rough": 0.2, "metal": 0.25})
	if f > 0:
		var beams := []
		for i in 3:
			var a := TAU * i / 3.0
			var b := TAU * (i + 1) / 3.0
			for k in f:
				var y := (0.86 + 0.4 * k) * big
				beams.append([Vector3(sin(a) * big, y, cos(a) * big), Vector3(sin(b) - sin(a), 0, cos(b) - cos(a)) * big, 0.09 * big, 0.15 + 0.08 * i])
		RayFx.light(p._panes, LIGHT[f], beams, life, {"boil": 0.15, "tip": 0.05, "power": 0.6})


## Damage thrown back: from his armor up to a mirror, and down into whoever
## dealt it. At level 12 the light splits in three on the way.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if not AbilityFx.viewer_sees(u):
		return false
	_form(rec)
	var to := Vector3(0, 1.0 * AbilityFx._scale(target), 0)
	var from: Vector3 = u.global_position - root.global_position + Vector3(0, 1.1, 0)
	var side := (to - from).cross(Vector3.UP).normalized()
	var spots := []
	for i in 1 + now:
		var off: float = [0.0, 0.9, -0.9][i]
		var by := from.lerp(to, 0.5) + side * off + Vector3(0, 1.35 - 0.35 * absf(off), 0)
		spots.append([by, ((from + to) * 0.5 - by) + Vector3(0, 0, 0.6), 0.7, 0.0])
		_bounce(root, [from, by, to], 0.18, 0.3, 0.05, 0.02 * i)
	_hang(root, spots, 0.45)
	_shatter(root, to, 6 + 2 * now, 0.26, 0.35, from.direction_to(to))
	return true


## Flash: his light runs down the cone from mirror to mirror, side to side,
## out to its real end.
func cone(cone, root: Node3D, rec: Dictionary) -> bool:
	_form(rec)
	var far: float = cone.length
	var half := deg_to_rad(float(cone.angle) * 0.5)
	var from := Vector3(0, 1.5, 0.2)
	var count := 5 + now
	for run in 1 + now:
		var path := [from]
		var spots := []
		for i in count:
			var u := (i + 1.0) / count
			var s := (1.0 if (i + run) % 2 == 0 else -1.0) * (1.0 if run < 2 else 0.4)
			var a := half * 0.86 * s
			var at := Vector3(sin(a), 0, cos(a)) * far * lerpf(0.24, 0.94, u) + Vector3(0, 1.05 - 0.2 * run, 0)
			path.append(at)
			if run < 2:
				spots.append([at + Vector3(sin(a), 0, 0) * 0.12, Vector3(-signf(s), 0.1, -0.15), 0.8 + 0.1 * now, 0.02 * i])
		_bounce(root, path, 0.34 - 0.07 * run, 0.42, 0.022, 0.03 * run, GILT if run == 2 else [])
		if not spots.is_empty():
			_hang(root, spots, 0.55)
	# The whole cone goes white under it.
	var rays := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0)
		rays.append([from, Vector3(sin(a), 0, cos(a)) * far * 0.92 + Vector3(0, 0.25, 0) - from, 0.4, 0.01 * absf(i - 3)])
	RayFx.light(root, LIGHT[now], rays, 0.36, {"boil": 0.3, "tip": 0.6, "taper": -0.6, "power": 0.7})
	var haze := []
	for i in 12:
		var a := lerpf(-half, half, fmod(i * 0.618, 1.0)) * 0.92
		var r := far * sqrt((i + 1.5) / 14.0) * 0.92
		haze.append([Vector3(sin(a) * r, 0.3, cos(a) * r), Vector3(sin(a), 0.2, cos(a)) * 1.2, 0.6 + r * 0.12, 0.03 + 0.02 * r])
	PuffFx.burst(root, HAZE_LOW, HAZE, haze, 0.45, 0.22, {"glow": 0.8})
	return true


## Step In reaching the ally: mirrors swing shut round them like doors.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	_form(rec)
	super(root, rec, sc, u, src)
	_hang(root, _around(3 + now, 1.0 * sc, 1.3 * sc, 0.75 * sc, 0.04), 0.9)
	if now > 0:
		_bounce(root, _star(3 + now, 0.95 * sc, 1.45 * sc), 0.12 * sc, 0.5, 0.05)
	return true


func dash(u, rec: Dictionary) -> bool:
	_form(rec)
	return super(u, rec)


## White Out: the dome's tiles are cut mirrors, tall ones hang along its far
## side, and a beam goes round them for as long as it stands.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	_form(rec)
	if not super(thing, root, rec):
		return false
	var r: float = thing.radius
	var life: float = thing.duration
	var spots := []
	var path := []
	var count := 4 + now
	for i in count:
		# From one side round the back to the other, never in front of a fight.
		var a := lerpf(PI * 0.55, PI * 1.45, float(i) / (count - 1))
		var way := Vector3(sin(a), 0, cos(a))
		spots.append([way * r * 0.9 + Vector3(0, 1.5, 0), -way, 1.5 + 0.2 * now, 0.08 * i])
	for i in count + 1:
		var k := (i * 2) % (count if count % 2 == 1 else count + 1)
		path.append((spots[mini(k, count - 1)][0] as Vector3) + Vector3(0, 0.3, 0))
	_hang(root, spots, life)
	for k in maxi(1, roundi(life / 0.9)):
		_bounce(root, path, 0.16 + 0.04 * now, 0.6, 0.05, 0.2 + 0.9 * k, GILT if now == 2 and k % 2 == 1 else [])
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_form(rec)
	if rec.ground in ["flash_bulb", "white_out"]:
		_shatter(root, Vector3.ZERO, 6 + 2 * now, 0.3 * sc, 0.4)
		var out := []
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			out.append([Vector3.ZERO, Vector3(cos(a), sin(a), 0.2) * 1.1 * sc, 0.16 * sc, 0.0])
		RayFx.light(root, LIGHT[now], out, 0.28, {"boil": 0.2, "tip": 0.8})


## Basic attack: the big mirror is pushed into them, flat, and the light on it
## jumps off.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_form(rec)
	var reach := clampf(gap - 0.35, 0.8, 1.9)
	PropFx.play(pivot, mirror(now), 1, 0.3, reach + 1.0, func(_i: int, t: float) -> Transform3D:
		var go := 1.0 - pow(1.0 - clampf(t / 0.1, 0.0, 1.0), 3.0)
		return Transform3D(Basis.from_scale(Vector3(0.9, 0.9, 1.0) * clampf((0.3 - t) / 0.12, 0.0, 1.0)), Vector3(0, 0, lerpf(0.5, reach, go))), {"glow": 1.1, "rough": 0.2, "metal": 0.25})
	var rays := []
	for i in 3 + now:
		var a := TAU * i / (3 + now) + 0.4
		rays.append([Vector3(0, 0, reach), Vector3(cos(a), sin(a), 0.35) * (0.7 + 0.1 * now), 0.13, 0.08])
	RayFx.light(pivot, LIGHT[now], rays, 0.22, {"boil": 0.2, "tip": 0.8})
	return true


## The mirror has folded shut on him: a line of light where its edge was, and
## it closes.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_form(rec)
	RayFx.light(root, LIGHT[now], [[Vector3(0, 0.15, 0), Vector3(0, 2.3 * sc, 0), 0.22 * sc, 0.0]], 0.7, {"boil": 0.1, "tip": 0.5, "foot": 0.3, "flow": 2.0})
	_shatter(root, Vector3(0, 2.1 * sc, 0), 8 + 3 * now, 0.2 * sc, 0.3)
	StrandFx.up(root, StrandFx.hoop(), GILT if now == 2 else LIGHT[now], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.1, 0)), 0.05, 0.1]], 0.6, {"swell": Vector2(1.0, 0.05), "taper": 0.0})
	return true


## He breaks at BREAK and three panes land, each with its own sky in it. The
## skies shine up once more as they go, and are gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_form(rec)
	var form := now
	MomentKit.later(root, BREAK, func() -> void:
		now = form
		_shatter(root, Vector3(0, 1.1 * sc, 0), 10 + 4 * form, 0.3 * sc, 0.35))
	MomentKit.later(root, AFTER, func() -> void:
		now = form
		var skies := [["C27A1E", "FFC98A", "FFF2DC"], ["2A48C0", "8FB8FF", "FFFFFF"], ["6A2AC0", "D09CFF", "FFF0FF"]]
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			RayFx.light(root, skies[i], [[Vector3(sin(a) * 0.55, 0.05, cos(a) * 0.4) * sc, Vector3(0, 1.5 + 0.3 * i, 0) * sc, 0.45 * sc, 0.08 * i]], 0.9, {"boil": 0.2, "tip": 0.9, "taper": -0.5, "power": 0.7})
		_mirrors(root, PaneFx.splinters(8 + 3 * form, Vector3(0, 0.3, 0), 0.18 * sc, 0.05, 0.7), 0.9, {"unfold": 1.0, "fly": 1.4}, PaneFx.shard()))
	return true


# ----------------------------------------------------------------- shapes

## A hanging mirror one unit tall around its middle, facing +Z: a silver hand
## mirror, dark glass in a ring of thorns, or a gilt window on the night.
static func mirror(form: int) -> ArrayMesh:
	return PropFx.made("mirror_queen_%d" % form, func(st: SurfaceTool) -> void:
		if form == 2:
			var gold := PropFx.paint("E0A93C", 0.15)
			PropFx.sheet(st, _arch(0.36, 0.5), 0.05, gold, Vector3.ZERO, PropFx.paint("FFE3A0", 0.3))
			PropFx.sheet(st, _arch(0.29, 0.43), 0.066, PropFx.paint("16287C", 0.45))
			for s in [-1.0, 1.0]:
				var z: float = 0.036 * s
				PropFx.sheet(st, PropFx.round_(0.085, 14, Vector2(0.09, 0.2)), 0.006, PropFx.paint("FFF2C8", 1.2), Vector3(0, 0, z))
				PropFx.sheet(st, PropFx.round_(0.07, 14, Vector2(0.125, 0.22)), 0.01, PropFx.paint("16287C", 0.45), Vector3(0, 0, z))
				for p: Vector2 in [Vector2(-0.12, 0.24), Vector2(-0.16, 0.02), Vector2(0.02, -0.02), Vector2(0.15, -0.08), Vector2(-0.05, 0.12)]:
					PropFx.sheet(st, PropFx.round_(0.022, 4, p), 0.006, PropFx.paint("FFFFFF", 1.4), Vector3(0, 0, z))
				PropFx.sheet(st, PackedVector2Array([Vector2(-0.28, -0.42), Vector2(0.28, -0.42), Vector2(0.28, -0.24), Vector2(0.1, -0.12), Vector2(-0.06, -0.25), Vector2(-0.18, -0.17), Vector2(-0.28, -0.27)]), 0.006, PropFx.paint("0B1240", 0.1), Vector3(0, 0, z))
			return
		var up := 0.12 if form == 0 else 0.0
		var rim := PropFx.paint("C9D3E4", 0.15) if form == 0 else PropFx.paint("241A38", 0.05)
		var tall := 0.38 if form == 0 else 0.46
		if form == 1:
			for i in 14:
				var a := TAU * i / 14.0
				var on := Vector2(cos(a) * 0.33, sin(a) * 0.45)
				var out := Vector2(cos(a + 0.35), sin(a + 0.35)) * 0.13
				var side := out.orthogonal().normalized() * 0.035
				PropFx.sheet(st, PackedVector2Array([on - side, on + out, on + side]), 0.03, PropFx.paint("3A2A58", 0.1))
		PropFx.sheet(st, PropFx.round_(tall * 0.76, 22, Vector2(0, up), 1.0 / 0.76), 0.05, rim, Vector3.ZERO, PropFx.paint("FFFFFF" if form == 0 else "8F78D0", 0.4))
		PropFx.sheet(st, PropFx.round_(tall * 0.62, 22, Vector2(0, up), 1.0 / 0.72), 0.066, PropFx.paint("A8CDF0" if form == 0 else "6A4AC0", 0.55))
		for s in [-1.0, 1.0]:
			for k in 2:
				var x := -0.09 + 0.12 * k
				PropFx.sheet(st, PackedVector2Array([Vector2(x - 0.10, up - 0.15), Vector2(x - 0.05 + 0.02 * k, up - 0.15), Vector2(x + 0.09, up + 0.17), Vector2(x + 0.04, up + 0.17)]), 0.006, PropFx.paint("FFFFFF" if form == 0 else "E6DAFF", 1.0), Vector3(0, 0, 0.036 * s))
		if form == 0:
			PropFx.box(st, Vector3(0, -0.37, 0), Vector3(0.06, 0.26, 0.05), rim)
			PropFx.sheet(st, PropFx.round_(0.05, 10, Vector2(0, -0.48)), 0.06, rim))


static func _arch(wide: float, tall: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-wide, -tall), Vector2(wide, -tall), Vector2(wide, tall * 0.25)])
	for i in 7:
		var u := (i + 1) / 8.0
		out.append(Vector2(wide * cos(u * PI * 0.5) , lerpf(tall * 0.25, tall, sin(u * PI * 0.5))))
	out.append(Vector2(0, tall))
	for i in 7:
		var u := (7 - i) / 8.0
		out.append(Vector2(-wide * cos(u * PI * 0.5), lerpf(tall * 0.25, tall, sin(u * PI * 0.5))))
	out.append(Vector2(-wide, tall * 0.25))
	return out
