class_name CouplerFx
extends RefCounted
## Coupler's own effects (The Freight Link, Voyager Test): the lime chains
## between linked enemies (Slack), the pulse that runs down a chain when
## crowd control jumps across it, Buffer's rail-buffer ring, Runaway Train's
## grab chains, track marks and impact, and Drawbar's pull snaps. Olive steel
## chain with a lime glow. Presentation only: AbilityFx and Coupler's model
## call in here and nothing touches the simulation.
##
## Hooks (all keyed on the recipe or the champion id "coupler"):
##   AbilityFx.cast     cast() for coupler:W and coupler:R
##   AbilityFx.passive  on_passive() for the kit's events: slack,
##                      drawbar_pull, train_grab, train_end
##   models/coupler.gd  ensure_drawer(): one world-level LinkLines draws every
##                      Coupler's CouplerKit.links_of (plus orphan_links)

const LIME := Color(0.84, 1.0, 0.35)
const STEEL := Color(0.62, 0.66, 0.5)
const WHITE := Color(0.95, 1.0, 0.88)
## Runaway Train's drive length from the design (used when the cast event
## doesn't carry one).
const TRAIN_DRIVE := 8.0
const KIT_PATH := "res://abilities/coupler_kit.gd"

static var _kit: Script = null
static var _kit_checked := false
## The one chain drawer in the world (LinkLines), made on first use.
static var _drawer: Node3D = null
## Online: linked pairs whose Coupler this client hasn't seen yet
## (ClientWorld._apply_coupler fills it each snapshot), drawn all the same.
static var orphan_links: Array = []


## True for a unit built from data/coupler.tres.
static func is_coupler(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "coupler"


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
			out.append_array(links_of(u))
	out.append_array(orphan_links)
	return out


static func _aim_dir(ev: Dictionary, u) -> Vector3:
	var o: Vector3 = u.global_position
	var d := Vector3(float(ev.get("px", o.x)) - o.x, 0.0, float(ev.get("pz", o.z)) - o.z)
	if d.length() < 0.05:
		d = -u.global_basis.z
		d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


# ------------------------------------------------------------------ casts

## Draws coupler:W and coupler:R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"coupler:W":
			buffer(u, rec)
			return true
		"coupler:R":
			var drive := float(ev.get("rng", 0.0))
			runaway_train(u, _aim_dir(ev, u), rec, drive if drive > 0.0 else TRAIN_DRIVE)
			return true
	return false


## Buffer: four rail-buffer plates slam out round him on a hex ground, a
## thick lime shield ring that tightens onto his hull.
static func buffer(u, rec: Dictionary) -> void:
	var root := AbilityFx.attach_root(u, 1.0)
	if root == null:
		return
	AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	AbilityFx.shock_ring(root, Vector3(0, 0.9, 0), LIME, 1.3, 0.35, 0.14)
	AbilityFx.shock_ring(root, Vector3(0, 0.5, 0), WHITE, 0.9, 0.3, 0.06)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), LIME, 1.4, 0.25)
	for k in 4:
		var d := Vector3(sin(k * PI * 0.5 + PI * 0.25), 0.0, cos(k * PI * 0.5 + PI * 0.25))
		var plate := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.22
		cyl.bottom_radius = 0.22
		cyl.height = 0.05
		cyl.radial_segments = 14
		plate.mesh = cyl
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(LIME, 0.75)
		plate.material_override = m
		root.add_child(plate)
		plate.position = Vector3(0, 1.0, 0) + d * 0.45
		plate.basis = AbilityFx._basis_along(d)
		var tw := plate.create_tween()
		tw.tween_property(plate, "position", Vector3(0, 1.0, 0) + d * 0.95, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.6)


## Runaway Train: two glowing rails laid along the drive, chevron sleepers
## and a headlamp flash where he sets off.
static func runaway_train(u, dir: Vector3, rec: Dictionary, drive: float) -> void:
	var o: Vector3 = u.global_position
	var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.6)
	if root == null:
		return
	AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	AbilityFx.flash(root, Vector3(0, 1.2, 0) + dir * 0.6, WHITE, 2.2, 0.3)
	var side := dir.cross(Vector3.UP).normalized()
	var base := Vector3(o.x, 0.05, o.z)
	for s in [-0.55, 0.55]:
		AbilityFx.beam(base + side * s, base + side * s + dir * drive, LIME, 1.4, 0.06)
	var n := int(drive / 1.2)
	for k in n:
		var p := base + dir * (0.6 + 1.2 * k)
		AbilityFx.beam(p - side * 0.75, p + side * 0.75, Color(STEEL, 0.7), 1.2 + 0.03 * k, 0.05)


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:coupler":
		return false
	var pe: String = ev.get("pe", "")
	var t = ev.get("tgt")
	var rec := FxCatalog.recipe("passive:coupler")
	match pe:
		"slack":
			# Crowd control ran down a chain: the partner's links flash white
			# and a ring snaps round the partner.
			if AbilityFx._ok(t):
				if is_instance_valid(_drawer):
					_drawer.pulse(t)
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					AbilityFx.shock_ring(r, Vector3(0, 1.0, 0), LIME, 0.9, 0.3, 0.08)
					AbilityFx.burst(r, Vector3(0, 1.0, 0), rec, 0.6)
			return true
		"drawbar_pull":
			if AbilityFx._ok(t):
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					AbilityFx.burst(r, Vector3(0, 1.0, 0), rec, 0.8)
					AbilityFx.flash(r, Vector3(0, 1.0, 0), WHITE, 0.8, 0.15)
			return true
		"train_grab":
			if AbilityFx._ok(t) and AbilityFx._ok(u):
				_clear_grab(u, t)
				var line = AbilityFx.Tether.new()
				line.name = "TrainGrab%d" % t.get_instance_id()
				line.caster = u
				line.shot = t
				line.color = LIME
				line.held = true
				line.remaining = float(ev.get("dur", 1.0)) + 0.1
				u.add_child(line)
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					AbilityFx.shock_ring(r, Vector3(0, 1.0, 0), LIME, 0.8, 0.25, 0.08)
			return true
		"train_end":
			_clear_grab(u, t)
			if AbilityFx._ok(t):
				var p: Vector3 = t.global_position
				var r := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0)
				if r != null:
					var big: bool = ev.get("wall", false)
					AbilityFx.shock_ring(r, Vector3(0, 0.06, 0), LIME, 1.7 if big else 1.2, 0.45, 0.1)
					AbilityFx.shock_ring(r, Vector3(0, 0.06, 0), WHITE, 0.9, 0.3, 0.06)
					AbilityFx.burst(r, Vector3(0, 0.6, 0), rec, 1.2 if big else 0.9)
					if big:
						AbilityFx.flash(r, Vector3(0, 0.8, 0), WHITE, 2.0, 0.25)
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


# ------------------------------------------------------------ effect nodes

## The chains between every linked pair (Slack), visible to both teams
## wherever both ends can be seen, whether or not Coupler is. One in the
## world (CouplerFx.ensure_drawer) for every Coupler. Each chain is a scrolling
## lime beam with steel links strung along it, sagging a little, fading in
## its last half second.
class LinkLines extends Node3D:
	const LINKS_PER := 7
	## One entry per drawn chain: {beam, mat, links: [MeshInstance3D], pulse}.
	var _pool: Array = []
	var _link_mesh: TorusMesh
	var _link_mat: StandardMaterial3D
	## Unit instance id -> seconds of white pulse left (Slack copies).
	var _pulses := {}

	func _ready() -> void:
		name = "CouplerLinks"
		top_level = true
		_link_mesh = TorusMesh.new()
		_link_mesh.inner_radius = 0.06
		_link_mesh.outer_radius = 0.11
		_link_mesh.rings = 10
		_link_mesh.ring_segments = 6
		_link_mat = StandardMaterial3D.new()
		_link_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_link_mat.albedo_color = CouplerFx.LIME
		_link_mat.emission_enabled = true
		_link_mat.emission = CouplerFx.LIME
		_link_mat.emission_energy_multiplier = 1.6

	## Flashes every chain that touches `u`.
	func pulse(u) -> void:
		if is_instance_valid(u):
			_pulses[u.get_instance_id()] = 0.35

	func _entry(i: int) -> Dictionary:
		while _pool.size() <= i:
			var beam := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.05
			cyl.bottom_radius = 0.05
			cyl.height = 1.0
			cyl.radial_segments = 6
			cyl.cap_top = false
			cyl.cap_bottom = false
			beam.mesh = cyl
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := ShaderMaterial.new()
			m.shader = AbilityFx.BEAM_SHADER
			m.set_shader_parameter("color", CouplerFx.LIME)
			m.set_shader_parameter("scroll", 0.6)
			beam.material_override = m
			add_child(beam)
			var links: Array = []
			for k in LINKS_PER:
				var li := MeshInstance3D.new()
				li.mesh = _link_mesh
				li.material_override = _link_mat
				li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(li)
				links.append(li)
			_pool.append({"beam": beam, "mat": m, "links": links})
		return _pool[i]

	func _hide_from(i: int) -> void:
		for j in range(i, _pool.size()):
			_pool[j].beam.visible = false
			for li in _pool[j].links:
				li.visible = false

	func _process(delta: float) -> void:
		global_transform = Transform3D.IDENTITY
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
			var e := _entry(n)
			n += 1
			var p0: Vector3 = a.global_position + Vector3(0, 1.0, 0)
			var p1: Vector3 = b.global_position + Vector3(0, 1.0, 0)
			var span := p0.distance_to(p1)
			var alpha := clampf(float(l.get("left", 4.0)) / 0.5, 0.0, 1.0)
			var hot := maxf(float(_pulses.get(a.get_instance_id(), 0.0)), float(_pulses.get(b.get_instance_id(), 0.0))) / 0.35
			var beam: MeshInstance3D = e.beam
			beam.visible = span > 0.2
			var mat: ShaderMaterial = e.mat
			mat.set_shader_parameter("color", CouplerFx.LIME.lerp(CouplerFx.WHITE, hot))
			mat.set_shader_parameter("alpha", alpha * (0.55 + 0.45 * hot))
			beam.global_position = (p0 + p1) * 0.5 + Vector3(0, -0.12, 0)
			beam.global_basis = AbilityFx._basis_along(p1 - p0) * Basis.from_scale(Vector3(1.0 + hot, span, 1.0 + hot))
			# Links strung along the chain with a slight sag, alternating turns.
			var dir := (p1 - p0).normalized() if span > 0.01 else Vector3.FORWARD
			for k in LINKS_PER:
				var li: MeshInstance3D = e.links[k]
				var t := (k + 0.5) / LINKS_PER
				li.visible = span > 0.6 and alpha > 0.05
				var sag := -0.3 * sin(PI * t) * clampf(span / 6.0, 0.2, 1.0)
				li.global_position = p0.lerp(p1, t) + Vector3(0, sag, 0)
				var bas := AbilityFx._basis_along(dir)
				li.global_basis = bas * Basis(Vector3.UP, PI * 0.5 * (k % 2)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 1.6) * (1.0 + 0.4 * hot))
		_hide_from(n)
