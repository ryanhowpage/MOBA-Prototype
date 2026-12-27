extends "res://visuals/fx_kits/tardigrade.gd"
## Caterpillar (Tardigrade): he eats his way through everything. Bitten leaves
## and crumbs fly where the hide and dust did, silk winds round him when he
## dries out, and tiny butterflies come out when he wakes. Presentation only.

const Wild := preload("res://visuals/wild_shapes.gd")
const SILK := ["8A6A3A", "F0DCA8", "FFFAEA"]
const POLLEN := [Color("8C7650"), Color("F4E8C4")]


## A leaf one unit long with bites out of its edge, standing on its stalk.
static func bitten(kind := 0) -> ArrayMesh:
	return PropFx.made("cater_leaf%d" % kind, func(st: SurfaceTool) -> void:
		var pts := PackedVector2Array()
		var bites := [[0.42, 0.13], [0.7, 0.1]] if kind == 0 else [[0.55, 0.16]]
		for side: float in [1.0, -1.0]:
			for i in 15:
				var v := i / 14.0 if side > 0.0 else 1.0 - i / 14.0
				var w := 0.34 * sin(PI * pow(v, 0.8)) + 0.015
				for b: Array in bites:
					if side > 0.0 or b[0] > 0.6:
						var far := absf(v - float(b[0])) / float(b[1])
						if far < 1.0:
							w -= 0.75 * float(b[1]) * sqrt(1.0 - far * far)
				pts.append(Vector2(side * maxf(w, 0.02), v))
		PropFx.sheet(st, pts, 0.03, PropFx.paint(["A9B84C", "C9C25A"][kind], 0.06), Vector3.ZERO, PropFx.paint("E4DC92", 0.2))
		PropFx.box(st, Vector3(0, 0.47, 0), Vector3(0.03, 0.94, 0.06), PropFx.paint("EDE6B0", 0.15), 0.4)
		for i in 4:
			for s: float in [-1.0, 1.0]:
				PropFx.box(st, Vector3(0.055 * s, 0.24 + 0.16 * i, 0), Vector3(0.1, 0.02, 0.05), PropFx.paint("EDE6B0", 0.15)))


static func crumb() -> ArrayMesh:
	return PropFx.made("cater_crumb", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.7, 0.5, 0.6), PropFx.paint("C9C25A"), 0.6)
		PropFx.box(st, Vector3(0.12, 0.2, 0.05), Vector3(0.4, 0.3, 0.36), PropFx.paint("EDE6B0", 0.1), 0.7))


## The right wing of a butterfly in the air above the origin, hinged along Z.
static func wing(kind: int) -> ArrayMesh:
	return PropFx.made("cater_wing%d" % kind, func(st: SurfaceTool) -> void:
		var main: String = ["B98AD8", "F2C25A", "FFF4DC"][kind]
		for part: Array in [[Vector2(0.02, 0.05), Vector2(0.2, 0.46), Vector2(0.52, 0.5), Vector2(0.56, 0.22), Vector2(0.3, 0.0)], [Vector2(0.02, 0.0), Vector2(0.3, 0.0), Vector2(0.42, -0.2), Vector2(0.24, -0.4), Vector2(0.06, -0.22)]]:
			for lay: Array in [[1.0, "5A3A66", 0.05], [0.8, main, 0.5]]:
				var mid := Vector2(0.24, 0.08) if part[1].y > 0.1 else Vector2(0.2, -0.16)
				var v := []
				for p: Vector2 in part:
					var q := mid + (p - mid) * float(lay[0])
					v.append(Vector3(q.x, 0.012 if lay[0] < 1.0 else 0.0, q.y))
				PropFx.face(st, v, PropFx.paint(lay[1], lay[2]))
				var under := v.map(func(q: Vector3) -> Vector3: return Vector3(q.x, -q.y, q.z))
				under.reverse()
				PropFx.face(st, under, PropFx.paint(lay[1], lay[2]))
		PropFx.box(st, Vector3(0, 0, 0.02), Vector3(0.05, 0.05, 0.42), PropFx.paint("5A3A66"), 0.8))


## `count` tiny butterflies that flutter up and away from round `at`.
static func butterflies(root: Node3D, count: int, at: Vector3, r: float, up: float, size: float, life: float, delay := 0.0) -> void:
	for kind in mini(count, 3):
		var n := ceili(float(count - kind) / 3.0)
		PropFx.play(root, wing(kind), n * 2, life + delay, at.length() + r + up + 1.5, func(k: int, t: float) -> Transform3D:
			var i := (k / 2) * 3 + kind
			var s := t - delay - 0.05 * i
			var u := s / (life - 0.05 * i)
			if s <= 0.0 or u >= 1.0:
				return PropFx.GONE
			var a := i * 2.4 + 0.9 * sin(s * 1.7 + i)
			var far := r * (0.35 + 0.9 * u)
			var here := at + Vector3(sin(a) * far, up * u * (0.7 + 0.5 * RiseFx.odd(i * 3)) + 0.12 * sin(s * 9.0 + i), cos(a) * far)
			var flap := 0.35 + 0.85 * absf(sin(s * 15.0 + i))
			var side := 1.0 if k % 2 == 0 else -1.0
			var big := size * (0.8 + 0.5 * RiseFx.odd(i * 5)) * clampf(u / 0.12, 0.0, 1.0) * clampf((1.0 - u) / 0.25, 0.0, 1.0)
			return Transform3D(Basis(Vector3.UP, a + 0.6 * sin(s * 3.0 + i)) * Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, side * flap) * Basis.from_scale(Vector3(side, 1, 1) * maxf(big, 0.001)), here))


## Leaves and pollen in place of his dust.
func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, POLLEN[0], POLLEN[1], puffs, life, thick * 0.7)


func _crumbs(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var out: float = opts.get("out", 2.2)
	var up: float = opts.get("up", 3.6)
	var size: float = opts.get("size", 0.13)
	Wild.scatter(root, crumb(), count, at, out, up, size, opts.get("life", 0.8))
	Wild.scatter(root, bitten(count % 2), maxi(count / 2, 2), at, out * 0.9, up * 0.9, size * 2.6, float(opts.get("life", 0.8)) + 0.15)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"claw_rake":
			Wild.fall(root, bitten(0), 5, 0.6 * sc, 1.3 * sc, 0.9, 0.36 * sc, 0.9)
		"wet_ring":
			Wild.stand(root, bitten(1), Wild.ring(7, 0.85 * sc, Vector3.ONE * 0.62 * sc, 0.75, 0.0, 0.0, 0.2), 1.0)
		"belly_print", "roll_track":
			Wild.stand(root, bitten(0), Wild.ring(8, 0.8 * sc, Vector3.ONE * 0.6 * sc, 0.9, 0.0, 0.0, 0.1), 0.7)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground == "wet_ring" and is_instance_valid(u):
		var life := maxf(float(ev.get("dur", 0.0)), 2.0)
		var on := AbilityFx.attach_root(u, life + 0.4)
		if on != null:
			var sc := AbilityFx._scale(u)
			butterflies(on, 6, Vector3(0, 0.7, 0) * sc, 0.9 * sc, 1.6 * sc, 0.34 * sc, life)


func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	# Two rounds of leaves folded over him.
	for k in 2:
		Wild.stand(root, bitten(k), Wild.ring(7, (1.0 - 0.1 * k) * sc, Vector3.ONE * (0.95 + 0.35 * k) * sc, -0.35 + 0.1 * k, 0.05 * k, 0.45 * k), life, {}, 0.03)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.05 * sc), Vector3(0, 0.55 * sc, 0)), 0.1, 0.1]],
		life, {"taper": 0.0, "beads": 5.0, "bead_speed": 0.8, "strength": 0.6})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	Wild.scatter(root, bitten(1), 3, Vector3.ZERO, 1.8, 2.4, 0.32 * sc, 0.7)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "belly_print":
		# Leaves jump up all round his stomach in place of the slabs.
		_dust(root, PuffFx.ring(16, r * 0.55, r * 0.45, r * 1.8, 0.5), 0.85, 0.6)
		_crumbs(root, 14, Vector3(0, 0.2, 0), {"out": r * 1.5, "up": 4.4, "size": 0.17})
		Wild.stand(root, bitten(0), Wild.ring(10, r * 0.72, Vector3.ONE * r * 0.36, 0.7), 0.8)
		AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.4, 0.07)
		return
	super(area, root, rec, mat)
	if rec.ground == "roll_track":
		Wild.swirl(root, bitten(0), 14, r * 0.3, r * 0.85, 0.2, 1.5, 0.5, 0.9, 5.0)
		butterflies(root, 9, Vector3(0, 0.6, 0), r * 0.8, 1.8, 0.4, 1.4)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"passive":
			# He spins his chrysalis: silk winds up him and leaves fold over it.
			_dust(root, PuffFx.ring(9, 0.6, 0.6, 1.0, 0.3), 0.8, 0.4)
			StrandFx.up(root, StrandFx.helix(3.0, 0.45), SILK, [[Transform3D(Basis.from_scale(Vector3(1.05, 1.7, 1.05))), 0.0, 0.16], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.05, 1.7, 1.05))), 0.08, 0.16]],
				1.1, {"spin": 7.0, "draw_time": 0.5, "swell": Vector2(1.2, 0.8)})
			Wild.stand(root, bitten(0), Wild.ring(8, 0.95, Vector3.ONE * 0.9, 0.35, 0.05), 0.9)
			_crumbs(root, 8, Vector3(0, 0.9, 0), {"out": 1.2, "up": 1.4, "life": 0.9})
		"uncurl":
			_crumbs(root, 14, Vector3(0, 0.7, 0), {"out": 3.0, "up": 4.0, "size": 0.16})
			_drops(root, 6, Vector3(0, 0.8, 0), {"up": 4.0})
			butterflies(root, 15, Vector3(0, 0.7, 0), 1.5, 2.3, 0.44, 1.8)
			StrandFx.up(root, StrandFx.hoop(), SILK, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, 0.2, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.7, 0)), 0.07, 0.16]], 0.7, {"swell": Vector2(0.4, 1.3), "climb": 1.0, "taper": 0.0})
		_:
			super(what, ev, u, target, root, rec)


func roll_dust(at: Vector3, way: Vector3, _rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.3)
	if root == null:
		return
	var side := Vector3(-way.z, 0.0, way.x)
	_dust(root, [[side * 0.3 - way * 0.4 + Vector3(0, 0.2, 0), side * 1.1 - way * 1.2 + Vector3(0, 0.8, 0), 0.6, 0.0], [side * -0.3 - way * 0.4 + Vector3(0, 0.2, 0), side * -1.1 - way * 1.2 + Vector3(0, 0.8, 0), 0.6, 0.03]], 0.7, 0.5)
	Wild.scatter(root, bitten(0), 3, Vector3(0, 0.25, 0), 1.3, 2.6, 0.36, 0.9)
	Wild.scatter(root, crumb(), 3, Vector3(0, 0.2, 0), 1.5, 2.0, 0.12, 0.7)


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.1, 0.8, 2.0)
	StrokeFx.sweep(pivot, StrandFx.tint(rec.color), 1.6, 0.2, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.45), 0.0], [StrokeFx.at(Vector3(0, 0.16, 0), reach * 0.86, 0.0, 0.45), 0.03]], 0.26)
	Wild.scatter(pivot, bitten(1), 2, Vector3(0, 0, reach), 1.5, 1.8, 0.26, 0.6, 0.05)
	Wild.scatter(pivot, crumb(), 4, Vector3(0, 0, reach), 1.8, 2.0, 0.1, 0.55, 0.05)
	return true
