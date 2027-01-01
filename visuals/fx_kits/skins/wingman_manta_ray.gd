extends "res://visuals/fx_kits/wingman.gd"
## Manta Ray (Wingman): slow curling trails of water, bubbles, a cloud of
## silver fish for Foil Cloud and small mantas for Scramble. Every width, range
## and time is Wingman's own.

const Wing := preload("res://visuals/fx_kits/skins/wing.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
## Clear shallow water: [deep, lit, foam], and the same as light.
const WATER := [Color("2F6A70"), Color("9BDCD2"), Color("F6FFFB")]
const GLINT := ["3E8C86", "A6EBDD", "FAFFFC"]
const PEARL := Color("F4EFDF")
const SILVER := [Color("A9B7BE"), Color("FFFFFF")]
const MIST := [Color("5E7D80"), Color("DDF1EC")]


## Rings that run out over still water: [radius, delay].
static func _ripples(root: Node3D, rows: Array, life: float, y := 0.08, width := 0.11) -> void:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(r[0], 1, r[0])), Vector3(0, y, 0)), r[1], width])
	StrandFx.up(root, StrandFx.hoop(), GLINT, out, life, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "strength": 0.8})


## Two threads of water that curl up round a body.
static func _curls(root: Node3D, r: float, tall: float, life: float, turns := 1.4) -> void:
	var out := []
	for i in 2:
		out.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.08 * i, 0.17])
	StrandFx.up(root, StrandFx.helix(turns, 0.55), GLINT, out, life, {"spin": 1.8, "draw_time": life * 0.5, "wisp": 0.35, "climb": 0.4})


## A shell pops: a small ring, drops and three bubbles.
func _flash(root: Node3D, at: Vector3, way: Vector3, big: float) -> void:
	SkinKit.painting = null
	var dir := way.normalized()
	var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	StrandFx.up(root, StrandFx.hoop(), GLINT, [[Transform3D(turned * Basis.from_scale(Vector3.ONE * 0.30 * big), at + dir * 0.12), 0.0, 0.10]], 0.25, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	PilotFx.sparks(root, WATER[2], at, way, 5, 3.6, 0.10 * big)
	AbilityFx.particles(root, {"tex": "ring", "col": Color(GLINT[2], 0.9), "pos": at, "amount": 4, "life": 0.6, "speed": 1.6, "dir": dir + Vector3.UP * 0.5, "spread": 28.0, "size": 0.12 * big, "gravity": Vector3(0, 1.6, 0), "once": true})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"marker":
			_ripples(root, [[0.95 * sc, 0.0], [0.65 * sc, 0.07]], 0.5)
			Sea.bubbles(root, Color(GLINT[2]), 6, 0.5 * sc, 1.0 * sc, 0.6, 0.11)
		"foil":
			# The shoal bursts out from under the wings.
			Sea.splash(root, WATER, Vector3(0, 0.5, 0) * sc, 0.8 * sc, 14)
			TossFx.fling(root, Sea.fish(), SILVER[0], SILVER[1], 14, Vector3(0, 1.0, 0) * sc, {"size": 0.36 * sc, "out": 3.2, "up": 2.6, "life": 0.9, "heat": 0.5, "metal": 0.5, "spin": 4.0, "gravity": 5.0})
			Sea.bubbles(root, Color(GLINT[2]), 12, 0.9 * sc, 1.8 * sc, 0.9)
		"formation":
			_curls(root, 0.95 * sc, 1.7 * sc, 0.8)
			_ripples(root, [[1.2 * sc, 0.0], [0.85 * sc, 0.08], [0.5 * sc, 0.16]], 0.6)
			Sea.bubbles(root, Color(GLINT[2]), 9, 0.7 * sc, 1.4 * sc, 0.8)
		"scramble":
			# The deck is a shallow for a moment, and it lifts.
			Sea.pool(root, WATER, 2.1 * sc, 1.2, {"spread": 0.5, "thick": 0.35})
			TideFx.wave(root, WATER, 0.5 * sc, 2.1 * sc, 0.6 * sc, 0.9, {"swirl": 1.0, "thick": 0.6})
			_curls(root, 1.05 * sc, 3.6 * sc, 1.0, 2.0)
			Sea.bubbles(root, Color(GLINT[2]), 18, 1.2 * sc, 2.8 * sc, 1.1, 0.17)
		_:
			_flash(root, Vector3(0, 1.0, 0.8) * sc, Vector3(0, 0.6, 0.8), sc)


## Marker Burst: both shells pop for as long as the line lasts.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "marker":
		return
	var sc := AbilityFx._scale(u)
	var f := PilotFx.aimed(root, AbilityFx.aim_dir(ev, u))
	PilotFx.beat(f, 0.09, 0.3, 0.5, func(at: Node3D, n: int) -> void:
		_flash(at, Vector3((1.0 if n % 2 == 0 else -1.0) * 0.6, 0.80, 0.85) * sc, Vector3(0, 0, 1), 1.0))


## Form Up: two slow curls of water peel off the wing tips behind him.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := PilotFx.dash(u, 1.0)
	if f != null:
		HandShots.threads(f, GLINT, 2, 0.95, 2.8, 0.20, {"wriggle": 0.22, "wriggle_size": 0.8, "wisp": 0.4})
		AbilityFx.particles(f, {"tex": "ring", "col": Color(GLINT[2], 0.85), "sphere": 0.6, "amount": 16, "life": 0.9, "speed": 0.4, "dir": Vector3.UP, "spread": 60.0, "size": 0.14, "world": true})
	return true


## The burst in flight: a jet of water with a curl wound round it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	RayFx.light(node, GLINT, [[Vector3(0, 0, 0.35), Vector3(0, 0, -2.6), w * 0.72, 0.0], [Vector3(0, 0, 0.5), Vector3(0, 0, -1.2), w * 0.34, 0.0]], 60.0, {"flow": 12.0, "foot": 0.5, "tip": 0.0, "taper": 0.7})
	StrandFx.up(node, StrandFx.helix(2.2, 0.5), GLINT, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(w * 0.5, 2.9, w * 0.5)), Vector3(0, 0, 0.3)), 0.0, 0.15], [Transform3D(HandShots.BACK * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(w * 0.5, 2.9, w * 0.5)), Vector3(0, 0, 0.3)), 0.0, 0.10]], 60.0, {"spin": 9.0, "wisp": 0.3})
	AbilityFx.particles(node, {"tex": "ring", "col": Color(GLINT[2], 0.9), "sphere": 0.18, "amount": 14, "life": 0.6, "speed": 0.5, "dir": Vector3.UP, "spread": 70.0, "size": 0.13, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "marker":
		return
	SkinKit.painting = null
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = (u.global_position - src.global_position) * Vector3(1, 0, 1)
	var f := PilotFx.aimed(root, way)
	Sea.splash(f, WATER, Vector3(0, -0.2, 0), 0.75 * sc, 14)
	StrandFx.up(f, StrandFx.hoop(), GLINT, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3.ZERO), 0.0, 0.14], [Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0, 0, 0.5)), 0.06, 0.11]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	Sea.bubbles(f, Color(GLINT[2]), 7, 0.5 * sc, 1.0 * sc, 0.6, 0.13)


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	_curls(root, 0.8 * sc, 1.6 * sc, 0.7)
	_ripples(root, [[0.95 * sc, 0.0], [0.6 * sc, 0.08]], 0.55)
	Sea.bubbles(root, Color(GLINT[2]), 9, 0.8 * sc, 1.5 * sc, 0.8)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	match what:
		"passive":
			_cover(ev, u, target, root)
		"e_land":
			_ripples(root, [[1.0, 0.0], [0.65, 0.08]], 0.55)
			Sea.bubbles(root, Color(GLINT[2]), 7, 0.7, 1.2, 0.7)
		"e_break":
			Sea.splash(root, WATER, Vector3(0, 0.4, 0), 0.7, 12)
		"paid":
			# The ring of water snaps shut on the mark.
			StrandFx.up(root, StrandFx.hoop(), GLINT, [[Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), 0.0, 0.18]], 0.3, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
			Sea.splash(root, WATER, Vector3(0, 0.9, 0), 0.7, 16)
			_ripples(root, [[1.3, 0.0]], 0.4, 1.0)
		"miss":
			# The shot is off chasing fish.
			TossFx.fling(root, Sea.fish(), SILVER[0], SILVER[1], 6, Vector3(0, 1.2, 0), {"size": 0.32, "out": 3.2, "up": 1.8, "life": 0.7, "heat": 0.5, "metal": 0.5, "spin": 5.0})
			Sea.bubbles(root, Color(GLINT[2]), 5, 0.6, 1.0, 0.6)
		"block":
			Sea.splash(root, WATER, Vector3(0, 1.0, 0), 0.9, 16)
			_ripples(root, [[1.4, 0.0], [0.9, 0.06]], 0.4, 1.1)


## Cover Fire: a thin jet of water, from his shell or from the manta over an ally.
func _cover(ev: Dictionary, u, target, root: Node3D) -> void:
	super(ev, u, target, root)
	if target != null:
		Sea.splash(root, WATER, Vector3(0, 0.9, 0), 0.45, 8)


func shot_landed(root: Node3D, _rec: Dictionary, _u) -> bool:
	SkinKit.painting = null
	PilotFx.sparks(root, WATER[2], Vector3.ZERO, Vector3.UP, 8, 3.8, 0.12)
	StrandFx.up(root, StrandFx.hoop(), GLINT, [[Transform3D(Basis(Vector3.RIGHT, 0.75) * Basis.from_scale(Vector3.ONE * 0.45), Vector3.ZERO), 0.0, 0.09]], 0.28, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	Sea.bubbles(root, Color(GLINT[2]), 3, 0.3, 0.7, 0.45, 0.10)
	return true


# ---------------------------------------------------------- the shoal of fish

## Foil Cloud: silver fish that swim round whoever it hangs on, as wide as it works.
func foil(zone) -> Node3D:
	SkinKit.painting = null
	var look := Node3D.new()
	zone.add_child(look)
	var life: float = maxf(zone.total, 0.5) + 0.3
	for i in 3:
		Sea.school(look, SILVER[0], SILVER[1], 17 - 4 * i, zone.radius * (0.86 - 0.25 * i), 0.44, life, {"laps": (0.30 + 0.12 * i) * life, "high": 0.7 + 0.55 * i, "deep": 0.7, "glow": 0.5})
	AbilityFx.particles(look, {"tex": "ring", "col": Color(GLINT[2], 0.8), "pos": Vector3(0, 0.9, 0), "sphere": zone.radius * 0.8, "dir": Vector3.UP, "spread": 20.0, "speed": 0.8,
		"amount": 18, "life": 0.9, "size": 0.13})
	var deck := AbilityFx.ground_decal(look, Vector3.ZERO, FxCatalog.recipe("wingman:W", "", zone), zone.radius, Game.team_color(zone.team), "foil")
	AbilityFx.mark_zone(deck, zone.team, null)
	deck.set_shader_parameter("edge_color", PEARL)
	deck.set_shader_parameter("intensity", 0.6)
	look.set_meta(&"deck", deck)
	return look


# ------------------------------------------------------------- the mantas

func _escort() -> Escort:
	var e := Wing.Flier.new()
	e.hull = Wing.manta()
	e.wing = Wing.manta_wing()
	e.hinge = Vector3(0.12, 0.0, 0.02)
	e.size = 1.0
	e.beat = 0.75
	e.wide = 0.42
	e.ring = GLINT
	return e


func trim(e) -> void:
	AbilityFx.particles(e.body(), {"tex": "ring", "col": Color(GLINT[2], 0.8), "pos": Vector3(0, 0, -0.4), "sphere": 0.15, "dir": Vector3.UP, "spread": 25.0, "speed": 0.5, "amount": 5, "life": 0.9, "size": 0.10, "world": true})


# ------------------------------------------------- recall and death

## They are through the surface: it rocks shut 1.9 m up, and drops fall off it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_ripples(root, [[0.95 * sc, 0.0], [0.7 * sc, 0.12], [0.4 * sc, 0.24]], 0.7, 1.9 * sc, 0.13)
	SprayFx.burst(root, MoltenFx.drop(), 16, Vector3(0, 1.85, 0) * sc, 0.5 * sc, 0.9, 1.2, 0.10 * sc, 0.8, {"cold": WATER[1], "hot": WATER[2], "gravity": 9.0, "splat": 1.0, "glow": 0.35, "cool": 0.8, "tumble": 0.0})
	MomentKit.later(root, 0.5, func() -> void: _ripples(root, [[0.9 * sc, 0.0], [0.55 * sc, 0.1]], 0.6))
	return true


## The belly touches down at 1.28 s and the tail settles by 1.6: a ring on the
## floor for each, and the last breath goes up in bubbles.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	MomentKit.later(root, 1.2, func() -> void:
		_ripples(root, [[1.5 * sc, 0.0], [1.0 * sc, 0.1]], 0.9, 0.08, 0.13)
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.6 * sc, 0.55 * sc, 1.1, 0.15), 0.9, 0.3))
	MomentKit.later(root, 1.58, func() -> void:
		_ripples(root, [[0.8 * sc, 0.0]], 0.8)
		Sea.pool(root, WATER, 1.5 * sc, 1.3, {"spread": 0.4, "thick": 0.25})
		Sea.bubbles(root, Color(GLINT[2]), 20, 0.8 * sc, 2.6 * sc, 1.3, 0.17))
	return true
