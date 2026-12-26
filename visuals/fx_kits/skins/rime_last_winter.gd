extends "res://visuals/fx_kits/rime.gd"
## Last Winter (Rime): blue ice scales, wing-shaped frost and cold breath. Frost
## on a sleeper in his first form, a coat of scales in his second, and in his
## third the winter dragon itself, all wings, claws and jaws. Presentation only.

const Winter := preload("res://visuals/fx_kits/skins/winter.gd")
const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
const COLD := ["2A6CC8", "9ADCFF", "FFFFFF"]
const LOW := Color("2458B4")
const HIGH := Color("D2F0FF")


static func _ice(root: Node3D, pieces: Array, life: float) -> void:
	Ice.grow(root, pieces, life, LOW, HIGH)


## Cold breath: a jet of white vapor and flakes from `at` along `way`.
static func _breath(root: Node3D, at: Vector3, way: Vector3, far: float, count: int, life := 0.7) -> void:
	var list := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + 1)
		var side := Vector3(RiseFx.odd(i * 5) - 0.5, 0.35 * (RiseFx.odd(i * 7) - 0.4), RiseFx.odd(i * 11) - 0.5)
		list.append([at, (way * (0.7 + 0.6 * odd) + side * 0.55) * far * 2.0, 0.35 + 0.4 * odd, 0.018 * i])
	Ice.puffs(root, list, life, 0.45)
	Ice.burst(root, at, count, 0.5 * far, 0.4, 0.13, life, way * far * 1.6)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	match rec.ground:
		"ice_lance":
			_ice(root, RiseFx.ring(6, 0.7 * sc, Vector3(0.22, 0.6, 0.22) * sc, 0.5), 0.5)
			if f > 0:
				Winter.scale_ring(root, 6 + 2 * f, 0.75 * sc, 0.4 * sc, 0.42 * sc, 0.55)
			Ice.puffs(root, PuffFx.ring(6, 0.45 * sc, 0.55 * sc, 1.8, 0.4), 0.55, 0.4)
		"floe":
			_ice(root, RiseFx.ring(7, 0.7 * sc, Vector3(0.24, 0.7, 0.24) * sc, 0.4), 0.6)
			Ice.mark(root, 1.2 * sc, 0.8)
			if f == 2:
				Winter.dragon_wings(root, 1.3 * sc, 0.8, 1.0 * sc)
		"frost_shell":
			_ice(root, RiseFx.ring(7, 0.95 * sc, Vector3(0.34, 0.9, 0.3) * sc, 0.0), 0.7)
			for i in 1 + f:
				Winter.scale_ring(root, 9, (0.95 - 0.08 * i) * sc, (0.45 + 0.5 * i) * sc, 0.62 * sc, 0.8, 0.0, 0.05 * i)
		"whiteout":
			Winter.dragon_wings(root, [1.3, 1.7, 2.3][f] * sc, 1.1, 1.0 * sc, 0.2)
			_ice(root, RiseFx.ring(8 + 2 * f, 0.95 * sc, Vector3(0.34, 1.1, 0.34) * sc, 0.45), 0.8)
			Ice.puffs(root, PuffFx.ring(10, 0.6 * sc, 0.8 * sc, 2.6, 0.5), 0.8, 0.5)
		_:
			_ice(root, RiseFx.ring(5, 0.6 * sc, Vector3(0.2, 0.5, 0.2) * sc, 0.4), 0.55)
			Ice.burst(root, Vector3(0, 0.8, 0) * sc, 5 + 3 * f, 1.4, 1.4, 0.14 * sc, 0.6)


## He breathes out: the cold goes the way he aims.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	if rec.ground in ["ice_lance", "whiteout"]:
		_breath(root, Vector3(0, 1.35, 0), AbilityFx.aim_dir(ev, u), 1.3 + 0.5 * f, 7 + 4 * f)


func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var needles := RiseFx.ring(16, r * 0.62, Vector3(0.24, 0.5, 0.24), 0.35)
	for i in needles.size():
		needles[i][1] = area.delay / 16.0 * i * 0.8
	_ice(tel, needles, area.delay + 0.3)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var f := Winter.form(rec)
	if f == 2:
		# The dragon closes its claws on them, and its wings over the claws.
		Ice.claws(root, Ice.grip(7, r * 0.72, r * 0.85), 1.3, r * 2.2)
		Winter.dragon_wings(root, r * 0.78, 1.25, 0.5, 0.5, r * 0.45, 0.05)
	else:
		_ice(root, RiseFx.ring(6, r * 0.32, Vector3(r * 0.2, r * 0.56, r * 0.2), 0.3), 1.3)
	_ice(root, RiseFx.ring(10, r * 0.58, Vector3(r * 0.2, r * [0.46, 0.4, 0.3][f], r * 0.2), 0.5, 0.05), 1.25)
	_ice(root, RiseFx.ring(16, r * 0.84, Vector3(r * 0.13, r * 0.26, r * 0.13), 0.65, 0.1), 1.15)
	if f > 0:
		Winter.scale_ring(root, 14, r * 0.46, 0.35, r * 0.3, 1.2, 0.0, 0.08, -0.35)
	Ice.shatter(root, Vector3(0, 0.5, 0), 10 + 4 * f, r * 1.1, 3.6, 0.28, 0.9)
	Ice.puffs(root, PuffFx.ring(14, r * 0.45, 1.0, 2.4, 0.7), 1.0, 0.45)


## Cryo Field: his bed of frost, low, so the fight on it stays readable. The
## later forms lay it out as a pair of wings and edge it in scales.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var f := Winter.form(rec)
	_ice(zone, RiseFx.ring(12, r * 0.86, Vector3(0.32, 0.6, 0.32), 0.45, from, 0.6), last)
	if f == 0:
		Ice.heaps(zone, RiseFx.ring(5, r * 0.45, Vector3(0.7, 0.45, 0.7), 0.0, from, 0.5), last, r + 2.0)
	else:
		# Two wings lying on the deck, tips out.
		PropFx.play(zone, Winter.ice_wing(), 2, from + last, r + 2.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			var on := PropFx.pop(t - from, last, 0.2, 0.3) * r * 0.86
			return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(on * s, on, maxf(on, 0.01))), Vector3(0.05 * s, 0.1, r * 0.12)) if on > 0.0 else PropFx.GONE, {"glow": 0.6, "rough": 0.2})
	if f == 2:
		Winter.scale_ring(zone, 16, r * 0.93, 0.12, 0.42, last, 0.0, from, 0.5)
	Ice.puffs(zone, PuffFx.ring(12, r * 0.5, 0.9, 1.4, 0.3, from), 1.0, 0.4)


## Frost Shell: scales turn round him while it holds, more rows in each form.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Winter.scale_ring(root, 5 + f, 0.98 * sc, 0.95 * sc, 0.55 * sc, life, 0.2)
	if f > 0:
		Winter.scale_ring(root, 6, 0.9 * sc, 0.42 * sc, 0.45 * sc, life, -0.16)
	_ice(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.2, 0.4, 0.2) * sc, 0.4, 0.2), life)


## Ice Lance: a frozen spear, then one coated in scales, then the dragon's own
## head with its wings laid back.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	if f == 2:
		PropFx.play(node, Ice.serpent_head(), 1, 60.0, 4.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 0.12 * sin(t * 8.0)) * Basis.from_scale(Vector3(2.0, 2.0, 2.6) * w), Vector3(0, 0, -w * 0.8)), {"glow": 0.8, "rough": 0.2})
		PropFx.play(node, Winter.ice_wing(), 2, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			return Transform3D(Basis(Vector3.UP, 0.9 * s) * Basis(Vector3.BACK, (0.25 * sin(t * 12.0)) * s) * Basis.from_scale(Vector3(s, 1, 1) * w * 2.0), Vector3(0.15 * s * w, 0.1 * w, -w * 0.9)), {"glow": 0.8, "rough": 0.2})
	else:
		var fly := Basis(Vector3.RIGHT, PI / 2.0)
		var spear := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.55, w * 3.0, w * 0.55)), Vector3(0, 0, -w * 1.5)), 0.0]]
		_ice(node, spear, 60.0)
		if f == 1:
			PropFx.play(HandShots.spinner(node, 4.0), Winter.ice_scale(), 9, 60.0, 4.0, func(i: int, _t: float) -> Transform3D:
				var a := TAU * i / 3.0 + 0.5 * (i / 3)
				var z := -w * (0.2 + 0.55 * (i / 3))
				return Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -PI * 0.5 - 0.25) * Basis.from_scale(Vector3.ONE * w * 0.9), Basis(Vector3.BACK, a) * Vector3(0, w * 0.34, z)), {"glow": 0.9, "rough": 0.15})
	RayFx.light(node, COLD, [[Vector3(0, 0, -w * 1.2), Vector3(0, 0, -(3.0 + f) * w), w * 0.7, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.7})
	node.add_child(FrostPath.new())


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.shatter(root, Vector3.ZERO, 7 + 3 * f, 3.0, 2.4, 0.2 * sc, 0.6)
	if f > 0:
		Winter.toss(root, Winter.ice_scale(), 4 + 2 * f, Vector3.ZERO, 2.4, 2.2, 0.22 * sc, 0.6)
	Ice.puffs(root, HandShots.puffs(6, 0.45 * sc, 1.5, 0.4), 0.55, 0.4)


# --------------------------------------------------------- leaving and dying

## The ice his wings closed into, up in the air, breaks and rains down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.shatter(root, Vector3(0, 1.9, 0) * sc, 14 + 5 * f, 2.2, 1.6, 0.34 * sc, 0.9)
	Winter.toss(root, Winter.ice_scale(), 6 + 4 * f, Vector3(0, 1.7, 0) * sc, 1.8, 0.8, 0.32 * sc, 1.2)
	Winter.sparks(root, Color("C8ECFF"), Vector3(0, 1.8, 0) * sc, 12 + 6 * f, 2.6)
	Ice.puffs(root, PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 1.0, 0.3, 0.2), 1.0, 0.4)
	return true


## The ice bursts off him and he goes down. Three amber rings: two with the
## alarm's blinks on the model, the last after his body is gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.shatter(root, Vector3(0, 1.2, 0) * sc, 12 + 4 * f, 2.6, 2.6, 0.24 * sc, 0.9)
	Winter.toss(root, Winter.ice_scale(), 5 + 5 * f, Vector3(0, 1.1, 0) * sc, 2.2, 2.0, 0.26 * sc, 0.9)
	MomentKit.later(root, 1.18, func() -> void:
		SkinKit.painting = null
		Ice.puffs(root, PuffFx.ring(8, 0.6 * sc, 0.5 * sc, 1.1, 0.2), 0.7, 0.4)
		Winter.hoops(root, ["B8761E", "FFC868", "FFF6DC"], [[0.12, 1.0 * sc, 0.12, 0.06], [0.12, 1.0 * sc, 0.12, 0.28], [0.12, 1.2 * sc, 0.12, 0.6]], 0.45, {"swell": Vector2(0.3, 1.0)}))
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		_ice(root, RiseFx.ring(7, 0.6 * sc, Vector3(0.18, 0.35, 0.18) * sc, 0.5), 1.0))
	return true
