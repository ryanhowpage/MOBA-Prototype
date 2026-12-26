extends "res://visuals/fx_kits/photon.gd"
## Last Light (Photon): a lighthouse's own light. One long beam that turns,
## lens rings, and sea mist that it lights up. More lamps in every form.

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const LAMP := ["C07A1C", "FFE08A", "FFFDF0"]
const MIST := [Color("6E8590"), Color("FFF4D6")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/photon_last_light.gdshader")


func _fog(root: Node3D, r: float, size: float, life := 1.1, out := 1.0, delay := 0.0) -> void:
	Harbor.mist(root, MIST[0], MIST[1], r, size, life, 0.30, out, 9, delay)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	match rec.ground:
		"set_mirror":
			Harbor.lens(root, LAMP, Vector3(0, 1.1, 0.5) * sc, Vector3(0, 0.25, 1), 0.62 * sc, 0.5, 2 + f)
			_fog(root, 0.6 * sc, 0.7 * sc)
		"focal":
			# The lamp is lit: its beam goes round her once.
			Harbor.beams(root, LAMP, f, 1.45 * sc, 3.0 * sc, 1.1 * sc, TAU / 0.85, 0.85)
			_hoops(root, [[0.35 * sc, 0.95 * sc, 0.0], [1.55 * sc, 0.66 * sc, 0.12]], 0.8, Vector2(2.0, 0.9))
			PaneFx.pool(root, Color(LAMP[1]), 1.5 * sc, 0.8, 0.4)
			_fog(root, 0.8 * sc, 0.8 * sc)
		"lightstep":
			RayFx.light(root, LAMP, [RayFx.column(Vector3.ZERO, 1.3 * sc, 4.2 * sc)], 0.45, {"tip": 0.7, "floor": 1.2 * sc, "boil": 0.3})
			_fog(root, 0.5 * sc, 1.0 * sc, 1.2, 2.2)
			for i in f:
				Harbor.lens(root, LAMP, Vector3(0, 0.4 + 0.6 * i, 0) * sc, Vector3.UP, 0.85 * sc, 0.4, 2, 0.05 * i, Vector2(1.2, 0.1))
		"aperture":
			Harbor.beams(root, LAMP, 1 + f, 1.7 * sc, 2.0 * sc, 0.8 * sc, 5.0, 0.9)
			_fog(root, 0.9 * sc, 1.0 * sc, 1.5)
			_hoops(root, [[0.2, 1.1 * sc, 0.0]], 0.8, Vector2(1.6, 0.8))
		_:
			Harbor.lens(root, LAMP, Vector3(0, 1.2, 0.35) * sc, Vector3(0, 0.3, 1), 0.36 * sc, 0.35, 1 + f)


## Focus: the lamp keeps turning over her while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	if rec.ground != "focal":
		return
	var f := Harbor.form(rec)
	Harbor.beams(root, LAMP, f, 1.6 * sc, 1.7 * sc, 0.62 * sc, 2.6, life, 0.6).power = 0.8
	_hoops(root, [[0.10, 0.85 * sc, 0.0]], life, Vector2.ONE)


## Place Mirror: a lighthouse lens sets itself in the pane, lights, and its
## beams turn with it as far as it can catch a shot.
func _set_mirror(mirror: Mirror, root: Node3D) -> void:
	SkinKit.painting = null
	var f := SkinKit.form_of("photon", mirror.team)
	var mid := Vector3(0, GLASS_UP, 0)
	RayFx.light(root, LAMP, [RayFx.column(Vector3.ZERO, 0.8, 4.2)], 0.45, {"tip": 0.8, "floor": 1.0, "boil": 0.3})
	_fog(root, 0.5, 0.9, 1.4)
	var sweep := Sweep.new()
	sweep.mirror = mirror
	sweep.position = mid
	root.add_child(sweep)
	var far: float = mirror.reach
	var rays := []
	for s in [-1.0, 1.0]:
		rays.append([Vector3(0, 0, 0.1 * s), Vector3(0, -0.12, far * s), 0.7 + 0.12 * f, 0.0])
	sweep.rays = RayFx.light(sweep, LAMP, rays, 600.0, {"foot": 0.0, "tip": 0.6, "throat": 0.25, "open_by": 1.0, "boil": 0.2, "flow": 2.0})
	# The rings of the lens on both faces.
	for s in [-1.0, 1.0]:
		Harbor.lens(sweep, LAMP, Vector3(0, 0, 0.12 * s), Vector3(0, 0, s), 0.52, 600.0, 1 + f, 0.1)
	StrandFx.up(root, StrandFx.hoop(), LAMP, [[Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62)), Vector3(0, 0.12, 0)), 0.2, 0.12]], 600.0,
		{"taper": 0.0, "beads": 4.0, "bead_speed": 0.8, "strength": 0.7})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	super(ev, u, root, rec)


## The lamp winds up at the muzzle: the parent's rings and motes, and a lens
## that opens in front of them.
func _gather(f: Node3D, shooter: WeakRef, start: Vector3, time: float) -> void:
	SkinKit.painting = null
	super(f, shooter, start, time)
	var u = shooter.get_ref()
	var n := SkinKit.form_of("photon", u.team) if is_instance_valid(u) else 1
	Harbor.lens(f, LAMP, Vector3(0, 0, 0.35), Vector3.BACK, 0.42 + 0.10 * n, time + 0.15, 2 + n, time * 0.25, Vector2(0.4, 1.0))


## Laser is the whole lighthouse in one beam, with the mist it burns through.
func lit(beam, a: Vector3, b: Vector3, w: float, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var drawn := super(beam, a, b, w, rec)
	var way := (b - a) * Vector3(1, 0, 1)
	if not drawn or beam.flash_only or way.length() < 1.0:
		return drawn
	var f := Harbor.form(rec)
	var root := AbilityFx.spawn_root(Vector3(a.x, 0, a.z), 1.6)
	if root == null:
		return drawn
	var dir := way.normalized()
	var side := dir.cross(Vector3.UP)
	var wide: float = maxf(beam.width, w)
	var puffs := []
	var n := clampi(int(way.length() / 0.9), 4, 26)
	for i in n:
		var s := 1.0 if i % 2 == 0 else -1.0
		puffs.append([dir * way.length() * (i + 0.5) / n + side * s * wide * 0.45 + Vector3(0, 0.15, 0), side * s * 0.9 + Vector3(0, 0.3, 0), 0.75 + 0.35 * RiseFx.odd(i * 3), 0.012 * i])
	PuffFx.burst(root, MIST[0], MIST[1], puffs, 1.3, 0.30, {"dense": 0.15, "grow": 1.8, "glow": 0.35})
	for i in f:
		var at := 1.6 + 2.6 * i
		if at < way.length():
			Harbor.lens(root, LAMP, dir * at + Vector3(0, a.y, 0), dir, wide * 0.8, 0.6, 3, 0.05 * i)
	return drawn


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	super(root, rec, sc, u, src)
	if rec.ground == "aperture":
		Harbor.mist(root, MIST[0], MIST[1], 0.3 * sc, 0.8 * sc, 0.8, 0.35, 1.6, 7)


# ------------------------------------------------------- leaving and dying

## The beam comes round again and finds nobody.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Harbor.beams(root, LAMP, 1, 1.6 * sc, 3.4 * sc, 1.2 * sc, TAU / 1.3, 1.4, -0.6)
	_fog(root, 0.5 * sc, 1.0 * sc, 1.7, 0.7)
	for i in Harbor.form(rec):
		Harbor.lens(root, LAMP, Vector3(0, 0.12 + 0.02 * i, 0), Vector3.UP, (0.8 - 0.2 * i) * sc, 1.2, 1, 0.15 * i, Vector2(1.0, 0.2))
	return true


## One last slow turn that stops where she fell, and the lamp goes down.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var end := VoyagerMoments.BODY_GONE
	_fog(root, 0.8 * sc, 1.1 * sc, end + 1.0, 0.3)
	MomentKit.later(root, end, func() -> void:
		RayFx.light(root, LAMP, [[Vector3(0, 3.6, -1.8) * sc, Vector3(0, -3.6, 1.8) * sc, 1.1 * sc, 0.0]], 1.1, {"foot": 0.0, "tip": 0.05, "throat": 0.2, "open_by": 1.0, "boil": 0.15, "flow": 1.0})
		PaneFx.pool(root, Color(LAMP[1]), 1.1 * sc, 1.1, 0.5)
		for i in Harbor.form(rec):
			Harbor.lens(root, LAMP, Vector3(0, 0.12, 0), Vector3.UP, (0.9 - 0.2 * i) * sc, 1.0, 1, 0.1 * i, Vector2(1.1, 0.3)))
	return true
