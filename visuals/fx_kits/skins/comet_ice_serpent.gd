extends "res://visuals/fx_kits/comet.gd"
## Ice Serpent (Comet): pale scales and ribbons of frost. A small serpent is
## its shot, a coil of ice its shell, its own tail sweeps the ring, and a crest
## of fins stands along the path it burns. Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")


## Scales lifted off the deck, spinning away.
static func _scales(root: Node3D, at: Vector3, count: int, out: float, up: float, size: float, life := 0.7) -> void:
	PropFx.play(root, _scale_mesh(), count, life, out * life + 2.5, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), {"glow": 0.9, "rough": 0.15})


static func _scale_mesh() -> ArrayMesh:
	return PropFx.made("ice_scale", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.34, -0.22), Vector2(0.4, 0.15), Vector2(0.22, 0.42), Vector2(-0.22, 0.42), Vector2(-0.4, 0.15), Vector2(-0.34, -0.22)]), 0.1, PropFx.paint("7FC8F4", 0.3), Vector3.ZERO, PropFx.paint("F2FBFF", 0.6)))


## A webbed fin 1 m tall in the Y and Z plane, spines and the web between.
static func _fin() -> ArrayMesh:
	return PropFx.made("ice_fin", func(st: SurfaceTool) -> void:
		var web := PropFx.paint("7CC4F2", 0.3)
		var spine := PropFx.paint("F4FCFF", 0.5)
		var tips := [Vector3(0, 0.62, 0.34), Vector3(0, 1.0, 0.0), Vector3(0, 0.78, -0.36), Vector3(0, 0.45, -0.62)]
		var feet := [Vector3(0, 0, 0.42), Vector3(0, 0, 0.16), Vector3(0, 0, -0.10), Vector3(0, 0, -0.34)]
		for i in 4:
			if i < 3:
				# The web hangs a little between two spines.
				var sag: Vector3 = (tips[i] + tips[i + 1]) * 0.5 - Vector3(0, 0.16, 0)
				for quad: Array in [[feet[i], tips[i], sag], [feet[i], sag, feet[i + 1]], [feet[i + 1], sag, tips[i + 1]]]:
					PropFx.face(st, quad, web)
					PropFx.face(st, [quad[2], quad[1], quad[0]], web)
			var w := Vector3(0.05, 0, 0)
			for s in [-1.0, 1.0]:
				PropFx.face(st, [feet[i] - w * s, tips[i], feet[i] + w * s], spine))


static func _fins(root: Node3D, pieces: Array, life: float, reach: float) -> void:
	PropFx.play(root, _fin(), pieces.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = pieces[i][0]
		var on := PropFx.pop(t - float(pieces[i][1]), life, 0.14, 0.3)
		return Transform3D(at.basis * Basis.from_scale(Vector3(1, on, minf(on, 1.0))), at.origin) if on > 0.0 else PropFx.GONE, {"glow": 0.7, "rough": 0.2})


## A serpent going round a middle `y` high on a circle `r` wide.
static func _coil(root: Node3D, r: float, y: float, climb: float, long: float, thick: float, speed: float, life: float) -> void:
	Ice.serpent(root, func(s: float, t: float) -> Vector3:
		var a := speed * t - signf(speed) * s / r
		return Vector3(cos(a) * r, y - climb * s / long + 0.06 * sin(a * 3.0 + t * 4.0), sin(a) * r),
		long, thick, life, r + y + 1.0, clampi(int(long * 3.0), 10, 30))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"sliver":
			Ice.ribbons(root, 0.6 * sc, 1.1 * sc, 0.5)
			_scales(root, Vector3(0, 0.7, 0) * sc, 8, 2.2, 2.0, 0.18 * sc, 0.55)
			Ice.puffs(root, PuffFx.ring(6, 0.45 * sc, 0.55 * sc, 1.6, 0.6), 0.5, 0.4)
		"coma":
			Ice.ribbons(root, 0.95 * sc, 1.5 * sc, 0.7, 3, 0.34)
			Ice.puffs(root, PuffFx.ring(8, 0.6 * sc, 0.6 * sc, 1.4, 0.6), 0.6, 0.4)
		"tailspin":
			_scales(root, Vector3(0, 0.6, 0) * sc, 8, 2.6, 2.4, 0.18 * sc, 0.6)
		"longburn":
			_fins(root, _around(7, 0.95 * sc, 1.1 * sc), 0.7, 3.0)
			Ice.ribbons(root, 0.9 * sc, 1.8 * sc, 0.7, 4, 0.4)
			Ice.puffs(root, PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 2.6, 0.8), 0.8, 0.5)
		_:
			# Frost building: ribbons climb and small fins break the deck.
			_fins(root, _around(6, 0.72 * sc, 0.5 * sc), 0.6, 2.5)
			Ice.ribbons(root, 0.7 * sc, 1.2 * sc, 0.75)


static func _around(count: int, r: float, tall: float) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		var way := Vector3(sin(a), 0, cos(a))
		var high := tall * (0.8 + 0.4 * RiseFx.odd(i * 3))
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3(1, high, high)), way * r), 0.02 * i])
	return out


## Coma Shell's burst: the coil
## breaks up into scales and frost runs out along the floor.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if rec.ground == "coma":
		_fins(root, _around(12, r * 0.7, 0.62), 0.7, r + 1.0)
		_scales(root, Vector3(0, 0.8, 0), 18, r * 1.1, 2.4, 0.24, 0.75)
		Ice.puffs(root, PuffFx.ring(12, r * 0.4, 0.95, r * 1.2, 0.5), 0.9, 0.5)


## Tail Spin: the serpent's tail comes round the side he aims at, shedding
## scales.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var r: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	_lash(root, Ice.LINE, r, half)
	var fins := []
	for i in 9:
		var a := lerpf(-half, half, (i + 0.5) / 9.0)
		fins.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3(1, 0.7, 0.7)), Vector3(sin(a), 0, cos(a)) * r * 0.82), 0.018 * i])
	_fins(root, fins, 0.6, r + 1.0)
	_scales(root, Vector3(0, 0.5, r * 0.5), 12, r * 0.6, 2.6, 0.24, 0.7)
	return true


## Coma Shell: a serpent of ice keeps watch, coiled round it.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	_coil(root, 1.02 * sc, 1.35 * sc, 1.0 * sc, 9.0 * sc, 0.30 * sc, 2.6, life)
	Ice.ribbons(root, 1.15 * sc, 1.5 * sc, life, 2, 0.26, {"spin": 2.0, "draw_time": 0.4})
	Ice.puffs(root, PuffFx.ring(7, 0.8 * sc, 0.7 * sc, 0.4, 0.4), 1.0, 0.25)


## Ice Shard: a little serpent, all teeth, with ribbons for a wake.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	Ice.serpent(node, func(s: float, t: float) -> Vector3:
		return Vector3(sin(s * 3.4 - t * 16.0) * 0.20 * w * minf(s * 1.6, 1.4), 0.05 * cos(s * 3.0 - t * 11.0), 0.35 - s), 2.6 * w + 0.8, w * 0.55, 60.0, 6.0, 11, 0.06, 0.2)
	var lines := []
	for s in [-1.0, 1.0]:
		lines.append([Vector3(s * w * 0.35, 0.0, 0.1), Vector3(-s * w * 0.25, 0.05, -3.0 * w), 0.22 * w, 0.0])
	RayFx.light(node, Ice.LINE, lines, 60.0, {"flow": 8.0, "tip": 0.7, "taper": 0.7, "boil": 0.4})
	PathFx.behind(node, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		_fins(root, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(1, 0.5 + 0.2 * RiseFx.odd(n), 0.6)), Vector3(0, -root.global_position.y, 0)), 0.0]], 0.45, 2.0), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	_scales(root, Vector3.ZERO, 8 if rec.ground != "longburn" else 16, 2.8, 2.2, 0.2 * sc, 0.6)
	if rec.ground == "longburn":
		# Caught in the ice it swam through.
		Ice.grow(root, _down(RiseFx.ring(7, 0.6 * sc, Vector3(0.4, 1.5, 0.4) * sc, 0.15)), 0.9)


## Moves pieces made for the deck down from a chest.
static func _down(pieces: Array) -> Array:
	for p in pieces:
		p[0] = Transform3D(p[0].basis, p[0].origin - Vector3(0, 1.0, 0))
	return pieces


## Long Burn: ribbons stream off its fins and snow hangs where it swam.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "longburn":
		return false
	SkinKit.painting = null
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.75, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 2.0
	f.linger = 0.9
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	var lines := []
	for i in 7:
		var a := TAU * i / 7.0
		var side := Vector3(cos(a), sin(a) * 0.7, 0)
		lines.append([side * 0.55 + Vector3(0, 0, 0.5), Vector3.FORWARD * (3.2 + 1.6 * RiseFx.odd(i)) + side * 0.5, 0.26, 0.0])
	RayFx.light(f, Ice.LINE, lines, 60.0, {"flow": 9.0, "tip": 0.8, "taper": 0.8, "boil": 0.6})
	# The bow wave it pushes: two crescents of frost.
	StrandFx.up(f, StrandFx.arc(2.4), Ice.LINE, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 1.1)), Vector3(0, -0.2, 0.2)), 0.0, 0.4], [Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1, 1.1)), Vector3(0, 0.05, 0.2)), 0.0, 0.3]], 60.0, {"wisp": 0.5})
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(0.86, 0.94, 1.0, 0.5), "add": false, "sphere": 0.55, "amount": 34, "life": 0.8,
		"speed": 0.8, "spread": 180.0, "size": 0.45, "grow": 1.6, "world": true})
	AbilityFx.particles(f, {"tex": "shard", "col": Color(0.8, 1.0, 1.3, 1.0), "sphere": 0.6, "amount": 26, "life": 0.6,
		"speed": 2.2, "spread": 180.0, "gravity": Vector3(0, -4, 0), "size": 0.2, "world": true})
	return true


## The frozen path: a crest of fins runs down its middle, as if the serpent
## still lay under the ice.
func dress(line, root: Node3D, rec: Dictionary) -> bool:
	if not line is LineHazard:
		return false
	SkinKit.painting = null
	super(line, root, rec)
	SkinKit.painting = null
	var far := maxf(line.length(), 0.4)
	var n := clampi(int(far * 1.1), 3, 18)
	var row := []
	for i in n:
		var u := (i + 0.5) / n
		var high := 0.45 + 0.35 * sin(PI * u) + 0.1 * RiseFx.odd(i)
		row.append([Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 1.3)) * Basis.from_scale(Vector3(1, high, 0.8)), Vector3(0.10 * sin(i * 1.3) * line.width, 0, (u - 0.5) * far)), 0.16 * u])
	_fins(root, row, maxf(line.duration, 0.3), far + 2.0)
	return true


# --------------------------------------------------------- leaving and dying

## It has swum up out of sight: its ribbons unwind after it and snow comes down.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.ribbons(root, 0.7 * sc, 4.2 * sc, 1.0, 3, 0.34, {"climb": 2.4, "draw_time": 0.2})
	Ice.fall(root, 1.2 * sc, 3.0 * sc, 16, 1.4, 0.15, 0.15)
	Ice.puffs(root, PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 1.2, 0.4), 0.8, 0.4)
	return true


## Frozen through, it lies in pieces: they go to snow where they slid.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.grow(root, RiseFx.ring(9, 0.85 * sc, Vector3(0.22, 0.45, 0.22) * sc, 0.4, 0.15, 0.6), VoyagerMoments.BODY_GONE)
	Ice.puffs(root, PuffFx.ring(7, 0.5 * sc, 0.55 * sc, 0.7, 0.3), 0.9, 0.3)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.08, func() -> void:
		SkinKit.painting = null
		_scales(root, Vector3(0, 0.3, 0) * sc, 18, 2.2, 1.8, 0.2 * sc, 0.8)
		Ice.burst(root, Vector3(0, 0.3, 0) * sc, 16, 2.4, 2.0, 0.18 * sc, 1.2)
		Ice.puffs(root, PuffFx.ring(11, 0.6 * sc, 0.7 * sc, 1.3, 0.5), 1.0, 0.5))
	return true
