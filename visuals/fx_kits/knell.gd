class_name KnellFx
extends FxKit
## Knell's effects: rings of sound off a bronze bell, and warm candlelight. The
## things her kit leaves on the ground (abilities/kits/knell_kit.gd) are drawn
## here too: light(), toll() and candle(), called each frame with the zone. A
## skin's own effects override light_look(), toll_look() and candle_look().

## Bell sound: bronze edge, gold, near white.
var gold := ["8A5210", "FFC65C", "FFF6DC"]
## Candlelight: softer and paler.
var warm := ["A8691C", "FFD995", "FFFBEF"]
var flame := ["C9761B", "FFC45E", "FFF8DA"]
## A light left on when its ally can't be called back again yet.
var faint := ["6B5A3C", "CBB88F", "F2EAD6"]
const WAX := Color("EFE4C8")
const BRONZE := Color("B9793E")

static var _wax_mat: StandardMaterial3D
static var _dish_mat: StandardMaterial3D


func _init() -> void:
	shader = preload("res://visuals/fx_kits/knell.gdshader")
	grounds = ["left_on", "toll_ring", "candle_glow", "carried", "called_back"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"toll_ring":
			# The stroke itself: a curtain of sound close round her.
			WaveFx.roll(root, gold, [[1.5 * sc, 1.7 * sc, 0.0], [1.1 * sc, 1.2 * sc, 0.1]], 0.6, {"swell": Vector2(0.25, 1.0), "waves": 10.0, "depth": 0.35, "veil": 0.5})
			_hoops(root, 2.4 * sc, 2, 0.9 * sc, 0.45)
		"candle_glow":
			RayFx.light(root, warm, [RayFx.column(Vector3.ZERO, 0.7 * sc, 2.2 * sc)], 0.45, {"tip": 0.9, "floor": 0.7 * sc, "boil": 0.3})
		"carried":
			_hoops(root, 1.5 * sc, 1, 0.7 * sc, 0.4)
		"called_back":
			WaveFx.roll(root, gold, [[1.8 * sc, 2.2 * sc, 0.0], [1.3 * sc, 1.6 * sc, 0.12]], 0.8, {"swell": Vector2(0.2, 1.0), "waves": 8.0, "depth": 0.4})
			RayFx.light(root, gold, [RayFx.column(Vector3.ZERO, 1.2 * sc, 5.0)], 0.6, {"floor": 1.1 * sc, "boil": 0.3})
		_:
			_hoops(root, 1.6 * sc, 1, 0.6 * sc, 0.5)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"carried":
			_ribbon(root, sc)
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.5, gold, [], 0.22)
		"called_back":
			# The living hear it too: light pours over them.
			RayFx.light(root, warm, [RayFx.column(Vector3.ZERO, 1.4 * sc, 7.0)], 0.8, {"floor": 1.3 * sc, "boil": 0.35})
			_climb(root, sc, warm, 0.9)
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.7, warm, [], 0.26)
		_:
			_climb(root, sc, warm, 0.6)
	return true


## Carry Them holds: the ribbon keeps turning round them.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "carried":
		return
	var turns := []
	for i in 2:
		turns.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.62, 1.5, 0.62) * sc), Vector3(0, 0.25, 0)), 0.3, 0.12 * sc])
	StrandFx.up(root, StrandFx.helix(1.25, 0.8), gold, turns, maxf(life - 0.3, 0.2), {"spin": 2.2, "strength": 0.6, "taper": 0.6})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "toll_ring":
		var rings := []
		for i in 2:
			rings.append([StrandFx.facing(Vector3(0, 0.1 * i, 0), 0.75 * sc) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 0.07 * i, 0.16 * sc])
		StrandFx.up(root, StrandFx.hoop(), gold, rings, 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wriggle": 0.06, "wriggle_size": 7.0})


## Light Left On: a mote of the lantern drifts at her shoulder.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var sc := AbilityFx._scale(champ)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(Color(warm[1]), 0.55), "amount": 3, "life": 2.6, "speed": 0.25,
		"dir": Vector3.UP, "spread": 25.0, "size": 0.07 * sc, "sphere": 0.25 * sc, "pos": Vector3(0.3, 1.9, 0) * sc})


# ------------------------------------------------------------ basic attack

## A note off the bell: three hoops of sound, one behind the other.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var hoops := []
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	for i in 3:
		hoops.append([Transform3D(across * Basis.from_scale(Vector3.ONE * (0.36 - 0.08 * i)), Vector3(0, 0, -0.24 * i)), 0.0, 0.17 - 0.03 * i])
	StrandFx.up(node, StrandFx.hoop(), gold, hoops, HandShots.FLIGHT, {"taper": 0.0, "wriggle": 0.03, "wriggle_size": 5.0})
	node.add_child(AbilityFx.sprite(Color(Color(gold[1]), 0.9), 0.6, "dot", Vector3.ZERO))
	HandShots.streak(node, gold, 1.2, 0.26)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, gold, 0.42, 0.3)
	HandShots.hoop(f, gold, 0.26, 0.24, 0.3, 0.1, 0.05)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(root, gold, 0.5, 0.28, -0.05)
	HandShots.burst(root, gold, 5, 0.35, 0.09)


# ------------------------------------------------------- what the kit reports

func moment_life(what: String) -> float:
	return 2.4 if what == "stroke5" else 1.6


func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"touch":
			_climb(root, 1.0, warm, 0.8)
			if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
				var on := AbilityFx.attach_root(u, 1.0)
				if on != null:
					_climb(on, AbilityFx._scale(u), warm, 0.8)
		"echo":
			WaveFx.roll(root, gold, [[1.2, 1.1, 0.0]], 0.5, {"swell": Vector2(0.25, 1.0), "waves": 10.0, "depth": 0.35, "veil": 0.4})
		"snuffed", "burnt_out":
			PuffFx.burst(root, Color("6E675C"), Color("CFC6B4"), PuffFx.ring(4, 0.1, 0.4, 0.15, 1.4), 1.0, 0.45)
		"broken":
			WaveFx.roll(root, faint, [[2.4, 0.9, 0.0]], 0.45, {"swell": Vector2(1.0, 0.5), "waves": 9.0, "harsh": 1.0})
		"stroke5":
			_risen(root, target)
			_stroke(root, 5)
		_:
			_stroke(root, int(ev.get("n", 1)))


## One stroke of Call Back's bell: each is wider and taller than the last.
func _stroke(root: Node3D, n: int) -> void:
	var r := 1.6 + 0.4 * n
	WaveFx.roll(root, gold, [[r, 0.5 + 0.28 * n, 0.0], [r * 0.7, 0.3 + 0.2 * n, 0.08]], 0.55 + 0.05 * n, {"swell": Vector2(0.15, 1.0), "waves": 8.0, "depth": 0.35, "veil": 0.35 + 0.08 * n})
	RayFx.light(root, warm, [RayFx.column(Vector3.ZERO, 0.6 + 0.22 * n, 4.0 + 1.5 * n)], 0.5, {"floor": 0.5 + 0.2 * n, "boil": 0.35, "power": 0.5 + 0.1 * n})


## The ally draws themself back in from the feet up.
func _risen(root: Node3D, target) -> void:
	var sc: float = AbilityFx._scale(target) if target != null else 1.0
	RayFx.light(root, warm, [RayFx.column(Vector3.ZERO, 2.2, 13.0), RayFx.column(Vector3.ZERO, 1.0, 13.0, 0.08)], 1.1, {"floor": 2.2, "boil": 0.35})
	var body := []
	# Ankles, knees, hips, waist, chest, shoulders, neck, helmet.
	var girth := [0.34, 0.32, 0.42, 0.34, 0.46, 0.52, 0.2, 0.27, 0.12]
	for i in girth.size():
		var r: float = girth[i] * sc
		body.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, (0.12 + 0.225 * i) * sc, 0)), 0.09 * i, 0.09 * sc])
	StrandFx.up(root, StrandFx.hoop(), warm, body, 1.1, {"draw_time": 0.16, "taper": 0.0})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(warm[1]), "amount": 26, "life": 1.3, "once": true, "ring": [0.2, 0.8],
		"speed": 2.4, "dir": Vector3.UP, "spread": 10.0, "size": 0.1, "pos": Vector3(0, 0.1, 0)})


# ------------------------------------------------------ things on the ground

## The kit of the skin Knell wears, for something her side has on the ground.
static func _of_zone(z, key: String) -> FxKit:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe(key, "", z))
	return FxKit.script_for(z.get_meta("rec"))


static func light(z: KnellKit.Light, _delta: float) -> void:
	var kit := _of_zone(z, "passive:knell")
	kit.light_look(z, z.get_meta("rec"))
	SkinKit.painting = null


static func toll(z: KnellKit.Ring, _delta: float) -> void:
	var kit := _of_zone(z, "knell:Q")
	kit.toll_look(z, z.get_meta("rec"))
	SkinKit.painting = null


static func candle(z: KnellKit.Candle, _delta: float) -> void:
	var kit := _of_zone(z, "knell:W")
	kit.candle_look(z, z.get_meta("rec"))
	SkinKit.painting = null


## Carry Them: the ribbon round everyone she shields. It shrinks toward the
## ground as the shield fades in the dark.
static func carried(k: KnellKit, delta: float) -> void:
	var on: Dictionary = k.c.get_meta("carried", {})
	for u in on.keys():
		if not is_instance_valid(u) or not is_instance_valid(on[u]):
			on.erase(u)
		elif not k.held.has(u):
			on[u].queue_free()
			on.erase(u)
	for u in k.held:
		if not on.has(u) and AbilityFx._ok(u):
			var root := AbilityFx.attach_root(u, 7.0)
			if root == null:
				continue
			var rec := FxCatalog.recipe("knell:E", "", k.c)
			FxKit.script_for(rec).aura(root, rec, 6.5, AbilityFx._scale(u))
			SkinKit.painting = null
			on[u] = root
		if on.has(u):
			var h = k.held[u]
			var to := Vector3.ONE if h.lit else Vector3.ONE * lerpf(0.35, 0.9, clampf(h.own / h.full, 0.0, 1.0))
			on[u].scale = on[u].scale.lerp(to, minf(1.0, delta * 10.0))
	k.c.set_meta("carried", on)


## Light Left On: a small flame over a column of light. While Knell rings, a
## large ring fills round it that both teams see.
func light_look(z: KnellKit.Light, rec: Dictionary) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		look.pale = z.rested
		var colors: Array = faint if z.rested else warm
		look.beam = RayFx.light(z, colors, [RayFx.column(Vector3.ZERO, 0.85, 6.5, 0.1)], 3600.0, {"floor": 0.95, "boil": 0.4, "flow": 1.6, "tip": 0.85})
		look.fire = _left_on(z, rec)
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, 1.0, Color(colors[1]), "left_on")
		look.floor.set_shader_parameter("edge_width", 0.0)
		z.set_meta("look", look)
	if look.pale != z.rested:
		# It can be rung over now (or no longer): build it again.
		look.beam.queue_free()
		look.fire.queue_free()
		look.floor = null
		for c in z.get_children():
			if c is MeshInstance3D:
				c.queue_free()
		z.set_meta("look", {})
		return
	# It burns low in its last seconds, and once it has been touched.
	var power := clampf(z.left / 2.5, 0.25, 1.0) * (0.6 if z.touched else 1.0) * (0.55 if z.rested else 1.0)
	look.beam.power = maxf(power, 1.0 if z.rung > 0.0 else 0.0) * 0.8
	look.fire.power = power
	look.floor.set_shader_parameter("fade", power)
	var ring: ShaderMaterial = look.get("ring")
	if z.rung > 0.0 and ring == null:
		var a: AbilityData = z.caster.abilities.get("R") if is_instance_valid(z.caster) else null
		var r: float = a.radius if a != null else 3.0
		ring = AbilityFx.ground_decal(z, Vector3(0, 0.01, 0), FxCatalog.recipe("knell:R", "", z), r, Color(gold[1]), "called_back")
		AbilityFx.mark_zone(ring, z.team, a)
		ring.set_shader_parameter("edge_color", Color(gold[1]))
		look.ring = ring
	if ring != null:
		ring.set_shader_parameter("progress", z.rung)
		ring.set_shader_parameter("fade", 1.0 if z.rung > 0.0 else 0.0)


## Toll: a curtain of sound standing on the front as it spreads, inside a rim
## that shows how far it will reach.
func toll_look(z: KnellKit.Ring, rec: Dictionary) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var strong: float = 1.0 if z.info.get("share", 1.0) >= 1.0 else 0.65
		var front := Node3D.new()
		z.add_child(front)
		look.front = front
		look.wave = WaveFx.roll(front, gold, [[1.0, 0.85 * strong, 0.0]], z.total + 0.1, {"swell": Vector2(1.0, 1.0), "waves": 26.0, "depth": 0.3, "veil": 0.55, "strength": strong})
		StrandFx.up(front, StrandFx.hoop(), gold, [[Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), 0.0, 0.3 * strong], [Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9)), Vector3(0, 0.08, 0)), 0.0, 0.14 * strong]], z.total + 0.1, {"taper": 0.0})
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(gold[1]), "toll_ring")
		AbilityFx.mark_zone(look.floor, z.team, z.toll if z.toll != null else (z.caster.abilities.get("Q") if is_instance_valid(z.caster) else null))
		look.floor.set_shader_parameter("edge_width", 0.02)
		z.set_meta("look", look)
	var r: float = maxf(z.front(), 0.05)
	look.front.scale = Vector3(r, 1.0, r)
	look.floor.set_shader_parameter("progress", r / z.radius)
	look.floor.set_shader_parameter("fade", clampf(z.left / 0.25, 0.0, 1.0) * 0.85)


## Candle: wax in a bronze dish, a flame that shrinks with every hit, and the
## warm circle it keeps.
func candle_look(z: KnellKit.Candle, rec: Dictionary) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		look.fire = _candle_fire(z, rec)
		look.halo = AbilityFx.sprite(Color(Color(flame[1]), 0.4), 1.5, "dot", Vector3(0, 1.2, 0))
		z.add_child(look.halo)
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.reach(), Color(warm[1]), "candle_glow")
		AbilityFx.mark_zone(look.floor, z.team, null)
		look.floor.set_shader_parameter("edge_color", Color(warm[1]))
		z.set_meta("look", look)
	var kept := clampf(z.hp / maxf(z.max_hp, 1.0), 0.0, 1.0)
	var near_end := clampf(z.life / 0.6, 0.0, 1.0)
	look.fire.scale = Vector3.ONE * lerpf(0.45, 1.0, kept)
	look.fire.position.y = 0.98 * (1.0 - look.fire.scale.y)
	look.fire.power = near_end
	look.halo.material_override.albedo_color.a = 0.4 * kept * near_end
	look.floor.set_shader_parameter("fade", near_end * lerpf(0.6, 1.0, kept))


## What burns over a fallen ally until the light goes: a node with `power`.
func _left_on(z: KnellKit.Light, _rec: Dictionary) -> Node3D:
	return FlameFx.light(z, flame, [[Vector3(0, 0.75, 0), 0.34, 0.62, 0.0]], 3600.0, Vector2.ZERO, false)


## What burns on Candle, which shrinks as it is hit: a node with `power`.
func _candle_fire(z: KnellKit.Candle, _rec: Dictionary) -> Node3D:
	return FlameFx.light(z, flame, [[Vector3(0, 0.98, 0), 0.4, 0.75, 0.0]], 3600.0, Vector2.ZERO, false)


static func candle_model() -> Node3D:
	if _wax_mat == null:
		_wax_mat = ArtDirection.paint_mat(WAX, "linen")
		_dish_mat = ArtDirection.paint_mat(BRONZE, "brushed")
		for m in [_wax_mat, _dish_mat]:
			ArtDirection.add_ink(m)
	var out := Node3D.new()
	out.name = "CandleModel"
	for row in [[0.34, 0.4, 0.09, 0.045, true], [0.12, 0.17, 0.08, 0.13, true], [0.155, 0.175, 0.72, 0.52, false], [0.17, 0.155, 0.1, 0.86, false]]:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = row[0]
		cyl.bottom_radius = row[1]
		cyl.height = row[2]
		cyl.radial_segments = 20
		cyl.rings = 1
		m.mesh = cyl
		m.material_override = _dish_mat if row[4] else _wax_mat
		m.position.y = row[3]
		out.add_child(m)
	# Wax that ran down one side.
	for i in 3:
		var drip := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.04
		cap.height = 0.34 - 0.08 * i
		cap.radial_segments = 8
		cap.rings = 3
		drip.mesh = cap
		drip.material_override = _wax_mat
		var a := 0.7 + 1.5 * i
		drip.position = Vector3(sin(a) * 0.165, 0.78 - cap.height * 0.4, cos(a) * 0.165)
		out.add_child(drip)
	return out


# ---------------------------------------------------------------- pieces

## Flat hoops spreading from `y` up.
func _hoops(root: Node3D, r: float, count: int, y: float, life: float) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * (1.0 - 0.25 * i)), Vector3(0, y, 0)), 0.09 * i, 0.16])
	StrandFx.up(root, StrandFx.hoop(), gold, hoops, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


## The gold ribbon that wraps whoever she carries.
func _ribbon(root: Node3D, sc: float) -> void:
	var turns := []
	for i in 2:
		turns.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.75, 1.7, 0.75) * sc), Vector3(0, 0.12, 0)), 0.05 * i, 0.3 * sc])
	StrandFx.up(root, StrandFx.helix(1.6, 0.6), gold, turns, 0.9, {"spin": 5.0, "draw_time": 0.3})
	_hoops(root, 0.9 * sc, 1, 0.15, 0.5)


## Soft hoops of light going up someone.
func _climb(root: Node3D, sc: float, colors: Array, life: float) -> void:
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6) * sc), Vector3(0, 0.1, 0)), 0.1 * i, 0.13 * sc])
	StrandFx.up(root, StrandFx.hoop(), colors, hoops, life, {"climb": 2.4 * sc, "swell": Vector2(1.1, 0.7), "taper": 0.0})
