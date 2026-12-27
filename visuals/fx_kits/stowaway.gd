extends FxKit
## Stowaway's effects: freight. She bursts out of crates in a storm of planks
## and tarp dust, and her hooked knives leave violet cuts hanging in the air.
## Nothing here may tell an enemy which minion she hides in.

## Halo, body and heart of a cut.
const CUT := ["5A1590", "D45BFF", "FFE8FF"]
const PLANK := Color("6E5872")
const CRATE := Color("4C3D55")
const CRATE_TOP := Color("9A829F")
const TARP := [Color("3A2C4A"), Color("B6A0C6")]
const STEEL := Color("8C8698")

static var _crate_mesh: ArrayMesh
static var _slat_mesh: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/stowaway.gdshader")
	grounds = ["gut_hook", "stow", "jump_ship", "breakout", "free_ride", "exit", "first_cut"]


## A freight crate one unit wide standing on the deck: sunken sides in a frame.
static func _crate() -> ArrayMesh:
	if _crate_mesh != null:
		return _crate_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(AbilityFx._box(Vector3(0.88, 0.88, 0.88)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	for a in [-0.45, 0.45]:
		for b in [-0.45, 0.45]:
			st.append_from(AbilityFx._box(Vector3(0.12, 1.0, 0.12)), 0, Transform3D(Basis.IDENTITY, Vector3(a, 0.5, b)))
			st.append_from(AbilityFx._box(Vector3(1.0, 0.12, 0.12)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5 + a, b)))
			st.append_from(AbilityFx._box(Vector3(0.12, 0.12, 1.0)), 0, Transform3D(Basis.IDENTITY, Vector3(b, 0.5 + a, 0)))
	_crate_mesh = st.commit()
	return _crate_mesh


## One slat standing on the deck.
static func _slat() -> ArrayMesh:
	if _slat_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(AbilityFx._box(Vector3.ONE), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
		_slat_mesh = st.commit()
	return _slat_mesh


## Planks thrown off a crate that just burst.
func _planks(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.5, way := Vector3.ZERO) -> void:
	TossFx.fling(root, AbilityFx._box(Vector3(0.24, 1.0, 0.09)), PLANK, Color(CUT[1]), count, at,
		{"size": size, "ring": 0.3, "out": out, "up": up, "life": 1.0, "heat": 0.22, "metal": 0.0, "rough": 0.8, "spin": 11.0, "aim": way})


func _tarp(root: Node3D, count: int, r: float, size: float, out: float, life := 0.85, up := 0.7) -> void:
	PuffFx.burst(root, TARP[0], TARP[1], PuffFx.ring(count, r, size, out, up), life, 0.55)


## Hooked cuts hanging in the air ahead of `root`'s +Z: each sweeps in from
## one side and curls at the end.
func _cuts(root: Node3D, at: Vector3, size: float, count: int, life := 0.4, turn := 0.0, delay := 0.0) -> void:
	var parts := []
	for i in count:
		var s := 1.0 if i % 2 == 0 else -1.0
		var tilt := Basis(Vector3.BACK, s * (0.75 - 0.25 * i) + turn)
		parts.append([Transform3D(tilt * Basis.from_scale(Vector3(s, 1, 1) * size), at - Vector3(0, 0, size * 0.55)), delay + 0.05 * i, 0.4 * size])
	StrandFx.up(root, StrandFx.arc(2.3), CUT, parts, life, {"draw_time": 0.12 + delay, "swell": Vector2(0.9, 1.12)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"gut_hook":
			_tarp(root, 7, 0.4 * sc, 0.6 * sc, 2.4, 0.65, 0.4)
			PilotFx.sparks(root, Color(CUT[1]), Vector3(0, 1.0, 0), Vector3.ZERO, 7, 3.5, 0.13)
			_planks(root, 3, Vector3(0, 0.5, 0), 1.8, 3.0, 0.3)
		"stow":
			# She drops out of sight under a tarp. The crate left standing is empty.
			_tarp(root, 14, 0.5 * sc, 1.0 * sc, 1.6, 0.95, 1.2)
			RiseFx.up(root, _crate(), CRATE, CRATE_TOP, [[Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(1.0, 0.95, 1.0) * sc), Vector3.ZERO), 0.02]], 0.6, 0.04)
		"jump_ship":
			_tarp(root, 10, 0.4 * sc, 0.85 * sc, 3.0)
			_planks(root, 9, Vector3(0, 0.4, 0), 2.8, 4.6, 0.45)
		"breakout":
			# Her mark goes out on somebody's paperwork: a crate stamped shut.
			RiseFx.up(root, _crate(), CRATE, CRATE_TOP, [[Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(0.8, 0.7, 0.8) * sc), Vector3(-0.75, 0, -0.35) * sc), 0.0], [Transform3D(Basis(Vector3.UP, 1.0) * Basis.from_scale(Vector3(0.6, 0.55, 0.6) * sc), Vector3(0.8, 0, -0.3) * sc), 0.06]], 0.8, 0.04)
			_tarp(root, 10, 0.6 * sc, 0.9 * sc, 2.8)
		"exit":
			# Out she comes, and the freight comes with her.
			_planks(root, 14, Vector3(0, 0.5, 0), 3.2, 5.0, 0.5)
			_tarp(root, 12, 0.5 * sc, 1.0 * sc, 3.6, 0.95)
			_frame(root, Vector3(0, 0.05, 0), 1.3 * sc, 0.45, Vector2(0.6, 1.5))
		"first_cut":
			_cuts(root, Vector3(0, 1.1, 0.9) * sc, 0.8 * sc, 3, 0.45)
			PilotFx.sparks(root, Color(CUT[2]), Vector3(0, 1.1, 0.8) * sc, Vector3(0, 0.4, 1), 12, 6.0)
		_:
			_planks(root, 5, Vector3(0, 0.5, 0), 2.2, 3.6, 0.36)
			_tarp(root, 7, 0.4 * sc, 0.65 * sc, 2.2, 0.7)


## Slats that stand up around `root`'s middle like the sides of a crate, low
## on the camera's side.
func _slats(root: Node3D, r: float, tall: float, life: float) -> void:
	var slat := []
	for side in 4:
		var way := Basis(Vector3.UP, PI / 2.0 * side + 0.35)
		var out := way * Vector3(0, 0, 1)
		for i in 3:
			var big := tall * (0.85 + 0.3 * RiseFx.odd(side * 3 + i)) * (1.0 - 0.62 * maxf(out.z, 0.0))
			slat.append([Transform3D(way * Basis(Vector3.RIGHT, -0.08) * Basis(Vector3.BACK, 0.12 * (RiseFx.odd(side + i * 5) - 0.5)) * Basis.from_scale(Vector3(r * 0.5, big, 0.12)), way * Vector3((i - 1) * r * 0.6, 0, r)), 0.02 * (side + i)])
	RiseFx.up(root, _slat(), CRATE, CRATE_TOP, slat, life, 0.04)


## A crate drawn in light, standing on the deck.
func _frame(root: Node3D, at: Vector3, size: float, life: float, swell: Vector2, turn := 0.35) -> void:
	var spin := Basis(Vector3.UP, turn)
	var c := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]
	var spans := []
	for i in 4:
		var a: Vector3 = spin * c[i] * size
		var b: Vector3 = spin * c[(i + 1) % 4] * size
		var up := Vector3(0, size * 0.95, 0)
		spans.append(PilotFx.span(at + a, at + b, 0.0, 0.18))
		spans.append(PilotFx.span(at + a + up, at + b + up, 0.04, 0.18))
		spans.append(PilotFx.span(at + a, at + a + up, 0.02, 0.18))
	var box := Node3D.new()
	root.add_child(box)
	StrandFx.up(box, StrandFx.line(), CUT, spans, life, {"taper": 0.0})
	box.scale = Vector3(swell.x, 1, swell.x)
	box.create_tween().tween_property(box, "scale", Vector3(swell.y, 1, swell.y), life * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	match rec.ground:
		"gut_hook":
			# First stab: the knife hooks in from the right.
			var f := PilotFx.aimed(root, AbilityFx.aim_dir(ev, u))
			_cuts(f, Vector3(0, 1.0, 1.35), 0.95, 1, 0.4)
		"jump_ship":
			dash(u, rec)


## She leaps with both knives out in front.
func dash(u, rec: Dictionary) -> bool:
	if not rec.ground in ["jump_ship", "breakout"]:
		return false
	var f := PilotFx.dash(u, 0.9)
	if f == null:
		return true
	var trails := []
	for s in [-1.0, 1.0]:
		trails.append([Vector3(s * 0.42, 0.1, 0.55), Vector3(s * 0.22, 0.15, -2.4), 0.34, 0.0])
		trails.append([Vector3(s * 0.3, -0.25, 0.3), Vector3(s * 0.1, 0.1, -1.7), 0.2, 0.0])
	RayFx.light(f, CUT, trails, 60.0, {"flow": 15.0, "foot": 0.03, "tip": 0.7, "taper": 0.7})
	PilotFx.path(f, 0.75, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, TARP[0], TARP[1], [[Vector3(0.15, 0.5, 0), Vector3(0.6, 0.6, 0), 0.8, 0.0], [Vector3(-0.15, 0.3, 0), Vector3(-0.6, 0.3, 0), 0.7, 0.03]], 0.75, 0.42)
		if n % 2 == 0:
			_planks(root, 2, Vector3(0, 0.7, 0), 1.6, 2.6, 0.34), 1.1)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	PilotFx.sparks(f, Color(CUT[1]), Vector3.ZERO, Vector3(0, 0.3, 1), 12, 6.0)
	if rec.ground == "gut_hook":
		TossFx.fling(f, TossFx.shard(), STEEL, Color(CUT[1]), 5, Vector3.ZERO, {"size": 0.2, "out": 2.6, "up": 2.8, "life": 0.6, "heat": 0.8, "deck": -0.95 * sc})
		return
	# Both knives cross on the way in. Jump Ship stamps the mouth shut.
	_cuts(f, Vector3(0, 0.1, 0), 1.15 * sc, 2, 0.45)
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	_planks(feet, 9, Vector3(0, 0.6, 0), 3.0, 4.4, 0.42)
	_tarp(feet, 8, 0.4 * sc, 0.75 * sc, 2.8, 0.8)
	if rec.ground == "jump_ship":
		var gag := StrandFx.sign_of("stowaway_gag", [Vector2(-0.5, 0.5), Vector2(0.5, -0.5)], false)
		var over := Node3D.new()
		root.add_child(over)
		over.global_basis = Basis(Vector3.RIGHT, -0.75)
		StrandFx.up(over, gag, CUT, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.35, 0.3) * sc), 0.08, 0.28], [Transform3D(Basis.from_scale(Vector3(-1.1, 1.1, 1.1) * sc), Vector3(0, 0.35, 0.3) * sc), 0.14, 0.28]], 0.55, {"swell": Vector2(1.9, 1.0), "taper": 0.0})
	else:
		_frame(feet, Vector3(0, 0.05, 0), 1.5 * sc, 0.5, Vector2(0.6, 1.5))


## What her tricks do to whoever is on the other end.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var pe: String = ev.get("pe", "")
	match pe:
		"second_stab":
			var f := PilotFx.aimed(root, target.global_position - u.global_position)
			var deep: bool = target.has_method("is_slowed") and target.is_slowed()
			_cuts(f, Vector3(0, 1.0, 0.15), 1.25 if deep else 1.05, 2, 0.45, PI)
			PilotFx.sparks(f, Color(CUT[2]), Vector3(0, 1.0, 0), Vector3(0, 0.5, 1), 18 if deep else 11, 6.5)
		"stow", "hop":
			# Only her own side sees the crate close over the minion.
			var viewer := Game.viewer_team()
			if viewer < 0 or viewer == u.team:
				_frame(root, Vector3(0, 0.05, 0), 1.2, 0.6, Vector2(1.7, 1.0))
				_tarp(root, 7, 0.3, 0.6, 1.2, 0.7)
		"burst":
			# The minion was never just a minion.
			_planks(root, 18, Vector3(0, 0.6, 0), 3.8, 6.0, 0.55)
			_tarp(root, 13, 0.5, 1.1, 4.0, 1.0)
			_frame(root, Vector3(0, 0.05, 0), 1.3, 0.45, Vector2(0.7, 1.9))
			var rec := FxCatalog.recipe("stowaway:R")
			dash(u, rec)
		"mark":
			# Stamped and crated: light folds shut around the one she wants.
			_slats(root, 0.85, 1.15, 0.85)
			_frame(root, Vector3(0, 0.05, 0), 1.75, 0.6, Vector2(1.7, 1.0))
			_tarp(root, 8, 0.6, 0.7, 1.6)
			PilotFx.sparks(root, Color(CUT[1]), Vector3(0, 1.0, 0), Vector3.ZERO, 12, 4.5)
	return true
