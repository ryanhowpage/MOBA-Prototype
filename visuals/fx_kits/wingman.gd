extends FxKit
## Wingman's effects: amber tracers and muzzle sparks, foil strips that turn
## in the light, dotted formation lines, and little fighters that come down out
## of the sky, one for every ally.

const TRACER := ["A8560A", "FFAD3D", "FFF4D8"]
const LINE := ["8A5518", "FFCB7A", "FFF6E6"]
const FOIL := Color("F4EBD6")
const FOIL_LIT := Color("FFF1D2")
const SMOKE := [Color("4A4540"), Color("C9C0B2")]
const PAINT := Color("F2DFB4")
const STRIPE := Color("C4561C")
const DARK := Color("2B2E35")
const JET := ["D9500C", "FF9A1F", "FFE97A"]
## Where a fighter holds, in its ally's directions, and how high it comes from.
const POST := Vector3(1.05, 2.0, -0.35)
const SKY := 11.0
## Cover Fire's ring shows while an ally is within its reach and this much more (m).
const REACH_NEAR := 3.0
## Seconds a look lasts that is taken down by hand: longer than any match.
const INF_LIFE := 36000.0

static var _strip: ArrayMesh
static var _fighter: ArrayMesh
static var _hull: StandardMaterial3D


func _init() -> void:
	shader = preload("res://visuals/fx_kits/wingman.gdshader")
	grounds = ["marker", "foil", "formation", "scramble", "cover"]
	shapes = ["burst_line"]


## A strip of foil about a meter long, bent once so it catches the light.
static func strip() -> ArrayMesh:
	if _strip == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := [Vector3(0, -0.5, 0.05), Vector3(0, -0.1, -0.06), Vector3(0, 0.22, 0.05), Vector3(0, 0.5, -0.04)]
		for i in rows.size() - 1:
			var a: Vector3 = rows[i] - Vector3(0.13, 0, 0)
			var b: Vector3 = rows[i] + Vector3(0.13, 0, 0)
			var c: Vector3 = rows[i + 1] + Vector3(0.13, 0, 0)
			var d: Vector3 = rows[i + 1] - Vector3(0.13, 0, 0)
			var back := Vector3(0, 0, -0.012)
			_quad(st, a, b, c, d)
			_quad(st, b + back, a + back, d + back, c + back)
		_strip = st.commit()
	return _strip


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint := Color.WHITE) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_color(paint)
		st.add_vertex(v)


## One of Scramble's fighters, 1 m long and nose to +Z: his own ship, small.
static func fighter_mesh() -> ArrayMesh:
	if _fighter != null:
		return _fighter
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The hull: rings of eight along Z, [z, radius, lift, paint].
	var rings := [[-0.5, 0.05, 0.02, DARK], [-0.46, 0.09, 0.02, PAINT], [-0.15, 0.15, 0.01, PAINT], [0.12, 0.155, 0.0, PAINT], [0.24, 0.135, 0.0, DARK],
		[0.29, 0.12, 0.0, STRIPE], [0.42, 0.07, -0.005, STRIPE], [0.5, 0.008, -0.01, STRIPE]]
	for i in rings.size() - 1:
		var p: Array = rings[i]
		var q: Array = rings[i + 1]
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			var at := func(r: Array, a: float) -> Vector3: return Vector3(cos(a) * r[1], sin(a) * r[1] + r[2], r[0])
			_quad(st, at.call(p, a1), at.call(p, a0), at.call(q, a0), at.call(q, a1), p[3])
	var slab := func(corners: Array, thick: Vector3, paint: Color) -> void:
		var up: Array = corners.map(func(v): return v + thick)
		var low: Array = corners.map(func(v): return v - thick)
		_quad(st, up[0], up[1], up[2], up[3], paint)
		_quad(st, low[3], low[2], low[1], low[0], paint)
		for i in 4:
			var j := (i + 1) % 4
			_quad(st, low[i], low[j], up[j], up[i], paint)
	for s in [-1.0, 1.0]:
		var wing := [Vector3(s * 0.12, 0, 0.14), Vector3(s * 0.4, -0.01, -0.02), Vector3(s * 0.4, -0.01, -0.17), Vector3(s * 0.12, 0, -0.16)]
		var tip := [Vector3(s * 0.4, -0.01, 0.04), Vector3(s * 0.46, -0.01, 0.02), Vector3(s * 0.46, -0.01, -0.2), Vector3(s * 0.4, -0.01, -0.2)]
		if s > 0.0:
			wing.reverse()
			tip.reverse()
		slab.call(wing, Vector3(0, 0.018, 0), PAINT)
		slab.call(tip, Vector3(0, 0.028, 0), STRIPE)
	var fin := [Vector3(0, 0.1, -0.24), Vector3(0, 0.33, -0.42), Vector3(0, 0.33, -0.5), Vector3(0, 0.08, -0.48)]
	slab.call(fin, Vector3(0.018, 0, 0), STRIPE)
	# The canopy.
	var glass := Color("35506A")
	var top := [Vector3(-0.05, 0.2, 0.06), Vector3(0.05, 0.2, 0.06), Vector3(0.05, 0.2, -0.05), Vector3(-0.05, 0.2, -0.05)]
	var foot := [Vector3(-0.08, 0.12, 0.17), Vector3(0.08, 0.12, 0.17), Vector3(0.08, 0.12, -0.13), Vector3(-0.08, 0.12, -0.13)]
	_quad(st, top[3], top[2], top[1], top[0], glass)
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, foot[i], foot[j], top[j], top[i], glass)
	_fighter = st.commit()
	_hull = StandardMaterial3D.new()
	_hull.vertex_color_use_as_albedo = true
	_hull.vertex_color_is_srgb = true
	_hull.roughness = 0.55
	_hull.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hull.emission_enabled = true
	_hull.emission = Color("4A3A2A")
	_hull.emission_energy_multiplier = 0.5
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("0A0C12")
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = 0.018
	_hull.next_pass = ink
	return _fighter


## A muzzle flash at `at`: a star of light, sparks and a wisp of smoke.
func _flash(root: Node3D, at: Vector3, way: Vector3, big: float) -> void:
	RayFx.light(root, TRACER, [[at, way * 0.75 * big, 0.3 * big, 0.0], [at, (way + Vector3.UP * 0.9).normalized() * 0.3 * big, 0.14 * big, 0.0]], 0.12, {"tip": 0.1, "taper": 0.9})
	PilotFx.sparks(root, Color(TRACER[1]), at, way, 6, 5.0, 0.11 * big)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], [[at, way * 0.9 + Vector3.UP * 0.5, 0.35 * big, 0.02]], 0.5, 0.3)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"marker":
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.45 * sc, 0.5 * sc, 1.8, 0.5), 0.6, 0.3)
		"foil":
			# The canisters pop and the strips fly out.
			TossFx.fling(root, strip(), FOIL, FOIL_LIT, 22, Vector3(0, 1.2, 0) * sc, {"size": 0.34 * sc, "out": 3.0, "up": 3.4, "life": 1.1, "heat": 0.3, "metal": 0.7, "spin": 9.0})
			PilotFx.sparks(root, Color(TRACER[1]), Vector3(0, 0.8, 0) * sc, Vector3.ZERO, 12, 4.0, 0.12)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.5 * sc, 0.6 * sc, 2.4, 0.8), 0.7, 0.35)
		"formation":
			# The engines open: two tongues straight back and a kick of air.
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(9, 0.4 * sc, 0.7 * sc, 3.0, 0.4), 0.7, 0.4)
			StrandFx.up(root, StrandFx.hoop(), LINE, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.1, 0)), 0.0, 0.14]], 0.4, {"swell": Vector2(0.4, 1.2), "taper": 0.0, "beads": 12.0, "bead_speed": 0.4})
		"scramble":
			# A flare goes up to call them down.
			RayFx.light(root, TRACER, [RayFx.column(Vector3.ZERO, 0.55 * sc, 9.0)], 0.7, {"flow": 14.0, "floor": 1.0 * sc})
			StrandFx.up(root, StrandFx.helix(2.0, 0.4), LINE, [[Transform3D(Basis.from_scale(Vector3(0.9, 3.4, 0.9) * sc), Vector3.ZERO), 0.0, 0.16]], 0.8, {"spin": 6.0, "draw_time": 0.35, "climb": 1.5})
			PilotFx.sparks(root, Color(TRACER[1]), Vector3(0, 2.2, 0) * sc, Vector3.UP, 18, 6.0, 0.16)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(10, 0.6 * sc, 0.85 * sc, 3.2, 0.6), 0.9, 0.45)
		_:
			_flash(root, Vector3(0, 1.0, 0.8) * sc, Vector3(0, 0.6, 0.8), sc)


## Marker Burst: both guns hammer for as long as the line lasts.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "marker":
		return
	var way := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	var f := PilotFx.aimed(root, way)
	PilotFx.beat(f, 0.09, 0.3, 0.5, func(at: Node3D, n: int) -> void:
		var s := 1.0 if n % 2 == 0 else -1.0
		_flash(at, Vector3(s * 0.62, 0.78, 0.95) * sc, Vector3(0, 0, 1), 1.0)
		TossFx.fling(at, TossFx.casing(), Color("C99A4A"), Color(TRACER[1]), 1, Vector3(s * 0.6, 0.75, 0.2) * sc, {"size": 0.2, "out": 1.2, "up": 1.6, "life": 0.7, "heat": 0.3, "metal": 0.4}))


## The burst in flight: a long bright dash with rounds strung along it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	RayFx.light(node, TRACER, [[Vector3(0, 0, 0.35), Vector3(0, 0, -2.6), w * 0.75, 0.0], [Vector3(0, 0, 0.5), Vector3(0, 0, -1.2), w * 0.36, 0.0]], 60.0, {"flow": 20.0, "foot": 0.5, "tip": 0.0, "taper": 0.7})
	StrandFx.up(node, StrandFx.line(), LINE, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, 3.6, 1)), Vector3(0, 0, 0.3)), 0.0, 0.16]], 60.0, {"beads": 7.0, "bead_speed": -3.0, "bead_power": 1.4})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "marker":
		return
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	PilotFx.sparks(f, Color(TRACER[1]), Vector3.ZERO, Vector3(0, 0.4, 1), 16, 6.5, 0.15 * sc)
	RayFx.light(f, TRACER, [[Vector3(0, 0, -0.9) * sc, Vector3(0, 0, 2.2) * sc, 0.26 * sc, 0.0]], 0.22, {"flow": 18.0, "taper": 0.8})


## A shield from him is a ring of amber dots closing on the ally: a formation.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	StrandFx.up(root, StrandFx.hoop(), LINE, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.25, 0)), 0.0, 0.16], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 1.0, 0)), 0.07, 0.12]],
		0.55, {"swell": Vector2(1.7, 1.0), "taper": 0.0, "beads": 14.0, "bead_speed": 0.6, "bead_power": 1.2})
	return true


## Form Up is drawn by the jets and the formation line.
func dash(_u, _rec: Dictionary) -> bool:
	return true


func struck(_ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> bool:
	return true


func moment_life(what: String) -> float:
	return 1.4 if what in ["block", "miss"] else 1.0


func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"passive":
			_cover(ev, u, target, root)
		"e_land":
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.8, 0.55, 2.0, 0.3), 0.55, 0.3)
		"e_break":
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.4, 0.6, 2.4, 0.5), 0.6, 0.35)
		"paid":
			# The sight snaps shut and the round goes in.
			StrandFx.up(root, StrandFx.hoop(), TRACER, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0)), Vector3(0, 1.0, 0)), 0.0, 0.2]], 0.3, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
			PilotFx.sparks(root, Color(TRACER[1]), Vector3(0, 1.0, 0), Vector3.ZERO, 18, 5.5, 0.16)
			RayFx.hoop(root, Vector3(0, 1.0, 0), Vector3.UP, Color(TRACER[1]), 1.3, 0.35)
		"miss":
			# The shot is off chasing foil.
			TossFx.fling(root, strip(), FOIL, FOIL_LIT, 8, Vector3(0, 1.3, 0), {"size": 0.3, "out": 3.2, "up": 1.6, "life": 0.7, "heat": 0.4, "metal": 0.7, "spin": 12.0})
			PilotFx.sparks(root, FOIL_LIT, Vector3(0, 1.3, 0), Vector3.ZERO, 7, 4.0, 0.12)
		"block":
			TossFx.fling(root, TossFx.shard(), PAINT, Color(TRACER[1]), 9, Vector3(0, 1.1, 0), {"size": 0.24, "out": 3.4, "up": 3.0, "life": 0.9, "heat": 0.4})
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.3, 0.7, 2.2, 0.7), 0.7, 0.5)
			RayFx.hoop(root, Vector3(0, 1.1, 0), Vector3.UP, Color(LINE[1]), 1.5, 0.35)


## Cover Fire: a thin bolt from his gun, or from the fighter over an ally.
func _cover(ev: Dictionary, u, target, root: Node3D) -> void:
	var own := int(ev.get("n", 0)) == 0
	var from := Vector3(float(ev.get("px", 0.0)), 1.0 if own else POST.y, float(ev.get("pz", 0.0)))
	var seen: bool = AbilityFx._ok(u) and AbilityFx.viewer_sees(u)
	if own and AbilityFx._ok(u) and u.get("kit") is WingmanKit:
		u.kit.cover_shown = Game.match_time
	if own and seen:
		var to_him := root.global_position - from
		if u.get("model") != null and u.model.has_method("cover_fire"):
			u.model.cover_fire(wrapf(atan2(to_him.x, to_him.z) - u.rotation.y, -PI, PI))
		var muzzle: Variant = GunShots.muzzle(u)
		if muzzle != null:
			from = muzzle
	if target == null or (own and not seen):
		# Nothing may point at someone the viewer can't see.
		return
	var way := root.global_position + Vector3(0, 1.0, 0) - from
	var at := from - root.global_position
	# A wide glow that lingers along the whole path, with the round inside it.
	RayFx.light(root, TRACER, [[at, way, 0.75, 0.0]], 0.5, {"flow": 14.0, "foot": 0.05, "tip": 0.15, "taper": 0.3})
	RayFx.light(root, TRACER, [[at, way, 0.34, 0.0], [at + way * 0.45, way * 0.55, 0.5, 0.05]], 0.32, {"flow": 26.0, "foot": 0.2, "tip": 0.2, "taper": 0.2})
	_flash(root, at, way.normalized(), 1.25)
	PilotFx.sparks(root, Color(TRACER[1]), Vector3(0, 1.0, 0), way.normalized() + Vector3.UP * 0.4, 14, 5.5, 0.18)
	_locked(root)


## Whoever Cover Fire hits: a gunsight snaps shut on them, facing the camera.
## (Marker Burst's sight lies on the deck and stays.)
func _locked(root: Node3D) -> void:
	var sight := Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(0, 1.0, 0))
	StrandFx.up(root, StrandFx.hoop(), TRACER, [[sight, 0.05, 0.24]], 0.6, {"swell": Vector2(1.7, 1.0), "taper": 0.0})
	var ticks := []
	for i in 4:
		var way := Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0))
		ticks.append(PilotFx.span(sight * (way * 0.55), sight * (way * 1.45), 0.1, 0.24))
	StrandFx.up(root, StrandFx.line(), TRACER, ticks, 0.55, {"taper": 0.3})


# --------------------------------------------------------- the foil cloud

## The cloud itself, under `zone` (WingmanKit.FoilCloud): strips turning
## around whoever it hangs on, as wide as it works.
func foil(zone) -> Node3D:
	var look := Node3D.new()
	zone.add_child(look)
	var life: float = maxf(zone.total, 0.5) + 0.3
	for i in 3:
		BeltFx.ring(look, strip(), FOIL, FOIL_LIT, 26 - 6 * i, zone.radius * (0.86 - 0.24 * i), life,
			{"size": 0.36, "high_at": 0.75 + 0.55 * i, "rough_r": 0.4, "rough_y": 0.5, "speed": 0.9 + 0.35 * i, "from": 0.25, "open": 0.3, "shut": 0.3, "spin": 5.0, "bob": 0.15, "metal": 0.35, "glow": 1.1})
	AbilityFx.particles(look, {"tex": "star", "col": FOIL_LIT, "pos": Vector3(0, 1.1, 0), "sphere": zone.radius * 0.8, "dir": Vector3.UP, "spread": 180.0, "speed": 0.3,
		"amount": 26, "life": 0.5, "size": 0.16})
	var deck := AbilityFx.ground_decal(look, Vector3.ZERO, FxCatalog.recipe("wingman:W", "", zone), zone.radius, Game.team_color(zone.team), "foil")
	AbilityFx.mark_zone(deck, zone.team, null)
	# It hurts nobody: the rim is pale foil, not the color of damage.
	deck.set_shader_parameter("edge_color", FOIL_LIT)
	deck.set_shader_parameter("intensity", 0.7)
	look.set_meta(&"deck", deck)
	return look


func turn_foil(zone, look: Node3D, _delta: float) -> void:
	look.visible = zone.host == null or AbilityFx.viewer_sees(zone.host)
	look.get_meta(&"deck").set_shader_parameter("fade", minf(smoothstep(0.0, 0.25, zone.total - zone.left), smoothstep(0.0, 0.3, zone.left)))


# ----------------------------------------------- what stays up in the air

## Every frame: gunsights over marked enemies, a fighter over every ally who
## has one, and the dotted line to the ally whose wing he is on. `kit.looks`
## holds the nodes, by what they show.
func present(kit, delta: float) -> void:
	_show_reach(kit, delta)
	var wanted := {}
	for u in kit.marks:
		if AbilityFx._ok(u) and u.alive and Game.match_time < kit.marks[u]:
			wanted["mark%d" % u.get_instance_id()] = u
	for u in kit.escorts:
		if AbilityFx._ok(u) and u.alive:
			wanted["jet%d" % u.get_instance_id()] = u
	for key in wanted:
		if not is_instance_valid(kit.looks.get(key)):
			kit.looks[key] = _sight() if key.begins_with("mark") else _jet(wanted[key])
	for key in kit.looks.keys():
		var n = kit.looks[key]
		if not is_instance_valid(n):
			kit.looks.erase(key)
		elif not wanted.has(key):
			kit.looks.erase(key)
			if n is Escort:
				n.leave()
			else:
				n.queue_free()
		elif n is Escort:
			n.blocks = kit.escorts[wanted[key]].blocks
		else:
			_aim_sight(n, wanted[key], delta)
	if kit.on_wing() and AbilityFx._ok(kit.c.carry.host) and not is_instance_valid(kit.line):
		var rider: Champion = kit.c
		kit.line = StrandFx.cord(rider, kit.c.carry.host, 600.0, LINE, [], 0.24)
		if kit.line != null:
			kit.line.from_up = 1.75
			kit.line.to_up = 1.95
			kit.line.held = kit.on_wing
			for l in kit.line.lines:
				l.mat.set_shader_parameter("beads", 6.0)
				l.mat.set_shader_parameter("bead_power", 1.8)
				l.mat.set_shader_parameter("wriggle", 0.0)
				l.mat.set_shader_parameter("wisp", 0.5)


## Cover Fire's reach, a dotted ring only the player flying him sees, while an
## ally is close enough for it to matter. It dims after a shot and is bright
## again once the next one is ready.
func _show_reach(kit, delta: float) -> void:
	var c: Champion = kit.c
	var reach: float = kit.pnum("reach")
	var show: bool = c == Game.player and not kit.is_guest() and c.alive \
			and not kit._allies_within(reach + REACH_NEAR).is_empty()
	if not is_instance_valid(kit.reach_ring):
		if not show:
			return
		var n := Node3D.new()
		c.add_child(n)
		n.position.y = 0.1
		StrandFx.up(n, StrandFx.hoop(), LINE, [[Transform3D(Basis.from_scale(Vector3(reach, 1, reach)), Vector3.ZERO), 0.0, 0.24]], INF_LIFE,
			{"taper": 0.0, "beads": 24.0, "bead_speed": 0.15, "bead_power": 1.4, "strength": 0.0})
		n.set_meta(&"lit", 0.0)
		kit.reach_ring = n
	var ring: Node3D = kit.reach_ring
	var since: float = Game.match_time - kit.cover_shown
	var ready: bool = since < 0.0 or since >= kit.pnum("every")
	var lit: float = move_toward(ring.get_meta(&"lit"), 0.0 if not show else (1.0 if ready else 0.3), delta * 5.0)
	ring.set_meta(&"lit", lit)
	ring.visible = lit > 0.01
	ring.get_child(0).mat.set_shader_parameter("strength", lit)


## A gunsight that closes on a marked enemy and stays there.
func _sight() -> Node3D:
	var n := Node3D.new()
	if not AbilityFx.spawn_into_world(n, Vector3.ZERO):
		return null
	StrandFx.up(n, StrandFx.hoop(), TRACER, [[Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85)), Vector3.ZERO), 0.0, 0.13]], 600.0, {"taper": 0.0})
	var ticks := []
	for i in 4:
		var way := Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0))
		ticks.append(PilotFx.span(way * 0.6, way * 1.15, 0.0, 0.13))
	StrandFx.up(n, StrandFx.line(), LINE, ticks, 600.0, {"taper": 0.3})
	n.scale = Vector3.ONE * 2.0
	return n


func _aim_sight(n: Node3D, u, delta: float) -> void:
	n.visible = AbilityFx.viewer_sees(u)
	n.global_position = u.global_position + Vector3(0, 0.12, 0)
	n.scale = n.scale.lerp(Vector3.ONE * AbilityFx._scale(u), 1.0 - exp(-14.0 * delta))
	n.rotation.y += delta * 0.9


## What flies over an ally: a skin's kit can send its own.
func _escort() -> Escort:
	return Escort.new()


func _jet(u) -> Node3D:
	var e := _escort()
	e.ally = u
	e.kit = self
	return e if AbilityFx.spawn_into_world(e, u.global_position + Vector3(0, SKY, 0) - Vector3(sin(u.rotation.y), 0, cos(u.rotation.y)) * 6.0) else null


## One of Scramble's fighters: dives in from above, holds over its ally's
## shoulder, and climbs away when its time is up.
class Escort extends Node3D:
	var ally
	var blocks := 0
	## The kit that sent it.
	var kit
	var _t := 0.0
	var _leaving := -1.0
	var _from := Vector3.INF
	var _was := Vector3.ZERO
	var _body: MeshInstance3D
	var _shield: Node3D

	func _ready() -> void:
		_from = global_position
		_was = _from
		_body = MeshInstance3D.new()
		_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_body)
		_shield = Node3D.new()
		add_child(_shield)
		_dress()

	## The small ship itself (_body), its engine, and the ring that says it still
	## blocks shots (_shield).
	func _dress() -> void:
		_body.mesh = kit.fighter_mesh()
		_body.material_override = kit._hull
		_body.scale = Vector3.ONE * 0.95
		FlameFx.light(_body, JET, [[Vector3(0, 0.02, -0.5), 0.16, 0.5, 0.0, Vector3(0, 0, -1)]], 60.0, Vector2.ZERO, false)
		StrandFx.up(_shield, StrandFx.hoop(), LINE, [[Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62)), Vector3.ZERO), 0.0, 0.09]], 600.0, {"taper": 0.0, "beads": 8.0, "bead_power": 1.2})

	func _process(delta: float) -> void:
		_t += delta
		if _leaving >= 0.0:
			_leaving += delta
			global_position += (Vector3(0, 9.0, 0) + global_basis.z * 14.0) * delta * smoothstep(0.0, 0.5, _leaving)
			_turn(delta)
			if _leaving > 0.9:
				queue_free()
			return
		if not AbilityFx._ok(ally):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(ally)
		var post: Vector3 = ally.global_position + POST.rotated(Vector3.UP, ally.rotation.y) + Vector3(0, 0.08 * sin(_t * 2.6), 0)
		if _t < 0.55:
			# Down in a steep curve that flattens out at the shoulder.
			var k := _t / 0.55
			global_position = _from.lerp(post, k).lerp(post, k * k)
		else:
			global_position = global_position.lerp(post, 1.0 - exp(-9.0 * delta))
		_shield.visible = blocks > 0
		_turn(delta)

	## Nose along the way it flies, or with its ally once it holds still.
	func _turn(delta: float) -> void:
		var way := global_position - _was
		_was = global_position
		var yaw: float = ally.rotation.y if AbilityFx._ok(ally) else rotation.y
		var pitch := 0.0
		if way.length() > 3.0 * delta:
			if Vector2(way.x, way.z).length() > 1.0 * delta:
				yaw = atan2(way.x, way.z)
			pitch = -atan2(way.y, maxf(Vector2(way.x, way.z).length(), 0.001))
		var bank := clampf(wrapf(yaw - rotation.y, -PI, PI), -0.7, 0.7)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-10.0 * delta))
		_body.rotation.x = lerpf(_body.rotation.x, clampf(pitch, -1.2, 1.2), 1.0 - exp(-12.0 * delta))
		_body.rotation.z = lerpf(_body.rotation.z, -bank, 1.0 - exp(-8.0 * delta))

	func leave() -> void:
		_leaving = 0.0
		_shield.visible = false
