extends "res://visuals/fx_kits/hush.gd"
## Silent Film's effects: gray frames of film, scratches in white, and title
## cards with nothing to read on them. A clapped-out reel at first, a strip that
## winds round everything at level 6, the whole projector at level 12. All of
## it is in shades of gray. Reach, timing and warnings are Hush's own.

## Seconds after death when she starts to spin, and when her leg has dropped.
const SPIN := 0.7
const AFTER := 1.55
const GRAY := ["55534F", "D9D6CF", "FFFFFF"]
const DIM := ["2C2B2A", "8F8C87", "E8E5DF"]
const BLACK := ["050505", "8E8B86", "F6F3EC"]
const GRAIN := {"mid": Color("CFCCC6"), "other": Color("8A8884")}


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Panels of film grain (see snow()).
static func _grain(root: Node3D, panels: Array, life: float, look := {}) -> void:
	snow(root, panels, life, GRAIN.merged(look))


## Scratches down the picture: thin upright lines `r` around, that jump from
## one place to the next as a worn print does.
static func _scratch(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	var lines := []
	for i in count:
		var a := i * 2.39996 + count
		var far := r * sqrt((i + 0.5) / count)
		lines.append([Transform3D(Basis(Vector3.BACK, 0.10 * (RiseFx.odd(i) - 0.5)) * Basis.from_scale(Vector3(1, tall * (0.5 + 0.6 * RiseFx.odd(i * 3)), 1)), Vector3(cos(a) * far, 0.05 + 0.3 * RiseFx.odd(i * 5), sin(a) * far)), delay + life * 0.45 * RiseFx.odd(i * 7), 0.05])
	StrandFx.up(root, StrandFx.line(), GRAY, lines, life * 0.55, {"taper": 0.3})


## A strip of film: `count` frames that run one behind another along
## path.call(u) for u from 0 to 1, `speed` lengths a second.
static func _strip(root: Node3D, count: int, size: float, life: float, reach: float, path: Callable, speed := 0.6) -> void:
	PropFx.play(root, frame(), count, life, reach, func(i: int, t: float) -> Transform3D:
		var u := (float(i) + 0.5) / count
		var at: Vector3 = path.call(u + t * speed)
		var on: Vector3 = path.call(u + t * speed + 0.01)
		var way := (on - at).normalized() if on.distance_to(at) > 0.0001 else Vector3.RIGHT
		var out := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.99 else Vector3.BACK
		var show := PropFx.pop(t - 0.10 * u, life - 0.10, 0.08, 0.14)
		return Transform3D(Basis(way, out.cross(way).normalized(), out) * Basis.from_scale(Vector3.ONE * size * show), at) if show > 0.0 else PropFx.GONE, {"glow": 1.0, "rough": 0.3})


## A strip wound round someone like a coil.
static func _wind(root: Node3D, r: float, tall: float, size: float, life: float, turns := 1.5, lift := 0.15, speed := 0.35) -> void:
	_strip(root, clampi(int(TAU * r * turns / size), 8, 34), size, life, r + tall, func(u: float) -> Vector3:
		return Vector3(cos(u * TAU * turns) * r, lift + tall * clampf(u, 0.0, 1.0) + 0.0001 * u, sin(u * TAU * turns) * r), speed / maxf(turns, 0.5))


## A title card held up behind the action, facing the camera.
static func _card(root: Node3D, at: Vector3, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, title(), 1, life + delay, at.length() + size, func(_i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - delay, life, 0.06, 0.12)
		# The gate of the projector never holds a picture quite still.
		var jump := 0.012 * signf(sin(t * 47.0))
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3(size, size * up, size)), at + Vector3(0, jump, 0)) if up > 0.0 else PropFx.GONE, {"glow": 0.9, "rough": 0.6}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Loose frames cut out of the reel.
static func _trim(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, floor_ := 0.0) -> void:
	PropFx.play(root, frame(), count, life, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		var it := PropFx.thrown(i, count, t, at - Vector3(0, floor_, 0), out, up, size, life)
		it.origin.y += floor_
		return it, {"glow": 1.0, "rough": 0.3})


## The picture closing to a small circle, or opening from one.
static func _iris(root: Node3D, r: float, y: float, life: float, shut := true, rings := 2) -> void:
	var rows := []
	for i in rings:
		rows.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.1 * i)), Vector3(0, y, 0)), 0.04 * i, 0.16 - 0.04 * i])
	StrandFx.up(root, StrandFx.hoop(), GRAY, rows, life, {"swell": Vector2(1.0, 0.06) if shut else Vector2(0.06, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"feedback":
			_scratch(root, 6 + 3 * f, 0.7 * sc, 1.6 * sc, 0.4)
			_trim(root, 3 + 2 * f, Vector3(0, 1.0, 0) * sc, 1.8, 2.0, 0.26 * sc, 0.6)
		"signal_jump":
			_cutout(root, f, sc)
		"dropout":
			_cutout(root, f, sc)
			_wind(root, 0.95 * sc, 1.5 * sc, 0.30 * sc, 0.7, 1.5 + 0.5 * f)
			_card(root, Vector3(0, 2.3, -0.9) * sc, (1.0 + 0.2 * f) * sc, 0.55)
		_:
			_wind(root, 0.75 * sc, 1.1 * sc, 0.26 * sc, 0.6, 1.0 + 0.5 * f)
			_scratch(root, 8 + 3 * f, 0.9 * sc, 1.7 * sc, 0.5)


## She is cut out of the film: her shape in grain, and the splice.
func _cutout(root: Node3D, f: int, sc: float) -> void:
	var ghosts := [[Vector3(0, 0, 0), 1.15 * sc, 1.95 * sc, 0.0]]
	for i in 1 + f:
		var s := -1.0 if i % 2 == 0 else 1.0
		ghosts.append([Vector3(0.24 * s * (1 + i / 2), 0, -0.1 * (i + 1)) * sc, 1.12 * sc, 1.92 * sc, 0.05 * (i + 1)])
	_grain(root, ghosts, 0.5, {"ghost": 1.0})
	_scratch(root, 5 + 3 * f, 0.6 * sc, 2.0 * sc, 0.45)
	_trim(root, 3 + 2 * f, Vector3(0, 1.0, 0) * sc, 1.6, 2.2, 0.24 * sc, 0.65)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"feedback":
			var aim := AbilityFx.aim_dir(ev, u)
			var turn := RiftFx.turned(aim)
			var rings := []
			for i in 2 + f:
				rings.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.35 + 0.2 * i) * sc), Vector3(0, 1.05 * sc, 0) + aim * (0.6 + 0.45 * i)), 0.04 * i, 0.13])
			StrandFx.up(root, StrandFx.hoop(), GRAY, rings, 0.33, {"swell": Vector2(0.5, 1.15), "taper": 0.0})
		"signal_jump":
			var from := Vector3(u.global_position.x, 0, u.global_position.z)
			var to := AbilityFx.blink_dest(ev, u.global_position)
			if not Game.viewer_sees_landing(u.team, to):
				return
			var out := AbilityFx.spawn_root(to, 1.0)
			if out == null:
				return
			_cutout(out, f, sc)
			_iris(out, 1.2 * sc, 0.12, 0.45, false)
			# The film between the two shots, spliced across.
			var way := from - to
			if way.length() > 0.5:
				_strip(out, clampi(int(way.length() / 0.34), 4, 22), 0.34, 0.5, way.length() + 2.0, func(k: float) -> Vector3:
					return way * (1.0 - clampf(k, 0.0, 1.0)) + Vector3(0, 1.05 * sc + 0.12 * sin(k * 9.0), 0) + way.normalized() * -0.001 * k, 0.5)
				if f > 0:
					RayFx.light(out, GRAY, [[way + Vector3(0, 1.05 * sc, 0), -way, 0.22 + 0.08 * f, 0.0]], 0.35, {"boil": 0.2, "tip": 0.05})


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "dropout":
		return false
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.95, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.16 if n % 2 == 0 else -0.16)
		_grain(root, [[side, 1.15 * sc, 1.95 * sc, 0.0]], 0.5, {"ghost": 1.0})
		_scratch(root, 3 + f, 0.5, 1.9 * sc, 0.4)
		_trim(root, 1 + f, Vector3(0, 1.0, 0), 1.2, 1.8, 0.24, 0.6))
	return true


## Dead Air charging: a lamp's beam finds the spot and the reel starts to turn.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1) + 0.1
	_wind(tel, r * 0.72, 0.5 + 0.25 * f, 0.36, wait, 1.0 + 0.5 * f, 0.15, 0.5)
	_scratch(tel, 8 + 4 * f, r * 0.8, 1.5, wait)
	if f == 2:
		RayFx.light(tel, DIM, [[Vector3(0, 7.0, -3.0), Vector3(0, -7.0, 3.0), r * 0.9, 0.0]], wait, {"boil": 0.1, "tip": 0.0, "taper": -0.8, "power": 0.5})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	if rec.ground == "dropout":
		_blackout(root, f, r)
		return
	# The picture jams in the gate, and a card says that nobody spoke.
	_grain(root, bars(16, r * 0.82, r * 0.2, r * 0.75), 0.8, {"fall": 1.0})
	_wind(root, r * 0.86, r * 0.45, 0.36 + 0.04 * f, 0.7, 1.0 + 0.5 * f, 0.15, 0.2)
	_scratch(root, 14 + 6 * f, r * 0.85, r * 1.0, 0.6)
	_card(root, Vector3(0, 1.75, -r * 0.7), minf(r * (0.85 + 0.12 * f), 2.3), 0.75, 0.04)
	_iris(root, r * 0.95, 0.12, 0.45, false)
	if f > 0:
		_trim(root, 7 + 5 * f, Vector3(0, 0.8, 0), 3.0, 4.0, 0.32, 0.85)


## Dropout: the black closes in from the real edge to a small round picture,
## and that shuts too.
func _blackout(root: Node3D, f: int, r: float) -> void:
	_iris(root, r * 0.97, 0.14, 0.55, true, 3)
	_grain(root, bars(12, r * 0.8, r * 0.34, r * 1.1), 0.75, {"fall": 1.0})
	RiftFx.sun(root, BLACK, [[Vector3(0, 1.1, -0.2), r * 0.95, Vector3.UP, 0.02]], 0.6, {"stars": 0.0, "rag": 0.0, "halo": 0.5})
	_wind(root, r * 0.9, r * 0.8, 0.40, 0.8, 1.5 + 0.5 * f, 0.15, 0.7)
	_trim(root, 10 + 6 * f, Vector3(0, 1.0, 0), 4.0, 4.6, 0.34, 0.95)
	_scratch(root, 16 + 6 * f, r * 0.9, r * 1.2, 0.7)
	if f > 0:
		MomentKit.later(root, 0.45, func() -> void: _card(root, Vector3(0, 1.9, -r * 0.7), 1.5 + 0.2 * f, 0.5))


## The shot: a round beam from the lamp with the film running through it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	RayFx.light(node, GRAY, [[Vector3(0, 0, w * 1.4), Vector3(0, 0, -3.6), w * 0.9, 0.0]], 60.0, {"flow": 6.0, "tip": 0.7, "taper": 0.4, "foot": 0.12})
	StrandFx.up(node, StrandFx.hoop(), GRAY, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * w * 0.75), Vector3(0, 0, w)), 0.0, 0.09]], 60.0, {"taper": 0.0})
	for k in 1 + mini(f, 1):
		var s := 1.0 if k == 0 else -1.0
		_strip(node, 8 + 2 * f, clampf(w * 0.62, 0.24, 0.4), 60.0, 5.0, func(u: float) -> Vector3:
			u = fposmod(u, 1.0)
			return Vector3(cos(u * 7.0 + PI * k) * w * 0.62 * (1.0 - 0.5 * u), sin(u * 7.0 + PI * k) * w * 0.62 * s * (1.0 - 0.5 * u), w - u * 2.8), 0.9)
	TrackFx.shot(node, 1.25, func(root: Node3D, _way: Vector3, _n: int) -> void:
		_scratch(root, 2 + f, 0.35, 1.3, 0.4), 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key == "hush:W" or rec.key == "hush:W_mark":
		return
	var f := _f(rec)
	var strike: bool = rec.key == "hush:E_hit"
	# A cut across the frame, and the frame comes apart.
	StrokeFx.sweep(root, GRAY, 2.2, 0.2, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.35 * sc, 0.6), 0.0]] + ([[StrokeFx.across(Vector3(0, 0, 0.15), 1.3 * sc, 2.4, true), 0.05]] if strike or f > 0 else []), 0.34, {"cover": 0.6})
	_grain(root, [[Vector3(0, -1.0, 0.1) * sc, 1.25 * sc, 2.0 * sc, 0.0]], 0.35, {"ghost": 1.0})
	_trim(root, 4 + 2 * f, Vector3.ZERO, 2.6, 2.8, 0.26 * sc, 0.65, 0.95 * sc)


## Dead Signal: film winds round whoever has gone quiet, and a small card
## comes up over them.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc := AbilityFx._scale(target)
	_wind(root, 0.9 * sc, 1.3 * sc, 0.28 * sc, 0.75, 1.5 + 0.5 * f)
	_scratch(root, 7 + 3 * f, 0.9 * sc, 1.8 * sc, 0.6)
	_card(root, Vector3(0, 2.5, -0.35) * sc, (0.8 + 0.12 * f) * sc, 0.65, 0.06)
	return true


## Basic attack: one thin white scratch, straight through, and a frame falls out.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	var reach := clampf(gap, 1.0, 2.2)
	var lines := []
	for i in 1 + f:
		var off := Vector3(0.10, 0.07, 0) * (i - f * 0.5)
		lines.append([off + Vector3(0, 0, 0.2), Vector3(-off.x, -off.y, reach + 0.35), 0.16 - 0.03 * i, 0.02 * i])
	RayFx.light(pivot, GRAY, lines, 0.2, {"boil": 0.1, "tip": 0.9, "taper": 0.6, "foot": 0.2, "open_by": 0.08})
	StrandFx.up(pivot, StrandFx.hoop(), DIM, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 0, reach)), 0.05, 0.08]], 0.2, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	_trim(pivot, 1 + f, Vector3(0, 0, reach), 1.3, 1.3, 0.2, 0.5)
	return true


## The circle has closed on her. The end of the reel flaps past, and the lamp
## goes out.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	OrbFx.hang(root, OrbFx.SUN, GRAY, [[Vector3(0, 1.2 * sc, 0.1), 0.10 * sc, 0.0, 0.0]], 0.5, {"dawn": 0.05, "dusk": 0.4, "boil": 0.1, "reach": 2.0})
	_scratch(root, 8 + 4 * f, 0.5 * sc, 1.9 * sc, 0.7)
	_trim(root, 4 + 3 * f, Vector3(0, 1.0, 0.3) * sc, 1.1, 2.2, 0.24 * sc, 1.0)
	return true


## Frames fly off as she spins. Once her leg has dropped the picture closes, and
## the film has burned through: curled ends, and gray ash.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, SPIN, func() -> void: _trim(root, 4 + 3 * f, Vector3(0, 1.0, 0) * sc, 1.4, 2.0, 0.26 * sc, 1.0))
	MomentKit.later(root, AFTER, func() -> void:
		_iris(root, 1.05 * sc, 0.1, 0.8, true, 2 + f)
		PuffFx.burst(root, Color("1E1D1C"), Color("A5A29C"), PuffFx.ring(7 + 2 * f, 0.35 * sc, 0.5 * sc, 0.4, 0.9), 1.1, 0.4)
		_scratch(root, 6 + 3 * f, 0.6 * sc, 1.4 * sc, 0.8))
	return true


# ----------------------------------------------------------------- shapes

## One frame of film, a unit wide, facing +Z: a black strip with holes down
## both edges and a picture of nothing much.
static func frame() -> ArrayMesh:
	return PropFx.made("film_frame", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.46), Vector2(0.5, -0.46), Vector2(0.5, 0.46), Vector2(-0.5, 0.46)]), 0.03, PropFx.paint("151414"), Vector3.ZERO, PropFx.paint("6E6B67", 0.2))
		for s in [-1.0, 1.0]:
			var z: float = 0.018 * s
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.42, -0.27), Vector2(0.42, -0.27), Vector2(0.42, 0.27), Vector2(-0.42, 0.27)]), 0.006, PropFx.paint("BDBAB4", 0.75), Vector3(0, 0, z))
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.42, -0.27), Vector2(0.42, -0.27), Vector2(0.42, -0.12), Vector2(0.12, 0.02), Vector2(-0.12, -0.10), Vector2(-0.42, 0.03)]), 0.008, PropFx.paint("6A6864", 0.3), Vector3(0, 0, z))
			for i in 4:
				for e in [-1.0, 1.0]:
					PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, -0.035), Vector2(0.05, -0.035), Vector2(0.05, 0.035), Vector2(-0.05, 0.035)]), 0.006, PropFx.paint("F2F0EA", 1.0), Vector3(-0.375 + 0.25 * i, 0.365 * e, z)))


## A title card a unit wide, standing on its foot: black, a double white border
## with curled corners, and an ornament where the words would be.
static func title() -> ArrayMesh:
	return PropFx.made("film_title", func(st: SurfaceTool) -> void:
		var white := PropFx.paint("F6F3EC", 1.0)
		var gray := PropFx.paint("8E8B86", 0.6)
		var mid := 0.34
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 0.68), Vector2(-0.5, 0.68)]), 0.03, PropFx.paint("0D0C0D"), Vector3.ZERO, white)
		for e in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0, mid + 0.28 * e, 0.017), Vector3(0.78, 0.012, 0.008), white)
			PropFx.box(st, Vector3(0.44 * e, mid, 0.017), Vector3(0.012, 0.44, 0.008), white)
			for k in [-1.0, 1.0]:
				PropFx.sheet(st, PropFx.round_(0.032, 10, Vector2(0.42 * e, mid + 0.26 * k)), 0.008, white, Vector3(0, 0, 0.017))
				PropFx.sheet(st, PropFx.round_(0.016, 8, Vector2(0.42 * e, mid + 0.26 * k)), 0.012, PropFx.paint("0D0C0D"), Vector3(0, 0, 0.017))
			PropFx.sheet(st, PackedVector2Array([Vector2(0.06 * e, mid), Vector2(0.18 * e, mid + 0.035), Vector2(0.32 * e, mid), Vector2(0.18 * e, mid - 0.035)]), 0.008, white, Vector3(0, 0, 0.017))
			PropFx.box(st, Vector3(0, mid + 0.13 * e, 0.017), Vector3(0.36, 0.010, 0.008), gray)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, mid - 0.05), Vector2(0.04, mid), Vector2(0, mid + 0.05), Vector2(-0.04, mid)]), 0.008, white, Vector3(0, 0, 0.017)))
