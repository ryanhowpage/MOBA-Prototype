extends FxKit
## Vesper's effects: coil-gun plasma, tungsten slugs and the brass they leave.

## Halo, body and heart of her plasma.
const PLASMA := ["A00F5E", "FF4FB0", "FFE8F6"]
## Orbital Lance runs hotter and further into violet, so it never reads as a Q.
const LANCE := ["7C0E92", "F64EE6", "FFEAFF"]
## The mine's blast burns hotter than the coils.
const BLAST := ["B3124F", "FF5C9E", "FFEBB8"]
const TUNGSTEN := Color("5C5F75")
const BRASS := Color("C99A4A")
const DECK := Color("59637A")
const SMOKE := [Color("2C2734"), Color("7A6B80")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/vesper.gdshader")
	grounds = ["third_round", "breech", "tripfield", "hot_coils", "lance_bore"]
	shapes = ["sabot", "orbital_lance"]


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(PLASMA[1]), RiseFx.ring(count, r, size, 0.6, delay), life, 0.9, 0.8)


func _brass(root: Node3D, count: int, size: float, up: float, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.casing(), BRASS, Color(PLASMA[1]), count, Vector3(0.1, 1.15, -0.5),
		{"size": size, "out": 1.8, "up": up, "life": 0.95, "heat": 0.5, "metal": 0.15, "delay": delay, "aim": Vector3(0.35, 0, -0.95)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"breech":
			# The recoil stamps the deck and the breech throws its casing.
			_slabs(root, 6, 0.6 * sc, Vector3(0.42, 0.5, 0.5) * sc, 0.5)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.4 * sc, 0.7 * sc, 2.4, 0.4), 0.7, 0.5)
			_brass(root, 1, 0.55, 5.0, 0.08)
		"tripfield":
			FlameFx.light(root, PLASMA, FlameFx.ring(4, 0.5 * sc, 0.55, 0.8 * sc), 0.4)
		"hot_coils":
			# The coils dump their heat: a jet at each boot, then the hoops (aura).
			FlameFx.light(root, PLASMA, FlameFx.ring(8, 0.7 * sc, 0.75, 1.5 * sc), 0.6)
			_brass(root, 5, 0.4, 4.5)
		"lance_bore":
			# Power comes down from orbit behind her; the shot leaves with it.
			RayFx.light(root, LANCE, [RayFx.column(Vector3(0, 0, -0.55) * sc, 0.8 * sc, 11.0, 0.0, Vector3(0, 0, -2.0))], 0.55, {"flow": 9.0, "floor": 0.9 * sc})
			_slabs(root, 9, 0.95 * sc, Vector3(0.6, 0.85, 0.6) * sc, 0.75, 0.03)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(11, 0.7 * sc, 1.0 * sc, 4.2, 0.6), 0.9, 0.55)
			_brass(root, 2, 0.8, 6.0, 0.1)
		_:
			# The third round: a charge climbs the coils.
			FlameFx.light(root, PLASMA, FlameFx.ring(4, 0.55 * sc, 0.6, 1.1 * sc), 0.45)
			_hoops(root, sc, 3, 0.45, 0.07)
			_brass(root, 3, 0.4, 4.0)


## Coil hoops that light around her and climb, one after another.
func _hoops(root: Node3D, sc: float, count: int, life: float, gap: float, from := 0.0) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75) * sc), Vector3(0, 0.25 * sc, 0)), from + gap * i, 0.16 * sc])
	StrandFx.up(root, StrandFx.hoop(), PLASMA, hoops, life, {"climb": 1.7 * sc / life, "swell": Vector2(1.15, 0.75), "taper": 0.0, "beads": 4.0, "bead_speed": 3.0})


## The mine's trip lights stand around the rim and burn brighter to the end.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var rays := []
	for i in 9:
		var a := TAU * i / 9.0
		rays.append([Vector3(sin(a), 0, cos(a)) * r * 0.76, Vector3(0, 0.95 - 0.35 * maxf(cos(a), 0.0), 0), 0.2, area.delay * 0.35 * i / 9.0])
	var fence := RayFx.light(tel, PLASMA, rays, 60.0, {"flow": 3.0, "tip": 0.7, "boil": 0.5})
	fence.power = 0.35
	fence.create_tween().tween_property(fence, "power", 1.5, maxf(area.delay, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	# A ring of light closes on the mine as the fuse runs out.
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.74), Vector3(0, 0.2 + 0.18 * i, 0)), area.delay * (0.1 + 0.28 * i), 0.13])
	StrandFx.up(tel, StrandFx.hoop(), PLASMA, rings, area.delay * 0.42, {"swell": Vector2(1.0, 0.12), "taper": 0.0})


## The mine goes up: plasma-hot fire, torn deck, splinters and smoke.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	FlameFx.light(root, BLAST, FlameFx.ring(4, r * 0.2, r * 0.8, r * 1.35) + FlameFx.ring(11, r * 0.68, r * 0.55, r * 0.7, 0.05), 0.75)
	_slabs(root, 10, r * 0.55, Vector3(0.55, 0.75, 0.6), 0.85)
	TossFx.fling(root, TossFx.shard(), TUNGSTEN, Color(BLAST[1]), 18, Vector3(0, 0.3, 0), {"size": 0.36, "out": 4.2, "up": 5.5, "life": 0.95, "heat": 0.9, "metal": 0.5})
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(10, r * 0.35, r * 0.6, 2.6, 1.6, 0.08), 1.0, 0.5)


## Hair Trigger: the glow over her stays as long as she lies there, each attack
## burns along its whole line, and getting up lets the heat out.
func moment(what: String, ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u) if u != null and is_instance_valid(u) else 1.0
	match what:
		"down":
			_let_go(u)
			if u != null and is_instance_valid(u):
				u.set_meta("vesper_glow", root)
			aura(root, rec, float(ev.get("dur", 5.0)), sc)
		"up", "gone":
			_let_go(u)
			if what == "up":
				cast(root, {"ground": "breech"}, sc)
		"vent":
			cast(root, {"ground": "hot_coils"}, sc)
		"through":
			through(root, Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 0.0))) - Vector3(root.global_position.x, 0.0, root.global_position.z))


func moment_life(what: String) -> float:
	return 8.0 if what == "down" else 2.0


func _let_go(u) -> void:
	if u == null or not is_instance_valid(u) or not u.has_meta("vesper_glow"):
		return
	var was = u.get_meta("vesper_glow")
	u.remove_meta("vesper_glow")
	if is_instance_valid(was):
		was.queue_free()


## The line one of her attacks burns from the deck through everyone on it, `way`
## long. A skin draws it in its own light.
func through(root: Node3D, way: Vector3) -> void:
	_burn_line(root, way, PLASMA)


func _burn_line(root: Node3D, way: Vector3, glow: Array) -> void:
	RayFx.light(root, glow, [[Vector3(0, 0.85, 0) + way.normalized() * 0.8, way - way.normalized() * 0.8, 0.3, 0.0]], 0.35, {"flow": 12.0, "foot": 0.3, "tip": 0.3, "taper": 0.5})


## Hair Trigger: the coils cycle over her and the boots vent for as long as
## it lasts.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_hoops(root, sc, maxi(int(life / 0.4), 1), 0.75, 0.4, 0.15)
	FlameFx.light(root, PLASMA, FlameFx.ring(7, 0.62 * sc, 0.5, 0.55 * sc, 0.3), life * 1.5)


## A tungsten dart in burning sabots, or Orbital Lance's spear of light.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var big: bool = rec.shape == "orbital_lance"
	var glow: Array = LANCE if big else PLASMA
	var girth := w * (0.42 if big else 0.4)
	var long := 3.2 if big else 1.5
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	var parts := [[Transform3D(fly * Basis.from_scale(Vector3(girth, long, girth)), Vector3(0, 0, -long * 0.5)), 0.0]]
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var side := Vector3(cos(a), sin(a), 0)
		var way := Basis(side.cross(Vector3.BACK), 0.22) * fly
		parts.append([Transform3D(way * Basis.from_scale(Vector3(girth * 0.55, long * 0.5, girth * 0.55)), side * girth * 0.75 - Vector3.BACK * long * 0.75), 0.0])
	RiseFx.up(node, RiseFx.crystal(), TUNGSTEN, Color(glow[1]), parts, 60.0, 0.45)
	var back := Vector3.FORWARD
	var tail: Node3D
	if big:
		tail = RayFx.light(node, glow, [[Vector3(0, 0, 1.4), back * 9.0, w * 1.5, 0.0]], 60.0, {"flow": 10.0, "foot": 0.06, "tip": 0.6, "taper": 0.5})
	else:
		tail = RayFx.light(node, glow, [[Vector3(0, 0, 0.7), back * 4.2, w * 1.1, 0.0]], 60.0, {"flow": 9.0, "foot": 0.08, "tip": 0.7, "taper": 0.6})
	FlameFx.light(node, glow, [[Vector3.ZERO, w * 1.3, w * 2.6, 0.0, back]], 60.0)
	var wake := Wake.new()
	wake.wide = 1.15 if big else 0.6
	wake.step = 2.2 if big else 1.7
	wake.torn = big
	wake.glow = glow
	wake.tail = tail
	wake.long = 9.0 if big else 4.2
	node.add_child(wake)


## A slug going in: a jet of plasma out of the far side and splinters.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "tripfield":
		return
	var big: bool = rec.ground == "lance_bore"
	var glow: Array = LANCE if big else PLASMA
	var k := 1.5 if big else 1.0
	FlameFx.light(root, glow, [[Vector3(0, -0.7, 0) * sc, 1.0 * k * sc, 1.7 * k * sc, 0.0], [Vector3(-0.3, -0.8, -0.1) * sc, 0.7 * k * sc, 1.1 * k * sc, 0.04],
		[Vector3(0.32, -0.8, -0.1) * sc, 0.7 * k * sc, 1.2 * k * sc, 0.07]], 0.45)
	TossFx.fling(root, TossFx.shard(), TUNGSTEN, Color(glow[1]), 9 if big else 6, Vector3.ZERO,
		{"size": 0.3 * k, "out": 3.4 * k, "up": 3.5, "life": 0.7, "heat": 1.0, "metal": 0.5, "deck": -0.95 * sc})


## The hoops a slug leaves standing in the air behind it, where the viewer can
## see: an enemy's shot through the fog stays hidden. Orbital Lance also tears
## the deck open under it.
class Wake extends SkinKit.Trail:
	var wide := 0.6
	var step := 1.7
	var torn := false
	var glow: Array = PLASMA
	## The light behind the slug, `long` once it has flown that far: it never
	## reaches back past the muzzle.
	var tail: Node3D
	var long := 4.0
	var _flown := 0.0
	var _was := Vector3.INF
	var _last := Vector3.INF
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
			_was = here
		_flown += _was.distance_to(here)
		_was = here
		if tail != null:
			tail.scale.z = clampf(_flown / long, 0.05, 1.0)
		var way := here - _last
		way.y = 0.0
		var far := way.length()
		if far < step:
			return
		way /= far
		# A fast shot can cover more than one step in a frame.
		var n := mini(int(far / step), 6)
		for i in n:
			_mark(_last + way * step * (i + 1), way)
		_last = here if n == 6 else _last + way * step * n

	func _mark(at: Vector3, way: Vector3) -> void:
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, at)):
			return
		var root := AbilityFx.spawn_root(at, 0.8)
		if root == null:
			return
		var turn := Basis(Quaternion(Vector3.UP, way))
		StrandFx.up(root, StrandFx.hoop(), glow, [[Transform3D(turn * Basis.from_scale(Vector3(wide, 1, wide)), Vector3.ZERO), 0.0, 0.2 * wide + 0.04]], 0.5,
			{"swell": Vector2(0.35, 1.0), "taper": 0.0})
		if torn:
			var side := way.cross(Vector3.UP)
			var foot := Vector3(0, -at.y, 0)
			var rows := []
			for s in [-1.0, 1.0]:
				# The one on the camera's side stands up, or only its edge shows.
				var lean := Basis(way, s * (0.6 if (side * s).z < 0.3 else 0.1))
				rows.append([Transform3D(lean * Basis(Vector3.UP, atan2(side.x, side.z)) * Basis.from_scale(Vector3(1.0, 0.62 if (side * s).z < 0.3 else 0.4, 0.7)), foot + side * s * 0.55), 0.03])
			RiseFx.up(root, RiseFx.slab(), DECK, Color(glow[1]), rows, 0.6, 0.9, 0.8)
			FlameFx.light(root, glow, [[foot, 0.9, 0.9, 0.02], [foot + way * step * 0.5, 0.8, 0.7, 0.05]], 0.5)
