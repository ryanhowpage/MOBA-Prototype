extends "res://visuals/fx_kits/lodestar.gd"
## Aurora: every light she steers by has a curtain of the northern lights
## hanging from it, violet at the hem and rose where it fades.

const Heaven := preload("res://visuals/fx_kits/skins/heaven.gd")
const LIGHTS := ["8E63FF", "4FA8FF", "FF8AE0"]
const COLD := ["4FA8FF", "8E63FF", "E07BFF"]
const VIOLET := ["5A30D8", "B48CFF", "FFFFFF"]
const BLUE := ["1E6FE0", "8FD0FF", "FFFFFF"]


# ------------------------------------------------------------------ pieces

## Snow let go of all at once.
func _snow(root: Node3D, at: Vector3, wide: float, count := 14, life := 1.1) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.35, 1.45, 1.8), "pos": at, "once": true, "amount": count, "life": life, "spread": 180.0, "gravity": Vector3(0, -1.1, 0), "size": 0.09, "sphere": wide, "speed": 0.5})


## Curtains round somebody that swing about them.
func _round(root: Node3D, r: float, tall: float, life: float, count := 2, turn := 1.2, look := {}) -> void:
	var wide := TAU / count * 0.8
	for i in count:
		Heaven.veil(root, Heaven.round_(Vector3(0, 0.08, 0), r, TAU * i / count, wide, r * 0.08), tall, LIGHTS if i % 2 == 0 else COLD, life, {"turn": turn}.merged(look, true))


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"starline":
			_glint(root, Vector3(0, 1.5, 0) * sc, 1.3 * sc, 0.45)
			_round(root, 0.9 * sc, 1.9 * sc, 0.6, 2, 5.0)
		"guiding":
			_glint(root, Vector3(0, 2.4, 0) * sc, 0.85 * sc, 0.7)
			_round(root, 0.85 * sc, 1.3 * sc, 0.75, 1, 3.0)
		"polaris":
			_glint(root, Vector3(0, 2.6, 0) * sc, 1.0 * sc, 0.65)
			_round(root, 0.95 * sc, 2.4 * sc, 0.8, 3, 2.0)
		"north_star":
			_glint(root, Vector3(0, 2.7, 0) * sc, 1.7 * sc, 0.9)
			_round(root, 1.3 * sc, 4.2 * sc, 1.2, 3, 1.6)
			_round(root, 0.8 * sc, 3.0 * sc, 0.9, 2, -2.2)
		_:
			_glint(root, Vector3(0, 2.4, 0) * sc, 0.75 * sc, 0.6)
	_snow(root, Vector3(0, 1.4, 0) * sc, 0.8 * sc)


## The one star that never moves.
func _glint(root: Node3D, at: Vector3, size: float, life: float) -> void:
	var on := Heaven.level(root)
	Heaven.play(on, Heaven.star("F0EAFF", 1.5, 8, 0.09), 1, life, at.length() + size, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.25 * sin(t * 2.0)) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.12, 0.25)), at))
	var glow := AbilityFx.sprite(Color(VIOLET[1], 0.28), size * 1.15, "dot", at)
	on.add_child(glow)
	var tw := glow.create_tween()
	tw.tween_interval(life * 0.6)
	tw.tween_property(glow.material_override, "albedo_color:a", 0.0, life * 0.4)


func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	SkinKit.painting = null
	var sc := AbilityFx._scale(champ)
	var at := Vector3(-0.55, 1.95, -0.25) * sc
	Heaven.play(root, Heaven.star("F0EAFF", 1.5, 8, 0.09), 1, 36000.0, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 1.1) * Basis.from_scale(Vector3.ONE * 0.4 * sc), at + Vector3(0, 0.05 * sin(t * 2.0), 0)))
	Heaven.veil(root, [at + Vector3(-0.32, 0.02, 0) * sc, at + Vector3(-0.1, -0.02, 0.05) * sc, at + Vector3(0.12, 0.02, -0.05) * sc, at + Vector3(0.32, 0, 0) * sc], 0.5 * sc, LIGHTS, 36000.0, {"sway": 0.05, "power": 0.6})


## Starline: the star runs ahead, and the lights are drawn across the sky
## behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var big := maxf(w, 0.45) * 2.3
	Heaven.play(node, Heaven.star("F0EAFF", 1.6, 8, 0.09), 1, 60.0, big + 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.4) * Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * big), Vector3.ZERO))
	node.add_child(AbilityFx.sprite(Color(VIOLET[1], 0.35), big * 1.1, "dot", Vector3.ZERO))
	HandShots.streak(node, VIOLET, 2.4, big * 0.5)
	TrackFx.shot(node, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var foot := []
		for i in 6:
			# Each length starts where the last one stopped: one long fold.
			var x := n - 1.0 + i / 5.0
			foot.append(way * 0.9 * (i / 5.0 - 1.0) + side * 0.28 * sin(x * 1.9) + Vector3(0, 0.15, 0))
		Heaven.veil(root, foot, 1.7, LIGHTS, 0.95, {"opens": 0.12, "shuts": 0.6, "sway": 0.0, "hem": 0.0, "power": 1.1})
		if n % 2 == 0:
			_snow(root, Vector3(0, 0.9, 0), 0.5, 4, 0.9), 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "starline":
		_glint(root, Vector3(0, 0.3 * sc, 0), 1.6 * sc, 0.5)
		Heaven.veil(root, Heaven.round_(Vector3(0, -0.9 * sc, 0), 0.9 * sc), 2.2 * sc, LIGHTS, 0.7, {"turn": 2.0})
	_snow(root, Vector3.ZERO, 0.6 * sc)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	match rec.ground:
		"polaris":
			# The star comes down, and its curtain closes round them.
			var on := Heaven.level(root)
			Heaven.play(on, Heaven.star("F0EAFF", 1.5, 8, 0.09), 1, 1.2, 5.0 * sc, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Heaven.FACING * Basis.from_scale(Vector3.ONE * 1.0 * sc * PropFx.pop(t, 1.2, 0.1, 0.3)), Vector3(0, lerpf(4.2, 2.5, smoothstep(0.0, 0.22, t)), -0.1) * sc))
			Heaven.veil(root, Heaven.round_(Vector3(0, 0.08, 0), 1.1 * sc, 0.0, TAU, 0.07 * sc, 7.0), 2.0 * sc, LIGHTS, 1.4, {"turn": 0.8, "opens": 0.3, "shuts": 0.5, "power": 1.1})
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.1, 0)), 0.0, 0.2]], 1.3, {"taper": 0.0, "beads": 5.0})
			_snow(root, Vector3(0, 2.0 * sc, 0), 0.9 * sc, 18, 1.3)
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.6, VIOLET, [], 0.2)
		"north_star":
			_glint(root, Vector3(0, 2.4 * sc, 0), 0.8 * sc, 0.7)
			_round(root, 0.85 * sc, 1.6 * sc, 0.9)
		_:
			_glint(root, Vector3(0, 2.4 * sc, 0), 0.75 * sc, 0.8)
			_round(root, 0.8 * sc, 1.1 * sc, 0.8, 1, 2.0)
	return true


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is Construct:
		return false
	SkinKit.painting = null
	if rec.ground == "guiding" and thing.kind == "link":
		_link(thing)
		return true
	if rec.ground == "north_star" and thing.kind == "star":
		_beacon(thing, root)
	return false


## Guiding Link: the lights hang from the line between the two of them.
func _link(thing: Construct) -> void:
	if not AbilityFx._ok(thing.caster) or not AbilityFx._ok(thing.target):
		return
	var life: float = thing.delay + thing.duration
	var id := thing.get_instance_id()
	var cord := StrandFx.cord(thing.caster, thing.target, life, VIOLET, [], 0.24)
	if cord == null:
		return
	cord.held = func() -> bool: return is_instance_id_valid(id)
	cord.sag = 0.25
	var over := Rider.new()
	over.who = thing.target
	over.cord = cord
	over.life = life
	Heaven.play(over, Heaven.star("F0EAFF", 1.5, 8, 0.09), 1, life, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.2 * sin(t * 2.0)) * Basis.from_scale(Vector3.ONE * 0.62 * minf(t * 5.0, 1.0)), Vector3.ZERO))
	AbilityFx.spawn_into_world(over, thing.target.global_position)
	var foot := []
	for i in 13:
		foot.append(Vector3(i / 12.0, 0, 0))
	var drape := Drape.new()
	drape.a = thing.caster
	drape.b = thing.target
	drape.cord = cord
	drape.veil = Heaven.veil(drape, foot, 1.0, LIGHTS, life, {"power": 0.8, "sway": 0.14, "far": 4.0})
	AbilityFx.spawn_into_world(drape, thing.caster.global_position)


## A curtain kept hanging between two Voyagers.
class Drape extends Node3D:
	var a
	var b
	var cord
	var veil

	func _ready() -> void:
		_process(0.0)

	func _process(_delta: float) -> void:
		if not AbilityFx._ok(a) or not AbilityFx._ok(b) or not is_instance_valid(cord) or not is_instance_valid(veil):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(a) and AbilityFx.viewer_sees(b)
		var way: Vector3 = b.global_position - a.global_position
		way.y = 0.0
		var far := maxf(way.length(), 0.1)
		way = way / far if far > 0.11 else Vector3.RIGHT
		global_transform = Transform3D(Basis(way * far, Vector3.UP * 1.25, way.cross(Vector3.UP)), a.global_position + Vector3(0, 0.75, 0))


## North Star: the whole sky comes down round it, as wide as it will stun.
func _beacon(thing: Construct, root: Node3D) -> void:
	var r: float = thing.ability.radius if thing.ability != null else 2.5
	var life: float = thing.delay + thing.duration
	var on := Heaven.level(root)
	Heaven.play(on, Heaven.star("F0EAFF", 1.6, 8, 0.09), 1, life, 8.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.2 * sin(t * 1.5)) * Basis.from_scale(Vector3.ONE * 2.1 * PropFx.pop(t, life, 0.3, 0.1)), Vector3(0, 3.2 + 0.1 * sin(t * 2.0), -0.3)))
	on.add_child(AbilityFx.sprite(Color(VIOLET[1], 0.25), 2.4, "dot", Vector3(0, 3.2, -0.4)))
	RayFx.light(root, VIOLET, [RayFx.column(Vector3.ZERO, 1.1, 10.0, 0.1)], life, {"floor": r * 0.7, "boil": 0.5, "power": 0.6, "flow": -4.0})
	for i in 3:
		Heaven.veil(root, Heaven.round_(Vector3(0, 0.1, 0), r * 0.97, TAU * i / 3.0, TAU / 3.0 * 0.92, 0.0), 2.4, LIGHTS if i % 2 == 0 else COLD, life, {"turn": 0.35, "opens": 0.4, "shuts": 0.12, "sway": 0.05})
	Heaven.veil(root, Heaven.round_(Vector3(0, 0.1, 0), r * 0.5, 0.0, TAU, r * 0.08), 2.9, COLD, life, {"turn": -0.6, "opens": 0.5, "shuts": 0.12, "power": 0.6})
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.2]], life, {"taper": 0.0, "beads": 8.0, "bead_speed": 0.4})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.35, 1.45, 1.8), "pos": Vector3(0, 3.0, 0), "amount": 30, "life": 2.0, "spread": 40.0, "gravity": Vector3(0, -0.9, 0), "size": 0.09, "sphere": r * 0.8, "speed": 0.4})
	var end := LastLight.new()
	end.thing = thing
	end.team = thing.team
	end.total = life
	end.r = r
	end.kit = self
	AbilityFx.spawn_into_world(end, Vector3(thing.global_position.x, 0, thing.global_position.z))


## It goes out: the curtains leap up all along the edge at once.
func _nova(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	_glint(root, Vector3(0, 1.8, 0), r * 1.5, 0.55)
	for i in 3:
		Heaven.veil(root, Heaven.round_(Vector3(0, 0.05, 0), r * (1.0 - 0.28 * i), i, TAU, 0.0), 4.2 - 0.8 * i, LIGHTS if i % 2 == 0 else COLD, 0.85, {"opens": 0.10, "shuts": 0.6, "power": 1.5, "turn": 0.8 - 1.2 * (i % 2)})
	var rays := []
	for i in 16:
		var a := TAU * i / 16.0
		rays.append([Vector3(0, 1.4, 0), Vector3(sin(a) * r, -0.9, cos(a) * r) * (0.98 if i % 4 == 0 else 0.8), 0.6 if i % 4 == 0 else 0.35, 0.0])
	RayFx.light(root, VIOLET, rays, 0.55, {"tip": 0.5, "boil": 0.4})
	_snow(root, Vector3(0, 1.5, 0), r * 0.7, 30)


## Basic attack: a small star with a scrap of the lights for a tail.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Heaven.play(node, Heaven.star("F0EAFF", 1.6, 8, 0.09), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.5) * Basis(Vector3.BACK, t * 8.0) * Basis.from_scale(Vector3.ONE * 0.55), Vector3(0, 0, 0.1)))
	HandShots.streak(node, VIOLET, 0.9, 0.22)
	var foot := []
	for i in 7:
		foot.append(Vector3(0.09 * sin(i * 1.4), -0.12, 0.05 - 0.2 * i))
	Heaven.veil(node, foot, 0.55, LIGHTS, HandShots.FLIGHT, {"opens": 0.08, "sway": 0.06, "power": 1.2})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, VIOLET, 0.3, 0.26)
	HandShots.burst(f, BLUE, 6, 0.4, 0.1, 0.2)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Heaven.veil(root, Heaven.round_(Vector3(0, -0.3, 0), 0.4), 0.9, LIGHTS, 0.4, {"opens": 0.08, "turn": 3.0})
	HandShots.burst(root, VIOLET, 7, 0.6, 0.13, 0.28, -0.6)
	_snow(root, Vector3.ZERO, 0.25, 6, 0.5)


# ----------------------------------------------------- recall and death

## Her curtains have closed on her and lifted: they open out up there and roll
## away north, the star going on ahead.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	for i in 3:
		var foot := []
		for k in 9:
			foot.append(Vector3((k - 4) * (0.2 + 0.09 * i), 0.75 + 0.25 * i, 0.16 * sin(k * 1.3 + i * 2.0) - 0.15 * i) * sc)
		Heaven.veil(on, foot, (2.3 - 0.2 * i) * sc, LIGHTS if i % 2 == 0 else COLD, 1.4 - 0.1 * i, {"drift": Vector3(0, 0.35, -2.4 - 0.6 * i), "opens": 0.12 + 0.12 * i, "shuts": 0.8, "power": 1.2})
	Heaven.play(on, Heaven.star("F0EAFF", 1.5, 8, 0.09), 1, 1.0, 12.0 * sc, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, t * 3.0) * Basis.from_scale(Vector3.ONE * 0.6 * sc * PropFx.pop(t, 1.0, 0.08, 0.6)), Vector3(0, 3.0 + 0.6 * t, -0.2 - 4.5 * t * t) * sc))
	_snow(on, Vector3(0, 2.0, 0) * sc, 0.8 * sc, 22, 1.4)
	return true


## The model fades to its one star and puts that out at 1.58 s. Snow comes down
## where she was, and a last breath of color goes along the ground.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	MomentKit.later(root, 1.05, func() -> void:
		_snow(on, Vector3(0, 1.1, 0) * sc, 0.7 * sc, 18, 1.6))
	MomentKit.later(root, 1.55, func() -> void:
		_round(on, 0.95 * sc, 0.6 * sc, 1.2, 2, 0.5, {"opens": 0.35, "shuts": 0.8, "power": 0.6}))
	return true
