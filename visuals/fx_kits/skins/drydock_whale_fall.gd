extends "res://visuals/fx_kits/drydock.gd"
## Whale Fall (Drydock): the deep sea works for him. Lantern fish swim out of
## his gun, ribs stand up out of the deck as walls and jaws, coral grows where
## things are mended, and slow bubbles go up. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const WATER := [Color("0A2C58"), Color("3A94D8"), Color("DDF6FF")]
const BLUE := ["0C4C9A", "4AB4F4", "ECFBFF"]
const AQUA := ["0C6E88", "7AF0E8", "F2FFFD"]
const BONE := Color("E9E6D6")
const PALE := Color("9AD8E6")
const SKIN := Color("1C4A86")
const LIGHT := Color("7AFFE8")
const REEF := Color("7A62B8")
const POLYP := Color("8AF6EA")
const SAND := [Color("3E5A72"), Color("BFD6DC")]


static func _fish() -> ArrayMesh:
	return Deep.fish(SKIN, LIGHT)


static func _rib() -> ArrayMesh:
	return Deep.rib(BONE, PALE, 0.35)


static func _coral() -> ArrayMesh:
	return Deep.coral(REEF, POLYP)


# ------------------------------------------- what stands in for the welding

## A light goes on in the deep at `at`: a soft glow, a few bubbles, a fish.
func _weld(root: Node3D, at: Vector3, big := 1.0, sparks := 14) -> void:
	var skin := SkinKit.painting
	SkinKit.painting = null
	AbilityFx.flash(root, at, Color(LIGHT, 0.7), 0.85 * big, 0.3)
	AbilityFx.particles(root, {"tex": "ring", "col": Color(LIGHT, 0.9), "size": 0.14 * big, "amount": maxi(int(sparks * 0.6), 4), "life": 0.8,
		"dir": Vector3.UP, "spread": 40.0, "speed": 1.6 * big, "gravity": Vector3(0, 0.6, 0), "pos": at, "once": true})
	Deep.scatter(root, _fish(), 3, at, 0.9 * big, 0.26 * big, 0.6)
	SkinKit.painting = skin


## Coral grows up round whoever is being mended.
func _patch(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	Deep.stand(root, _coral(), Deep.ring(count + 2, r * 1.05, Vector3(size.x * 0.95, size.y * 0.95, size.z * 0.95), -0.25, delay, 0.3), life, 0.24)


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	var skin := SkinKit.painting
	SkinKit.painting = null
	PuffFx.burst(root, SAND[0], SAND[1], puffs, life, thick * 0.55)
	SkinKit.painting = skin


## Ribs in a ring that close on the middle.
func _claws(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	Deep.stand(root, _rib(), Deep.ring(count, r, Vector3(1.5, 1.1, 0.9) * size, 0.0, delay, 0.2, 0.5), life, 0.12)


## Small lit plus signs still say "mended here", among slow bubbles.
func _motes(root: Node3D, r: float, count: int, steady := false) -> CPUParticles3D:
	var out := super(root, r, count, steady)
	AbilityFx.particles(out if steady else root, {"tex": "ring", "col": Color(PALE, 0.7), "size": 0.15, "amount": maxi(count / 2, 4), "life": 1.4,
		"ring": [r * 0.2, r], "dir": Vector3.UP, "spread": 10.0, "speed": 1.1, "pos": Vector3(0, 0.0 if steady else 0.2, 0), "once": not steady})
	return out


# --------------------------------------------------------------- effects

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"bolt_hole":
			SkinKit.painting = null
			Deep.scatter(root, _fish(), 4, Vector3(0, 1.0 * sc, 0), 1.3 * sc, 0.32 * sc, 0.6)
			Sea.bubbles(root, PALE, 10, 0.6 * sc, 1.4 * sc, 0.8)
		"dry_dock":
			super(root, rec, sc)
			SkinKit.painting = null
			Sea.school(root, SKIN, LIGHT, 9, 1.5 * sc, 0.5 * sc, 1.4, {"laps": 0.6, "high": 1.3, "deep": 1.2, "glow": 0.8})
		_:
			super(root, rec, sc)


## Bolt Gun: one big lantern fish, two small ones in its wake.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	if rec.shape == "jaws":
		_bones(node, w)
		return
	PropFx.play(node, _fish(), 3, 60.0, w * 4.0, func(i: int, t: float) -> Transform3D:
		var small := 1.0 if i == 0 else 0.42
		var at := Vector3.ZERO if i == 0 else Vector3(0.55 if i == 1 else -0.5, 0.14 * sin(t * 9.0 + i), -1.5 - 0.3 * i) * w
		return Transform3D(Basis(Vector3.UP, 0.22 * sin(t * 24.0 + i * 2.0)) * Basis.from_scale(Vector3.ONE * w * 2.1 * small), at))
	node.add_child(AbilityFx.sprite(Color(LIGHT, 0.6), 1.1 * w, "dot", Vector3(0, 0.1, 0.5 * w)))
	AbilityFx.particles(node, {"tex": "ring", "col": Color(PALE, 0.9), "size": 0.16, "amount": 22, "life": 0.6,
		"dir": Vector3(0, 0.6, -1), "spread": 22.0, "speed": 1.6, "gravity": Vector3(0, 1.0, 0), "world": true})
	HandShots.streak(node, BLUE, 1.6, 0.4 * w, Vector3(0, 0, -0.3 * w), 5.0)


## Tow Clamp: a whale's lower jaw, wide open, with small teeth of light.
func _bones(node: Node3D, sc: float) -> void:
	for s: float in [-1.0, 1.0]:
		var jaw := MeshInstance3D.new()
		jaw.mesh = _rib()
		var mat := ShaderMaterial.new()
		mat.shader = PropFx.SHADER
		jaw.material_override = mat
		# Lying flat: it reaches forward and its tip curls to the middle.
		jaw.basis = Basis(Vector3(0, s, 0), Vector3(0, 0, 1), Vector3(-s, 0, 0)) * Basis.from_scale(Vector3(2.3, 1.7, 1.2) * sc)
		jaw.position = Vector3(s * 0.72, 0, 0.1) * sc
		node.add_child(jaw)
	AbilityFx.particles(node, {"tex": "ring", "col": Color(PALE, 0.9), "size": 0.18, "amount": 20, "life": 0.6,
		"dir": Vector3(0, 0.5, -1), "spread": 40.0, "speed": 2.0, "gravity": Vector3(0, 1.0, 0), "world": true})


## The fish bursts into a cloud of small ones that dart away.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "bolt_hole":
		return
	SkinKit.painting = null
	Deep.scatter(root, _fish(), 9, Vector3.ZERO, 1.7 * sc, 0.42 * sc, 0.75)
	AbilityFx.flash(root, Vector3.ZERO, Color(LIGHT, 0.8), 1.3 * sc, 0.2)
	StrandFx.up(root, StrandFx.hoop(), AQUA, [[Transform3D(Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3.ONE * 1.1 * sc)), 0.0, 0.2]], 0.35, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
	Sea.bubbles(root, PALE, 12, 0.6 * sc, 1.5 * sc, 0.8, 0.2)


func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var sc := AbilityFx._scale(u)
	var lead := WakeFx.lead(u, 0.55 * sc)
	if lead != null:
		head(lead, rec, sc)
	WakeFx.behind(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4)
		_dust(root, [[side + Vector3(0, 0.2, 0), side * 2.5 + Vector3.UP * 0.8, 1.0, 0.0], [-side * 0.6 + Vector3(0, 0.2, 0), -side * 2.0 + Vector3.UP * 0.5, 0.8, 0.05]], 0.75, 0.5)
		Sea.bubbles(root, PALE, 5, 0.5, 1.0, 0.7))
	return true


## The rib cage snaps shut round everyone it caught.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	_claws(root, 10, r * 0.86, r * 0.85, 0.8)
	_dust(root, PuffFx.ring(14, r * 0.7, r * 0.6, 2.6, 0.8), 0.85, 0.5)
	StrandFx.up(root, StrandFx.hoop(), BLUE, [[Transform3D(Basis.from_scale(Vector3(r * 0.94, 1, r * 0.94)), Vector3(0, 0.2, 0)), 0.04, 0.3]], 0.5, {"taper": 0.0, "swell": Vector2(1.1, 0.85)})
	Sea.bubbles(root, PALE, 18, r * 0.7, 1.8, 1.0, 0.2)
	Deep.scatter(root, _fish(), 7, Vector3(0, 0.6, 0), r * 0.85, 0.36, 0.7, 0.08)


func dress(thing, _root: Node3D, _rec: Dictionary) -> bool:
	if not thing is Construct or not thing.kind in ["wall", "ring"]:
		return false
	var crew := Pod.new()
	crew.kit = self
	crew.job = thing
	thing.add_child(crew)
	return false


## Scaffold Wall and Dry Dock: ribs grow along the frame as it goes up, fish
## patrol it while it stands, and it all sinks with it.
class Pod extends Crew:
	static var _sunk := {}
	var _dressed := false

	func _ready() -> void:
		super()
		if job.visual_only and job.time_left() <= 0.1:
			return
		var stay: float = maxf(job.time_left(), 0.3)
		var early: float = maxf(job.delay - job._time, 0.0)
		if job.kind == "wall":
			var a: Vector3 = (job.a - job.global_position) * Vector3(1, 0, 1)
			var b: Vector3 = (job.b - job.global_position) * Vector3(1, 0, 1)
			var long := a.distance_to(b)
			var side := (b - a).normalized().cross(Vector3.UP)
			var n := clampi(int(long / 0.75), 5, 14)
			var bones := []
			for i in n:
				for s: float in [-1.0, 1.0]:
					var face := Basis(Vector3.UP, atan2(-side.x * s, -side.z * s))
					bones.append([Transform3D(face * Basis.from_scale(Vector3(1.7, 2.15 if s < 0.0 else 1.9, 0.62)), a.lerp(b, (i + 0.5) / n) + side * s * 0.42), early * i / n])
			kit.Deep.stand(self, kit._rib(), bones, stay, 0.2, 0.3)
			PropFx.play(self, kit._fish(), 8, stay, long + 3.0, func(i: int, t: float) -> Transform3D:
				var s := 1.0 if i % 2 == 0 else -1.0
				var u := fposmod(t * 0.16 + i * 0.27, 1.0)
				var at := a.lerp(b, u if s > 0.0 else 1.0 - u) + side * s * 0.62 + Vector3(0, 0.55 + 0.22 * (i % 5) + 0.06 * sin(t * 2.5 + i), 0)
				var way := (b - a) * s
				return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.15 * sin(t * 11.0 + i)) * Basis.from_scale(Vector3.ONE * 0.44 * clampf(minf(u, 1.0 - u) / 0.08, 0.0, 1.0) * clampf(minf(t / 0.4, (stay - t) / 0.3), 0.0, 1.0)), at))
			return
		var r: float = job.radius
		kit.Deep.stand(self, kit._rib(), kit.Deep.ring(18, r * 1.0, Vector3(2.0, 1.9, 0.9), 0.0, early * 0.5, 0.0, 0.35), stay, 0.25, 0.3)
		kit.Deep.stand(self, kit._coral(), kit.Deep.ring(13, r * 0.97, Vector3.ONE * 0.62, -0.2, early, 0.24, 0.3), stay, 0.4, 0.3)
		kit.Deep.circle(self, kit._fish(), 12, r * 0.86, 1.15, Vector3.ONE * 0.6, stay, {"laps": 0.09, "nose": true, "spread": 0.9, "bob": 0.12, "enter": 0.6, "delay": early * 0.5})

	func _process(delta: float) -> void:
		super(delta)
		if not _dressed:
			_dressed = true
			_sink(job._root)

	## The frame it stands on has been down here for years: old bone and dark
	## blue iron instead of yard yellow. Its team lights stay as they are.
	func _sink(frame: Node) -> void:
		for mi: GeometryInstance3D in frame.find_children("*", "GeometryInstance3D", true, false):
			var was := mi.material_override as StandardMaterial3D
			if was == null or was.emission_enabled or was.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			if not _sunk.has(was):
				var m: StandardMaterial3D = was.duplicate()
				var c := was.albedo_color
				# White paint takes the mesh's own colors, which are the yard's.
				m.vertex_color_use_as_albedo = m.vertex_color_use_as_albedo and c.get_luminance() < 0.9
				m.albedo_color = BONE.darkened(0.15) if c.v > 0.4 else Color("2A4A6E").lerp(Color("4E86A8"), c.v)
				_sunk[was] = m
			mi.material_override = _sunk[was]


# ------------------------------------------------------ leaving and dying

## The fish have just lifted him away in a spiral: the last of them follow, and
## the light sinks.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	PropFx.play(root, _fish(), 8, 1.2, 5.0, func(i: int, t: float) -> Transform3D:
		var k := clampf((t - 0.04 * i) / 0.85, 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var a := TAU * i / 8.0 + 6.0 * k
		var far := lerpf(1.1, 0.3, k) * sc
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, -0.7) * Basis.from_scale(Vector3.ONE * 0.42 * sc * PropFx.pop(k, 1.0, 0.15, 0.25)), Vector3(sin(a) * far, (1.4 + 2.2 * k) * sc, cos(a) * far)))
	Sea.pool(root, WATER, 1.6 * sc, 1.5, {"thick": 0.6, "spread": 0.3})
	Sea.bubbles(root, PALE, 18, 0.9 * sc, 2.6 * sc, 1.2, 0.18)
	StrandFx.up(root, StrandFx.hoop(), BLUE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.15, 0)), 0.0, 0.3]], 0.9, {"taper": 0.0, "swell": Vector2(1.2, 0.1)})
	return true


## The ribs settle and the model's own coral grows on them: here are the sand
## and the small fish that come. The reef he left stands a moment after him.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# One cage lands at 0.7, the other at 0.87, the skull at 1.12.
	_dust(root, [[Vector3(0.6, 0.1, -0.3) * sc, Vector3(1.0, 0.4, 0), 0.8 * sc, 0.68], [Vector3(-0.6, 0.1, -0.3) * sc, Vector3(-1.0, 0.4, 0), 0.8 * sc, 0.85]], 0.9, 0.5)
	_dust(root, PuffFx.ring(9, 0.5 * sc, 0.9 * sc, 1.3, 0.4, 1.1), 1.0, 0.5)
	Sea.pool(root, WATER, 1.7 * sc, VoyagerMoments.BODY_GONE + 1.3, {"thick": 0.4, "spread": 1.2})
	Sea.bubbles(root, PALE, 14, 0.8 * sc, 2.0 * sc, 1.4)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.5, func() -> void:
		Deep.circle(root, _fish(), 5, 0.8 * sc, 0.8 * sc, Vector3.ONE * 0.3 * sc, 1.7, {"laps": 0.3, "nose": true, "spread": 0.5, "from": 3.0, "enter": 0.6, "leave": 0.5}))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Deep.stand(root, _coral(), Deep.ring(5, 0.64 * sc, Vector3.ONE * 0.5 * sc, 0.0, 0.0, 0.35, 0.9), 1.0, 0.02, 0.5))
	return true
