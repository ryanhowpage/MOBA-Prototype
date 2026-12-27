class_name CouplerFx
extends RefCounted
## Coupler's chains and what runs down them (The Freight Link): the steel
## chains between linked enemies (Slack), the pulse when crowd control jumps
## across one, Runaway Train's grab chains and impact, and Drawbar's pull
## snaps. His casts and the thrown hook are in visuals/fx_kits/coupler.gd.
## Presentation only: AbilityFx and Coupler's model call in here and nothing
## touches the simulation.
##
## Hooks (all keyed on the recipe or the champion id "coupler"):
##   AbilityFx.passive  on_passive() for the kit's events: slack,
##                      drawbar_pull, train_grab, train_end
##   models/coupler.gd  ensure_drawer(): one world-level LinkLines draws every
##                      Coupler's CouplerKit.links_of (plus orphan_links)

const LIME := Color(0.84, 1.0, 0.35)
const WHITE := Color(0.95, 1.0, 0.88)
const IRON := Color("6B6F62")
const RUST := Color("6A4A32")
const LAMP := Color("FFF3C4")
const SMOKE_LOW := Color("26272A")
const SMOKE_HIGH := Color("7F817E")
const STEAM_LOW := Color("7C8274")
const STEAM_HIGH := Color("F1F5E2")
const KIT_PATH := "res://abilities/coupler_kit.gd"

static var _kit: Script = null
static var _kit_checked := false
## The one chain drawer in the world (LinkLines), made on first use.
static var _drawer: Node3D = null
## Online: linked pairs whose Coupler this client hasn't seen yet
## (ClientWorld._apply_coupler fills it each snapshot), drawn all the same.
static var orphan_links: Array = []


## Coupler's links as [{a, b, left}], read from the kit's store (filled from
## the snapshot on clients). Empty while the kit isn't on this branch.
static func links_of(c) -> Array:
	if not _kit_checked:
		_kit_checked = true
		if ResourceLoader.exists(KIT_PATH):
			_kit = load(KIT_PATH)
	if _kit == null or not is_instance_valid(c):
		return []
	var out = _kit.links_of(c)
	return out if out is Array else []


## Victim-side passive events: drawn where the victim is seen, even when
## Coupler himself is hidden (DedicatedServer routes them by the victim).
static func is_target_passive(ev: Dictionary) -> bool:
	return ev.get("st") == "passive:coupler" and ev.get("pe") in ["slack", "drawbar_pull", "train_end"]


static func release_world() -> void:
	if is_instance_valid(_drawer):
		_drawer.queue_free()
	_drawer = null
	orphan_links.clear()


## Makes the world's chain drawer if there isn't one. It lives in the game
## world, not on Coupler, so a Coupler in fog (hidden) doesn't hide chains
## between enemies the viewer can see.
static func ensure_drawer() -> void:
	if is_instance_valid(_drawer) and _drawer.is_inside_tree():
		return
	var parent: Node = Game.world if Game.world != null and is_instance_valid(Game.world) and Game.world.is_inside_tree() else null
	if parent == null:
		var tree := Engine.get_main_loop() as SceneTree
		parent = tree.current_scene if tree != null else null
	if parent == null:
		return
	_drawer = LinkLines.new()
	parent.add_child(_drawer)


## Every chain to draw: each Coupler's links, then the orphans.
static func all_links() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.coupler != null:
			for l in links_of(u):
				out.append(l.merged({"skin": VoyagerSkins.worn(u)}) if l is Dictionary else l)
	out.append_array(orphan_links)
	return out


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:coupler":
		return false
	# In the skin he wears, like his casts.
	var was := SkinKit.painting
	SkinKit.painting = SkinKit.of(SkinKit.worn_as("coupler", u))
	var done := _on_passive(ev, u)
	SkinKit.painting = was
	return done


static func _on_passive(ev: Dictionary, u) -> bool:
	var pe: String = ev.get("pe", "")
	var t = ev.get("tgt")
	var rec := FxCatalog.recipe("passive:coupler", "", u)
	match pe:
		"slack":
			# Crowd control ran down a chain: the partner's links flash white
			# and a ring snaps round the partner.
			if AbilityFx._ok(t):
				if is_instance_valid(_drawer):
					_drawer.pulse(t)
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					clamp_ring(r, 1.0)
					AbilityFx.burst(r, Vector3(0, 1.0, 0), rec, 0.6)
			return true
		"drawbar_pull":
			if AbilityFx._ok(t):
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					clamp_ring(r, 1.15)
					AbilityFx.burst(r, Vector3(0, 1.0, 0), rec, 0.8)
				if is_instance_valid(_drawer):
					_drawer.pulse(t)
				var p: Vector3 = t.global_position
				var dust := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0)
				if dust != null:
					steam(dust, 9, 0.4, 0.7, 2.0, 0.6, 0.7)
			return true
		"train_grab":
			if AbilityFx._ok(t) and AbilityFx._ok(u):
				_clear_grab(u, t)
				var line := SteelChain.new()
				line.name = "TrainGrab%d" % t.get_instance_id()
				line.from = u
				line.to = t
				line.left = float(ev.get("dur", 1.0)) + 0.1
				u.add_child(line)
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					clamp_ring(r, 1.0)
			return true
		"train_end":
			_clear_grab(u, t)
			if AbilityFx._ok(t):
				var p: Vector3 = t.global_position
				var r := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0)
				if r != null:
					var big: bool = ev.get("wall", false)
					crash(r, rec, 1.35 if big else 1.0)
			return true
	return false


## Drops Runaway Train's grab chain from Coupler to `t` (the drive ended,
## maybe early: a wall, a stun, death).
static func _clear_grab(u, t) -> void:
	if not AbilityFx._ok(u) or t == null or not is_instance_valid(t):
		return
	var old = u.get_node_or_null("TrainGrab%d" % t.get_instance_id())
	if old != null:
		u.remove_child(old)
		old.queue_free()


# ------------------------------------------------------------------ parts

static var _meshes := {}


static func _made(key: String, parts: Array) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in parts:
			st.append_from(p[0], 0, p[1])
		_meshes[key] = st.commit()
	return _meshes[key]


## A heavy stud link, long along Z, 0.42 m from end to end.
static func link_mesh() -> ArrayMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.085
	ring.outer_radius = 0.17
	ring.rings = 14
	ring.ring_segments = 7
	var stud := CylinderMesh.new()
	stud.top_radius = 0.03
	stud.bottom_radius = 0.03
	stud.height = 0.2
	stud.radial_segments = 6
	stud.rings = 1
	return _made("link", [[ring, Transform3D(Basis.from_scale(Vector3(0.78, 1.0, 1.24)), Vector3.ZERO)],
		[stud, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)]])


## Steam rolling out over the deck and up.
static func steam(root: Node3D, count: int, r: float, size: float, out: float, up: float, life: float, thick := 0.6) -> void:
	PuffFx.burst(root, STEAM_LOW, STEAM_HIGH, PuffFx.ring(count, r, size, out, up), life, thick)


## Sparks struck off iron.
static func sparks(root: Node3D, at: Vector3, way: Vector3, count: int, speed: float) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": LAMP, "pos": at, "amount": count, "life": 0.5, "speed": speed, "dir": way,
		"spread": 55.0, "gravity": Vector3(0, -9, 0), "size": 0.09, "once": true})


## Dark smoke from the stack.
static func smoke(root: Node3D, at: Vector3, count: int, size: float) -> void:
	var puffs := []
	for i in count:
		var side := Vector3(RiseFx.odd(i * 3) - 0.5, 0, RiseFx.odd(i * 7) - 0.5)
		puffs.append([at + side * 0.2, side * 1.2 + Vector3.UP * (1.2 + 1.2 * RiseFx.odd(i)), size * (0.7 + 0.6 * RiseFx.odd(i * 5)), 0.05 * i])
	PuffFx.burst(root, SMOKE_LOW, SMOKE_HIGH, puffs, 0.9, 0.6)


## Loose links and flakes of rust knocked off a chain.
static func scatter(root: Node3D, at: Vector3, count: int, size := 0.75, out := 2.6) -> void:
	TossFx.fling(root, link_mesh(), IRON, LIME, count, at, {"out": out, "up": 3.6, "size": size, "life": 0.8, "heat": 0.3, "metal": 0.6})


## A steel ring of links that snaps shut round a unit's waist.
static func clamp_ring(root: Node3D, sc: float) -> void:
	var ring := Clamp.new()
	ring.r = 0.62 * sc
	ring.position.y = 1.0
	root.add_child(ring)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(LIME), [
		[Transform3D(Basis.from_scale(Vector3.ONE * 0.72 * sc), Vector3(0, 1.0, 0)), 0.0, 0.3]], 0.5, {"swell": Vector2(1.7, 1.0), "taper": 0.0})


## The end of the line: torn deck, steam and loose links.
static func crash(root: Node3D, rec: Dictionary, sc: float) -> void:
	RiseFx.up(root, RiseFx.slab(), Color("59637A"), LIME, RiseFx.ring(9, 1.05 * sc, Vector3(0.62, 0.62, 0.6) * sc, 0.6), 0.75, 0.6, 0.86)
	steam(root, 12, 0.6 * sc, 1.0 * sc, 3.0, 1.2, 0.9)
	scatter(root, Vector3(0, 0.5, 0), 9 if sc > 1.1 else 6, 0.8, 3.2)
	AbilityFx.burst(root, Vector3(0, 0.6, 0), rec, 0.9 * sc)
	AbilityFx.flash(root, Vector3(0, 0.7, 0), WHITE, 0.8 * sc, 0.16)


# ------------------------------------------------------------ effect nodes

## Links in a ring that slams in to `r` and drops away.
class Clamp extends MultiMeshInstance3D:
	const COUNT := 11
	const LIFE := 0.5
	var r := 0.6
	var _t := 0.0

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = CouplerFx.link_mesh()
		mm.instance_count = COUNT
		multimesh = mm
		material_override = CouplerFx.chain_mat(1.4)
		_lay(2.0)

	func _lay(wide: float) -> void:
		for i in COUNT:
			var a := TAU * i / COUNT + _t * 2.0
			var way := Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.BACK, PI / 2.0 * (i % 2))
			multimesh.set_instance_transform(i, Transform3D(way * Basis.from_scale(Vector3.ONE * r / 0.66), Vector3(sin(a), 0, cos(a)) * r * wide))

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE:
			queue_free()
			return
		_lay(1.0 + 1.0 * pow(1.0 - clampf(_t / 0.12, 0.0, 1.0), 2.0))
		scale = Vector3.ONE * maxf(1.0 - smoothstep(LIFE - 0.12, LIFE, _t), 0.01)


## Steel that lime light runs through.
static func chain_mat(power := 0.5) -> StandardMaterial3D:
	var lime := SkinKit.toned(LIME)
	var mat := DarkRelay.hull_mat(SkinKit.toned(IRON.lerp(LIME, 0.05)))
	mat.metallic = 0.55
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = lime
	mat.emission_energy_multiplier = 0.08 * power
	return mat


## A real chain between two points: solid links with lime light running
## through them. Lay it each frame, or give it two ends to follow for `left`
## seconds (Runaway Train's grab, the thrown hook's line).
class SteelChain extends Node3D:
	const PITCH := 0.3
	const MOST := 48
	var from: Node3D
	var to: Node3D
	var left := 0.0
	var from_up := 1.0
	var to_up := 1.0
	var sag := 0.12
	## Whose skin it is drawn in (LinkLines).
	var skin := ""
	var _links: MultiMeshInstance3D
	var _mat: StandardMaterial3D
	var _light: StrandFx.Strands

	func _init() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = CouplerFx.link_mesh()
		mm.instance_count = MOST
		mm.visible_instance_count = 0
		_links = MultiMeshInstance3D.new()
		_links.multimesh = mm
		_mat = CouplerFx.chain_mat()
		_links.material_override = _mat
		add_child(_links)
		_light = StrandFx.up(self, StrandFx.line(), StrandFx.tint(CouplerFx.LIME), [[Transform3D.IDENTITY, 0.0, 0.32]], 36000.0,
			{"taper": 0.0, "beads": 2.0, "bead_speed": 1.4})
		_light.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4))

	func _ready() -> void:
		top_level = true

	## Strings it from `a` to `b`. `alpha` fades it, `hot` (0 to 1) flares it.
	func lay(a: Vector3, b: Vector3, droop: float, alpha := 1.0, hot := 0.0) -> void:
		global_transform = Transform3D.IDENTITY
		var way := b - a
		var span := way.length()
		visible = span > 0.25 and alpha > 0.03
		if not visible:
			return
		way /= span
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
		var face := Basis(side, way.cross(side) * -1.0, way).orthonormalized()
		var count := clampi(int(span / PITCH), 1, MOST)
		var fat := (1.0 + 0.3 * hot) * lerpf(0.4, 1.0, alpha)
		_links.multimesh.visible_instance_count = count
		for i in count:
			var u := (i + 0.5) / count
			var hang := droop * 4.0 * u * (1.0 - u)
			_links.multimesh.set_instance_transform(i, Transform3D(face * Basis(Vector3.BACK, PI / 2.0 * (i % 2)) * Basis.from_scale(Vector3.ONE * fat),
				a + way * span * u - Vector3(0, hang, 0)))
		_links.custom_aabb = AABB(a, Vector3.ZERO).expand(b).grow(1.0)
		_mat.emission_energy_multiplier = 0.05 + 1.6 * hot
		_light.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, span, 1)), a)
		_light.mat.set_shader_parameter("sag", droop)
		_light.mat.set_shader_parameter("strength", alpha * (0.14 + 1.1 * hot))

	func _process(delta: float) -> void:
		if from == null and to == null:
			return
		left -= delta
		if left <= 0.0 or not _held(from) or not _held(to):
			queue_free()
			return
		if not _seen(from) or not _seen(to):
			visible = false
			return
		lay(from.global_position + Vector3(0, from_up, 0), to.global_position + Vector3(0, to_up, 0), sag, clampf(left / 0.12, 0.0, 1.0), 0.15)

	## A unit that dies lets go of its end.
	func _held(n) -> bool:
		return AbilityFx._ok(n) and (not n is Unit or n.alive)

	func _seen(n: Node3D) -> bool:
		return AbilityFx.viewer_sees(n) if n is Unit else n.is_visible_in_tree()


## The chains between every linked pair (Slack), visible to both teams
## wherever both ends can be seen, whether or not Coupler is. One in the
## world (CouplerFx.ensure_drawer) for every Coupler. They fade in their last
## half second and flare when crowd control runs down them.
class LinkLines extends Node3D:
	var _pool: Array = []
	## Unit instance id -> seconds of white pulse left (Slack copies).
	var _pulses := {}

	func _ready() -> void:
		name = "CouplerLinks"
		top_level = true

	## Flashes every chain that touches `u`.
	func pulse(u) -> void:
		if is_instance_valid(u):
			_pulses[u.get_instance_id()] = 0.4

	## The chain drawn `i`th, made anew when it now belongs to someone in
	## another skin.
	func _entry(i: int, skin := "") -> SteelChain:
		if _pool.size() > i and _pool[i].skin != skin:
			_pool[i].queue_free()
			_pool[i] = _chain(skin)
		while _pool.size() <= i:
			_pool.append(_chain(skin))
		return _pool[i]

	func _chain(skin: String) -> SteelChain:
		var was := SkinKit.painting
		SkinKit.painting = SkinKit.of(skin)
		var chain := SteelChain.new()
		SkinKit.painting = was
		chain.skin = skin
		add_child(chain)
		return chain

	func _process(delta: float) -> void:
		for id in _pulses.keys():
			_pulses[id] = float(_pulses[id]) - delta
			if float(_pulses[id]) <= 0.0:
				_pulses.erase(id)
		var n := 0
		for l in CouplerFx.all_links():
			if not (l is Dictionary):
				continue
			var a = l.get("a")
			var b = l.get("b")
			if not AbilityFx._ok(a) or not AbilityFx._ok(b) or not a.get("alive") or not b.get("alive"):
				continue
			if not AbilityFx.viewer_sees(a) or not AbilityFx.viewer_sees(b):
				continue
			var hot := maxf(float(_pulses.get(a.get_instance_id(), 0.0)), float(_pulses.get(b.get_instance_id(), 0.0))) / 0.4
			var p0: Vector3 = a.global_position + Vector3(0, 1.0, 0)
			var p1: Vector3 = b.global_position + Vector3(0, 1.0, 0)
			# Slack when they stand close, taut near the 7 m where it breaks.
			var droop := 0.45 * (1.0 - clampf(p0.distance_to(p1) / 7.0, 0.0, 1.0)) * (1.0 - hot)
			_entry(n, str(l.get("skin", SkinKit.worn_as("coupler", null)))).lay(p0, p1, droop, clampf(float(l.get("left", 4.0)) / 0.5, 0.0, 1.0), hot)
			n += 1
		for j in range(n, _pool.size()):
			_pool[j].visible = false
