class_name PracticeDeck
extends RefCounted
## The Practice Range's own Lit Hull dressing (core/practice_range.gd) and
## the training dummies' bodies (entities/training_dummy.gd). Presentation
## only: nothing here collides, blocks or simulates.
##
## The deck keeps the Spire's hull floor and lane strip, and adds:
## - a docking pad at each end: a trim rim, a matte inset disc, six lit pips
##   and the team ring (no turret);
## - a firing line under the dummy row and a range ruler down each side of
##   the deck (a tick every meter, a long tick and a number every 5 m,
##   counted from the firing line), so ability reach can be read at a glance.
##
## Every dummy is a training mannequin on a hex base: a post, a torso with a
## lit target on its chest, shoulders and a head with a visor in the kind's
## color, plus one piece that says what it does: anchor clamps (Stationary),
## a sled on skids (Moving), a riot shield (Shielded), med canisters and a
## cross (Healing), raised fists (Fights back).

## How far the ruler runs from the firing line (m).
const RULER_LENGTH := 20
## Ruler tick colors: minor and major.
const TICK := Color("9FB3CC")
const TICK_MAJOR := Color("E8ECF4")


# --------------------------------------------------------------- the deck

## The deck markings: the firing line and both rulers. `row_x` is the
## dummies' X, `row_half` the half-length of their row along Z, and `toward`
## the X direction from the row to the player (-1 or 1).
static func markings(parent: Node3D, row_x: float, row_half: float, toward := -1.0) -> void:
	var root := Node3D.new()
	root.name = "PracticeDeck"
	parent.add_child(root)
	_firing_line(root, row_x, row_half)
	# Clear of the Moving dummy's strafe at either end of the row.
	var side := minf(row_half + TrainingDummy.STRAFE_DISTANCE + 1.2, Game.map_half.y - 1.6)
	for z in [-side, side]:
		_ruler(root, row_x, z, toward)


## A docking pad at `pos` for team `t`: flat (a unit's feet stand on it).
static func pad(parent: Node3D, pos: Vector3, t: int) -> Node3D:
	var look: Array = PropLook.GEAR
	var col := Game.team_color(t)
	var r := Champion.FOUNTAIN_RADIUS
	var root := Node3D.new()
	root.name = "Pad%d" % t
	parent.add_child(root)
	root.position = Vector3(pos.x, 0.0, pos.z)
	var rim := PropLook.part(root, PropLook.cyl(r + 0.35, r + 0.5, 0.05, 48), PropLook.trim(look[1], look[3]), Vector3(0, 0.025, 0), Vector3.ZERO, false)
	rim.set_meta("sharp", true)
	var disc := PropLook.part(root, PropLook.cyl(r + 0.05, r + 0.05, 0.06, 48), PropLook.body(MapLook.DECK.darkened(0.12), 0.0), Vector3(0, 0.03, 0), Vector3.ZERO, false)
	disc.set_meta("sharp", true)
	# An inner trim ring, six lit pips on the rim, a hex plate in the middle.
	var inner := PropLook.part(root, PropLook.cyl(r * 0.58, r * 0.58, 0.07, 48), PropLook.trim(look[1].lightened(0.1), look[3]), Vector3(0, 0.035, 0), Vector3.ZERO, false)
	inner.set_meta("sharp", true)
	PropLook.part(root, PropLook.cyl(r * 0.55, r * 0.55, 0.075, 48), PropLook.body(MapLook.DECK.darkened(0.12), 0.0), Vector3(0, 0.036, 0), Vector3.ZERO, false).set_meta("sharp", true)
	var pip := PropLook.light(col)
	for i in 6:
		var a := TAU * i / 6.0
		PropLook.part(root, PropLook.box(Vector3(0.18, 0.04, 0.32)), pip,
			Vector3(sin(a), 0.06, cos(a)) * Vector3(r + 0.42, 1, r + 0.42), Vector3(0, rad_to_deg(a), 0), false)
	var hex := PropLook.part(root, PropLook.cyl(0.9, 1.0, 0.07, 6), PropLook.trim(look[1].lightened(0.15), look[3]), Vector3(0, 0.04, 0), Vector3.ZERO, false)
	hex.set_meta("sharp", true)
	# Above the rim's top face (y 0.05) so the team color isn't buried in it.
	var ring := ArtDirection.team_ring(t, col, r + 0.15)
	ring.position.y = 0.065
	root.add_child(ring)
	return root


## A thin dim strip along Z under the dummy row, with end caps.
static func _firing_line(parent: Node3D, x: float, half: float) -> void:
	var len := half * 2.0 + 3.0
	var strip := PropLook.part(parent, PropLook.box(Vector3(0.08, 0.02, len)), PropLook.light(TICK.darkened(0.35), PropLook.DIM_ENERGY), Vector3(x, 0.02, 0), Vector3.ZERO, false)
	strip.name = "FiringLine"
	var cap := PropLook.trim(PropLook.GEAR[1], PropLook.GEAR[3])
	for s in [-1.0, 1.0]:
		var c := PropLook.part(parent, PropLook.box(Vector3(0.6, 0.04, 0.2)), cap, Vector3(x, 0.02, s * len * 0.5), Vector3.ZERO, false)
		c.set_meta("sharp", true)


## A range ruler at `z`, running RULER_LENGTH m from `x0` toward the player.
static func _ruler(parent: Node3D, x0: float, z: float, toward: float) -> void:
	var minor := PropLook.light(TICK, PropLook.DIM_ENERGY * 2.0)
	var major := PropLook.light(TICK_MAJOR, PropLook.LIGHT_ENERGY * 0.6)
	# The rail the ticks hang off (on the side away from the row's middle).
	var out := signf(z)
	var rail := PropLook.part(parent, PropLook.box(Vector3(RULER_LENGTH, 0.02, 0.05)), minor,
		Vector3(x0 + toward * RULER_LENGTH * 0.5, 0.02, z + out * 0.45), Vector3.ZERO, false)
	rail.name = "RulerRail"
	for m in range(0, RULER_LENGTH + 1):
		var big := m % 5 == 0
		var depth := 0.9 if big else 0.4
		var x := x0 + toward * m
		# Ticks stand a hair above the rail so their tops don't z-fight it.
		PropLook.part(parent, PropLook.box(Vector3(0.07 if big else 0.05, 0.026, depth)), major if big else minor,
			Vector3(x, 0.023, z + out * (0.45 - depth * 0.5)), Vector3.ZERO, false)
		if big and m > 0:
			var lbl := Label3D.new()
			lbl.text = "%d m" % m
			lbl.font_size = 64
			lbl.pixel_size = 0.011
			lbl.modulate = Color(TICK_MAJOR, 0.85)
			lbl.outline_size = 10
			lbl.outline_modulate = Color(ArtDirection.INK, 0.8)
			lbl.shaded = false
			lbl.double_sided = false
			# Lying flat, readable from the default camera (looking toward -Z).
			lbl.rotation_degrees = Vector3(-90, 0, 0)
			lbl.position = Vector3(x, 0.03, z + out * 1.4)
			lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(lbl)


# --------------------------------------------------------------- dummies

## Builds a training mannequin of `kind` (TrainingDummy.Kind) tinted `tint`
## under `parent` (the dummy itself; +Z is its front). Returns the model.
static func dummy(parent: Node3D, kind: int, tint: Color) -> Node3D:
	var look: Array = PropLook.GEAR
	var root := Node3D.new()
	root.name = "DummyModel"
	parent.add_child(root)
	var paint := PropLook.body(look[0].lerp(tint, 0.22).darkened(0.08), look[3])
	var paint2 := PropLook.body(look[1].lerp(tint, 0.12).lightened(0.12), look[3])
	var trim := PropLook.trim(look[1], look[3])
	var lit := PropLook.light(tint)

	# Hex base with three lit pips, the post and the hip ring.
	PropLook.part(root, PropLook.cyl(0.72, 0.82, 0.18, 6), trim, Vector3(0, 0.09, 0)).set_meta("sharp", true)
	PropLook.part(root, PropLook.cyl(0.5, 0.6, 0.08, 6), paint2, Vector3(0, 0.22, 0)).set_meta("sharp", true)
	for i in 3:
		var a := TAU * (i + 0.5) / 3.0
		PropLook.part(root, PropLook.box(Vector3(0.14, 0.05, 0.08)), lit, Vector3(sin(a) * 0.74, 0.16, cos(a) * 0.74), Vector3(0, rad_to_deg(a), 0), false)
	PropLook.part(root, PropLook.cyl(0.11, 0.14, 0.95, 12), trim, Vector3(0, 0.7, 0))
	PropLook.part(root, PropLook.cyl(0.3, 0.26, 0.14, 16), trim, Vector3(0, 1.14, 0))

	# Torso with the lit target on its chest.
	PropLook.part(root, PropLook.box(Vector3(0.86, 0.78, 0.48)), paint, Vector3(0, 1.58, 0))
	PropLook.part(root, PropLook.box(Vector3(0.62, 0.16, 0.5)), paint2, Vector3(0, 1.22, 0))
	_target(root, Vector3(0, 1.6, 0.25), tint, paint2)
	for s in [-1.0, 1.0]:
		PropLook.part(root, PropLook.ball(0.2, 16), paint2, Vector3(s * 0.5, 1.9, 0))

	# Neck, head and visor.
	PropLook.part(root, PropLook.cyl(0.1, 0.12, 0.14, 12), trim, Vector3(0, 2.04, 0))
	PropLook.part(root, PropLook.box(Vector3(0.42, 0.38, 0.4)), paint, Vector3(0, 2.28, 0))
	PropLook.part(root, PropLook.box(Vector3(0.32, 0.08, 0.04)), lit, Vector3(0, 2.3, 0.2), Vector3.ZERO, false)

	match kind:
		TrainingDummy.Kind.STATIONARY:
			_anchors(root, trim, lit)
		TrainingDummy.Kind.MOVING:
			_sled(root, trim, lit)
		TrainingDummy.Kind.SHIELDED:
			_shield(root, trim, paint2, tint)
		TrainingDummy.Kind.HEALING:
			_med(root, trim, lit)
		TrainingDummy.Kind.FIGHTER:
			_fists(root, trim, paint2, lit)
	PropLook.soften(root, look[2])
	return root


## The chest target: a lit ring, a painted face and a lit bull's-eye.
static func _target(root: Node3D, at: Vector3, tint: Color, face: Material) -> void:
	var rot := Vector3(90, 0, 0)
	PropLook.part(root, PropLook.cyl(0.27, 0.27, 0.03, 24), PropLook.light(tint), at, rot, false).set_meta("sharp", true)
	PropLook.part(root, PropLook.cyl(0.2, 0.2, 0.03, 24), face, at + Vector3(0, 0, 0.012), rot, false).set_meta("sharp", true)
	PropLook.part(root, PropLook.cyl(0.08, 0.08, 0.03, 16), PropLook.light(tint), at + Vector3(0, 0, 0.024), rot, false).set_meta("sharp", true)


## A cylinder strut from `a` to `b` (radius `r`).
static func _strut(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := PropLook.part(root, PropLook.cyl(r, r, a.distance_to(b), 10), mat, (a + b) * 0.5)
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		mi.quaternion = Quaternion(Vector3.UP, dir)
	return mi


## Stationary: three bolted clamps pinning the base to the deck.
static func _anchors(root: Node3D, trim: Material, lit: Material) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		PropLook.part(root, PropLook.box(Vector3(0.26, 0.12, 0.5)), trim, d * 0.85 + Vector3(0, 0.06, 0), Vector3(0, rad_to_deg(a), 0))
		PropLook.part(root, PropLook.cyl(0.06, 0.06, 0.06, 8), lit, d * 1.0 + Vector3(0, 0.14, 0), Vector3.ZERO, false)


## Moving: skids along its strafe axis (local X) with lit chevrons.
static func _sled(root: Node3D, trim: Material, lit: Material) -> void:
	for z in [-0.48, 0.48]:
		PropLook.part(root, PropLook.box(Vector3(1.8, 0.1, 0.16)), trim, Vector3(0, 0.05, z))
		for x in [-0.95, 0.95]:
			PropLook.part(root, PropLook.box(Vector3(0.12, 0.06, 0.2)), lit, Vector3(x, 0.08, z), Vector3(0, 0, 0), false)
	# Wheel hubs at each end.
	for x in [-0.72, 0.72]:
		PropLook.part(root, PropLook.cyl(0.14, 0.14, 1.1, 12), trim, Vector3(x, 0.12, 0), Vector3(90, 0, 0))


## Shielded: a framed riot shield on its left arm, lit panel facing out.
static func _shield(root: Node3D, trim: Material, paint2: Material, tint: Color) -> void:
	_strut(root, Vector3(-0.5, 1.88, 0), Vector3(-0.66, 1.5, 0.22), 0.08, trim)
	PropLook.part(root, PropLook.box(Vector3(0.1, 1.15, 0.78)), paint2, Vector3(-0.72, 1.45, 0.32), Vector3(0, -25, 0))
	PropLook.part(root, PropLook.box(Vector3(0.04, 0.95, 0.6)), PropLook.light(tint, 1.1), Vector3(-0.66, 1.45, 0.36), Vector3(0, -25, 0), false)
	_strut(root, Vector3(0.5, 1.88, 0), Vector3(0.58, 1.3, 0.05), 0.08, trim)


## Healing: two med canisters on its back with lit windows, a cross on top.
static func _med(root: Node3D, trim: Material, lit: Material) -> void:
	for x in [-0.2, 0.2]:
		PropLook.part(root, PropLook.cyl(0.13, 0.13, 0.62, 14), trim, Vector3(x, 1.6, -0.36))
		PropLook.part(root, PropLook.cyl(0.135, 0.135, 0.3, 14), lit, Vector3(x, 1.6, -0.36), Vector3.ZERO, false)
	PropLook.part(root, PropLook.box(Vector3(0.26, 0.07, 0.08)), lit, Vector3(0, 2.52, 0), Vector3.ZERO, false)
	PropLook.part(root, PropLook.box(Vector3(0.08, 0.07, 0.26)), lit, Vector3(0, 2.52, 0), Vector3.ZERO, false)


## Fights back: arms up in a guard, padded fists, a lit stripe on each.
static func _fists(root: Node3D, trim: Material, pad: Material, lit: Material) -> void:
	for s in [-1.0, 1.0]:
		var shoulder := Vector3(s * 0.5, 1.88, 0)
		var elbow := Vector3(s * 0.62, 1.5, 0.22)
		var fist := Vector3(s * 0.32, 1.9, 0.5)
		_strut(root, shoulder, elbow, 0.08, trim)
		_strut(root, elbow, fist, 0.07, trim)
		PropLook.part(root, PropLook.ball(0.17, 16), pad, fist)
		PropLook.part(root, PropLook.box(Vector3(0.22, 0.05, 0.05)), lit, fist + Vector3(0, 0.02, 0.15), Vector3.ZERO, false)
