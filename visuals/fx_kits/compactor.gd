extends FxKit
## Compactor's effects: hydraulics and scrap. Steam puffs out of its doors, a
## pressed cube tumbles across the deck, toothed plates slam shut in front of
## it, and hazard lamps turn when it is about to swallow someone.

const HULL := Color("B5A822")
const IRON := Color("33362F")
const STEEL := Color("9BA0A4")
const RUST := Color("9A4E2C")
const SPARK := Color("FFE27A")
const LIFE := Color("D8E04A")
const WARN := Color("FF9A3C")
const STEAM := [Color("7C7F72"), Color("E9EADB")]
const DUST := [Color("5C5A48"), Color("C8C39E")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/compactor.gdshader")
	grounds = ["pressed_square", "open_hatch", "toothed_doors", "press_zone", "bitten_ring"]
	shapes = ["scrap_cube"]


## A skin's own "cube": what Scrap Cube shoots, the hopper is fed with and lies
## on the ground to be eaten, about CompactorCubeFx.WIDE across and centered.
func model(thing: String, _team_col: Color, _rec: Dictionary) -> Node3D:
	return CompactorCubeFx.piece() if thing == "cube" else null


## The small stuff that flies into the hopper when somebody falls.
func _bit(_i: int, rec: Dictionary) -> Node3D:
	return model("cube", Color.WHITE, rec)


func _steam(root: Node3D, puffs: Array, life := 0.7, thick := 0.4) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, life, thick, {"dense": 0.1, "rise": 0.7})


func _scrap(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.2, aim := Vector3.ZERO) -> void:
	TossFx.fling(root, TossFx.shard(), STEEL, SPARK, n, at, {"out": out, "up": up, "size": 0.17, "life": 0.6, "heat": 0.8, "aim": aim})
	TossFx.fling(root, GearFx.nut(), RUST, SPARK, ceili(n * 0.5), at, {"out": out * 0.8, "up": up, "size": 0.2, "life": 0.7, "heat": 0.15, "aim": aim})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"pressed_square":
			_steam(root, PuffFx.ring(6, 0.5 * sc, 0.75 * sc, 1.4, 1.0), 0.6)
		"open_hatch":
			_steam(root, PuffFx.ring(9, 0.75 * sc, 0.9 * sc, 1.5, 0.3), 0.8, 0.35)
			var arrows := []
			for i in 6:
				var a := TAU * i / 6.0
				arrows.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.5, 1, 0.5) * sc), Vector3(sin(a), 0, cos(a)) * 1.5 * sc + Vector3(0, 0.15, 0)), 0.03 * i, 0.2])
			StrandFx.up(root, StrandFx.arc(1.5), StrandFx.tint(LIFE), arrows, 0.5, {"swell": Vector2(1.0, 0.6)})
		"toothed_doors":
			_steam(root, PuffFx.ring(5, 0.5 * sc, 0.8 * sc, 1.1, 0.8), 0.5, 0.3)
		"press_zone":
			_steam(root, PuffFx.ring(8, 0.7 * sc, 1.0 * sc, 1.4, 0.8), 0.8)
		"bitten_ring":
			_steam(root, PuffFx.ring(5, 0.4 * sc, 0.6 * sc, 1.2, 0.9), 0.5, 0.3)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"pressed_square":
			# The ram's gust out of the doors.
			var way := AbilityFx.aim_dir(ev, u)
			var puffs := []
			for i in 7:
				puffs.append([way * (0.7 + 0.12 * i) * sc + Vector3(0, 0.8, 0) * sc, way * (4.5 - 0.4 * i) + way.cross(Vector3.UP) * (0.9 * (i % 3 - 1)) + Vector3(0, 0.3, 0), 0.75 * sc, 0.012 * i])
			_steam(root, puffs, 0.55, 0.45)
			_scrap(root, way * 0.8 * sc + Vector3(0, 0.8 * sc, 0), 6, 4.0, 2.4, way)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(SPARK), [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), way * 0.9 * sc + Vector3(0, 0.85 * sc, 0)), 0.02, 0.3]], 0.3, {"swell": Vector2(0.5, 1.3)})
		"press_zone":
			var on := AbilityFx.attach_root(u, 0.6)
			if on == null:
				return
			GearFx.tie(on)
			var lamp := AbilityFx.Spin.new()
			lamp.rate = 10.0
			lamp.position.y = 1.75 * sc
			on.add_child(lamp)
			var rays := []
			for s in [-1.0, 1.0]:
				var ray := Vector3(0, -0.4, s) * 2.6 * sc
				rays.append([ray, -ray, 1.9 * sc, 0.0])
			RayFx.light(lamp, [WARN.darkened(0.35), WARN, Color("FFE0A0")], rays, 0.55, {"taper": 0.88, "foot": 0.7, "tip": 0.04, "boil": 0.25, "flow": 0.6, "power": 0.8})


## The cube, end over end, shedding sparks.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var roll := Tumble.new()
	roll.scale = Vector3.ONE * w / CompactorCubeFx.WIDE * 0.95
	node.add_child(roll)
	roll.add_child(model("cube", Color.WHITE, rec))
	AbilityFx.particles(node, {"tex": "spark", "col": Color(SPARK, 1.0), "size": 0.1, "amount": 14, "life": 0.35, "ring": [0.1, 0.4],
		"dir": Vector3(0, 0.4, -1), "spread": 40.0, "speed": 2.5, "gravity": Vector3(0, -8, 0)})


class Tumble extends Node3D:
	func _process(delta: float) -> void:
		rotate_object_local(Vector3.RIGHT, 11.0 * delta)


## The doors slam: two toothed plates sweep in from the edges and meet, and
## the dust is sucked in between them.
func cone(at_cone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = at_cone.length
	var half := deg_to_rad(float(at_cone.angle) * 0.5)
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position.y = 0.35
		hinge.rotation.y = s * half
		root.add_child(hinge)
		var jaw := GearFx.prop(hinge, _jaw(), HULL, Transform3D(Basis.from_scale(Vector3(s, 1.0, far)), Vector3.ZERO))
		jaw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := hinge.create_tween()
		tw.tween_property(hinge, "rotation:y", s * 0.05, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.16)
		tw.tween_property(hinge, "scale", Vector3(1.0, 0.02, 1.0), 0.12)
		tw.tween_callback(hinge.queue_free)
	var puffs := []
	for i in 16:
		var a := (i / 15.0 - 0.5) * 2.0 * half
		var side := Vector3(sin(a), 0, cos(a))
		var from := far * (0.62 + 0.36 * RiseFx.odd(i * 3))
		puffs.append([side * from + Vector3(0, 0.25, 0), -side * from * 2.6 + Vector3(0, 0.2, 0), 0.95, 0.01 * (i % 4)])
	PuffFx.burst(root, DUST[0], DUST[1], puffs, 0.55, 0.45, {"dense": 0.15})
	# Where they meet: a line of sparks.
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(SPARK), [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far * 0.95, 1)), Vector3(0, 0.6, 0.2)), 0.13, 0.34]], 0.3, {"wriggle": 0.03})
	for i in 4:
		TossFx.fling(root, TossFx.shard(), STEEL, SPARK, 5, Vector3(0, 0.6, far * (0.25 + 0.2 * i)), {"out": 2.4, "up": 3.6, "size": 0.13, "life": 0.45, "heat": 1.5, "delay": 0.13})
	return true


## One door on its side: a plate one unit long down +Z, teeth toward -X.
static func _jaw() -> ArrayMesh:
	return GearFx._made("compactor_jaw", func() -> Array:
		var parts := [[GearFx._box(0.12, 0.62, 0.9), Transform3D(Basis.IDENTITY, Vector3(0.1, 0, 0.55))]]
		for i in 6:
			var tooth := PrismMesh.new()
			tooth.size = Vector3(0.14, 0.22, 0.5)
			parts.append([tooth, Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 2.0), Vector3(-0.06, 0, 0.18 + 0.15 * i))])
		return parts)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"pressed_square":
			_scrap(root, Vector3.ZERO, 10, 3.6, 3.4)
			_steam(root, PuffFx.ring(5, 0.3 * sc, 0.8 * sc, 1.8, 0.6), 0.5)
		"toothed_doors":
			var way := Vector3(0, 0, 1)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
				way = src.global_position - u.global_position
				way = Vector3(way.x, 0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.05 else Vector3(0, 0, 1)
			_scrap(root, Vector3.ZERO, 6, 3.4, 2.6, way)
			StrandFx.up(root, StrandFx.sign_of("compactor_teeth", _teeth(), false), StrandFx.tint(SPARK), [[StrandFx.facing(Vector3(0, 0.2, 0), 1.3 * sc), 0.0, 0.2]], 0.3, {"swell": Vector2(1.2, 0.9)})


static func _teeth() -> Array:
	var out := []
	for i in 7:
		out.append(Vector2(-0.5 + i / 6.0, 0.16 if i % 2 == 0 else -0.16))
	return out


## Scrap plates close around whoever it shields.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.get("cue", "") == "shielded":
		RiseFx.up(root, RiseFx.plate(), IRON, HULL, RiseFx.ring(6, 0.85 * sc, Vector3(0.75, 0.8, 0.75) * sc, 0.12), 0.5, 0.3, 0.8)
		_steam(root, PuffFx.ring(5, 0.6 * sc, 0.7 * sc, 1.0, 0.6), 0.5, 0.3)
		return true
	return false


func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	BeltFx.ring(root, RiseFx.slab(), IRON, LIFE, 7, 0.95 * sc, life, {"size": 0.3 * sc, "high_at": 0.95 * sc, "rough_y": 0.35 * sc, "speed": 1.6, "metal": 0.5})


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var sc: float = AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0
	var body = u.model if AbilityFx._ok(u) and "model" in u else null
	match what:
		"passive", "q_eat":
			if body != null and body.has_method("chew"):
				body.chew()
			var from := Vector3(float(ev.get("px", root.global_position.x)), 0.5, float(ev.get("pz", root.global_position.z)))
			_feed(u, from, what == "q_eat", int(ev.get("n", 1)), rec)
			_steam(root, PuffFx.ring(4, 0.35 * sc, 0.6 * sc, 0.6, 1.6, 0.28), 0.7, 0.3)
			if what == "passive":
				_ticks(u, 3 + 3 * int(ev.get("n", 1)))
		"r_mark":
			_closing(target, float(ev.get("dur", 0.5)))
		"r_press":
			if body != null and body.has_method("press"):
				body.press()
			_scrap(root, Vector3(0, 1.1 * sc, 0), 10, 3.4, 3.0)
			_steam(root, PuffFx.ring(9, 0.7 * sc, 0.85 * sc, 2.6, 0.4), 0.55)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(WARN), [[Transform3D(Basis.from_scale(Vector3(1.9, 1, 1.9) * sc), Vector3(0, 0.9 * sc, 0)), 0.0, 0.42]], 0.3, {"swell": Vector2(1.0, 0.3)})
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), WARN, 1.5 * sc, 0.2)
		"w_out":
			_steam(root, PuffFx.ring(8, 0.4 * sc, 0.85 * sc, 2.2, 0.8), 0.65)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(LIFE), [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.2, 0)), 0.0, 0.3]], 0.4, {"swell": Vector2(0.3, 1.0)})
		"r_out":
			_steam(root, PuffFx.ring(11, 0.5 * sc, 1.1 * sc, 3.0, 0.8), 0.75)
			_scrap(root, Vector3(0, 0.9 * sc, 0), 12, 4.2, 3.6)
		"r_rescue":
			_steam(root, PuffFx.ring(12, 0.5 * sc, 1.1 * sc, 3.4, 1.0), 0.8)
			_scrap(root, Vector3(0, 1.1 * sc, 0), 16, 5.0, 4.6)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(Color("FFF4D0")), [[Transform3D(Basis.from_scale(Vector3(2.2, 1, 2.2) * sc), Vector3(0, 0.3, 0)), 0.0, 0.4],
				[Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6) * sc), Vector3(0, 1.1, 0)), 0.05, 0.3]], 0.45, {"swell": Vector2(0.2, 1.0)})
			AbilityFx.flash(root, Vector3(0, 1.1 * sc, 0), Color("FFF4D0"), 2.4 * sc, 0.3)


## Scraps (or a whole cube) fly from `from` up into the hopper of `u`.
func _feed(u, from: Vector3, whole: bool, many: int, rec: Dictionary) -> void:
	if not AbilityFx._ok(u):
		return
	for i in 1 if whole else 3 + 3 * many:
		var bit := Scrap.new()
		bit.into = u
		bit.wait = 0.0 if whole else 0.03 * i
		if AbilityFx.spawn_into_world(bit, from + Vector3(RiseFx.odd(i * 3) - 0.5, 0.0, RiseFx.odd(i * 5) - 0.5) * (0.0 if whole else 0.9)):
			var mi := model("cube", Color.WHITE, rec) if whole else _bit(i, rec)
			mi.scale = Vector3.ONE * (1.0 if whole else 0.2 + 0.2 * RiseFx.odd(i * 7))
			bit.add_child(mi)


## One piece of scrap on its way into the hopper.
class Scrap extends Node3D:
	const FLIGHT := 0.32
	var into
	var wait := 0.0
	var _from := Vector3.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		if _t == 0.0:
			_from = global_position
		_t += delta
		var u := clampf((_t - wait) / FLIGHT, 0.0, 1.0)
		if not AbilityFx._ok(into) or u >= 1.0 or not AbilityFx.viewer_sees(into):
			queue_free()
			return
		var top: Vector3 = into.global_position + Vector3(0, 1.75 * AbilityFx._scale(into), 0)
		global_position = _from.lerp(top, u) + Vector3(0, 1.3 * sin(PI * u), 0)
		rotation = Vector3(6.0, 4.0, 0.0) * u
		scale = Vector3.ONE * lerpf(1.0, 0.45, u * u)


## Yellow-green plus signs rising off `u`.
func _ticks(u, n: int) -> void:
	var on := AbilityFx.attach_root(u, 1.2)
	if on == null:
		return
	GearFx.tie(on)
	var sc := AbilityFx._scale(u)
	var k := 0.16
	var plus := [Vector2(-k, 0.5), Vector2(k, 0.5), Vector2(k, k), Vector2(0.5, k), Vector2(0.5, -k), Vector2(k, -k), Vector2(k, -0.5), Vector2(-k, -0.5), Vector2(-k, -k), Vector2(-0.5, -k), Vector2(-0.5, k), Vector2(-k, k)]
	var at := []
	for i in n:
		var a := TAU * i / n + 0.4
		at.append([StrandFx.facing(Vector3(sin(a) * 0.8, 0.9 + 0.7 * RiseFx.odd(i * 3), cos(a) * 0.8) * sc, 0.3), 0.3 + 0.05 * i, 0.1])
	StrandFx.up(on, StrandFx.sign_of("compactor_plus", plus), StrandFx.tint(LIFE), at, 0.55, {"climb": 1.4})


## Full Load is coming for `t`: a hazard square shuts around their feet.
func _closing(t, life: float) -> void:
	var on := AbilityFx.attach_root(t, life + 0.05)
	if on == null:
		return
	GearFx.tie(on)
	for i in 4:
		var side := Node3D.new()
		side.rotation.y = TAU * i / 4.0
		on.add_child(side)
		var bar := GearFx.prop(side, _hazard(), WARN if i % 2 == 0 else HULL, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 1.9)), 1.3, WARN)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := bar.create_tween()
		tw.tween_property(bar, "position:z", 0.6, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bar, "scale:x", 0.6, life)
	StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(WARN), [[Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6)), Vector3(0, 0.1, 0)), 0.0, 0.26]], life, {"swell": Vector2(1.1, 0.45)})


## A bar with teeth toward the middle.
static func _hazard() -> ArrayMesh:
	return GearFx._made("compactor_hazard", func() -> Array:
		var parts := [[GearFx._box(2.0, 0.12, 0.12), Transform3D.IDENTITY]]
		for i in 5:
			var tooth := PrismMesh.new()
			tooth.size = Vector3(0.3, 0.26, 0.1)
			parts.append([tooth, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.8 + 0.4 * i, 0, -0.17))])
		return parts)
