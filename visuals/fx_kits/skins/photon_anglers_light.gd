extends "res://visuals/fx_kits/photon.gd"
## Angler's Light (Photon): lamplight under water. Her glass is round and wet
## like a diver's, her beams are pale teal and full of bubbles, coral takes
## hold where she sets a mirror, and small fish follow the lure. The laser's
## width, reach and timing are the default's. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const WATER := [Color("0C4654"), Color("4CC8C0"), Color("E8FFFA")]
const LAMP := ["128A84", "86F4E4", "FBFFF0"]
const WARM := ["9A6A3A", "F4D0A0", "FFFBEE"]
const BUBBLE := Color("B8FFF0")
const REEF := Color("C98A6A")
const POLYP := Color("FFE6C0")


static func _coral() -> ArrayMesh:
	return Deep.coral(REEF, POLYP, 0.35)


static func _fish() -> ArrayMesh:
	return Deep.fish(Color("2A7C86"), Color("A8FFF0"))


## The lure: a round lamp in a brass cage, one unit tall, hung from its top.
static func _lure() -> ArrayMesh:
	return PropFx.made("angler:lure", func(st: SurfaceTool) -> void:
		var brass := PropFx.paint("B98A4A")
		var glow := PropFx.paint("9AFFEA", 1.0)
		PropFx.lathe(st, [[0.0, 0.12, glow], [0.2, 0.18, glow], [0.3, 0.36, glow], [0.26, 0.56, glow], [0.12, 0.68, glow]], 14)
		PropFx.lathe(st, [[0.0, 0.04, brass], [0.17, 0.06, brass], [0.19, 0.15, brass], [0.0, 0.16, brass]], 12)
		PropFx.lathe(st, [[0.2, 0.66, brass], [0.15, 0.78, brass], [0.05, 0.84, brass], [0.04, 1.0, brass], [0.0, 1.0, brass]], 12)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			for k in 5:
				var v := (k + 0.5) / 5.0
				PropFx.box(st, Vector3(sin(a), 0, cos(a)) * (0.19 + 0.14 * sin(v * PI)) + Vector3(0, 0.12 + 0.56 * v, 0), Vector3(0.035, 0.14, 0.035), brass))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	match rec.ground:
		"set_mirror":
			Sea.bubbles(root, BUBBLE, 12, 0.9 * sc, 1.6 * sc, 0.8)
		"focal":
			_lamp_over(root, sc, 0.9)
			Sea.school(root, Color("2A7C86"), Color("A8FFF0"), 7, 1.25 * sc, 0.34 * sc, 1.0, {"laps": 0.9, "high": 1.0, "deep": 1.0, "glow": 0.8})
		"lightstep":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.1 * sc, 16)
			Sea.bubbles(root, BUBBLE, 16, 0.6 * sc, 2.6 * sc, 0.9, 0.2)
		"aperture":
			_lamp_over(root, sc, 0.9)
			Sea.pool(root, WATER, 1.7 * sc, 1.1, {"thick": 0.5, "spread": 0.25})
			Sea.bubbles(root, BUBBLE, 16, 1.2 * sc, 2.0 * sc, 1.0)
		_:
			Sea.bubbles(root, BUBBLE, 6, 0.5 * sc, 1.1 * sc, 0.6)


## The lure lights up above and behind her, and swings.
func _lamp_over(root: Node3D, sc: float, life: float) -> void:
	PropFx.play(root, _lure(), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.4 * sin(t * 7.0)) * Basis.from_scale(Vector3.ONE * 0.75 * sc * PropFx.pop(t, life, 0.15, 0.2)), Vector3(0, 2.45, -0.35) * sc))
	AbilityFx.flash(root, Vector3(0, 2.7, -0.35) * sc, Color(BUBBLE, 0.7), 1.3 * sc, 0.4)


func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	super(root, rec, life, sc)
	if rec.ground != "focal":
		return
	SkinKit.painting = null
	Deep.circle(root, _fish(), 4, 0.95 * sc, 1.25 * sc, Vector3.ONE * 0.26 * sc, life, {"laps": 0.4, "nose": true, "spread": 0.6, "bob": 0.06})


func acted(_ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "lightstep":
		return
	var step := Swim.new()
	step.who = u
	step.kit = self
	root.add_child(step)


## Watches her go to a mirror and draws the lamplight between the two places.
class Swim extends Step:
	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.35 or not AbilityFx._ok(who):
			queue_free()
			return
		var to: Vector3 = who.global_position - global_position
		to.y = 0.0
		if to.length() < JUMP:
			return
		if AbilityFx.viewer_sees(who):
			var up := Vector3(0, 1.0, 0)
			RayFx.light(get_parent(), LAMP, [[up, to, 0.8, 0.0]], 0.38, {"tip": 0.02, "boil": 0.4, "flow": 12.0})
			for i in 6:
				var spot := to * (i + 0.5) / 6.0
				AbilityFx.particles(get_parent(), {"tex": "ring", "col": Color(BUBBLE, 0.9), "size": 0.18, "amount": 5, "life": 0.8,
					"ring": [0.1, 0.5], "dir": Vector3.UP, "spread": 25.0, "speed": 1.3, "pos": spot + up * 0.7, "once": true})
			var there := AbilityFx.spawn_root(who.global_position, 1.2)
			if there != null:
				SkinKit.painting = SkinKit.of("photon_anglers_light")
				kit._burst(there, up, 9, 0.34)
				kit._ring(there, up, to, 1.1, 0.4)
				kit._hoops(there, [[0.3, 0.9, 0.0], [1.2, 0.8, 0.05]], 0.45, Vector2(0.2, 1.4))
				SkinKit.painting = null
				Sea.splash(there, WATER, Vector3(0, 0.2, 0), 1.1, 16)
				Sea.pool(there, WATER, 1.4, 1.0, {"thick": 0.4, "spread": 0.2})
				kit.Deep.scatter(there, kit._fish(), 6, up, 1.4, 0.3, 0.6)
		queue_free()


## Place Mirror: a round of glass on a foot of coral, with bubbles going up.
func _set_mirror(mirror: Mirror, root: Node3D) -> void:
	super(mirror, root)
	var skin := SkinKit.painting
	SkinKit.painting = null
	var life := 600.0
	var reef := Deep.ring(7, 0.5, Vector3.ONE * 0.85, -0.35, 0.1, 0.4, 0.25)
	Deep.stand(root, _coral(), reef, life, 0.35, 0.2)
	Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.9, 12)
	AbilityFx.particles(root, {"tex": "ring", "col": Color(BUBBLE, 0.8), "size": 0.13, "amount": 7, "life": 1.6,
		"ring": [0.1, 0.5], "dir": Vector3.UP, "spread": 8.0, "speed": 1.0, "pos": Vector3(0, 0.3, 0)})
	SkinKit.painting = skin


## It starts a moment after the cast, when the rifle is level.
func _gather(f: Node3D, shooter: WeakRef, start: Vector3, time: float) -> void:
	SkinKit.painting = SkinKit.of("photon_anglers_light")
	super(f, shooter, start, time)
	SkinKit.painting = null
	Deep.gather(f, _fish(), 7, 1.5, 0.3, time * 0.9, 0.0, 0.0, 2.4)


func lit(beam, a: Vector3, b: Vector3, w: float, rec: Dictionary) -> bool:
	var done := super(beam, a, b, w, rec)
	SkinKit.painting = null
	var way := b - a
	var root := AbilityFx.spawn_root(a, 1.4)
	if root == null or way.length() < 0.05:
		return done
	if beam.flash_only:
		Sea.bubbles(root, BUBBLE, 4, 0.2, 0.7, 0.5, 0.1)
		return done
	# Bubbles hang along the whole beam and a thread of warm light runs in it.
	var n := clampi(int(way.length() / 1.6), 3, 18)
	for i in n:
		AbilityFx.particles(root, {"tex": "ring", "col": Color(BUBBLE, 0.9), "size": 0.2, "amount": 5, "life": 1.0,
			"ring": [0.05, maxf(beam.width, w) * 0.5], "dir": Vector3.UP, "spread": 30.0, "speed": 1.2, "pos": way * (i + 0.5) / n, "once": true})
	RayFx.light(root, WARM, [[Vector3.ZERO, way, maxf(beam.width, w) * 0.2, 0.0]], 0.42, {"tip": 0.02, "boil": 0.3, "flow": 16.0})
	return done


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground != "aperture":
		return
	SkinKit.painting = null
	Sea.splash(root, WATER, Vector3.ZERO, 0.9 * sc, 12)
	Deep.scatter(root, _fish(), 6, Vector3.ZERO, 1.3 * sc, 0.32 * sc, 0.65)


# ------------------------------------------------------ leaving and dying

## The lamp has just gone under: its light sinks through the dark water.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.7 * sc, 1.7, {"thick": 0.8, "spread": 0.2})
	PaneFx.pool(root, Color(BUBBLE), 1.0 * sc, 1.3, 0.7)
	StrandFx.up(root, StrandFx.hoop(), LAMP, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.1, 0)), 0.0, 0.16], [Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.1, 0)), 0.2, 0.14]], 0.8, {"taper": 0.0, "swell": Vector2(0.2, 1.1)})
	MomentKit.later(root, 0.4, func() -> void:
		Sea.bubbles(root, BUBBLE, 10, 0.4 * sc, 0.9 * sc, 0.9))
	return true


## Her coat folds. The lure on the floor is the model's own: when it goes, its
## light stays a little longer.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.6 * sc, VoyagerMoments.BODY_GONE + 1.5, {"thick": 0.5, "spread": 1.3})
	Sea.bubbles(root, BUBBLE, 12, 0.6 * sc, 2.0 * sc, 1.3)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		PaneFx.pool(root, Color(BUBBLE), 1.2 * sc, 1.4, 0.8)
		AbilityFx.flash(root, Vector3(0, 0.3, 0), Color(BUBBLE, 0.7), 1.3 * sc, 1.1)
		Sea.bubbles(root, BUBBLE, 10, 0.5 * sc, 1.4 * sc, 1.2))
	return true
