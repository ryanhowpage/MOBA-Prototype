extends FxKit
## Salvor's effects: a salvage tug's gear. A tow hook on a real cable,
## crooked hull patches welded on hot, a magnet grab that bites shut, and a
## winch that pays its hooks out as it charges and hauls them all home.

const STEEL := Color("5E6A66")
const PATCH := Color("6E7A42")
const LAMP := Color("CFF060")
const MAGNET := Color("70FFD0")
const TRIM := Color("A9B652")
const HOT := Color("FFB454")
const DECK := Color("59637A")
const ROPE := ["2C2A22", "8F8A58", "E8E6B4"]
const DUST := [Color("5E6052"), Color("C6C8AE")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/salvor.gdshader")
	grounds = ["heavy_haul", "tow_line", "hull_patch", "magclamp", "reel_in"]
	shapes = ["towhook"]


func _dust(root: Node3D, count: int, r: float, size: float, out: float, up: float, life := 0.8, delay := 0.0) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, up, delay), life, 0.4, {"dense": 0.15})


func _sparks(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.0) -> void:
	TossFx.fling(root, TossFx.shard(), STEEL, LAMP, n, at, {"out": out, "up": up, "size": 0.13, "life": 0.55, "heat": 1.4})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"tow_line":
			_sparks(root, Vector3(0, 1.0, 0) * sc, 8, 2.4, 2.6)
			_dust(root, 6, 0.5 * sc, 0.8 * sc, 1.8, 0.3, 0.6)
		"hull_patch":
			_sparks(root, Vector3(0, 1.1, 0) * sc, 14, 3.2, 3.4)
			AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, LAMP, 1.6 * sc, 0.2)
			_dust(root, 7, 0.7 * sc, 0.8 * sc, 1.4, 1.2, 0.6)
		"magclamp":
			_dust(root, 8, 0.8 * sc, 0.9 * sc, 2.0, 0.3, 0.7)
		"reel_in":
			_dust(root, 9, 0.9 * sc, 1.0 * sc, -1.2, 1.4, 0.6)
		"heavy_haul":
			# A turn of cable runs off the winch.
			StrandFx.up(root, StrandFx.helix(2.0, 0.8), ROPE, [[Transform3D(Basis.from_scale(Vector3(0.62, 1.1, 0.62) * sc), Vector3(0, 0.4, 0) * sc), 0.0, 0.11]], 0.4, {"braid": 40.0, "spin": 8.0, "draw_time": 0.12})


## A steel tow hook, eye to the cable, with the magnet lit in its throat.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var size := maxf(w * 2.1, 1.1)
	GearFx.prop(node, GearFx.hook(), STEEL.lightened(0.25), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size),
		Vector3(0, 0, size * 0.6)))
	node.add_child(AbilityFx.sprite(Color(MAGNET, 0.7), size * 0.35, "dot", Vector3(0.1, 0, size * 0.3)))


func tether(shot, _rec: Dictionary) -> bool:
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 1.6, [], ROPE, 0.34)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.0
	return line != null


## Something is on the hook: the cable goes tight and hums.
func caught(rec: Dictionary, u, src) -> void:
	var line := StrandFx.cord(src, u, 0.45 if rec.ground == "reel_in" else 0.6, StrandFx.tint(MAGNET), ROPE, 0.34)
	if line != null:
		line.pay_out = 0.0


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"tow_line":
			_sparks(root, Vector3.ZERO, 12, 3.6, 3.4)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(MAGNET), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc)), 0.0, 0.3]], 0.35, {"swell": Vector2(0.4, 1.2)})
		"magclamp", "reel_in":
			_sparks(root, Vector3.ZERO, 7, 2.6, 3.0)


## The grab opens around him.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "magclamp":
		return
	var r: float = area.radius
	RiseFx.up(tel, GearFx.jaw(), STEEL, TRIM, RiseFx.ring(8, r * 1.02, Vector3(0.95, 1.25, 0.95), 0.55, 0.0, 0.0), area.delay + 0.3, 0.15, 0.92)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "reel_in":
		_haul(root, r)
		return
	# Every jaw bites in at once and the magnet slams on.
	var jaws := RiseFx.up(root, GearFx.jaw(), STEEL, TRIM, RiseFx.ring(8, r * 0.80, Vector3(1.05, 1.55, 1.05), -0.12, 0.0, 0.0), 0.95, 0.15, 0.92)
	jaws.scale = Vector3(1.3, 1, 1.3)
	jaws.create_tween().tween_property(jaws, "scale", Vector3.ONE, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var arcs := []
	for i in 3:
		arcs.append([Transform3D(Basis(Vector3.UP, i * 2.1) * Basis.from_scale(Vector3(r * 0.62, 1, r * 0.62)), Vector3(0, 0.35 + 0.5 * i, 0)), 0.08 + 0.04 * i, 0.26])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(MAGNET), arcs, 0.6, {"wriggle": 0.12, "swell": Vector2(1.25, 0.9), "beads": 6.0, "bead_speed": 3.0})
	_sparks(root, Vector3(0, 0.9, 0), 14, 4.0, 3.6)
	_dust(root, 14, r * 0.8, 1.2, 1.2, 0.4, 0.8)


## Reel In lets go: every hook comes home, with the scrap and dust it catches.
func _haul(root: Node3D, r: float) -> void:
	GearFx.reel(root, 11, r, STEEL.lightened(0.25), ROPE, 0.42)
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis.from_scale(Vector3(r * 0.96, 1, r * 0.96)), Vector3(0, 0.3 + 0.45 * i, 0)), 0.07 * i, 0.42])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(MAGNET), rings, 0.5, {"swell": Vector2(1.0, 0.12), "wriggle": 0.1, "beads": 9.0, "bead_speed": 2.0})
	TossFx.fling(root, TossFx.shard(), STEEL, LAMP, 20, Vector3(0, 0.2, 0), {"out": -9.0, "up": 3.6, "ring": r * 0.86, "size": 0.42, "life": 0.75, "heat": 0.25, "drag": 0.8})
	TossFx.fling(root, GearFx.nut(), STEEL, LAMP, 8, Vector3(0, 0.2, 0), {"out": -8.0, "up": 4.4, "ring": r * 0.7, "size": 0.32, "life": 0.7, "heat": 0.0, "drag": 0.8})
	_dust(root, 22, r * 0.85, 1.7, -6.5, 0.3, 0.75)
	RiseFx.up(root, RiseFx.slab(), DECK, TRIM, RiseFx.ring(8, 1.25, Vector3(0.8, 0.75, 0.85), 0.6, 0.36), 0.55, 0.3, 0.86)
	_dust(root, 9, 0.8, 1.2, 2.4, 0.9, 0.7, 0.36)


## The winch pays its hooks out over the deck as far as the charge reaches.
func charging(charge: ChargeFx, root: Node3D, _rec: Dictionary) -> void:
	# Read anew each time: a talent can widen the reach mid-match.
	GearFx.reel(root, 11, charge._a.radius, STEEL.lightened(0.25), ROPE, 0.45, 1.0,
		func() -> float: return charge._a.radius * clampf(charge.fraction(), 0.04, 1.0))
	var hum := AbilityFx.Spin.new()
	hum.rate = -7.0
	hum.position.y = 1.0
	root.add_child(hum)
	StrandFx.up(hum, StrandFx.arc(4.6), StrandFx.tint(MAGNET), [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95))), 0.0, 0.26],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 0.35, 0)), 0.0, 0.18]], GearFx.FOREVER, {"wriggle": 0.06})


## Crooked plates hang on him, their seams still hot.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	GearFx.tie(root)
	RiseFx.up(root, RiseFx.plate(), PATCH, TRIM, RiseFx.ring(5, 1.0 * sc, Vector3(0.9, 0.78, 0.8) * sc, 0.05, 0.0, 0.5), life, 0.25, 0.9)
	RiseFx.up(root, RiseFx.plate(), STEEL, HOT, RiseFx.ring(5, 1.1 * sc, Vector3(0.75, 0.55, 0.8) * sc, 0.14, 0.08, 0.5, 0.63), life - 0.08, 0.9, 0.93)
	AbilityFx.particles(root, {"tex": "spark", "col": Color(LAMP.lightened(0.3), 1.0), "size": 0.09, "amount": 18, "life": 0.4,
		"ring": [0.95 * sc, 1.1 * sc], "pos": Vector3(0, 0.6 * sc, 0), "dir": Vector3.UP, "spread": 60.0, "speed": 2.4, "gravity": Vector3(0, -9, 0)})


## Heavy Haul: scrap weights chained to their feet drag along.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	_dust(root, 7, 0.7, 0.8, 1.4, 0.2, 0.6)
	var on := AbilityFx.attach_root(target, 0.9)
	if on == null:
		return true
	on.global_basis = Basis.IDENTITY
	RiseFx.up(on, GearFx.weight(), STEEL, TRIM, RiseFx.ring(4, 0.85, Vector3(0.58, 0.62, 0.58), 0.0, 0.0, 0.3, 0.5), 0.85, 0.2, 0.8)
	StrandFx.up(on, StrandFx.hoop(), ROPE, [[Transform3D(Basis.from_scale(Vector3(0.66, 1, 0.66)), Vector3(0, 0.22, 0)), 0.0, 0.15],
		[Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(0.6, 1, 0.6)), Vector3(0, 0.36, 0)), 0.03, 0.14]], 0.8, {"braid": 22.0})
	return true
