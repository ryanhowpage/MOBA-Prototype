class_name LumenFx
extends FxKit
## Lumen's effects: clean surgical light. Nanites that swarm to a wound,
## crosses that rise off the mended, a halo that comes down over the body, and
## a power sign in the air when everyone restarts. What the kit keeps up
## (abilities/kits/lumen_kit.gd) is drawn here too: beam() and clock(), called
## each frame with the zone. A skin overrides beam_look(), clock_look() or only
## their colors, light() and _tick_color().

const MINT := ["129C7C", "7FFFDA", "FFFFFF"]
const LILAC := ["7A3BD0", "D7A6FF", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/lumen.gdshader")
	grounds = ["triage", "triage_glint", "nanite_mend", "halo_field", "mass_reboot"]
	shapes = ["prism_star"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"triage_glint":
			_flare(root, Vector3(0, 1.0, 0) * sc, 1.5 * sc, 0.35)
		"nanite_mend":
			_swarm(root, 0.9 * sc, 1.7 * sc, 0.7, 26)
			_hoops(root, sc, 2, 0.6)
			_wrap(root, sc, 2, 0.65)
		"halo_field":
			_halo(root, sc, 1.0)
		"mass_reboot":
			# Down for a blink, then everything comes back up.
			_power(root, Vector3(0, 2.7, -0.3) * sc, 1.5 * sc, 1.2)
			RayFx.light(root, MINT, [RayFx.column(Vector3(0, 0, -0.5) * sc, 1.15 * sc, 9.0)], 0.8, {"floor": 1.4 * sc}).power = 0.75
			_swarm(root, 1.5 * sc, 2.4 * sc, 1.0, 36)
		_:
			var reach: float = rec.get("reach", 6.0)
			WaveFx.roll(root, MINT, [[reach, 0.42, 0.0]], 0.75, {"depth": 0.0, "swell": Vector2(0.12, 1.0), "veil": 0.45, "edge": 0.1, "strength": 0.6})
			_swarm(root, 0.8 * sc, 1.3 * sc, 0.6, 16)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mass_reboot":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null else 12.0))
	WaveFx.roll(root, MINT, [[r, 0.8, 0.15], [r, 0.55, 0.32]], 0.9, {"depth": 0.15, "swell": Vector2(0.12, 1.0), "veil": 0.6})


## Nanites: bright specks spinning up around a body.
func _swarm(root: Node3D, r: float, high: float, life: float, count: int) -> void:
	for tone in [MINT, LILAC]:
		var p := AbilityFx.particles(root, {"tex": "dot", "col": Color(tone[1]) * 1.5, "size": 0.09, "amount": count if tone == MINT else count / 3,
			"life": life, "ring": [r * 0.5, r], "pos": Vector3(0, 0.1, 0), "dir": Vector3.UP, "spread": 8.0, "speed": high / life, "once": true})
		p.explosiveness = 0.35
		p.tangential_accel_min = 5.0
		p.tangential_accel_max = 9.0


## Crosses of light that rise off someone mended.
func _crosses(root: Node3D, sc: float, count: int, size: float, life: float) -> void:
	var signs := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		var near := maxf(sin(a), 0.0)
		signs.append([StrandFx.facing(Vector3(cos(a) * 0.85, 0.7 + 0.7 * RiseFx.odd(i * 3 + 2) - 0.3 * near, sin(a) * 0.6) * sc, size * sc * (0.75 + 0.5 * RiseFx.odd(i * 5))), 0.08 * i, 0.15 * sc])
	StrandFx.up(root, _cross(), MINT, signs, life, {"climb": 1.0 * sc, "taper": 0.0, "swell": Vector2(0.4, 1.0)})


## Scan lines that sweep up the body.
func _hoops(root: Node3D, sc: float, count: int, life: float) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 0.1, 0)), 0.12 * i, 0.16 * sc])
	StrandFx.up(root, StrandFx.hoop(), MINT, hoops, life, {"climb": 1.9 * sc / life, "taper": 0.0})


## Nanite threads winding up around the body.
func _wrap(root: Node3D, sc: float, count: int, life: float) -> void:
	var wrap := []
	for i in count:
		wrap.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(0.85, 1.7, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.18 * sc])
	StrandFx.up(root, StrandFx.helix(0.8, 0.5), MINT, wrap, life, {"spin": 5.0, "draw_time": 0.25, "beads": 6.0, "bead_speed": 1.5, "bead_power": 1.0})


## The halo comes down from over the head and stops around the body.
func _halo(root: Node3D, sc: float, life: float) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	ring.position.y = 2.7 * sc
	StrandFx.up(ring, StrandFx.hoop(), MINT, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3.ZERO), 0.0, 0.42 * sc]], life, {"taper": 0.0, "beads": 3.0, "bead_speed": 0.8, "swell": Vector2(0.75, 1.0)})
	StrandFx.up(ring, StrandFx.hoop(), LILAC, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3.ZERO), 0.06, 0.12 * sc]], life, {"taper": 0.0, "swell": Vector2(0.75, 1.0)})
	ring.create_tween().tween_property(ring, "position:y", 0.95 * sc, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# What it wraps around them on the way down.
	var veil := []
	for i in 10:
		var a := TAU * i / 10.0
		veil.append([Vector3(cos(a) * 1.05, 2.3 - 0.5 * maxf(sin(a), 0.0), sin(a) * 1.05) * sc, Vector3(0, -2.1 + 0.5 * maxf(sin(a), 0.0), 0) * sc, 0.2 * sc, 0.1])
	RayFx.light(root, MINT, veil, life * 0.7, {"tip": 0.6}).power = 0.5


## The power sign, standing in the air: a broken ring with a bar through the gap.
func _power(root: Node3D, at: Vector3, size: float, life: float) -> void:
	StrandFx.up(root, _switch(), MINT, [[StrandFx.facing(at, size), 0.0, 0.26 * size]], life, {"taper": 0.0, "draw_time": 0.25, "swell": Vector2(1.0, 1.1)})
	StrandFx.up(root, StrandFx.line(), LILAC, [[StrandFx.facing(at + Vector3(0, 0.12 * size, -0.08 * size), size * 0.62), 0.14, 0.24 * size]], life - 0.14, {"taper": 0.2})


## A star of light: long and short rays from one point.
func _flare(root: Node3D, at: Vector3, size: float, life: float) -> void:
	var rays := []
	for i in 8:
		var a := PI / 4.0 * i
		# Laid in the plane that faces the camera.
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		rays.append([at, way * size * (1.0 if i % 2 == 0 else 0.5), size * 0.22, 0.0])
	RayFx.light(root, MINT, rays, life, {"tip": 0.9, "taper": 0.8})
	AbilityFx.flash(root, at, Color(LILAC[1]), size * 0.9, life * 0.7)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"halo_field":
			_halo(root, sc, 1.3)
			_crosses(root, sc, 2, 0.4, 0.8)
		"mass_reboot":
			_power(root, Vector3(0, 2.6, -0.1) * sc, 1.0 * sc, 1.2)
			_hoops(root, sc, 4, 0.7)
			_crosses(root, sc, 5, 0.5, 1.1)
			RayFx.light(root, MINT, [[Vector3(0, 0, -0.2), Vector3(0, 4.5 * sc, 0), 1.2 * sc]], 0.7, {"floor": 0.9 * sc}).power = 0.8
		"nanite_mend":
			# Once a second while the beam holds.
			_swarm(root, 0.95 * sc, 1.9 * sc, 0.8, 22)
			_crosses(root, sc, 3, 0.5, 0.9)
			_wrap(root, sc, 2, 0.9)
		_:
			_swarm(root, 0.6 * sc, 1.3 * sc, 0.6, 10)
			_crosses(root, sc, 1, 0.38, 0.7)
	if rec.ground == "halo_field" and AbilityFx._ok(src) and src != u:
		var stream := StrandFx.cord(src, u, 0.6, MINT, [], 0.3)
		if stream != null:
			for l in stream.lines:
				l.mat.set_shader_parameter("beads", 9.0)
				l.mat.set_shader_parameter("bead_speed", 4.0)
				l.mat.set_shader_parameter("bead_power", 1.3)
				l.mat.set_shader_parameter("wisp", 0.6)
	return true


## Glint: a star of light with a comet's tail.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	node.add_child(AbilityFx.sprite(Color(1.5, 1.6, 1.6), w * 0.9, "dot", Vector3.ZERO))
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3.BACK
	spin.rate = 3.0
	node.add_child(spin)
	for tone in 2:
		var rays := []
		for i in 4:
			var a := PI / 2.0 * i + PI / 4.0 * tone
			rays.append([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * w * (1.5 if tone == 0 else 0.85), w * 0.42, 0.0])
		RayFx.light(spin, MINT if tone == 0 else LILAC, rays, 60.0, {"tip": 0.9, "taper": 0.8})
	RayFx.light(node, MINT, [[Vector3.ZERO, Vector3(0, 0, -w * 4.2), w * 0.8, 0.0], [Vector3(0, w * 0.2, 0), Vector3(0, 0, -w * 3.0), w * 0.3, 0.0]], 60.0, {"tip": 0.9, "taper": 0.7, "flow": 5.0})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "triage_glint":
		_flare(root, Vector3.ZERO, 1.9 * sc, 0.45)
		StrandFx.up(root, StrandFx.hoop(), LILAC, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, -0.5 * sc, 0)), 0.0, 0.2 * sc]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


# ------------------------------------------------------ what the kit keeps up

## The look of zone `z` in the effects of the skin its Lumen wears.
static func _of_zone(z: KitZone, key: String) -> FxKit:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe(key, "", z))
	return FxKit.script_for(z.get_meta("rec"))


static func beam(z: LumenKit.Beam, delta: float) -> void:
	_of_zone(z, "lumen:W").beam_look(z, delta)
	SkinKit.painting = null


static func clock(z: LumenKit.Clock, delta: float) -> void:
	_of_zone(z, "lumen:R").clock_look(z, delta)
	SkinKit.painting = null


## The light Nanite Mend's beam is made of.
func light() -> Array:
	return MINT


## The strokes and the hand of Mass Reboot's clock.
func _tick_color() -> Color:
	return Color(MINT[1])


## Nanite Mend: a cord of light with nanites running down it, and under it a
## strip on the deck in the team's color, as wide as what cuts it.
func beam_look(z: LumenKit.Beam, _delta: float) -> void:
	var look: Dictionary = z.get_meta("look", {})
	var tied: bool = AbilityFx._ok(z.caster) and AbilityFx._ok(z.host) and z.caster != z.host
	if look.get("on") != z.host:
		if look.has("cord") and is_instance_valid(look.cord):
			look.cord.queue_free()
		look.on = z.host
		look.erase("cord")
		if tied:
			look.cord = StrandFx.cord(z.caster, z.host, 600.0, light(), [], 0.55)
			if look.cord != null:
				var cord: WeakRef = weakref(look.cord)
				z.tree_exiting.connect(func() -> void:
					if cord.get_ref() != null:
						cord.get_ref().queue_free())
				for l in look.cord.lines:
					l.mat.set_shader_parameter("beads", 10.0)
					l.mat.set_shader_parameter("bead_speed", 3.0)
					l.mat.set_shader_parameter("bead_power", 1.4)
		if not look.has("strip"):
			look.strip = _strip(z, Color(Game.team_color(z.team), 0.55))
	look.strip.visible = tied
	if tied:
		var from: Vector3 = z.caster.global_position
		var to: Vector3 = z.host.global_position
		var span := Game.flat_dist(from, to)
		look.strip.global_transform = Transform3D(Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z)) * Basis.from_scale(Vector3(z.radius * 2.0, 1.0, maxf(span, 0.01))), Vector3((from.x + to.x) * 0.5, 0.06, (from.z + to.z) * 0.5))
	z.set_meta("look", look)


static func _strip(root: Node3D, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PlaneMesh.new()
	mi.mesh.size = Vector2.ONE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _flat(col)
	mi.top_level = true
	root.add_child(mi)
	return mi


static func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


## Mass Reboot: a clock on the ally's left, where what helps them hangs, clear
## of the health bar. Its face is soft light, not a plate. Its twelve strokes go
## out one by one until it ends. Someone who collapsed has a cross on it, and
## the light that will lift them winds up round the body.
func clock_look(z: LumenKit.Clock, _delta: float) -> void:
	if z.host == null:
		return
	var sc := AbilityFx._scale(z.host)
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var face := Node3D.new()
		face.position = Vector3(-1.15, 1.35, 0.35) * sc
		face.basis = Basis(Vector3.RIGHT, -0.6)
		z.add_child(face)
		face.add_child(AbilityFx.sprite(Color(_tick_color(), 0.35), 1.5, "dot", Vector3(0, 0, -0.06)))
		StrandFx.up(face, StrandFx.hoop(), light(), [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.58)), 0.0, 0.14]], z.left + 0.2, {"taper": 0.0, "beads": 3.0, "bead_speed": 0.8})
		look.strokes = []
		var lit := _flat(_tick_color())
		for i in 12:
			var a := TAU * (i + 0.5) / 12.0
			look.strokes.append(_stroke(face, Vector2(0.09, 0.2), Vector3(sin(a), cos(a), 0) * 0.42, -a, lit))
		look.hand = Node3D.new()
		face.add_child(look.hand)
		_stroke(look.hand, Vector2(0.06, 0.28), Vector3(0, 0.13, 0.01), 0.0, _flat(Color.WHITE))
		look.face = face
		z.set_meta("look", look)
	var gone := clampf(1.0 - z.left / maxf(z.total, 0.1), 0.0, 1.0)
	for i in 12:
		look.strokes[i].visible = gone * 12.0 < i + 1
	look.hand.rotation.z = -TAU * gone
	look.face.scale = Vector3.ONE * 0.72 * sc * clampf((z.total - z.left) / 0.15, 0.05, 1.0)
	if z.info.get("d", 0) == 1 and not look.has("down"):
		look.down = true
		look.hand.visible = false
		var cross := Node3D.new()
		look.face.add_child(cross)
		for turn in 2:
			_stroke(cross, Vector2(0.13, 0.42), Vector3(0, 0, 0.01), PI / 2.0 * turn, _flat(Color.WHITE))
		StrandFx.up(z, StrandFx.helix(2.0, 0.6), light(), [[Transform3D(Basis.from_scale(Vector3(1.0, 1.6, 1.0) * sc), Vector3(0, 0.1, 0)), 0.0, 0.2 * sc]], maxf(z.left, 0.2) + 0.3,
			{"draw_time": maxf(z.left, 0.1), "spin": 2.0, "beads": 4.0, "bead_speed": 1.0})


static func _stroke(root: Node3D, size: Vector2, at: Vector3, turn: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = at
	mi.rotation.z = turn
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	var glow := light()
	match what:
		"bounce":
			_flare(root, Vector3(0, 1.0, 0), 1.1, 0.35)
			var way := Vector3(ev.get("px", 0.0), 0, ev.get("pz", 1.0))
			RayFx.light(root, glow, [[Vector3(0, 1.0, 0), way * 2.2, 0.3, 0.0]], 0.3, {"tip": 0.9, "taper": 0.8})
		"snap":
			# The beam is cut: its light sprays out where they stand.
			_flare(root, Vector3(0, 1.0, 0), 1.3, 0.35)
			AbilityFx.particles(root, {"tex": "dot", "col": Color(glow[1]) * 1.4, "pos": Vector3(0, 1.0, 0), "sphere": 0.2, "amount": 18, "life": 0.6, "speed": 3.0, "spread": 180.0,
				"gravity": Vector3(0, -5, 0), "size": 0.1, "once": true})
		"collapse":
			# Everything about them goes dark, falling to the deck.
			StrandFx.up(root, StrandFx.hoop(), glow, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0)), Vector3(0, 1.9, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2)), Vector3(0, 1.3, 0)), 0.08, 0.22]], 0.5, {"climb": -3.0, "taper": 0.0})
			AbilityFx.particles(root, {"tex": "dot", "col": Color(LILAC[1]) * 1.3, "pos": Vector3(0, 1.4, 0), "sphere": 0.5, "amount": 16, "life": 0.7, "speed": 0.8, "dir": Vector3.DOWN, "spread": 40.0,
				"gravity": Vector3(0, -6, 0), "size": 0.1, "once": true})
		"reboot":
			WaveFx.roll(root, glow, [[7.0, 0.7, 0.0], [7.0, 0.45, 0.14]], 0.7, {"depth": 0.1, "swell": Vector2(0.12, 1.0), "veil": 0.6})


# ------------------------------------------------------------------ signs

static var _signs := {}


## The outline of a medical cross, one unit wide.
static func _cross() -> ArrayMesh:
	const A := 0.17
	const B := 0.5
	return StrandFx.sign_of("lumen_cross", [Vector2(-A, -B), Vector2(A, -B), Vector2(A, -A), Vector2(B, -A), Vector2(B, A), Vector2(A, A),
		Vector2(A, B), Vector2(-A, B), Vector2(-A, A), Vector2(-B, A), Vector2(-B, -A), Vector2(-A, -A)])


## The ring of a power sign, open at the top.
static func _switch() -> ArrayMesh:
	if not _signs.has("switch"):
		var pts := []
		for i in 33:
			var a := PI / 2.0 + 0.6 + (TAU - 1.2) * i / 32.0
			pts.append(Vector3(cos(a), sin(a), 0) * 0.5)
		_signs["switch"] = StrandFx.strip(pts)
	return _signs["switch"]


## Basic attack: a needle of light from the eye, a twinkle at its point.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	RayFx.light(node, MINT, [[Vector3(0, 0, 0.3), Vector3(0, 0, -1.6), 0.26, 0.0]], HandShots.FLIGHT, {"foot": 0.02, "tip": 0.6, "taper": 0.5, "flow": 14.0, "boil": 0.2})
	RayFx.light(node, LILAC, [[Vector3(0, 0, 0.1), Vector3(0.0, 0, -1.0), 0.42, 0.0]], HandShots.FLIGHT, {"foot": 0.1, "tip": 0.8, "taper": 0.8, "boil": 0.4})
	var rays := []
	for i in 4:
		var a := PI / 2.0 * i
		rays.append([Vector3(0, 0, 0.3), Vector3(cos(a), sin(a), 0) * 0.3, 0.1, 0.0])
	RayFx.light(HandShots.spinner(node, 5.0), MINT, rays, HandShots.FLIGHT, {"tip": 0.9, "taper": 0.8, "boil": 0.1})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, MINT, 0.3, 0.22, 0.06)
	HandShots.hoop(f, LILAC, 0.2, 0.22, 0.22, 0.09, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_flare(root, Vector3.ZERO, 0.75, 0.28)
	HandShots.hoop(root, LILAC, 0.36, 0.28, 0.0, 0.1)
