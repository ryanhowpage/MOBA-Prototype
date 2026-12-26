extends FxKit
## Mirage's effects: hot air that bends light. Veils of heat stand up around
## whoever is hidden, sand lifts off the deck with them, and Oasis is the
## lake that is not there, palms and all.

const SAND := [Color("8C6B4A"), Color("FFE6BE")]
const TRUNK := Color("5C4468")
const FROND := Color("C7A2F2")
const REED := [Color("6A4C86"), Color("F2D9A4")]
## A lick of glare, as fire: outer glow, body, heart.
const GLARE := ["8C54D8", "D9A2FF", "FFF0D2"]
const RAY := ["7A48C0", "D6A8FF", "FFF4DC"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/mirage.gdshader")
	grounds = ["shimmer", "heat_haze", "twinned", "heat_fade", "oasis"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"heat_haze":
			_veil(root, [[0.62 * sc, 1.7 * sc, 0.0, 0.7]], 0.8)
			_sand(root, 7, 0.55 * sc, 0.7 * sc, 0.9)
		"twinned":
			_veil(root, [[0.62 * sc, 2.0 * sc, 0.0, 0.8]], 0.8)
			_devil(root, 0.7 * sc, 1.7 * sc, 0.75)
		"heat_fade":
			# She goes up like water off a hot road.
			_veil(root, [[0.55 * sc, 2.5 * sc, 0.0, 1.0], [0.95 * sc, 1.5 * sc, 0.06, 0.6]], 0.9)
			_sand(root, 8, 0.5 * sc, 0.75 * sc, 1.8)
		"oasis":
			_veil(root, [[0.7 * sc, 2.4 * sc, 0.0, 0.9]], 1.0)
			_devil(root, 0.9 * sc, 2.0 * sc, 0.9)
		_:
			_veil(root, [[0.6 * sc, 1.6 * sc, 0.0, 0.7]], 0.8)


## Heat Haze closes round an ally; Double throws up enough of it to hide which
## of the two is real.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "twinned":
		# Stands in the world between the two, and nothing rides on the real one.
		rec["quiet"] = true
		var at := AbilityFx.spawn_root(_between(u), 1.3)
		if at != null:
			_veil(at, [[1.9 * sc, 2.5 * sc, 0.0, 0.95], [1.2 * sc, 2.9 * sc, 0.05, 0.7]], 1.0)
			_sand(at, 14, 1.5 * sc, 1.25 * sc, 0.7, 0.65)
			_devil(at, 1.6 * sc, 2.0 * sc, 0.9)
	else:
		_veil(root, [[0.8 * sc, 2.7 * sc, 0.0, 1.0], [1.15 * sc, 1.6 * sc, 0.08, 0.8]], 1.55)
		GrowFx.shine(root, SAND[1], 1.2 * sc, 1.4, 0.4)
		_devil(root, 0.95 * sc, 1.9 * sc, 1.1)
		_sand(root, 9, 0.8 * sc, 0.7 * sc, 0.6)
		if AbilityFx._ok(src) and src != u:
			StrandFx.cord(src, u, 0.6, RAY, [], 0.4)
	return true


## The middle of `u` and its new copy. Online the copy can arrive a moment
## later: then somewhere beside `u`, so the middle gives nothing away.
func _between(u) -> Vector3:
	var on := Vector3(u.global_position.x, 0, u.global_position.z)
	for d in Game.units:
		if d is Decoy and d.alive and d.team == u.team and Game.flat_dist(d.global_position, on) < 2.5:
			return on.lerp(Vector3(d.global_position.x, 0, d.global_position.z), 0.5)
	return on + Vector3(0.7, 0, 0).rotated(Vector3.UP, randf() * TAU)


## Heat Fade holds: thin rising air, and sand skipping off her heels.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_veil(root, [[0.7 * sc, 2.2 * sc, 0.0, 0.75], [1.0 * sc, 1.1 * sc, 0.1, 0.5]], life + 0.3)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(SAND[1], 0.4), "add": false, "ring": [0.2, 0.6 * sc], "pos": Vector3(0, 0.15, 0), "amount": 16, "life": 0.7,
		"speed": 0.7, "dir": Vector3.UP, "spread": 50.0, "size": 0.32, "grow": 1.6, "world": true})


## Shimmer saves an ally: the air where they stood goes up in one sheet.
func save(root: Node3D, sc: float) -> void:
	_veil(root, [[0.8 * sc, 3.2 * sc, 0.0, 1.1], [1.25 * sc, 2.1 * sc, 0.07, 0.8]], 1.3)
	_sand(root, 14, 0.9 * sc, 1.1 * sc, 1.6, 0.6)
	_devil(root, 1.1 * sc, 2.6 * sc, 1.0)


## Whoever hit a decoy gets the glare back.
func feedback(root: Node3D, sc: float) -> void:
	FlameFx.light(root, GLARE, FlameFx.ring(5, 0.5 * sc, 0.6 * sc, 1.1 * sc), 0.42)


## A decoy running out or breaking: it was only ever sand and light.
func vanish(root: Node3D) -> void:
	_veil(root, [[0.55, 2.2, 0.0, 0.9]], 0.65)
	_sand(root, 10, 0.4, 0.95, 1.1, 0.6)


## Oasis: a pool with palms and reeds round it and hot air standing at its
## edge. The water itself is the ground pattern.
func dress(dome, root: Node3D, rec: Dictionary) -> bool:
	if not dome is VisionDome:
		return false
	var r: float = dome.radius
	var last := maxf(dome.duration, 0.4)
	_veil(root, [[r * 0.97, 1.5, 0.0, 0.8]], last, 30.0)
	_veil(root, [[r * 0.5, 2.6, 0.0, 0.35]], 1.0, 14.0)
	# Palms stand behind and to the sides, never between the camera and a fight.
	var palms := []
	for p in [[-2.75, 1.0], [-1.95, 0.8], [2.8, 0.95], [2.1, 0.78], [PI, 0.7]]:
		var at := Vector3(sin(p[0]), 0, cos(p[0])) * r * 0.9
		palms.append([Transform3D(Basis(Vector3.UP, p[0]) * Basis.from_scale(Vector3.ONE * r * 0.78 * p[1]), at), 0.1 + 0.12 * RiseFx.odd(palms.size()), 0.10])
	GrowFx.up(root, GrowFx.palm(), TRUNK, FROND, palms, last, {"soft": true, "solid": 0.88, "waver": 0.03, "glow": 0.7, "sprout": 0.45, "sway": 0.05})
	var reeds := GrowFx.ring(44, r * 0.88, Vector3(1.5, 0.85, 1.5), 0.25, 0.05, 0.8).filter(func(p) -> bool: return p[0].origin.z < r * 0.2)
	GrowFx.up(root, GrowFx.blade(), REED[0], REED[1], reeds, last, {"soft": true, "waver": 0.03, "glow": 0.7, "sway": 0.10, "sprout": 0.35})
	# Glints lifting off the water.
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.2, 1.05, 0.8, 0.9), "ring": [0.2, r * 0.75], "pos": Vector3(0, 0.1, 0), "amount": 14, "life": 1.3,
		"speed": 0.5, "dir": Vector3.UP, "spread": 10.0, "size": 0.18})
	var motes := {"tex": "dot", "col": Color(rec.color, 0.8), "ring": [0.2, r * 0.9], "pos": Vector3(0, 0.2, 0), "amount": 20, "life": 1.8,
		"speed": 0.7, "dir": Vector3.UP, "spread": 15.0, "size": 0.09}
	AbilityFx.particles(root, motes)
	# Glare splashes up as it opens.
	_sand(root, 16, r * 0.8, 1.2, 1.0, 0.5)
	return true


# ----------------------------------------------------------------- pieces

const VEIL := preload("res://visuals/fx_kits/mirage_veil.gdshader")
static var _curtain: CylinderMesh


## Curtains of hot air, each [how wide (m), how tall, delay, strength].
func _veil(root: Node3D, rings: Array, life: float, rays := 9.0) -> void:
	if _curtain == null:
		_curtain = CylinderMesh.new()
		_curtain.top_radius = 1.0
		_curtain.bottom_radius = 1.0
		_curtain.height = 1.0
		_curtain.radial_segments = 40
		_curtain.rings = 8
		_curtain.cap_top = false
		_curtain.cap_bottom = false
		var st := SurfaceTool.new()
		st.append_from(_curtain, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
		_curtain_mesh = st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _curtain_mesh
	mm.instance_count = rings.size()
	var wide := 0.0
	var tall := 0.0
	for i in rings.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(rings[i][0], rings[i][1], rings[i][0])), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(rings[i][2], life, RiseFx.odd(i * 3 + rings.size()), rings[i][3]))
		wide = maxf(wide, rings[i][0] * 1.3)
		tall = maxf(tall, rings[i][1] * 1.3)
	var out := RiseFx.Pieces.new()
	out.name = "Veil"
	out.multimesh = mm
	out.custom_aabb = AABB(Vector3(-wide, 0, -wide), Vector3(wide * 2.0, tall, wide * 2.0))
	out.tall = tall
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = VEIL
	out.mat.set_shader_parameter("rays", rays)
	out.material_override = out.mat
	root.add_child(out)


static var _curtain_mesh: ArrayMesh


## A twist of wind with the light caught in it.
func _devil(root: Node3D, r: float, tall: float, life: float) -> void:
	var twist := []
	for i in 2:
		twist.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.05 * i, 0.22])
	StrandFx.up(root, StrandFx.helix(1.3, 0.65), RAY, twist, life, {"spin": -5.0, "wisp": 1.0, "draw_time": 0.25, "strength": 0.45})


func _sand(root: Node3D, count: int, r: float, size: float, out: float, thick := 0.45) -> void:
	PuffFx.burst(root, SAND[0], SAND[1], PuffFx.ring(count, r, size, out, 0.5), 0.9, thick, {"dense": 0.15})


## Basic attack: a lick of heat-light from the lantern, wound in two veils.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.flame(node, GLARE, [[Vector3(0, 0, 0.24), 0.55, 1.1, Vector3.FORWARD], [Vector3(0, 0, 0.2), 0.3, 0.7, Vector3.FORWARD]], HandShots.FLIGHT)
	HandShots.streak(node, GLARE, 1.0, 0.34, Vector3(0, 0, 0.2))
	for i in 2:
		StrandFx.up(node, StrandFx.helix(1.1, 1.5), GLARE if i == 0 else [SAND[0].to_html(), SAND[1].to_html(), "FFFFFF"],
			[[Transform3D(HandShots.BACK * Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.13, 1.1, 0.13)), Vector3(0, 0, 0.12)), 0.0, 0.17]], HandShots.FLIGHT, {"spin": 9.0, "wisp": 0.5})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, GLARE, 0.32, 0.28)
	HandShots.flame(f, GLARE, [[Vector3.ZERO, 0.24, 0.45, Vector3(0.3, 1, 0.3)], [Vector3.ZERO, 0.24, 0.4, Vector3(-0.4, 0.9, 0.2)]], 0.25)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	PuffFx.burst(root, SAND[0], SAND[1], HandShots.puffs(6, 0.32, 1.5, 0.7), 0.45, 0.4, {"dense": 0.15})
	StrandFx.up(root, StrandFx.helix(1.2, 1.6), GLARE, [[Transform3D(Basis.from_scale(Vector3(0.28, 0.8, 0.28)), Vector3(0, -0.4, 0)), 0.0, 0.16],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.28, 0.8, 0.28)), Vector3(0, -0.4, 0)), 0.0, 0.16]], 0.4, {"spin": 11.0, "swell": Vector2(0.4, 1.3), "wisp": 0.4})
	HandShots.burst(root, RAY, 5, 0.45, 0.13, 0.26, -0.6)
