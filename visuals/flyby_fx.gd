class_name FlybyFx
extends RefCounted
## Flyby's own effects (Halcyon, Voyager Test): orbital mechanics in violet
## plasma and white light. Gravity Assist's slingshot round whoever she passes
## and the moon that circles her until she spends it; Delta-V's three burn
## stages; Retroburn's burn; Escape Velocity's orbit, the kick, the comet it
## makes of its target and the crash. What she wears in a dash, her hits and
## her shield are in visuals/fx_kits/flyby.gd.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "flyby"):
##   AbilityFx.cast     cast() for flyby:Q, flyby:W, flyby:E and flyby:R
##   FxKit.moment       swing() and fling() for Delta-V (abilities/kits/flyby_kit.gd)
##   AbilityFx.passive  on_passive() for the kit's events (abilities/flyby_kit.gd):
##                      assist, assist_hit, orbit_loop (dur), kick (dur, px/pz),
##                      kick_land (wall), kick_hit (target = "tgt")

const VIOLET := Color("A898FF")
const WHITE := Color("F6F3FF")
## Halo, body and heart of her thrusters' light, and a paler set for thin lines.
const PLASMA := ["4631C4", "A494FF", "FAF8FF"]
const PALE := ["6A5FC0", "CFC8FF", "FFFFFF"]
const DUST := [Color("3C3B52"), Color("9A97B8")]
const DECK := Color("3A3C4C")
const LOOP_SECS := 0.4
const KICK_SECS := 0.5
## Which way a unit was kicked, kept on it for its landing.
const KICK_WAY := &"flyby_kick_way"
const MOON := "flyby_assist"

static var _made := {}


## True for a unit built from data/flyby.tres.
static func is_flyby(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "flyby"


# ------------------------------------------------------------------ casts

## Draws all four casts. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	match str(ev.get("st", "")):
		"flyby:Q", "flyby:R":
			_take_off(u, AbilityFx.aim_dir(ev, u), ev.st == "flyby:R")
			AbilityFx.dash_trail(u, rec)
			return true
		"flyby:W":
			# Off to whoever she swings around. The swing and the flight out of
			# it are moments of her kit (swing() and fling()).
			_take_off(u, AbilityFx.aim_dir(ev, u), false)
			return true
		"flyby:E":
			_burn(u, AbilityFx.aim_dir(ev, u))
			AbilityFx.dash_trail(u, rec)
			return true
	return false


## A dash leaves: her thrusters blast the deck behind her.
static func _take_off(u, way: Vector3, heavy: bool) -> void:
	var root := AbilityFx.spawn_root(u.global_position, 1.1)
	if root == null:
		return
	var sc := 1.25 if heavy else 1.0
	var f := PilotFx.aimed(root, way)
	JetFx.burst(f, PLASMA, [
		[Vector3(0.18, 0.75, 0), 1.2 * sc, 2.1 * sc, 0.0, Vector3(0.18, 0.12, -1)],
		[Vector3(-0.18, 0.75, 0), 1.2 * sc, 2.1 * sc, 0.02, Vector3(-0.18, 0.12, -1)],
	], 0.4)
	_across(f, [[0.0, 0.9 * sc, 0.0], [-0.5, 0.65 * sc, 0.05]], 0.4, 0.3)
	var puffs := []
	for i in 7:
		var a := (i - 3) * 0.3
		puffs.append([Vector3(sin(a) * 0.4, 0.2, -0.3), Vector3(sin(a) * 2.6, 0.7, -cos(a) * 3.6) * sc, 0.75, 0.01 * i])
	PuffFx.burst(f, DUST[0], DUST[1], puffs, 0.6, 0.5)


## Hoops of light standing across +Z, each [how far along, radius, delay], that
## open as they go.
static func _across(f: Node3D, hoops: Array, life: float, width := 0.22) -> void:
	var at := []
	for h: Array in hoops:
		at.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(h[1], 1, h[1])), Vector3(0, 0.95, h[0])), h[2], width])
	StrandFx.up(f, StrandFx.hoop(), PALE, at, life, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


## Delta-V's swing: a cord of light holds her to `t` for `secs`, or until she
## lets go, over the ring she flies round them.
static func swing(u, t, secs: float) -> void:
	if not AbilityFx._ok(t):
		return
	orbit_loop(u, t, secs)
	hold(u, t, secs, PLASMA)


## The cord itself, for skins too.
static func hold(u, t, secs: float, colors: Array) -> void:
	if not AbilityFx._ok(u):
		return
	var line := StrandFx.cord(u, t, secs + 0.18, colors, [], 0.34)
	if line != null:
		line.min_life = 0.2
		line.held = func() -> bool: return is_instance_valid(u) and u.kit is FlybySwingKit and u.kit.is_swinging()


## Delta-V lets go: her thrusters blast the deck and all three stages light.
static func fling(u, way: Vector3, secs: float) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		return
	_take_off(u, way, false)
	_stages(u, maxf(secs, 0.8))
	AbilityFx.dash_trail(u, FxCatalog.recipe("flyby:W", "", u))


## Delta-V: three stages light one after another, each longer and brighter,
## and each throws its spent casings away. The last one burns until the time
## is up.
static func _stages(u, secs: float) -> void:
	var on := PilotFx.held(u, secs)
	if on == null:
		return
	for i in 3:
		var wait := 0.24 * i
		if i == 0:
			_stage(on, u, i, secs)
			continue
		# The tween belongs to `on`, so it ends with it.
		on.create_tween().tween_callback(func() -> void:
			if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
				_stage(on, u, i, secs - wait)).set_delay(wait)


static func _stage(on: Node3D, u, i: int, left: float) -> void:
	var long: float = [1.0, 1.5, 2.1][i]
	var last := i == 2
	var plumes := []
	for s in [-1.0, 1.0]:
		plumes.append([Vector3(0.2 * s, 1.0, -0.2), Vector3(0.12 * s, -0.22, -1.0) * long, 0.7 + 0.2 * i, 0.0])
	plumes.append([Vector3(0, 0.85, -0.15), Vector3(0, -0.3, -1.0) * long * 0.8, 0.55 + 0.2 * i, 0.03])
	RayFx.light(on, PLASMA, plumes, left if last else 0.4, {"flow": 16.0, "foot": 0.04, "tip": 0.7, "throat": 0.45, "open_by": 0.25})
	if last:
		# Shock diamonds stand in the plume while it burns.
		var knots := []
		for s in [-1.0, 1.0]:
			for k in 3:
				knots.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.2) * Basis.from_scale(Vector3.ONE * (0.2 - 0.03 * k)), Vector3((0.2 + 0.06 * k) * s, 0.92 - 0.09 * k, -0.5 - 0.42 * k)), 0.03 * k, 0.15])
		StrandFx.up(on, StrandFx.hoop(), PALE, knots, left, {"taper": 0.0})
	# The lighting of each stage stays where it happened.
	var root := AbilityFx.spawn_root(u.global_position, 1.0)
	if root == null:
		return
	var f := PilotFx.aimed(root, u.global_basis.z)
	_across(f, [[-0.5 - 0.35 * i, 0.55 + 0.25 * i, 0.0]], 0.45, 0.3 + 0.08 * i)
	JetFx.burst(f, PLASMA, [[Vector3(0, 0.95, -0.25), 1.2 + 0.35 * i, long * 1.4, 0.0, Vector3(0, 0.05, -1)]], 0.35)
	TossFx.fling(root, TossFx.casing(), Color("8E93A6"), VIOLET, 2, Vector3(0, 1.0, 0), {"aim": -f.global_basis.z, "size": 0.26, "out": 2.4, "up": 2.8, "life": 0.7, "heat": 0.6})
	PuffFx.burst(f, DUST[0], DUST[1], [[Vector3(0.2, 0.15, -0.5), Vector3(1.0, 0.5, -2.4), 0.7, 0.0], [Vector3(-0.2, 0.15, -0.5), Vector3(-1.0, 0.5, -2.4), 0.7, 0.03], [Vector3(0, 0.15, -0.7), Vector3(0, 0.4, -3.2), 0.8, 0.02]], 0.5, 0.45)


## Retroburn: the burn goes off in front of her, `way` being where she aimed,
## and rolls out over the deck there.
static func _burn(u, way: Vector3) -> void:
	var root := AbilityFx.spawn_root(u.global_position, 1.2)
	if root == null:
		return
	var f := PilotFx.aimed(root, way)
	RayFx.light(f, PLASMA, [[Vector3(0, 0.95, 0.1), Vector3(0, -0.55, 2.8), 1.9, 0.0], [Vector3(0, 0.95, 0.1), Vector3(0, -0.5, 1.9), 1.0, 0.04]], 0.38, {"flow": 18.0, "foot": 0.03, "tip": 0.6, "throat": 0.35})
	_across(f, [[0.55, 0.42, 0.0], [1.05, 0.6, 0.04], [1.6, 0.8, 0.08]], 0.38, 0.28)
	# Where it strikes the deck it splashes up as real flame.
	var fire := Node3D.new()
	fire.position.z = 1.45
	f.add_child(fire)
	var tongues := []
	for i in 13:
		var a := (i - 6) * 0.2
		var near := 0.35 * (i % 3)
		tongues.append([Vector3(sin(a) * (1.5 - near), 0, cos(a) * (1.1 - near) - 0.35), 1.15, 1.75 - 0.13 * absf(i - 6.0) - near * 0.6, 0.03 + 0.03 * (i % 3)])
	FlameFx.light(fire, PLASMA, tongues, 0.7, Vector2(1.2, 0.8))
	var puffs := []
	for i in 7:
		var a := (i - 3) * 0.34
		puffs.append([Vector3(sin(a) * 0.9, 0.2, 1.1), Vector3(sin(a) * 2.6, 0.8, cos(a) * 2.8), 0.8, 0.05 + 0.01 * i])
	PuffFx.burst(f, DUST[0], DUST[1], puffs, 0.7, 0.5)


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:flyby":
		return false
	var t = ev.get("tgt")
	if t != null and AbilityFx._ok(t) and not AbilityFx.viewer_sees(t):
		# Nothing may point at someone the viewer can't see.
		t = null
	match str(ev.get("pe", "")):
		"assist":
			assist(u, t)
		"assist_hit":
			assist_hit(u, t)
		"orbit_loop":
			if AbilityFx._ok(t):
				orbit_loop(u, t, float(ev.get("dur", LOOP_SECS)))
		"kick":
			if AbilityFx._ok(t):
				kick(t, ev, float(ev.get("dur", KICK_SECS)))
		"kick_land":
			if AbilityFx._ok(t):
				var way: Vector3 = t.get_meta(KICK_WAY, Vector3.ZERO)
				t.remove_meta(KICK_WAY)
				kick_land(Vector3(t.global_position.x, 0.0, t.global_position.z), bool(ev.get("wall", false)), way)
			elif ev.get("tgt") == null and ev.has("x"):
				kick_land(Vector3(float(ev.x), 0.0, float(ev.z)), bool(ev.get("wall", false)))
		"kick_hit":
			if AbilityFx._ok(t):
				kick_hit(t)
		_:
			return false
	return true


## Gravity Assist: light swings round the enemy she grazed and is flung out
## past them, and she carries it off as a small moon until she spends it.
static func assist(u, t) -> void:
	var way := Vector3.BACK
	if AbilityFx._ok(u):
		way = u.global_basis.z
	if AbilityFx._ok(t) and t != u:
		var root := AbilityFx.spawn_root(t.global_position, 1.0)
		if root != null:
			var f := PilotFx.aimed(root, way)
			RibbonFx.strands(f, PLASMA, [_sling(0.85, 0.0), _sling(1.05, 0.14)], 0.42, 0.2, 0.08, 0.35)
			StrandFx.up(f, StrandFx.strip(_sling(0.85, 0.0)), PALE, [[Transform3D.IDENTITY, 0.0, 0.2]], 0.6, {"draw_time": 0.18})
	if not AbilityFx._ok(u):
		return
	var on := AbilityFx.attach_root(u, 0.8)
	if on != null:
		StrandFx.up(on, StrandFx.hoop(), PALE, [
			[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.2, 0)), 0.0, 0.18],
			[Transform3D(Basis.from_scale(Vector3(0.65, 1, 0.65)), Vector3(0, 0.2, 0)), 0.08, 0.14],
		], 0.45, {"climb": 3.4, "taper": 0.0, "swell": Vector2(1.2, 0.7)})
	var passive = u.data.passive if u.get("data") != null else null
	var moon := OrbitFx.wear(u, MOON, passive.flyby_attack_window if passive != null and passive.flyby_attack_window > 0.0 else 4.0)
	if moon == null:
		return
	var tilt := Node3D.new()
	tilt.position = Vector3(0, 0.95, 0)
	tilt.rotation = Vector3(0.3, 0, 0.22)
	moon.add_child(tilt)
	var spin := AbilityFx.Spin.new()
	spin.rate = 7.0
	tilt.add_child(spin)
	StrandFx.up(spin, StrandFx.arc(1.7), PLASMA, [[Transform3D(Basis(Vector3.UP, -0.85) * Basis.from_scale(Vector3.ONE * 0.82), Vector3.ZERO), 0.0, 0.2]], 5.0)
	AbilityFx._mesh(spin, _ball(), DarkRelay.glow_mat(Color("D8D0FF"), 1.6), Vector3(0, 0, 0.82), Vector3.ZERO)


## The hit that spends it: the moon goes in with her boot.
static func assist_hit(u, t) -> void:
	var way := Vector3.BACK
	if AbilityFx._ok(u):
		OrbitFx.take_off(u, MOON)
		way = u.global_basis.z
	if not AbilityFx._ok(t):
		return
	var root := AbilityFx.spawn_root(t.global_position, 0.9)
	if root == null:
		return
	var f := PilotFx.aimed(root, way)
	SlashFx.cut(f, PLASMA, 2.4, [[SlashFx.at(1.0, 1.35, 0.0, 0.45), 0.0, 1]], 0.35)
	RayFx.light(f, PLASMA, [[Vector3(0, 1.0, -0.4), Vector3(0, 0.25, 2.2), 0.8, 0.02]], 0.3, {"flow": 16.0, "foot": 0.15, "tip": 0.5, "taper": 0.6})
	_across(f, [[0.35, 0.8, 0.02]], 0.35, 0.24)
	PilotFx.sparks(f, VIOLET, Vector3(0, 1.0, 0), f.global_basis.z, 14, 7.0, 0.16)
	PuffFx.burst(f, DUST[0], DUST[1], [[Vector3(0, 0.3, 0.3), Vector3(0.8, 0.7, 2.6), 0.6, 0.0], [Vector3(0, 0.3, 0.3), Vector3(-0.8, 0.7, 2.6), 0.6, 0.02]], 0.45, 0.4)


## Escape Velocity's loop: a real orbit stands round the target. Her wake
## sweeps the half she flies, and what lies loose is drawn up off the deck.
static func orbit_loop(u, t, secs: float) -> void:
	var on := AbilityFx.attach_root(t, secs)
	if on == null:
		return
	var up := Node3D.new()
	on.add_child(up)
	up.global_rotation = Vector3.ZERO
	var r := 1.5 * AbilityFx._scale(t)
	var from := Vector3(-r, 0, 0)
	if AbilityFx._ok(u):
		from = u.global_position - t.global_position
		from.y = 0.0
		from = from.normalized() * r if from.length() > 0.05 else Vector3(-r, 0, 0)
	# It rises on the far side of the way she came in on.
	var path := []
	var ring := []
	for i in 41:
		var k := i / 40.0
		var p := from.rotated(Vector3.UP, TAU * k) + Vector3(0, 0.8 + 0.45 * sin(TAU * k), 0)
		ring.append(p)
		if i <= 20:
			path.append(p)
	ring[40] = ring[0]
	StrandFx.up(up, StrandFx.strip(ring), PALE, [[Transform3D.IDENTITY, 0.0, 0.16]], secs + 0.4, {"taper": 0.0, "beads": 4.0, "bead_speed": 2.2})
	RibbonFx.strands(up, PLASMA, [path], 0.75, secs * 0.85, 0.3, 0.3)
	StrandFx.up(up, StrandFx.hoop(), PLASMA, [
		[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.2],
		[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), secs * 0.3, 0.2],
	], secs * 0.9, {"swell": Vector2(1.25, 0.35), "taper": 0.0})
	OrbitFx.hang(up, TossFx.shard(), DECK, VIOLET, OrbitFx.ring(8, r * 0.95, 0.55, Vector3.ONE * 0.2, 0.0, 0.4, 0.5), secs + 0.3,
			{"spin": 7.0, "from_y": 0.0, "from_r": 1.3, "glow": 0.3})


## The kick: the orbit breaks open behind them, and they leave as a comet. The
## line on the deck runs to where they will come down.
static func kick(t, ev: Dictionary, secs: float) -> void:
	var from := Vector3(t.global_position.x, 0.0, t.global_position.z)
	var to := Vector3(float(ev.get("px", from.x)), 0.0, float(ev.get("pz", from.z)))
	var way := to - from
	way = way.normalized() if way.length() > 0.05 else Vector3.BACK
	t.set_meta(KICK_WAY, way)
	var root := AbilityFx.spawn_root(from, 1.2)
	if root != null:
		var f := PilotFx.aimed(root, way)
		AbilityFx.flash(root, Vector3(0, 0.95, 0), WHITE, 1.8, 0.18)
		StrandFx.up(f, StrandFx.arc(4.4), PLASMA, [[Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, 0.8, 0)), 0.0, 0.4]], 0.4, {"swell": Vector2(1.0, 1.45)})
		RayFx.light(f, PLASMA, [[Vector3(0, 0.95, -0.7), Vector3(0, 0, 3.4), 1.3, 0.0]], 0.32, {"flow": 18.0, "foot": 0.12, "tip": 0.55, "taper": 0.5})
		_across(f, [[0.3, 0.75, 0.0], [1.2, 1.0, 0.05], [2.1, 1.25, 0.1]], 0.42, 0.3)
		var puffs := []
		for i in 9:
			var a := (i - 4) * 0.32
			puffs.append([Vector3(sin(a) * 0.4, 0.2, 0.2), Vector3(sin(a) * 3.0, 0.8, cos(a) * 4.0), 0.85, 0.008 * i])
		PuffFx.burst(f, DUST[0], DUST[1], puffs, 0.65, 0.5)
		TossFx.fling(root, TossFx.shard(), DECK, VIOLET, 9, Vector3(0, 0.6, 0), {"aim": way, "out": 4.5, "up": 3.4, "size": 0.2, "life": 0.7, "heat": 0.7})
		if from.distance_to(to) > 0.3:
			StrandFx.up(root, StrandFx.line(), PALE, [PilotFx.span(Vector3(0, 0.1, 0), to - from + Vector3(0, 0.1, 0), 0.0, 0.16)], secs + 0.25, {"draw_time": 0.1, "beads": 5.0, "bead_speed": 3.0})
	var mark := AbilityFx.spawn_root(to, secs + 0.3)
	if mark != null:
		StrandFx.up(mark, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.1, 0)), 0.0, 0.18]], secs + 0.25, {"swell": Vector2(1.7, 0.8), "taper": 0.0})
	_comet(t, way, maxf(secs, 0.1))


## Rides on the flung Voyager for the flight: a bow of plasma ahead of them, a
## long tail behind, and sparks and dust along the way.
static func _comet(t, way: Vector3, secs: float) -> void:
	var ride := AbilityFx.Follow.new()
	ride.target = t
	ride.offset = Vector3(0, 0.95, 0)
	ride.max_time = secs
	ride.linger = 0.8
	if not AbilityFx.spawn_into_world(ride, t.global_position + ride.offset):
		return
	ride.basis = Basis(Vector3.UP, atan2(way.x, way.z))
	RayFx.light(ride, PLASMA, [
		[Vector3(0, 0, 0.45), Vector3(0, 0.15, -3.8), 2.4, 0.0],
		[Vector3(0.25, -0.2, 0.2), Vector3(0.1, 0, -2.8), 1.0, 0.03],
		[Vector3(-0.25, 0.2, 0.2), Vector3(-0.1, 0.1, -3.0), 1.0, 0.05],
	], secs + 0.5, {"flow": 16.0, "foot": 0.06, "tip": 0.8, "taper": 0.75})
	var bow := []
	for i in 3:
		bow.append([Transform3D(Basis(Vector3.BACK, PI * i / 3.0) * Basis.from_scale(Vector3(0.8, 1, 0.95)), Vector3(0, 0, -0.2)), 0.0, 0.26])
	StrandFx.up(ride, StrandFx.arc(2.4), PALE, bow, secs + 0.5)
	AbilityFx.particles(ride, {"tex": "spark", "col": Color(1.4, 1.25, 2.0, 1.0), "amount": 30, "life": 0.45, "speed": 1.2, "dir": Vector3(0, 0.3, -1),
		"spread": 50.0, "size": 0.16, "sphere": 0.35, "world": true})
	PilotFx.path(ride, 0.7, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0, 0.15, 0), Vector3(0.9 if n % 2 == 0 else -0.9, 0.6, 0.6), 0.75, 0.0]], 0.55, 0.45), 0.8)


## The kicked Voyager lands: they skid in on a ring of dust. A wall stops them
## dead instead: the plating buckles and its pieces come back off it.
static func kick_land(at: Vector3, wall: bool, way := Vector3.ZERO) -> void:
	var root := AbilityFx.spawn_root(at, 1.5)
	if root == null:
		return
	var f := PilotFx.aimed(root, way if way.length() > 0.1 else Vector3.BACK)
	var sc := 1.35 if wall else 1.0
	AbilityFx.flash(root, Vector3(0, 0.7, 0), WHITE if wall else VIOLET, 1.7 * sc, 0.18)
	StrandFx.up(root, StrandFx.hoop(), PLASMA, [
		[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.12, 0)), 0.0, 0.32],
		[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.35, 0)), 0.04, 0.2],
	], 0.42, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, 0.5 * sc, 0.85 * sc, 2.6 * sc, 0.9), 0.75, 0.55)
	RiseFx.up(root, RiseFx.slab(), DECK, VIOLET, RiseFx.ring(6, 0.85 * sc, Vector3(0.5, 0.4 * sc, 0.45), 0.75), 0.6, 0.5, 0.75)
	TossFx.fling(root, TossFx.shard(), DECK, VIOLET, 7, Vector3(0, 0.2, 0), {"out": 2.8, "up": 3.6, "size": 0.2, "life": 0.65, "heat": 0.4})
	if not wall:
		return
	# The wall is ahead of them: a star of cracks of light on it, and a shower of hull.
	var cracks := []
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var arm := Vector3(cos(a), sin(a), 0) * (0.9 + 0.5 * RiseFx.odd(i))
		cracks.append([Vector3(0, 1.05, 0.55), arm, 0.24, 0.005 * i])
	RayFx.light(f, PALE, cracks, 0.4, {"flow": 4.0, "foot": 0.02, "tip": 0.6, "taper": 0.8, "boil": 0.3})
	_across(f, [[0.5, 1.5, 0.0], [0.45, 1.0, 0.05]], 0.4, 0.34)
	TossFx.fling(root, OrbitFx.scrap(), Color("6C7082"), VIOLET, 8, Vector3(0, 1.1, 0) + f.global_basis.z * 0.4, {"out": 3.4, "up": 4.6, "size": 0.44, "life": 0.8, "heat": 0.5})
	var back := []
	for i in 7:
		var a := (i - 3) * 0.42
		back.append([Vector3(sin(a) * 0.5, 0.7, 0.4), Vector3(sin(a) * 3.0, 1.4, -cos(a) * 2.4), 0.95, 0.01 * i])
	PuffFx.burst(f, DUST[0], DUST[1], back, 0.75, 0.5)


## Someone in the way is bowled over.
static func kick_hit(t) -> void:
	var root := AbilityFx.spawn_root(t.global_position, 0.8)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.95, 0), WHITE, 1.2, 0.16)
	SlashFx.cut(root, PLASMA, 4.2, [[SlashFx.at(0.9, 1.15, 0.6, 0.35), 0.0, 1]], 0.35)
	PilotFx.sparks(root, VIOLET, Vector3(0, 0.9, 0), Vector3.ZERO, 12, 6.0, 0.15)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.4, 0.6, 2.0, 0.7), 0.45, 0.45)


# ----------------------------------------------------------------- shapes

## A slingshot past a body at the origin, coming in from -Z: close by on the
## +X side, bent toward -X on the way out. `near` is how close it comes.
static func _sling(near: float, lift: float) -> Array:
	var out := []
	for i in 25:
		var a := deg_to_rad(lerpf(-104.0, 104.0, i / 24.0))
		var r := near * 2.3 / (1.0 + 1.3 * cos(a))
		out.append(Vector3(cos(a) * r, 0.7 + lift + 0.5 * (i / 24.0), sin(a) * r))
	return out


## Ten lines of light running along +Z that bow out round a body at the middle
## of the root and come together behind it.
static func bent_light() -> ArrayMesh:
	if not _made.has("bent"):
		var st := SurfaceTool.new()
		var mesh := ArrayMesh.new()
		for i in 10:
			var side := -1.0 if i % 2 == 0 else 1.0
			var off := 0.12 + 0.17 * floorf(i / 2.0)
			var high := 0.7 - 0.32 * floorf(i / 2.0)
			var pts := []
			for k in 25:
				var z := lerpf(-1.9, 2.3, k / 24.0)
				var x := sqrt(off * off + 0.72 * exp(-z * z / 0.8))
				pts.append(Vector3(side * x * lerpf(1.0, 0.12, smoothstep(0.2, 2.3, z)), lerpf(high, 0.05, smoothstep(0.2, 2.3, z)), z))
			st.append_from(StrandFx.strip(pts), 0, Transform3D.IDENTITY)
		st.commit(mesh)
		_made["bent"] = mesh
	return _made["bent"]


static func _ball() -> SphereMesh:
	if not _made.has("ball"):
		var b := SphereMesh.new()
		b.radius = 0.075
		b.height = 0.15
		b.radial_segments = 12
		b.rings = 6
		_made["ball"] = b
	return _made["ball"]
