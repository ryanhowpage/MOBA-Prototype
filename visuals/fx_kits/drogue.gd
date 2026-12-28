extends FxKit
## Drogue's effects: scorched steel, a patched chute and the heat of coming
## down too fast.

## Edge, body and heart of a re-entry fire.
const HEAT := ["B8440A", "FFA02C", "FFEFC0"]
const STEEL := Color("4C535E")
const SCORCH := Color("2E3036")
const EMBER := Color("FFB648")
const DECK := Color("59637A")
const CLOTH := Color("E9E4D8")
const DUST := Color("6A6258")
const DUST_LIT := Color("B8AB98")

static var _spike_mesh: ArrayMesh
static var _canopy_mesh: ArrayMesh
static var _foil_mesh: BoxMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/drogue.gdshader")
	grounds = ["high_orbit", "piton", "blackout", "ripcord", "drop"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"piton":
			RiseFx.up(root, RiseFx.slab(), DECK, EMBER, RiseFx.ring(4, 0.55 * sc, Vector3(0.4, 0.35, 0.5) * sc, 0.6), 0.4, 0.6, 0.85)
			PuffFx.burst(root, DUST, DUST_LIT, PuffFx.ring(6, 0.45 * sc, 0.5, 1.6, 0.4), 0.5, 0.45)
		"blackout":
			_chaff(root, sc)
		"ripcord":
			PuffFx.burst(root, DUST, DUST_LIT, PuffFx.ring(8, 0.4 * sc, 0.6, 2.2, 0.5), 0.6, 0.5)
			FlameFx.light(root, HEAT, FlameFx.ring(4, 0.4 * sc, 0.6, 0.8 * sc), 0.4)
		"drop":
			# The boosters fire: he goes straight up on a column of fire.
			FlameFx.light(root, HEAT, FlameFx.ring(4, 0.28 * sc, 1.2 * sc, 3.6 * sc) + FlameFx.ring(9, 0.8 * sc, 0.9, 1.3 * sc, 0.03), 0.75)
			PuffFx.burst(root, Color("4A4440"), DUST_LIT, PuffFx.ring(14, 0.6 * sc, 1.0, 4.0, 0.8, 0.05), 1.0, 0.65)
			RiseFx.up(root, RiseFx.slab(), DECK, EMBER, RiseFx.ring(7, 0.9 * sc, Vector3(0.5, 0.5, 0.6) * sc, 0.7), 0.7, 0.6, 0.85)
		_:
			# High Orbit: two contrails climb around him.
			RibbonFx.strands(root, HEAT, [RibbonFx.coil(0.85 * sc, 1.1, 0.15, 2.1 * sc, 0.4, -0.3), RibbonFx.coil(0.85 * sc, 1.1, 0.15, 2.1 * sc, 0.4 + PI, -0.3)],
					0.42, 0.4, 0.1, 0.4)
			PuffFx.burst(root, DUST, DUST_LIT, PuffFx.ring(6, 0.5 * sc, 0.45, 1.4, 0.3), 0.6, 0.4)


## Radar Blackout: canisters pop and the air fills with tumbling foil.
func _chaff(root: Node3D, sc: float) -> void:
	if _foil_mesh == null:
		_foil_mesh = BoxMesh.new()
		_foil_mesh.size = Vector3(1.0, 0.08, 0.45)
	var foil := {"cold": Color("D6DDE6"), "hot": Color("FFE9B0"), "gravity": 5.0, "drag": 3.2, "tumble": 11.0, "glow": 1.2, "cool": 0.25, "glint": 3.2}
	var from := Vector3(0, 1.3 * sc, 0)
	SprayFx.burst(root, _foil_mesh, 46, from, 0.25, 7.0, 6.0, 0.25, 1.35, foil)
	SprayFx.burst(root, _foil_mesh, 26, from, 0.2, 4.0, 9.0, 0.19, 1.4, foil, Vector3.ZERO, 0.08)
	SprayFx.burst(root, _drum(), 5, from, 0.3, 3.0, 4.0, 0.22, 1.1, {"cold": STEEL, "hot": EMBER, "gravity": 12.0, "tumble": 9.0, "glow": 1.5, "cool": 0.4})
	PuffFx.burst(root, SCORCH, Color("8D929C"), PuffFx.ring(12, 0.55 * sc, 1.0, 2.4, 1.3) + PuffFx.ring(5, 0.2, 0.9, 0.8, 2.6), 0.9, 0.6)
	AbilityFx.flash(root, from, Color("FFF2CF"), 1.3 * sc, 0.15)


static func _drum() -> CylinderMesh:
	var m := AbilityFx._cyl(0.3, 1.0)
	m.radial_segments = 8
	return m


## Pod Spike: pitons punch up through the deck along the line, out to a big
## one at its end. Ripcord: leaves the chute behind. Drop: watches him until he is back on the ground.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	match rec.ground:
		"piton":
			_spikes(root, AbilityFx.aim_dir(ev, u), float(ev.get("rng", 3.0)), float(ev.get("aw", 1.2)))
		"ripcord":
			AbilityFx.dash_trail(u, rec)
		"drop":
			var fall := Falling.new()
			fall.u = u
			fall.aim = Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 0.0)))
			var a = AbilityFx._ability_of(u, "R")
			fall.wait = float(ev.get("flight_time", a.flight_time if a != null else 1.25))
			AbilityFx.spawn_into_world(fall, u.global_position)


func _spikes(root: Node3D, way: Vector3, reach: float, width: float) -> void:
	var side := way.cross(Vector3.UP)
	# Every one leans the way the blow went.
	var lean := Basis(Vector3.UP.cross(way).normalized(), 0.55)
	var steps := clampi(roundi(reach / 0.5), 4, 14)
	var pieces := []
	var torn := []
	for i in steps:
		var far := lerpf(0.75, reach, float(i + 1) / steps)
		var end := i == steps - 1
		var off := 0.0 if end else (0.24 if i % 2 == 0 else -0.24) * width
		var big := 1.65 if end else 0.7 + 0.5 * float(i) / steps
		pieces.append([Transform3D(lean * Basis.from_scale(Vector3(0.34 + 0.12 * big, big, 0.34 + 0.12 * big)), way * (far - 0.4 * big) + side * off), 0.016 * i])
		var turn := Basis(Vector3.UP, RiseFx.odd(i) * TAU) * Basis(Vector3.RIGHT, 0.5)
		torn.append([Transform3D(turn * Basis.from_scale(Vector3(0.42, 0.34, 0.5)), way * far - side * off * 1.3), 0.016 * i + 0.01])
	RiseFx.up(root, _spike(), SCORCH, EMBER, pieces, 0.75, 1.6, 0.78)
	RiseFx.up(root, RiseFx.slab(), DECK, DECK.lightened(0.25), torn, 0.6, 0.1, 0.85)
	var tip := Node3D.new()
	root.add_child(tip)
	tip.position = way * (reach - 0.2)
	FlameFx.light(tip, HEAT, FlameFx.ring(6, 0.4, 0.7, 1.0, 0.05), 0.5)
	PuffFx.burst(tip, DUST, DUST_LIT, PuffFx.ring(8, 0.4, 0.6, 2.0, 0.6, 0.05), 0.6, 0.5)


## A square forged piton, one unit tall, with a hammered collar.
static func _spike() -> ArrayMesh:
	if _spike_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := [[0.0, 0.30], [0.12, 0.30], [0.16, 0.42], [0.26, 0.42], [0.30, 0.28], [1.0, 0.0]]
		for k in rings.size() - 1:
			for i in 4:
				var a := TAU * i / 4.0
				var b := TAU * (i + 1) / 4.0
				var lo: Array = rings[k]
				var hi: Array = rings[k + 1]
				var face := [Vector3(cos(a) * lo[1], lo[0], sin(a) * lo[1]), Vector3(cos(a) * hi[1], hi[0], sin(a) * hi[1]),
					Vector3(cos(b) * hi[1], hi[0], sin(b) * hi[1]), Vector3(cos(b) * lo[1], lo[0], sin(b) * lo[1])]
				RiseFx._face(st, face if hi[1] > 0.0 else [face[0], face[1], face[3]])
		_spike_mesh = st.commit()
	return _spike_mesh


## Ripcord: the chute snaps open where he stood and is cut away.
func dash(u, _rec: Dictionary) -> bool:
	var c := BlazeFx.comet(u, HEAT, 2.1, 0.7)
	if c != null:
		c.step = 1.3
		c.size = 0.9
	var chute := AbilityFx.spawn_root(Vector3(u.global_position.x, 0, u.global_position.z), 1.3)
	if chute != null and AbilityFx.viewer_sees(u):
		var open := _canopy(1.5)
		chute.add_child(open)
		open.position = Vector3(0, 1.5, 0)
		open.scale = Vector3(0.15, 0.5, 0.15)
		var tw := open.create_tween()
		tw.tween_property(open, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(open, "position:y", 2.3, 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(open, "position:y", 2.9, 0.45)
		tw.parallel().tween_property(open, "rotation", Vector3(0.5, 0.6, 0.35), 0.6)
		tw.parallel().tween_property(open, "scale", Vector3(0.5, 0.15, 0.5), 0.35).set_delay(0.3).set_ease(Tween.EASE_IN)
		tw.tween_property(open, "scale", Vector3.ONE * 0.01, 0.12)
	return true


## A round chute with striped gores and cut lines, `r` meters across the skirt.
static func _canopy(r: float) -> Node3D:
	if _canopy_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gores := 12
		for i in gores:
			st.set_color(CLOTH if i % 2 == 0 else Color("E08A2E"))
			for k in 4:
				var t0 := 0.14 + 0.86 * k / 4.0
				var t1 := 0.14 + 0.86 * (k + 1) / 4.0
				var a := TAU * i / gores
				var b := TAU * (i + 1) / gores
				# The skirt scallops in between the lines.
				RiseFx._face(st, [_on_dome(a, t0), _on_dome(b, t0), _on_dome(b, t1), _on_dome(a, t1)])
		_canopy_mesh = st.commit()
	var out := Node3D.new()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 0.95
	cloth.emission_enabled = true
	cloth.emission = Color(0.16, 0.14, 0.11)
	var top := AbilityFx._mesh(out, _canopy_mesh, cloth, Vector3.ZERO, Vector3.ZERO)
	top.scale = Vector3(r * 0.5, r * 0.42, r * 0.5)
	for i in 6:
		var a := TAU * i / 6.0
		var from := Vector3(cos(a) * r * 0.5, 0, sin(a) * r * 0.5)
		var to := Vector3(0, -r * 0.75, 0)
		var line := AbilityFx._mesh(out, AbilityFx._cyl(0.012, 1.0), DarkRelay.hull_mat(CLOTH.darkened(0.3)), (from + to) * 0.5, Vector3.ZERO)
		line.basis = AbilityFx._basis_along(to - from) * Basis.from_scale(Vector3(1, from.distance_to(to), 1))
	return out


static func _on_dome(a: float, t: float) -> Vector3:
	return Vector3(cos(a) * sin(t * 1.62), cos(t * 1.62), sin(a) * sin(t * 1.62))


func help(_root: Node3D, _rec: Dictionary, _sc: float, _u, _src) -> bool:
	return true


## Drop's landing: the pod's shell slams in, breaks the deck and falls open.
static func slam(at: Vector3, team: int, r: float) -> void:
	var root := AbilityFx.spawn_root(Vector3(at.x, 0, at.z), 1.7)
	if root == null:
		return
	var rec := FxCatalog.recipe("drogue:R")
	var mark := AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	AbilityFx.mark_zone(mark, team, null)
	RiseFx.up(root, RiseFx.plate(), SCORCH, EMBER, RiseFx.ring(6, r * 0.62, Vector3(0.95, 1.25, 0.9), 0.75, 0.02, 0.0), 0.95, 1.5, 0.84)
	RiseFx.up(root, RiseFx.slab(), DECK, DECK.lightened(0.25), RiseFx.ring(13, r * 0.92, Vector3(0.6, 0.55, 0.7), 0.7, 0.04), 0.8, 0.1, 0.85)
	FlameFx.light(root, HEAT, FlameFx.ring(4, r * 0.25, r * 0.9, r * 1.4) + FlameFx.ring(10, r * 0.75, r * 0.5, r * 0.6, 0.05), 0.7)
	PuffFx.burst(root, DUST, DUST_LIT, PuffFx.ring(16, r * 0.6, 1.1, 5.0, 0.9), 0.9, 0.65)
	AbilityFx.flash(root, Vector3(0, 0.6, 0), EMBER, r * 1.2, 0.2)


## Follows one Drop: the pod comes down on its mark in the last moments, and
## slams in when he lands. It asks whether the viewer can see before it draws.
class Falling extends SkinKit.Trail:
	const LEAD := 0.45
	const HIGH := 12.0
	var u
	var aim := Vector3.ZERO
	var wait := 1.25
	var _t := 0.0
	var _up := false
	var _mark = null
	## Where it comes down: under the mark, or where he last had track of it.
	var _spot := Vector3.INF
	var _pod: Node3D

	func _advance(delta: float) -> void:
		_t += delta
		if u == null or not is_instance_valid(u) or not u.is_inside_tree() or not u.alive or _t > wait + 1.0:
			queue_free()
			return
		var flying: bool = u.jump_time > 0.0
		_up = _up or flying
		if _up and not flying:
			if Game.viewer_sees_landing(u.team, u.global_position):
				DROGUE.slam(u.global_position, u.team, u.abilities.R.radius if u.abilities.get("R") != null else 1.5)
			queue_free()
			return
		if _t < wait - LEAD:
			return
		if _mark == null:
			_mark = _marked()
		var tracked := _is_marked(_mark)
		if tracked:
			_spot = _mark.global_position
		if _spot == Vector3.INF or not (AbilityFx.viewer_sees(_mark) if tracked else Game.viewer_sees_landing(u.team, _spot)):
			if _pod != null:
				_pod.visible = false
			return
		if _pod == null:
			_pod = DROGUE._capsule()
			add_child(_pod)
		_pod.visible = true
		var k := clampf((_t - wait + LEAD) / LEAD, 0.0, 1.0)
		global_position = _spot + Vector3(0, lerpf(HIGH, 0.4, pow(k, 1.4)), 0)

	## Who he is coming down on: the marked enemy nearest where he aimed.
	func _marked():
		var best = null
		for e in Game.units:
			if not is_instance_valid(e) or e.team == u.team or not e.is_champion or not _is_marked(e):
				continue
			if best == null or Game.flat_dist(e.global_position, aim) < Game.flat_dist(best.global_position, aim):
				best = e
		return best

	func _is_marked(e) -> bool:
		return e != null and is_instance_valid(e) and e.is_inside_tree() and e.alive \
				and e.drop_marked_until > (0.0 if e.puppet else Game.match_time)


## The pod on its way down: heat shield first, wrapped in fire.
static func _capsule() -> Node3D:
	var pod := Node3D.new()
	var shell := CylinderMesh.new()
	shell.bottom_radius = 0.62
	shell.top_radius = 0.34
	shell.height = 1.1
	shell.radial_segments = 12
	AbilityFx._mesh(pod, shell, DarkRelay.hull_mat(STEEL), Vector3(0, 0.75, 0), Vector3.ZERO)
	var shield := SphereMesh.new()
	shield.radius = 0.68
	shield.height = 0.5
	AbilityFx._mesh(pod, shield, DarkRelay.glow_mat(Color("FFC766"), 2.4), Vector3(0, 0.2, 0), Vector3.ZERO)
	var tongues := [[Vector3(0, 0.1, 0), 1.7, 4.4, 0.0]]
	for i in 6:
		var a := TAU * i / 6.0
		tongues.append([Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), 0.9, 2.6 + 0.9 * RiseFx.odd(i), 0.0])
	var fire := FlameFx.light(pod, HEAT, tongues, 60.0)
	fire.age = 0.2
	fire.glow.albedo_color.a = 0.0
	fire.glow = null
	return pod


const DROGUE := preload("res://visuals/fx_kits/drogue.gd")
