extends "res://visuals/fx_kits/sharkbite.gd"
## Bone Shark (Sharkbite): the deck is an old seabed. Bare fins cut through it
## throwing bone dust, ribs arch up where the water crowned, and the teeth that
## close are ivory. Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const SILT := [Color("7A6A54"), Color("F2E8D2")]
const AMBER := ["9A4E08", "FFA83A", "FFF2D0"]
const IVORY := Color("B89A68")
const IVORY_LIT := Color("FFF8E6")
const CHAIN := Color("8A5A38")

static var _spear: ArrayMesh


func _fin() -> ArrayMesh:
	return Finds.bare_fin()


func _tooth() -> ArrayMesh:
	return Finds.fang()


## Spray is bone dust here, with chips in it.
func _splash(root: Node3D, r: float, size: float, out: float, up: float, life := 0.85, drops := 14, delay := 0.0) -> void:
	Finds.own(func() -> void:
		PuffFx.burst(root, SILT[0], SILT[1], PuffFx.ring(maxi(int(r * 9.0), 8), r, size, out, up, delay), life, 0.5, {"rise": -0.3, "drag": 2.4}))
	if drops > 0 and delay <= 0.0:
		Finds.throw(root, Finds.bone(), maxi(drops / 3, 2), Vector3(0, 0.15, 0), r * 0.8 + out * 0.8, 3.0 + up * 1.6, 0.34, life)
		Finds.throw(root, Finds.fang(), maxi(drops / 3, 2), Vector3(0, 0.15, 0), r * 0.7 + out, 2.6 + up * 1.6, 0.2, life)


## A rib cage arches up out of the deck where the water crowned.
func _crown(root: Node3D, r: float, tall: float, life: float, count := 13, delay := 0.0) -> void:
	var n := clampi(int(count * 0.75), 6, 13)
	var ribs := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var way := Vector3(sin(a), 0, cos(a))
		var big := tall * (0.95 + 0.25 * RiseFx.odd(i * 3)) * (1.0 - 0.4 * maxf(way.z, 0.0))
		var thick := clampf(tall * 1.15, 0.7, 2.0)
		ribs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(thick, big, thick * 0.8)), way * r), delay + 0.05 * RiseFx.odd(i)])
	Finds.stand(root, Finds.rib(), ribs, life + 0.1, {"sway": 0.03})
	Finds.own(func() -> void:
		StrandFx.up(root, StrandFx.hoop(), AMBER, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 1.25), Vector3(0, 0.1, 0)), delay, 0.2]], life, {"swell": Vector2(0.5, 1.15), "taper": 0.0, "wisp": 0.4}))


func _jaws(root: Node3D, r: float, high: float, life: float, delay := 0.0, _colors := BITE, count := 9) -> void:
	Finds.own(func() -> void:
		var lower := []
		var upper := []
		for i in count:
			var a := TAU * (i + 0.5) / count
			var way := Vector3(sin(a), 0, cos(a))
			var near := maxf(way.z, 0.0)
			var tooth := Vector3(r * 0.72, high * (0.58 - 0.26 * near), r * 0.72)
			var lean := way.cross(Vector3.UP).normalized()
			lower.append([Transform3D(Basis(lean, 0.42) * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * r), delay + 0.02 * absf(i - count * 0.5) / count])
			if way.z < 0.75:
				upper.append([Transform3D(Basis(lean, -0.42) * Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * r * 0.95 + Vector3(0, high, 0)), delay + 0.03])
		RiseFx.up(root, _tooth(), IVORY, IVORY_LIT, lower, life, 0.15)
		RiseFx.up(root, _tooth(), IVORY, IVORY_LIT, upper, life, 0.15)
		var gums := []
		for y in [0.06, high]:
			gums.append([Transform3D(Basis.from_scale(Vector3(r * 1.12, 1, r * 1.12)), Vector3(0, y, 0)), delay, 0.26])
		StrandFx.up(root, StrandFx.hoop(), AMBER, gums, life, {"swell": Vector2(1.25, 0.9), "taper": 0.0, "wriggle": 0.06}))


## Bare fins swim round the middle, amber in their wake.
func _circle(root: Node3D, r: float, tall: float, count: int, life: float, rate := 4.5) -> void:
	var ring := AbilityFx.Spin.new()
	ring.rate = -rate
	root.add_child(ring)
	Finds.own(func() -> void:
		var fins := []
		var wakes := []
		for i in count:
			var a := TAU * i / count
			var at := Vector3(sin(a), 0, cos(a)) * r
			var turn := Basis(Vector3.UP, a - PI / 2.0)
			fins.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * tall * 1.1), at), 0.05 * i])
			wakes.append([at + Vector3(0, 0.08, 0) - turn.z * 0.15, -turn.z * r * 0.95 + at.normalized() * r * -0.35, 0.34, 0.05 * i])
			AbilityFx.particles(ring, {"tex": "smoke", "col": Color(SILT[1], 0.7), "add": false, "pos": at + Vector3(0, 0.1, 0), "sphere": 0.08, "amount": 16, "life": 0.5,
				"speed": 0.7, "dir": Vector3.UP, "spread": 60.0, "size": 0.2, "grow": 1.8, "world": true})
		Finds.stand(ring, _fin(), fins, life, {"sway": 0.04})
		RayFx.light(ring, AMBER, wakes, life, {"flow": 8.0, "foot": 0.05, "tip": 0.7, "taper": -0.4}))
	ring.add_child(AbilityFx.StopAfter.new(life))


## The anchor chain it broke, hauled out of the deck behind the bones.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	SkinKit.painting = null
	match rec.ground:
		"thrash":
			var r := float(ev.get("ar", 2.5))
			Finds.throw(root, Finds.bone(), 7, Vector3(0, 0.4, 0), r * 1.3, 4.0, 0.55, 0.9)
			StrandFx.up(root, StrandFx.arc(2.4), ["3A2418", "8A5A38", "E0B080"], [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, 0.7, 0)), 0.0, 0.26]], 0.6, {"spin": -11.0, "braid": 22.0, "taper": 0.1})
		"circling":
			Finds.stand(root, Finds.vertebra(), RiseFx.ring(7, 0.95, Vector3.ONE * 0.42, 0.0, 0.0, 0.2), 0.7)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	match rec.ground:
		"surface", "dive", "deep_dive":
			# Its backbone breaks the surface in a curve.
			var spine := []
			for i in 7:
				var u := (i - 3) / 3.0
				var size := (0.75 - 0.3 * absf(u)) * sc
				spine.append([Transform3D(Basis(Vector3.RIGHT, u * 0.8) * Basis.from_scale(Vector3.ONE * size), Vector3(0, (0.9 - 1.1 * u * u) * sc, -u * 1.7 * sc)), 0.04 * i])
			Finds.stand(root, Finds.vertebra(), spine, 0.7, {"sway": 0.02})
		"blood_trail", "last_bite":
			Finds.throw(root, Finds.bone(), 6, Vector3(0, 0.3, 0), 2.6, 4.4, 0.5 * sc, 0.85)


func dash(u, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = null
	if not rec.ground in ["fin_hop", "chomp", "javelin_pull"]:
		SkinKit.painting = was
		return false
	var f := PilotFx.dash(u, 0.0)
	if f != null:
		RayFx.light(f, AMBER, [[Vector3(0.18, 0.15, 0.3), Vector3(0.7, 0.35, -2.0), 0.4, 0.0], [Vector3(-0.18, 0.15, 0.3), Vector3(-0.7, 0.35, -2.0), 0.4, 0.0]], 60.0, {"flow": 11.0, "foot": 0.05, "tip": 0.75, "taper": -0.4, "boil": 1.5})
		PilotFx.path(f, 0.65, func(root: Node3D, way: Vector3, n: int) -> void:
			var side := way.cross(Vector3.UP)
			PuffFx.burst(root, SILT[0], SILT[1], [[side * 0.2 + Vector3(0, 0.15, 0), side * 1.5 + Vector3(0, 1.2, 0), 0.75, 0.0], [-side * 0.2 + Vector3(0, 0.15, 0), -side * 1.5 + Vector3(0, 1.2, 0), 0.75, 0.02]], 0.7, 0.45, {"rise": -0.3})
			if n % 2 == 0:
				Finds.stand(root, _fin(), [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * 0.75), Vector3.ZERO), 0.02]], 0.4)
			else:
				Finds.stand(root, Finds.rib(), [[Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)) * Basis.from_scale(Vector3.ONE * 0.7), side * 0.5), 0.0], [Transform3D(Basis(Vector3.UP, atan2(-side.x, -side.z)) * Basis.from_scale(Vector3.ONE * 0.7), -side * 0.5), 0.0]], 0.45), 1.0)
	SkinKit.painting = was
	return true


## A harpoon cut from one long bone, tooth first.
func _javelin() -> Node3D:
	if _spear == null:
		_spear = PropFx.made("bone_shark_javelin", func(st: SurfaceTool) -> void:
			var pale := Finds._blend("D8BE8E", "FFF6E0", 0.12)
			Finds.tube(st, [Vector3(0, 0, -1.15), Vector3(0, 0, -0.9), Vector3(0.02, 0, 0.0), Vector3(0, 0, 0.62)], [0.10, 0.055, 0.05, 0.065], pale, 7)
			for x in [-0.07, 0.07]:
				Finds.tube(st, [Vector3(x, 0, -1.28), Vector3(x, 0, -1.18), Vector3(x * 0.6, 0, -1.08)], [0.05, 0.085, 0.06], pale, 6)
			Finds.tube(st, [Vector3(0, 0, 0.55), Vector3(0, 0, 0.72), Vector3(0.03, 0, 1.0), Vector3(0, 0, 1.35)], [0.07, 0.17, 0.11, 0.005], Finds._blend("FFB850", "FFF8E6", 0.5), 7, 0.45)
			for s in [-1.0, 1.0]:
				Finds.tube(st, [Vector3(0.10 * s, 0, 0.74), Vector3(0.24 * s, 0, 0.60), Vector3(0.27 * s, 0, 0.42)], [0.05, 0.035, 0.004], pale, 5)
			for i in 4:
				PropFx.box(st, Vector3(0, 0, 0.30 + 0.07 * i), Vector3(0.15, 0.15, 0.035), PropFx.paint("8A5A38")))
	var out := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _spear
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	body.material_override = mat
	out.add_child(body)
	return out


func idle(_root: Node3D, _rec: Dictionary, _champ) -> void:
	_javelin().free()


## Down through the rift and gone (the model's own recall): the floor closes
## over its tail.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), AMBER, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.1, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9) * sc), Vector3(0, 0.1, 0)), 0.12, 0.22]], 0.8, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	_splash(root, 0.7 * sc, 0.8 * sc, 1.8, 0.7, 1.1, 5, 0.25)
	return true


## The bones already lie in their row (the model's own death). The amber goes
## out of them and the silt settles.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_splash(root, 0.7 * sc, 0.7 * sc, 1.4, 0.4, 1.0, 0, 0.35)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		_splash(root, 0.8 * sc, 0.9 * sc, 1.0, 0.5, 1.3, 6)
		AbilityFx.particles(root, {"tex": "dot", "col": Color("FFB040", 0.95), "size": 0.13, "amount": 22, "life": 1.3,
			"ring": [0.2, 1.2 * sc], "pos": Vector3(0, 0.15, 0), "dir": Vector3.UP, "spread": 20.0, "speed": 1.1, "once": true}))
	return true
