extends FxKit
## Oort's effects: comet ice hauled in from the cold edge, with the snow and
## frozen vapor it sheds. Her belt's own effects are in abilities/orbit_belt.gd.

const DEEP := Color("2B7F96")
const PALE := Color("E2F8FF")
## Snow and vapor: shaded side, lit side.
const SHADE := Color("B4DCE8")
const SNOW := Color("F6FDFF")
## Cold light: outer glow, body, heart.
const COLD := ["2F9DB4", "B8F1FF", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/oort.gdshader")
	grounds = ["belt", "comet", "comet_tow", "rink", "heliopause", "belt_chip", "belt_loan", "belt_bloom"]
	shapes = ["snowball"]


static func ice(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), DEEP, PALE, pieces, life, 0.3)


static func snow(root: Node3D, puffs: Array, life: float, thick := 0.6, look := {}) -> void:
	PuffFx.burst(root, SHADE, SNOW, puffs, life, thick, {"glow": 0.12}.merged(look, true))


## Chips of ice thrown off a break.
static func chips(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var o := {"size": 0.42, "out": 2.6, "up": 3.0, "life": 0.8, "heat": 0.7, "metal": 0.0, "rough": 0.25}
	o.merge(opts, true)
	TossFx.fling(root, TossFx.shard(), DEEP.lerp(PALE, 0.7), PALE, count, at, o)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"comet":
			ice(root, RiseFx.ring(6, 0.7 * sc, Vector3(0.28, 0.6, 0.28) * sc, 0.55), 0.5)
			snow(root, PuffFx.ring(6, 0.5 * sc, 0.5 * sc, 2.0, 0.6), 0.6)
		"comet_tow":
			ice(root, RiseFx.ring(7, 0.85 * sc, Vector3(0.28, 0.85, 0.28) * sc, 0.2), 0.7)
			snow(root, PuffFx.ring(7, 0.8 * sc, 0.5 * sc, 0.6, 1.2), 0.8)
		"rink":
			ice(root, RiseFx.ring(6, 0.75 * sc, Vector3(0.24, 0.5, 0.24) * sc, 0.6), 0.45)
			snow(root, PuffFx.ring(9, 0.4 * sc, 0.6 * sc, 3.0, 0.8), 0.7)
		"heliopause":
			# The whole cold edge comes up with her: tall ice, then a wave of snow.
			ice(root, RiseFx.ring(9, 0.95 * sc, Vector3(0.42, 1.5, 0.42) * sc, 0.42), 0.85)
			ice(root, RiseFx.ring(8, 1.35 * sc, Vector3(0.3, 0.75, 0.3) * sc, 0.65, 0.08), 0.75)
			snow(root, PuffFx.ring(14, 0.7 * sc, 0.8 * sc, 6.0, 0.8, 0.05), 0.9)
			chips(root, 14, Vector3(0, 0.5, 0), {"out": 4.0, "up": 5.0, "ring": 0.6})
		_:
			ice(root, RiseFx.ring(5, 0.65 * sc, Vector3(0.2, 0.42, 0.2) * sc, 0.4), 0.5)


## Glide's shove: snow sprays back off her skates.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var way := AbilityFx.aim_dir(ev, u)
	if rec.ground == "comet":
		# Flung sidearm: a fan of ice follows the throw.
		var side := way.cross(Vector3.UP)
		var fan := []
		for i in 5:
			var to := (way + side * (i - 2) * 0.32).normalized()
			fan.append([Transform3D(Basis(Vector3.UP.cross(to).normalized(), 0.9) * Basis.from_scale(Vector3(0.22, 0.75 - 0.12 * absf(i - 2.0), 0.22)), to * 0.75), 0.02 * i])
		ice(root, fan, 0.45)
		chips(root, 8, Vector3(0, 0.9, 0) + way * 0.6, {"aim": way, "out": 6.0, "up": 1.5, "size": 0.36})
	elif rec.ground == "rink":
		var spray := []
		for i in 9:
			var odd := RiseFx.odd(i * 3 + 2)
			spray.append([Vector3(0, 0.2, 0), (-way + way.cross(Vector3.UP) * (odd - 0.5) * 1.6) * (3.0 + 4.0 * RiseFx.odd(i)) + Vector3(0, 1.6 * odd, 0), 0.45 + 0.3 * odd, 0.02 * i])
		snow(root, spray, 0.7, 0.7)
		chips(root, 10, Vector3(0, 0.15, 0), {"aim": -way, "out": 4.0, "up": 3.5, "size": 0.36})


## Lend Belt: a frozen tow line runs out to the ally, and the ice comes up
## around them as the shards arrive.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "belt_loan":
		return true
	var sc := AbilityFx._scale(target)
	StrandFx.cord(u, target, 0.8, COLD, ["1F5A6B", "9FDCEB", "FFFFFF"], 0.34)
	ice(root, RiseFx.ring(8, 1.0 * sc, Vector3(0.3, 0.9, 0.3) * sc, 0.15, 0.1), 0.95)
	snow(root, PuffFx.ring(9, 1.0 * sc, 0.55 * sc, 0.9, 1.4, 0.1), 0.9)
	return true


## Loose ice: no shard left to throw, so she scoops up what lies around her.
func moment(what: String, _ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	if what == "loose":
		snow(root, PuffFx.ring(8, 0.7, 0.5, 1.2, 1.4), 0.6)
		chips(root, 9, Vector3(0, 0.2, 0), {"ring": 0.6, "size": 0.2, "out": 0.8, "up": 4.0})


## Fling Shard: a comet in small. A jagged lump of ice tumbling at the head of
## its own frozen tail.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3(0, 0, 1)
	spin.rate = 11.0
	node.add_child(spin)
	var fore := Basis(Vector3.RIGHT, PI / 2.0)
	var aft := Basis(Vector3.RIGHT, -PI / 2.0)
	var lump := [[Transform3D(fore * Basis.from_scale(Vector3(w * 0.85, w * 1.15, w * 0.7)), Vector3(0, 0, -w * 0.25)), 0.0],
		[Transform3D(aft * Basis.from_scale(Vector3(w * 0.75, w * 0.8, w * 0.62)), Vector3(0, 0, w * 0.05)), 0.0]]
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var out := Vector3(cos(a), sin(a), 0)
		var way := Basis(Quaternion(Vector3.UP, (out + Vector3(0, 0, 0.35 if i % 2 == 0 else -0.5)).normalized()))
		lump.append([Transform3D(way * Basis.from_scale(Vector3(w * 0.34, w * 0.62, w * 0.34)), Vector3.ZERO), 0.0])
	ice(spin, lump, 60.0)
	# The tail: threads of cold light over the snow it sheds.
	var threads := []
	for i in 4:
		var a := TAU * i / 4.0
		threads.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, w * (3.4 if i % 2 == 0 else 2.4), 1)),
			Vector3(cos(a), sin(a), 0) * w * 0.26), 0.0, w * 0.42])
	StrandFx.up(node, StrandFx.line(), COLD, threads, 60.0, {"wriggle": 0.08, "wisp": 0.35})
	node.add_child(SnowTail.new())


## Basic attack: a shard of ice flung out of the gauntlet, shedding cold.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := HandShots.spinner(node, 13.0)
	ice(spin, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.27, 0.62, 0.22)), Vector3(0, 0, -0.1)), 0.0],
		[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.25, 0.3, 0.2)), Vector3(0, 0, -0.06)), 0.0],
		[Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis.from_scale(Vector3(0.12, 0.34, 0.12)), Vector3(0, 0.02, -0.08)), 0.0],
		[Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.RIGHT, 0.95) * Basis.from_scale(Vector3(0.11, 0.3, 0.11)), Vector3(0, -0.02, -0.08)), 0.0]], HandShots.FLIGHT)
	HandShots.threads(node, COLD, 3, 0.07, 1.1, 0.15)
	AbilityFx.particles(node, {"tex": "flake", "col": Color(SNOW, 0.9), "sphere": 0.08, "amount": 10, "life": 0.4, "speed": 0.3, "spread": 180.0, "size": 0.12, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	snow(f, HandShots.puffs(6, 0.3, 0.9, 1.6), 0.4)
	chips(f, 4, Vector3.ZERO, {"size": 0.16, "aim": f.global_basis.z, "out": 2.2, "up": 1.2, "life": 0.45})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var spikes := []
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var way := Vector3(cos(a), 0.75 * sin(a) + 0.2, 0.45).normalized()
		spikes.append([Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(0.12, 0.36 + 0.14 * RiseFx.odd(i), 0.12)), way * 0.05), 0.0])
	ice(root, spikes, 0.4)
	chips(root, 7, Vector3.ZERO, {"size": 0.2, "life": 0.6})
	snow(root, HandShots.puffs(6, 0.35, 1.3, 0.8), 0.45)



## Snow left hanging along the shard's path, wherever the viewer can see: an
## enemy's throw out of the fog stays hidden.
class SnowTail extends SkinKit.Trail:
	const STEP := 0.55
	var _last := Vector3.INF
	var _n := 0
	var _team := -1

	func _ready() -> void:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			_team = n.team

	func _advance(_delta: float) -> void:
		var here := global_position
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		_last = here
		_n += 1
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, here)):
			return
		var root := AbilityFx.spawn_root(here - way * 0.5, 1.0)
		if root == null:
			return
		var puffs := []
		for i in 3:
			var odd := RiseFx.odd(_n * 3 + i)
			puffs.append([-way * i / 3.0, way.normalized() * 1.6 + Vector3(odd - 0.5, RiseFx.odd(_n + i) * 0.6, 0.5 - odd), 0.34 + 0.22 * odd, 0.0])
		PuffFx.burst(root, SHADE, SNOW, puffs, 0.7, 0.6, {"rise": -0.35, "glow": 0.12})
		if _n % 2 == 0:
			TossFx.fling(root, TossFx.shard(), PALE, PALE, 2, Vector3.ZERO,
				{"out": 0.8, "up": 0.6, "size": 0.3, "deck": 0.05 - here.y, "life": 0.6, "metal": 0.0})


## Glide: the deck freezes behind her. Ice crusts up along both sides and cold
## vapor lies on it until it thaws.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = zone.a.distance_to(zone.b)
	var wide: float = zone.width
	var life: float = zone.time_left()
	sheet(root, wide, far + wide * 0.5, life)
	# Low crystals lean out along the edges, so the fight on the ice stays clear.
	var crust := []
	var count := clampi(int(far / 0.32), 4, 18)
	for i in count * 2:
		var odd := RiseFx.odd(i * 7 + 3)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := far * ((i / 2 + 0.5) / count - 0.5) + 0.2 * (odd - 0.5)
		var tall := 0.24 + 0.34 * RiseFx.odd(i * 3 + 1)
		crust.append([Transform3D(Basis(Vector3.BACK, -side * (0.35 + 0.4 * odd)) * Basis(Vector3.UP, odd * TAU) * Basis.from_scale(Vector3(0.2, tall, 0.2)),
			Vector3(side * wide * (0.38 + 0.08 * odd), 0, z)), (z + far * 0.5) / 16.0])
	ice(root, crust, life)
	var mist := []
	for i in clampi(int(life * far * 2.2), 6, 48):
		var odd := RiseFx.odd(i * 5 + 1)
		mist.append([Vector3((odd - 0.5) * wide * 0.7, 0.12, far * (RiseFx.odd(i * 11 + 2) - 0.5)), Vector3((odd - 0.5) * 0.8, 0.1, 0), 0.6 + 0.3 * odd,
			0.1 + maxf(life - 1.1, 0.1) * RiseFx.odd(i * 13)])
	snow(root, mist, 1.0, 0.32, {"rise": 0.12})
	return true


## A strip of ice `wide` by `long` lying along Z, frozen from -Z to +Z.
static func sheet(root: Node3D, wide: float, long: float, life: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(wide, long)
	var strip := Sheet.new()
	strip.mesh = plane
	strip.position.y = 0.035
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.mat = ShaderMaterial.new()
	strip.mat.shader = preload("res://visuals/shaders/fx_ice_sheet.gdshader")
	strip.mat.set_shader_parameter("size", plane.size)
	strip.mat.set_shader_parameter("life", life)
	strip.material_override = strip.mat
	root.add_child(strip)


class Sheet extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## Follows her while she skates. Snow kicked up where the viewer can't see her
## never shows, not even once she comes out of the fog.
class Skate extends AbilityFx.Follow:
	func _process(delta: float) -> void:
		super(delta)
		var seen: bool = not _done and AbilityFx.viewer_sees(target)
		if _done or seen == visible:
			return
		visible = seen
		if seen:
			for c in get_children():
				if c is CPUParticles3D:
					c.restart()


## She skates on her own trail, so only snow kicks up around her.
func dash(u, _rec: Dictionary) -> bool:
	var f := Skate.new()
	f.target = u
	f.offset = Vector3(0, 0.1, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.linger = 0.8
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	f.visible = AbilityFx.viewer_sees(u)
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(SNOW, 0.6), "add": false, "amount": 26, "life": 0.55, "speed": 1.6,
		"dir": Vector3.UP, "spread": 60.0, "size": 0.4, "grow": 1.6, "gravity": Vector3(0, -1.5, 0), "world": true, "sphere": 0.3})
	AbilityFx.particles(f, {"tex": "flake", "col": Color(PALE, 0.9), "amount": 18, "life": 0.7, "speed": 2.2,
		"dir": Vector3.UP, "spread": 50.0, "size": 0.13, "gravity": Vector3(0, -4, 0), "world": true, "sphere": 0.3})
	return true
