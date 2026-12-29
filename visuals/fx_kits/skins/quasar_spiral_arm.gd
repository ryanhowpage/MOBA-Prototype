extends "res://visuals/fx_kits/quasar.gd"
## Spiral Arm: a galaxy does the work of Quasar's black holes. Her beams are
## rivers of stars between white banks, her lens bends starlight into a ring,
## and she leaves through a fold in the sky.

const GALAXY := preload("res://visuals/skins/quasar_spiral_arm.gdshader")
const RIVER := preload("res://visuals/fx_kits/skins/quasar_spiral_arm_river.gdshader")
const BLUE := ["2546D8", "93B8FF", "FFFFFF"]
const ROSE := ["7A52E0", "FFB8F0", "FFFFFF"]
const WHITE := ["6F8CF0", "F2F6FF", "FFFFFF"]
const NIGHT := [Color("1A2456"), Color("8FA6E8")]
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Leaning back to face the camera.
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0.71, -0.70), Vector3(0, 0.70, 0.71))

static var _quad: QuadMesh


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/quasar_spiral_arm.gdshader")


# ------------------------------------------------------------------ pieces

## A small galaxy turning on its own plane.
class Galaxy extends MeshInstance3D:
	var mat: ShaderMaterial
	var life := 1.0
	var opens := 0.2
	var shuts := 0.25
	var rate := 3.0
	var age := 0.0

	func close(secs: float) -> void:
		if life - age > secs:
			life = age + secs
			shuts = secs

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
			return
		var shut := clampf((life - age) / maxf(shuts, 0.01), 0.0, 1.0)
		var k := (1.0 - pow(1.0 - clampf(age / maxf(opens, 0.01), 0.0, 1.0), 3.0)) * shut * shut
		mat.set_shader_parameter("open", maxf(k, 0.001))
		# It winds up as it shuts.
		rotate_object_local(Vector3.BACK, delta * rate * (1.0 + 3.0 * (1.0 - shut)))


## Hangs a galaxy `r` in radius at `at`, lying in the plane `turned`'s X and Y make.
static func galaxy(root: Node3D, at: Vector3, r: float, life: float, turned: Basis, look := {}) -> Galaxy:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	var g := Galaxy.new()
	g.mesh = _quad
	g.mat = ShaderMaterial.new()
	g.mat.shader = GALAXY
	g.mat.set_shader_parameter("power", 2.0)
	g.mat.set_shader_parameter("open", 0.001)
	g.material_override = g.mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.life = life
	for k: String in look:
		g.set(k, look[k])
	g.transform = Transform3D(turned * Basis.from_scale(Vector3.ONE * r), at)
	root.add_child(g)
	return g


## Stars thrown out from `at`, or drawn in to it when `out` is below zero.
static func stars(root: Node3D, at: Vector3, count: int, out: float, size := 0.16, life := 0.6) -> void:
	var o := {"tex": "star", "col": Color(1.5, 1.7, 2.2), "pos": at, "once": true, "amount": count, "life": life, "spread": 180.0, "gravity": Vector3.ZERO, "size": size}
	if out < 0.0:
		o.merge({"sphere": -out, "speed": 0.1, "radial": out * 7.0})
	else:
		o.merge({"sphere": 0.15, "speed": out, "damping": out * 1.2})
	AbilityFx.particles(root, o)


## A seam of light in the sky, `tall` high, that opens and shuts.
static func seam(root: Node3D, at: Vector3, tall: float, life: float) -> void:
	StrandFx.up(root, StrandFx.line(), WHITE, [[Transform3D(Basis.from_scale(Vector3(1, tall, 1)), at), 0.0, 0.5], [Transform3D(Basis.from_scale(Vector3(1, tall * 0.8, 1)), at + Vector3(0, tall * 0.1, 0)), 0.04, 0.22]], life, {"draw_time": 0.08, "taper": 1.0})


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	match rec.ground:
		"jet_pulse":
			stars(root, CHEST * sc, 14, -1.2 * sc, 0.13, 0.4)
		"lens":
			stars(root, CHEST * sc, 10, -1.0 * sc, 0.13, 0.4)
		"jets":
			stars(root, CHEST * sc, 26, -2.0 * sc, 0.16, 0.5)
			galaxy(root, Vector3(0, 0.08, 0), 1.7 * sc, 0.9, FLAT, {"rate": 5.0})


func _feed(root: Node3D, cue: String, sc: float) -> void:
	var at := CHEST * sc
	match cue:
		"core_full":
			# Her galaxy is whole: it flares wide behind her.
			SkinKit.painting = null
			galaxy(root, at + Vector3(0, 0.55, -0.3) * sc, 1.5 * sc, 1.0, FACING, {"rate": 5.0, "opens": 0.3})
			StrandFx.up(root, StrandFx.hoop(), WHITE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, 0.15, 0)), 0.0, 0.2]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
			stars(root, at, 22, 2.6 * sc)
		"core_spent":
			super(root, cue, sc)
			SkinKit.painting = null
			stars(root, at, 14, 3.0 * sc, 0.13, 0.45)
		_:
			super(root, cue, sc)


## Recoil: the sky folds shut over where she stood...
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var wait: float = area.delay + 0.12
	galaxy(tel, Vector3(0, 0.12, 0), area.radius * 0.95, wait, FLAT, {"opens": 0.06, "shuts": maxf(area.delay * 0.9, 0.12), "rate": 7.0})
	seam(tel, Vector3(0, 0.1, 0), 2.5, wait)
	stars(tel, Vector3(0, 0.8, 0), 18, -area.radius * 0.8, 0.16, wait)


## ...and the point it closes to lets go.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	SkinKit.painting = null
	AbilityFx.flash(root, Vector3(0, 0.7, 0), Color(1, 1, 1), 1.3, 0.12)
	var rays := [RayFx.column(Vector3(0, 0.4, 0), 0.5, 3.6)]
	for i in 12:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / 12.0
		rays.append([Vector3(0, 0.6, 0), Vector3(sin(a), 0.10 + 0.22 * RiseFx.odd(i * 5), cos(a)) * r * (0.74 + 0.2 * RiseFx.odd(i * 7)), 0.3, 0.02 * RiseFx.odd(i)])
	RayFx.light(root, BLUE, rays, 0.4, {"foot": 0.02, "tip": 0.8, "taper": 0.75, "flow": -9.0, "floor": r * 0.7})
	StrandFx.up(root, StrandFx.hoop(), WHITE, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.25, 0)), 0.0, 0.3]], 0.42, {"swell": Vector2(0.1, 1.0), "taper": 0.0})
	StrandFx.up(root, _spiral(), ROSE, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.9), Vector3(0, 0.3, 0)), 0.0, 0.34], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * r * 0.9), Vector3(0, 0.3, 0)), 0.0, 0.34]], 0.5, {"spin": -5.0, "swell": Vector2(0.2, 1.0)})
	PuffFx.burst(root, NIGHT[0], NIGHT[1], PuffFx.ring(10, r * 0.35, r * 0.4, 4.0, 0.7, 0.03), 0.7, 0.28, {"glow": 0.5})
	stars(root, Vector3(0, 0.6, 0), 34, r * 3.2, 0.2, 0.65)


func _arrive(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	seam(root, Vector3(0, 0.05, -0.1), 2.6 * sc, 0.5)
	galaxy(root, Vector3(0, 1.15, -0.25) * sc, 1.2 * sc, 0.55, FACING, {"opens": 0.1, "shuts": 0.35, "rate": -5.0})
	StrandFx.up(root, StrandFx.hoop(), BLUE, [[Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4) * sc), Vector3(0, 0.2, 0)), 0.0, 0.3]], 0.45, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
	stars(root, Vector3(0, 1.1, 0) * sc, 16, 2.4 * sc, 0.15)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if thing is BeamEffect:
		var j := River.new()
		j.beam = thing
		j.kit = self
		j.rec = rec
		root.add_child(j)
		return true
	if thing is LensEffect:
		var l := Bend.new()
		l.lens = thing
		l.kit = self
		l.rec = rec
		root.add_child(l)
		return true
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	SkinKit.painting = null
	if rec.ground in ["jet_pulse", "recoil", "jets"]:
		stars(root, Vector3.ZERO, 9, 3.2 * sc, 0.15, 0.45)


## Basic attack: a star with two short arms, turning as it goes.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var g := galaxy(node, Vector3.ZERO, 0.36, HandShots.FLIGHT, FACING, {"opens": 0.03, "rate": 12.0})
	g.mat.set_shader_parameter("power", 3.0)
	RayFx.light(node, BLUE, [[Vector3(0, 0, 0.05), Vector3(0, 0, -1.2), 0.3, 0.0]], HandShots.FLIGHT, {"foot": 0.0, "tip": 0.8, "taper": 0.85, "flow": -9.0, "boil": 0.4})
	AbilityFx.particles(node, {"tex": "star", "col": Color(1.5, 1.7, 2.2), "sphere": 0.12, "amount": 12, "life": 0.45, "speed": 0.3, "spread": 180.0, "size": 0.12, "gravity": Vector3.ZERO, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, WHITE, 0.32, 0.24)
	HandShots.burst(f, BLUE, 5, 0.4, 0.12, 0.18)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), BLUE, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.55), Vector3.ZERO), 0.0, 0.14]], 0.3, {"swell": Vector2(0.2, 1.1), "taper": 0.0})
	HandShots.burst(root, BLUE, 5, 0.42, 0.1, 0.22, -0.6)
	stars(root, Vector3.ZERO, 8, 2.4, 0.13, 0.4)


## One leg of a beam: the strip, facing up at the camera.
class Strip extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How long it stays by itself before it fades, or 0 to be told.
	var life := 0.0
	var power := 1.0:
		set(v):
			power = v
			mat.set_shader_parameter("power", v)

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if life > 0.0:
			power = clampf((life - age) / maxf(life * 0.6, 0.01), 0.0, 1.0)


## A beam of hers: the galaxy tips over, and the river runs out of its core.
class River extends "res://visuals/fx_kits/quasar.gd".Jet:
	var _galaxy: Galaxy

	func _ready() -> void:
		SkinKit.painting = null
		var big: bool = beam.channel
		# Quasar's black hole keeps the time; the galaxy is what shows.
		super()
		_hole.mesh = null
		_galaxy = kit.galaxy(self, Vector3.ZERO, 1.55 if big else 0.95, _hole.life, Basis.IDENTITY, {"opens": maxf(beam.delay * 0.8, 0.08), "shuts": 0.3, "rate": 6.0 if big else 4.0})

	func _process(delta: float) -> void:
		super(delta)
		if not is_instance_valid(_galaxy) or not is_instance_valid(beam) or beam.points.size() < 2:
			return
		if beam.ended:
			_galaxy.close(0.3)
		var way: Vector3 = beam.points[1] - beam.points[0]
		way.y = 0.0
		if way.length() < 0.01:
			return
		way = way.normalized()
		# Square to the beam, tipped up a little so its arms show from above.
		var spin := fposmod(_galaxy.age * _galaxy.rate, TAU)
		var up := (Vector3.UP - way * 0.45).normalized()
		var face := Basis(up.cross(way + Vector3.UP * 0.45).normalized(), up, (way + Vector3.UP * 0.45).normalized())
		_galaxy.global_transform = Transform3D(face * Basis(Vector3.BACK, spin) * Basis.from_scale(Vector3.ONE * (1.55 if beam.channel else 0.95)), _start() + way * 0.15)

	# Preserve the deck normal as the channel turns. The strip is in local XY.
	func _place(leg: Node3D, a: Vector3, b: Vector3) -> void:
		var way := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		if not way.is_zero_approx():
			leg.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), a + LIFT)

	func _light() -> void:
		SkinKit.painting = null
		var big: bool = beam.channel
		var w: float = beam.width
		for i in beam.points.size() - 1:
			var a: Vector3 = beam.points[i]
			var b: Vector3 = beam.points[i + 1]
			var far := a.distance_to(b)
			if far < 0.05:
				continue
			var leg := Node3D.new()
			add_child(leg)
			_place(leg, a, b)
			_legs.append(leg)
			var flat := QuadMesh.new()
			flat.size = Vector2(w, far)
			var s := Strip.new()
			s.mesh = flat
			s.mat = ShaderMaterial.new()
			s.mat.shader = RIVER
			s.mat.set_shader_parameter("far", far)
			s.mat.set_shader_parameter("wide", w)
			s.material_override = s.mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.life = 0.0 if big else BeamEffect.LINGER
			leg.add_child(s)
			# Its long side up the leg, its face to the sky.
			var way := (b - a).normalized()
			s.global_transform = Transform3D(Basis(way.cross(Vector3.UP).normalized(), way, Vector3.UP), (a + b) * 0.5 + LIFT)
			_rays.append(s)
			_rays.append(RayFx.light(leg, BLUE, [[Vector3.ZERO, Vector3(0, far, 0), w * 0.45]], 600.0 if big else BeamEffect.LINGER, {"foot": 0.02, "tip": 0.05, "flow": -9.0, "boil": 0.8}))
			if not Game.viewer_sees_landing(beam.team, b):
				continue
			var end := AbilityFx.spawn_root(b + LIFT, 0.8)
			if end != null:
				AbilityFx.flash(end, Vector3.ZERO, Color(1, 1, 1), w * 1.5, 0.16)
				kit.stars(end, Vector3.ZERO, 16, 4.0, 0.18, 0.5)
		_disc = Node3D.new()
		add_child(_disc)
		if not _legs.is_empty():
			_disc.global_transform = _legs[0].global_transform
		if big:
			_end = AbilityFx.particles(self, {"tex": "star", "col": Color(1.5, 1.7, 2.2), "amount": 30, "life": 0.45, "speed": 4.5, "spread": 180.0, "gravity": Vector3.ZERO, "size": 0.18, "world": true})


## Lensing: starlight bent all the way round, into a ring.
class Bend extends "res://visuals/fx_kits/quasar.gd".Lens:
	var _ring: Node3D

	func _ready() -> void:
		super()
		SkinKit.painting = null
		var left: float = maxf(lens.time_left(), 0.4)
		_ring = Node3D.new()
		_ring.position = HIGH
		_ring.basis = FACING * Basis(Vector3.RIGHT, PI / 2.0)
		add_child(_ring)
		StrandFx.up(_ring, StrandFx.hoop(), WHITE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.02), Vector3.ZERO), 0.0, 0.14]], left, {"taper": 0.0, "swell": Vector2(1.0, 1.0)})
		# What stands behind it, drawn out into arcs.
		var arcs := []
		for i in 5:
			var r := 1.16 + 0.13 * (i % 3)
			arcs.append([Transform3D(Basis(Vector3.UP, TAU * i / 5.0 + 0.4 * (i % 2)) * Basis.from_scale(Vector3.ONE * r), Vector3.ZERO), 0.05 * i, 0.2])
		StrandFx.up(_ring, StrandFx.arc(0.8), ROSE, arcs.slice(0, 3), left, {"spin": 0.5})
		StrandFx.up(_ring, StrandFx.arc(0.6), BLUE, arcs.slice(3), left, {"spin": -0.4})
		var spin := AbilityFx.Spin.new()
		spin.rate = 0.7
		_ring.add_child(spin)
		for i in 7:
			var a := TAU * i / 7.0
			var far := 1.1 + 0.3 * RiseFx.odd(i * 3)
			spin.add_child(AbilityFx.sprite(Color(1.4, 1.6, 2.0), 0.16 + 0.12 * RiseFx.odd(i), "star", Vector3(sin(a) * far, 0, cos(a) * far)))

	func _process(delta: float) -> void:
		var was := _spent
		SkinKit.painting = SkinKit.of(rec.get("skin", ""))
		super(delta)
		SkinKit.painting = null
		if _spent and not was:
			_ring.visible = false
			if not Game.viewer_sees_landing(lens.team, lens.global_position):
				return
			var root := AbilityFx.spawn_root(lens.global_position, 0.8)
			if root != null:
				kit.stars(root, HIGH, 20, 3.6, 0.18, 0.55)
