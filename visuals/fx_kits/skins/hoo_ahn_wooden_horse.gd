extends "res://visuals/fx_kits/hoo_ahn.gd"
## The Wooden Horse: what was hidden inside comes out. Bronze nails and
## splinters, shields that lock round the hull, planks torn up in three rings,
## two gates of light for a siege bolt, and four anchors on ropes.

const Siege := preload("res://visuals/fx_kits/skins/siege.gd")
const Guns := preload("res://visuals/fx_kits/skins/gunnery.gd")
const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const M := preload("res://visuals/fx_kits/skins/myths.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["8E5A1C", "E6A848", "FFF0CC"]
const BRIGHT := ["B87E2C", "FFD68A", "FFFCF0"]
const ROPE := ["6E5230", "D8B47A", "F2DDB0"]
const CHAFF := [Color("7A6242"), Color("EBD6A4")]
## Where the anchors bite, and how far out their ropes start.
const HOOKS := [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/hoo_ahn_wooden_horse.gdshader")
	motes = false


# ------------------------------------------- the same pieces, of other stuff

## Planks in place of torn deck.
func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var tall := size.y * 1.35 * (0.7 + 0.6 * RiseFx.odd(i * 7))
		spots.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45 + 0.3 * RiseFx.odd(i)) * Basis(Vector3.BACK, 0.5 * (RiseFx.odd(i * 5) - 0.5)) * Basis.from_scale(Vector3(size.x * 1.25, tall, size.x * 1.25)), Vector3(sin(a), -0.02, cos(a)) * r), delay + 0.02 * RiseFx.odd(i * 5)])
	Guns.stand(root, Siege.plank(), spots, life, Siege.WOOD)


func _chips(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var size: float = opts.get("size", 0.24)
	var way: Vector3 = opts.get("aim", Vector3.ZERO)
	var out: float = opts.get("out", 3.0)
	var up: float = opts.get("up", 3.4)
	var life: float = opts.get("life", 0.65)
	Presses.toss(root, Guns.splinter(), ceili(count * 0.6), at, out, up, size * 1.5, life, 0.0, Siege.WOOD, way)
	Presses.toss(root, Siege.nail(), ceili(count * 0.4), at, out * 1.1, up, size * 1.3, life, 0.0, Siege.BRONZE, way)


func _dust(root: Node3D, count: int, r: float, size: float, out: float, life := 0.7, delay := 0.0) -> void:
	PuffFx.burst(root, CHAFF[0], CHAFF[1], PuffFx.ring(count, r, size, out, 0.35, delay), life, 0.42)


static func _straw(root: Node3D, count: int, at: Vector3, out := 1.6, up := 2.4, way := Vector3.ZERO) -> void:
	Presses.toss(root, Siege.straw(), count, at, out, up, 0.24, 0.9, 0.0, Siege.WOOD, way)


func _hoop(root: Node3D, r: float, wide: float, life: float, colors := FIRE, delay := 0.0) -> void:
	super(root, r, wide, life, BRIGHT if colors == HOT else GOLD, delay)


## A cough of bronze light, chaff, and whatever was packed in behind it.
func _muzzle(at: Node3D, k: float, colors := FIRE) -> void:
	HandShots.burst(at, BRIGHT if colors == HOT else GOLD, 9, 1.0 * k, 0.14 * k, 0.2, 0.7)
	HandShots.flame(at, BRIGHT if colors == HOT else GOLD, [[Vector3.ZERO, 0.5 * k, 0.8 * k, Vector3.BACK]], 0.18)
	PuffFx.burst(at, CHAFF[0], CHAFF[1], HandShots.puffs(7, 0.44 * k, 0.9, 2.2), 0.7, 0.45)


# ------------------------------------------------------------------- casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"buckshot":
			_dust(root, 6, 0.7 * sc, 0.5 * sc, 1.8, 0.55)
			_straw(root, 6, Vector3(0, 1.0 * sc, 0))
		"tramp":
			_dust(root, 8, 0.7 * sc, 0.55 * sc, 2.2, 0.6)
			E.ring_out(root, GOLD, 1.35 * sc, 2, 0.4, 0.2, 0.1)
		"broken_rings":
			_dust(root, 12, 0.6 * sc, 0.8 * sc, 4.2, 0.75)
			_slabs(root, 6, 0.6 * sc, Vector3(0.4, 0.5, 0.4) * sc, 0.6)
			_chips(root, 12, Vector3(0, 0.15, 0), {"up": 3.4, "out": 3.6})
			_straw(root, 8, Vector3(0, 0.8 * sc, 0))
		"range_arc":
			_hoist(root, sc)
		"spades_down":
			_dust(root, 10, 1.2 * sc, 0.7 * sc, 1.6, 0.8, 0.16)
			_hoop(root, 1.75 * sc, 0.12, 0.4, GOLD, 0.16)
		"turn_over":
			# The bolts are drawn and the doors let go.
			_straw(root, 9, Vector3(0, 1.0 * sc, 0), 1.8, 2.8)
			_dust(root, 6, 0.4 * sc, 0.5 * sc, 1.2, 0.6)
		"gun_sight":
			RayFx.light(root, BRIGHT, [RayFx.column(Vector3(0, 0.9, 0) * sc, 0.24 * sc, 1.4 * sc)], 0.3, {"taper": 0.7})
			_straw(root, 5, Vector3(0, 1.2 * sc, 0))
		"three_shells":
			_chips(root, 7, Vector3(0, 1.2, 0) * sc, {"size": 0.22, "out": 1.0, "up": 2.6, "life": 0.8})


## Sights Up: a pulley hoists the bronze sight up its scale on a rope.
func _hoist(root: Node3D, sc: float) -> void:
	PropFx.play(root, Siege.pulley(), 2, 0.75, 4.0 * sc, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var k := PropFx.pop(t, 0.75)
		return Transform3D(Basis(Vector3.BACK, t * 9.0 * s) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001) * 0.42 * sc), Vector3(0.62 * s, 2.55, 0) * sc), Siege.BRONZE)
	M.taut(root, ROPE, [[Vector3(0.62, 2.5, 0) * sc, Vector3(0.85, 0.7, 0.2) * sc, 0.0], [Vector3(-0.62, 2.5, 0) * sc, Vector3(-0.85, 0.7, 0.2) * sc, 0.0], [Vector3(0.62, 2.62, 0) * sc, Vector3(-0.62, 2.62, 0) * sc, 0.0]], 0.7, 0.10, {"braid": 1.0, "taper": 0.0, "draw_time": 0.1})
	var up := []
	for i in 3:
		up.append([Transform3D(StrandFx.facing(Vector3(0, (1.3 + 0.42 * i) * sc, 0), (1.0 - 0.16 * i) * sc).basis * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, (1.3 + 0.42 * i) * sc, 0)), 0.09 * i, 0.10 * sc])
	StrandFx.up(root, StrandFx.hoop(), BRIGHT, up, 0.42, {"swell": Vector2(1.1, 0.7), "taper": 0.0, "beads": 4.0, "bead_speed": 0.0})


## Scattershot: nails in front, splinters behind them, and a cloud of chaff.
func cone(area, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = area.length
	var half := deg_to_rad(float(area.angle) * 0.5)
	var mouth := Node3D.new()
	root.add_child(mouth)
	mouth.position = Vector3(0, 1.0, 0.9)
	_muzzle(mouth, 1.7)
	var rays := []
	var dust := []
	for i in 11:
		var a := lerpf(-half, half, (i + 0.2 + 0.6 * RiseFx.odd(i)) / 11.0)
		var way := Vector3(sin(a), 0, cos(a))
		rays.append([Vector3(0, 0.95, 0) + way * 1.0, way * (length - 1.3) + Vector3(0, -0.4, 0), 0.10, 0.02 * RiseFx.odd(i * 2)])
		dust.append([way * length * (0.45 + 0.35 * RiseFx.odd(i * 3)) + Vector3(0, 0.2, 0), way * 1.6 + Vector3(0, 0.6, 0), 0.7, 0.02 + 0.04 * RiseFx.odd(i)])
	RayFx.light(root, GOLD, rays, 0.18, {"foot": 0.1, "tip": 0.9, "taper": 0.5, "flow": 9.0})
	PuffFx.burst(root, CHAFF[0], CHAFF[1], dust, 0.6, 0.4)
	for kind in 2:
		var n := 16 if kind == 0 else 9
		PropFx.play(root, Siege.nail() if kind == 0 else Guns.splinter(), n, 0.62, length + 1.0, func(i: int, t: float) -> Transform3D:
			var a := lerpf(-half, half, (i + 0.15 + 0.7 * RiseFx.odd(i + 40 * kind)) / n) * 0.95
			var end := (length - 0.35) * (0.62 + 0.38 * RiseFx.odd(i * 3 + kind))
			var u := clampf(t / (0.15 if kind == 0 else 0.24), 0.0, 1.0)
			var way := Vector3(sin(a), 0, cos(a))
			var at := way * lerpf(1.0, end, u) + Vector3(0, lerpf(1.0, 0.12, u * u), 0)
			var k := clampf(t * 30.0, 0.0, 1.0) * clampf((0.62 - t) / 0.16, 0.0, 1.0)
			# They stick where they land, still pointing the way they flew.
			var down := (way + Vector3(0, -0.55, 0)).normalized()
			return Transform3D(Basis(Quaternion(Vector3.UP, down)) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001) * (0.62 if kind == 0 else 0.5)), at), Siege.BRONZE if kind == 0 else Siege.WOOD)
	_straw(root, 10, Vector3(0, 0.9, 1.4), 1.4, 2.0, Vector3(0, 0, length * 0.7))
	return true


# -------------------------------------------------------- the bolt and hits

## Last Call: a siege crossbow's bolt, end to end as long as a man.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	node.add_child(Unseen.new())
	var shaft := Presses.solid(Siege.bolt(), Siege.BRONZE, 1.0)
	shaft.scale = Vector3(1.35 * w, 1.35 * w, 2.3)
	shaft.position.z = -0.35
	node.add_child(shaft)
	HandShots.spinner(node, 5.0).add_child(Node3D.new())
	HandShots.streak(node, GOLD, 3.6, w * 0.7, Vector3(0, 0, 0.2), 9.0)
	HandShots.streak(node, BRIGHT, 1.8, w * 0.3, Vector3(0, 0, 0.75), 12.0)
	PathFx.behind(node, 1.6, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized()
		PuffFx.burst(root, CHAFF[0], CHAFF[1], [[side * 0.12, side * 0.8 + Vector3(0, 0.2, 0), 0.5 + 0.2 * RiseFx.odd(n), 0.0], [side * -0.12, side * -0.8 + Vector3(0, 0.2, 0), 0.5, 0.02]], 0.6, 0.35)
		_straw(root, 2, Vector3.ZERO, 0.9, 1.0), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"broken_rings":
			_chips(root, 7, Vector3(0, -0.8, 0) * sc, {"up": 4.8, "out": 1.8})
			PuffFx.burst(root, CHAFF[0], CHAFF[1], [[Vector3(0, -0.8, 0) * sc, Vector3(0, 1.6, 0), 0.9 * sc, 0.0]], 0.6, 0.38)
		"gun_sight":
			HandShots.burst(root, BRIGHT, 10, 1.5 * sc, 0.2, 0.26, 0.4)
			_chips(root, 14, Vector3.ZERO, {"out": 4.0, "size": 0.3, "life": 0.8})
			E.ring_out(root, GOLD, 1.1 * sc, 2, 0.35, 0.0)
		_:
			HandShots.burst(root, GOLD, 5, 0.7 * sc, 0.12, 0.2, -0.6)
			_chips(root, 6, Vector3.ZERO, {"size": 0.2})


func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	pivot.position.z = clampf(gap - 1.1, 0.5, 1.15)
	_muzzle(pivot, 1.0)
	Presses.toss(pivot, Siege.nail(), 5, Vector3.ZERO, 0.8, 0.8, 0.36, 0.35, 0.0, Siege.BRONZE, Vector3(0, 0, 4.0))
	return true


## Cannon form: a bronze nail as long as a forearm.
func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	var kit := _kit_of(u)
	var high := kit != null and kit.sights_left > 0.0
	var k := 0.65 if kit != null and not kit.unfolded else 1.0
	var spike := Presses.solid(Siege.nail(), Siege.BRONZE, 1.0)
	spike.basis = HandShots.FORE * Basis.from_scale(Vector3(1.3, 0.95, 1.3) * k)
	node.add_child(spike)
	var glow := BRIGHT if high else GOLD
	HandShots.streak(node, glow, (1.8 if high else 1.2) * k, 0.24 * k, Vector3(0, 0, -0.1), 8.0)
	HandShots.threads(node, ROPE, 2, 0.05, 0.9 * k, 0.05)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, GOLD, 6, 0.6, 0.11, 0.18, -1.0)
	_chips(root, 6, Vector3.ZERO, {"size": 0.18, "out": 2.4, "up": 2.4, "life": 0.5})


# --------------------------------------------------- moments from its kit file

func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"reload":
			# The empty jars go over its back in pieces.
			_chips(root, 9, Vector3(0, 1.5, 0) - _ahead(u) * 0.7, {"size": 0.24, "out": 1.0, "up": 3.0, "life": 1.0, "aim": -_ahead(u)})
			_straw(root, 5, Vector3(0, 1.5, 0) - _ahead(u) * 0.7, 0.9, 2.4, -_ahead(u))
		"loaded":
			_hoop(root, 0.95, 0.08, 0.28, HOT)
		_:
			super(what, ev, u, target, root, rec)


## Unfold: bolts drawn, doors swung, a hundred years of dust.
func _steam(root: Node3D, u, dur: float, opens: bool) -> void:
	var turn := Basis(Vector3.UP, atan2(_ahead(u).x, _ahead(u).z))
	var puffs := []
	for i in 10:
		var side := Vector3(1 if i % 2 == 0 else -1, 0, 1 if i % 4 < 2 else -1)
		puffs.append([turn * (side * Vector3(0.5, 0, 0.5)) + Vector3(0, 0.9, 0), turn * side * (1.0 + 0.5 * RiseFx.odd(i)) + Vector3(0, 0.3, 0), 0.45 + 0.25 * RiseFx.odd(i * 3), dur * 0.7 * (i / 10.0)])
	PuffFx.burst(root, CHAFF[0], CHAFF[1], puffs, 0.7, 0.42)
	_straw(root, 8, Vector3(0, 1.0, 0) + _ahead(u) * 0.6, 1.4, 2.2, _ahead(u) * (1.0 if opens else 0.0))
	_dust(root, 10, 1.0 if opens else 0.7, 0.6, 2.4 if opens else 1.6, 0.6, dur * 0.92)
	_hoop(root, 1.35 if opens else 0.95, 0.12, 0.32, GOLD, dur * 0.92)


## Last Call leaves: both gates burst open and the bolt is through.
func _last_call(u, way: Vector3, root: Node3D) -> void:
	var at := _barrel(u, way, 1.2)
	if at != null:
		_muzzle(at, 1.9, HOT)
	var turn := _turned(root, way)
	var yaw := _toward_us(way)
	for i in 2:
		var z := 2.0 + 1.5 * i
		StrandFx.up(turn, Siege.doorway(), BRIGHT, [[Transform3D(yaw * Basis.from_scale(Vector3(1.3, 1.9, 1.0)), Vector3(0, 0.95, z)), 0.03 * i, 0.2]], 0.42, {"swell": Vector2(0.75, 1.35), "taper": 0.0})
		HandShots.burst(_at(turn, Vector3(0, 1.0, z)), GOLD, 7, 0.9, 0.12, 0.22, 0.3)
	var side := Vector3(way.z, 0, -way.x)
	var kick := []
	for i in 10:
		var s := 1.0 if i % 2 == 0 else -1.0
		kick.append([side * s * 0.5 + way * (0.3 - 0.12 * i) + Vector3(0, 0.2, 0), side * s * (2.6 + RiseFx.odd(i)) - way * 0.6 + Vector3(0, 0.3, 0), 0.65, 0.01 * i])
	PuffFx.burst(root, CHAFF[0], CHAFF[1], kick, 0.8, 0.42)


## A gate across a shot that flies sideways would be seen from its edge: this
## turns it a little toward the camera.
static func _toward_us(way: Vector3) -> Basis:
	return Basis(Vector3.UP, -0.55 * signf(way.x) * absf(way.x))


static func _at(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = at
	return n


## Whoever it finished: the gate goes down behind them.
func _horn(root: Node3D) -> void:
	StrandFx.up(root, Siege.doorway(), BRIGHT, [[Transform3D(StrandFx.facing(Vector3.ZERO, 1.0).basis * Basis.from_scale(Vector3(1.7, 2.4, 1)), Vector3(0, 1.2, 0)), 0.0, 0.22]], 0.6, {"taper": 0.0, "draw_time": 0.16})
	RayFx.light(root, BRIGHT, [RayFx.column(Vector3.ZERO, 0.5, 5.0)], 0.5, {"taper": 0.6})
	E.ring_out(root, GOLD, 1.6, 2, 0.5, 0.15, 0.1)
	_chips(root, 14, Vector3(0, 0.9, 0), {"up": 4.4, "size": 0.3})


## Groundbreaker: the floor cracks in its three rings and boards stand up.
func _slam(root: Node3D, u, rec: Dictionary, r: float, center: float, middle: float) -> void:
	center = center if center > 0.0 else r * 0.364
	middle = middle if middle > 0.0 else r * 0.682
	var team: int = u.team if AbilityFx._ok(u) else Game.TEAM_NEUTRAL
	var floor_mat := AbilityFx.ground_decal(root, Vector3.ZERO, rec, r, line_color(), "broken_rings")
	floor_mat.set_shader_parameter("inner", center / r)
	floor_mat.set_shader_parameter("middle", middle / r)
	floor_mat.set_shader_parameter("team_color", Game.team_color(team))
	floor_mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(team) else 0.0)
	root.create_tween().tween_method(func(v: float) -> void: floor_mat.set_shader_parameter("fade", v), 1.0, 0.0, 1.5).set_ease(Tween.EASE_IN)
	_slabs(root, 8, center * 0.8, Vector3(0.7, 1.05, 0.65), 1.0)
	_slabs(root, 14, middle * 0.92, Vector3(0.62, 0.72, 0.6), 0.9, 0.07)
	_slabs(root, 20, r * 0.94, Vector3(0.54, 0.46, 0.5), 0.8, 0.14)
	_hoop(root, center, 0.3, 0.3, HOT)
	_hoop(root, middle, 0.24, 0.34, GOLD, 0.07)
	_hoop(root, r, 0.18, 0.38, GOLD, 0.14)
	_dust(root, 14, center * 0.8, 1.2, 5.0, 0.9)
	_dust(root, 14, middle, 0.9, 2.6, 0.8, 0.1)
	_chips(root, 18, Vector3(0, 0.3, 0), {"size": 0.34, "out": 4.4, "up": 5.4, "life": 0.95})
	_straw(root, 12, Vector3(0, 0.5, 0), 3.0, 4.2)


# ----------------------------------------------- what stays while it lasts

## Keep Walking: eight bronze shields locked round the hull.
func _plates(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	Siege.while_on(look, "shields", kit.walk_left > 0.0 and seen, kit.c, func(root: Node3D) -> void:
		Siege.round_(root, Siege.shield(), 8, 1.04, 1.28, 0.74, HandShots.FLIGHT, 0.5, Siege.BRONZE)
		StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.08, 1, 1.08)), Vector3(0, 1.70, 0)), 0.1, 0.08], [Transform3D(Basis.from_scale(Vector3(1.08, 1, 1.08)), Vector3(0, 0.88, 0)), 0.1, 0.08]], HandShots.FLIGHT, {"taper": 0.0, "beads": 8.0, "bead_speed": 0.6}))


func range_look() -> Array:
	return [["7A5A30", "E0B878", "FFF0CC"], {"taper": 0.0, "braid": 1.0}]


## No Retreat: four anchors thrown out on ropes, biting until it lets go.
func _beam(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	super(kit, look, seen)
	Siege.while_on(look, "anchors", kit.planted() and seen, kit.c, func(root: Node3D) -> void:
		PropFx.play(root, Siege.anchor(), 4, HandShots.FLIGHT, 4.0, func(i: int, t: float) -> Transform3D:
			var way := (HOOKS[i] as Vector3).normalized()
			var u := clampf((t - 0.02 * i) / 0.18, 0.0, 1.0)
			var at := way * lerpf(0.5, 1.9, u) + Vector3(0, lerpf(0.9, -0.12, u) + 1.2 * u * (1.0 - u) * 2.0, 0)
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + PI / 2.0) * Basis(Vector3.BACK, 0.55 * u) * Basis.from_scale(Vector3.ONE * 1.15), at), Siege.BRONZE)
		var lines := []
		for h: Vector3 in HOOKS:
			var way := h.normalized()
			lines.append([way * 0.45 + Vector3(0, 0.85, 0), way * 1.36 + Vector3(0, 0.80, 0), 0.12])
		M.taut(root, ROPE, lines, HandShots.FLIGHT, 0.13, {"braid": 1.0, "taper": 0.0, "draw_time": 0.08}), true)


## Two gates of light stand on the line while it aims, and swing open.
func show_line(zone) -> void:
	super(zone)
	var gates: Node3D = zone.get_node_or_null("Gates")
	var k := clampf(1.0 - zone.left / maxf(zone.total, 0.01), 0.0, 1.0)
	if gates == null:
		gates = Node3D.new()
		gates.name = "Gates"
		zone.add_child(gates)
		gates.rotation.y = atan2(zone.dir.x, zone.dir.z)
		var wide := minf(float(zone.info.get("w", 1.0)), 1.6)
		var yaw := _toward_us(zone.dir)
		for i in 2:
			var z := -float(zone.info.get("l", 12.0)) * 0.5 + 2.0 + 1.5 * i
			StrandFx.up(gates, Siege.doorway(), GOLD, [[Transform3D(yaw * Basis.from_scale(Vector3(wide, 1.9, 1.0)), Vector3(0, 0.95, z)), 0.08 * i, 0.12]], HandShots.FLIGHT, {"taper": 0.0, "draw_time": 0.2})
			for s in [1.0, -1.0]:
				var leaf := Node3D.new()
				leaf.set_meta("side", s)
				gates.add_child(leaf)
				leaf.position = Vector3(0, 0, z) + yaw * Vector3(wide * 0.5 * s, 0, 0)
				leaf.basis = yaw
				RayFx.light(leaf, GOLD, [[Vector3(-wide * 0.25 * s, 0.05, 0), Vector3(0, 1.6, 0), wide * 0.42, 0.0]], HandShots.FLIGHT, {"foot": 0.05, "tip": 0.95, "taper": 0.0, "flow": 0.4, "boil": 0.1, "power": 0.4})
	for leaf in gates.get_children():
		if leaf.has_meta("side"):
			(leaf as Node3D).basis = _toward_us(zone.dir) * Basis.from_scale(Vector3(maxf(1.0 - k * k, 0.02), 1, 1))


# ------------------------------------------------- recall and death

## The gate has shut behind it: dust off the sill, and a little straw.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var back := Presses.looking(root) * Vector3(0, 0, -1.4) * sc
	var on := _at(root, back)
	_dust(on, 12, 0.8 * sc, 0.8 * sc, 1.8, 0.9)
	_straw(on, 10, Vector3(0, 1.0 * sc, 0), 1.4, 1.8)
	E.ring_out(on, GOLD, 1.5 * sc, 2, 0.5, 0.12)
	RayFx.light(on, GOLD, [RayFx.column(Vector3(0, 0.05, 0), 0.10 * sc, 2.2 * sc)], 0.5, {"taper": 0.0, "tip": 0.8, "power": 0.9})
	return true


## It comes down on its knees at about 0.7 s, the hatch falls open, and that is
## all there is: dust, straw, and one bronze nail that nobody came for.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_dust(root, 6, 0.5 * sc, 0.5 * sc, 1.0, 0.6)
	MomentKit.later(root, 0.6, func() -> void:
		_dust(root, 12, 0.8 * sc, 0.9 * sc, 2.0, 0.9)
		_chips(root, 8, Vector3(0, 0.4 * sc, 0), {"size": 0.24, "out": 2.4, "up": 2.4, "life": 0.7}))
	MomentKit.later(root, 1.0, func() -> void:
		_straw(root, 12, Vector3(0, 0.5 * sc, 0), 1.0, 1.0))
	MomentKit.later(root, 1.58, func() -> void:
		_dust(root, 12, 0.6 * sc, 1.0 * sc, 1.1, 1.0)
		var spots := []
		for i in 5:
			var a := TAU * (i + 0.3) / 5.0
			spots.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.45) * Basis.from_scale(Vector3(0.7, 0.9, 0.7) * sc), Vector3(sin(a), 0.05, cos(a)) * 0.35 * sc), 0.03 * i])
		Guns.stand(root, Siege.plank(), spots, 0.95, Siege.WOOD)
		_straw(root, 10, Vector3(0, 0.6 * sc, 0), 1.6, 1.8))
	return true
