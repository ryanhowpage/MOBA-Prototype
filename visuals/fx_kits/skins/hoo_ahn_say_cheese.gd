extends "res://visuals/fx_kits/hoo_ahn.gd"
## Say Cheese: every shot is a photograph. Flash powder in place of fire, blank
## cards, a picture frame that closes on Last Call's line, flashbulb glass, and
## a wooden tripod under No Retreat.

const Siege := preload("res://visuals/fx_kits/skins/siege.gd")
const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const Guns := preload("res://visuals/fx_kits/skins/gunnery.gd")
const FLASH := ["C9A878", "FFF1D4", "FFFFFF"]
const POWDER := [Color("8C8274"), Color("FFF8EC")]


## A camera's flash: one soft white burst, thin rays and a puff of powder smoke.
static func _flash(root: Node3D, at: Vector3, r: float, count := 9) -> void:
	OrbFx.hang(root, OrbFx.SUN, FLASH, [[at, 0.30 * r, 0.0]], 0.18, {"reach": 3.2, "boil": 0.0, "swell": Vector2(0.7, 1.3)})
	var rays := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / count
		rays.append([at, Vector3(sin(a), cos(a) * 0.8 + 0.2, 0.35 * (RiseFx.odd(i * 3) - 0.5)) * r * (0.7 + 0.5 * RiseFx.odd(i * 5)), 0.10 * r, 0.0])
	RayFx.light(root, FLASH, rays, 0.16, {"foot": 0.1, "tip": 0.9, "taper": 0.7, "flow": 0.0})


static func _cards(root: Node3D, count: int, at: Vector3, out: float, up: float, delay := 0.0, way := Vector3.ZERO, size := 0.46) -> void:
	Presses.toss(root, Siege.card(), count, at, out, up, size, 1.05, delay, Siege.PAPER, way)


func _muzzle(at: Node3D, k: float, _colors := FIRE) -> void:
	_flash(at, Vector3(0, 0, 0.15 * k), 0.95 * k)
	PuffFx.burst(at, POWDER[0], POWDER[1], HandShots.puffs(7, 0.46 * k, 0.8, 1.8), 0.75, 0.45)


## Flashbulb glass in place of broken deck.
func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var s := size.y * 1.25 * (0.75 + 0.5 * RiseFx.odd(i * 7))
		spots.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3(size.x * 1.7, s, size.x * 1.7)), Vector3(sin(a), 0, cos(a)) * r), delay + 0.02 * RiseFx.odd(i * 5)])
	Guns.stand(root, Siege.glass(), spots, life, {"rough": 0.12, "glow": 1.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"range_arc":
			# It finds its focus: rings in a lens that close and stop.
			StrandFx.up(root, StrandFx.hoop(), FLASH, [[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.14, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.14, 0)), 0.08, 0.14]], 0.5, {"swell": Vector2(1.5, 0.8), "taper": 0.0, "beads": 12.0, "bead_speed": 0.0})
		"gun_sight":
			_cards(root, 2, Vector3(0, 1.1 * sc, 0), 1.2, 2.6)
		"broken_rings":
			_flash(root, Vector3(0, 0.3, 0), 1.4 * sc, 12)
		"three_shells":
			_cards(root, 3, Vector3(0, 1.2 * sc, 0), 1.0, 2.6, 0.0, Vector3.ZERO, 0.4)


## One flash, and a spread of photos nobody has looked at yet.
func cone(area, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = area.length
	var half := deg_to_rad(float(area.angle) * 0.5)
	var mouth := Node3D.new()
	root.add_child(mouth)
	mouth.position = Vector3(0, 1.0, 0.9)
	_muzzle(mouth, 1.7)
	var rays := []
	for i in 9:
		var a := lerpf(-half, half, (i + 0.5) / 9.0)
		var way := Vector3(sin(a), 0, cos(a))
		rays.append([Vector3(0, 0.95, 0) + way * 0.8, way * (length - 1.0) - Vector3(0, 0.6, 0), 0.5, 0.0])
	RayFx.light(root, FLASH, rays, 0.2, {"foot": 0.05, "tip": 0.5, "taper": -0.6, "flow": 0.0, "power": 0.55})
	PropFx.play(root, Siege.card(), 13, 0.85, length + 1.0, func(i: int, t: float) -> Transform3D:
		var a := lerpf(-half, half, (i + 0.2 + 0.6 * RiseFx.odd(i)) / 13.0) * 0.94
		var far := (length - 0.5) * (0.5 + 0.5 * RiseFx.odd(i * 3)) * (1.0 - exp(-t * 7.0))
		var y := 0.95 + 0.7 * t - 2.4 * t * t + 0.10 * sin(t * 13.0 + i)
		var k := clampf(t * 14.0, 0.0, 1.0) * clampf((0.85 - t) / 0.2, 0.0, 1.0)
		if k <= 0.0:
			return PropFx.GONE
		var spin := Basis(Vector3.UP, a + t * (5.0 - 10.0 * RiseFx.odd(i * 7))) * Basis(Vector3.RIGHT, -1.0 + t * 5.0 * RiseFx.odd(i * 5))
		return Transform3D(spin * Basis.from_scale(Vector3.ONE * 0.52 * k), Vector3(sin(a) * far, maxf(y, 0.06), cos(a) * far) + Vector3(0, 0, 0.6 * exp(-t * 7.0))), Siege.PAPER)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground != "broken_rings":
		_flash(root, Vector3.ZERO, (1.3 if rec.ground == "gun_sight" else 0.7) * sc, 7)
	if rec.ground == "gun_sight":
		_cards(root, 3, Vector3.ZERO, 2.2, 3.0)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_flash(root, Vector3.ZERO, 0.75, 7)
	_cards(root, 1, Vector3.ZERO, 1.6, 2.6, 0.0, Vector3.ZERO, 0.4)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	match what:
		"slam":
			_flash(root, Vector3(0, 0.5, 0), 2.2, 14)
		"execute":
			# The picture they are in now.
			_cards(root, 1, Vector3(0, 1.2, 0), 0.1, 3.4, 0.0, Vector3.ZERO, 0.9)


## Three wooden legs stand out under the spades for as long as it is planted.
func _beam(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	super(kit, look, seen)
	Siege.while_on(look, "tripod", kit.planted() and seen, kit.c, func(root: Node3D) -> void:
		PropFx.play(root, Siege.leg(), 3, HandShots.FLIGHT, 2.5, func(i: int, t: float) -> Transform3D:
			var a := TAU * (i + 0.5) / 3.0
			var out := Vector3(sin(a), 0, cos(a))
			var k := smoothstep(0.0, 1.0, clampf((t - 0.04 * i) / 0.2, 0.0, 1.0))
			var foot := out * lerpf(0.4, 1.45, k)
			var top := out * 0.32 + Vector3(0, 0.95, 0)
			var way := top - foot
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -atan2(Vector2(way.x, way.z).length(), way.y)) * Basis.from_scale(Vector3(2.0, way.length() * maxf(k, 0.01), 2.0)), foot), Siege.WOOD), true)


## A thin picture frame lies on the line and closes on it. It never leaves the
## line, whose own edges stay what they are.
func show_line(zone) -> void:
	super(zone)
	var wide := float(zone.info.get("w", 1.0))
	var long := float(zone.info.get("l", 12.0))
	var frame: Node3D = zone.get_node_or_null("Frame")
	if frame == null:
		frame = Node3D.new()
		frame.name = "Frame"
		for i in 4:
			var at := Presses.solid(Siege.corner(), Siege.PAPER, 1.0)
			frame.add_child(at)
		zone.add_child(frame)
		frame.position.y = 0.09
		frame.rotation.y = atan2(zone.dir.x, zone.dir.z)
	var k := clampf(1.0 - zone.left / maxf(zone.total, 0.01), 0.0, 1.0)
	var half := Vector2(wide * lerpf(0.40, 0.14, k), long * lerpf(0.42, 0.10, k * k))
	for i in 4:
		var s := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		var at: Node3D = frame.get_child(i)
		at.position = Vector3(-half.x * s.x, 0, -half.y * s.y)
		at.scale = Vector3(half.x * 0.55 * s.x, 1, half.x * 0.9 * s.y)
