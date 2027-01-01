class_name StructureDebris
extends Node3D
## A destroyed tower, lane gate or core crumbling into rubble that stays on
## the map. Visual only: no collision, no walk circles, no simulation state.
## Sounds (tools/sfx_gen/kits/structures.py): a crumble as it breaks up and sinks,
## then a clatter as the first chunks hit the ground and roll to rest.
##
## When a structure dies (Game.unit_died, offline and on online clients
## alike, see FxDirector), crumble() copies the structure's own meshes into a
## shell that shakes, tilts and sinks into the ground under a cloud of dust,
## while chunks in the structure's paint break off, tumble and settle around
## its base. The shell is copied from whatever the structure draws, so a
## re-sculpted tower crumbles the same way with no change here.
##
## What stays: the settled chunks, a jagged stump where the structure stood
## and a scorch mark, all in one MultiMesh (one draw call) plus the scorch
## quad. A tower on a map with ruins (Relay Prime, The Delta) leaves no stump:
## its TowerRuin draws the stump, and hides this rubble while a recaptured
## tower stands there (show_near).

## Seconds the shell takes to sink; the ruin stump appears once dust hides it.
const SINK_TIME := 1.9
## Seconds before the shell starts sinking (the shudder).
const SHUDDER := 0.35
## Seconds after which the chunks stop moving and the node stops processing.
const SETTLE_TIME := 3.2
const GRAVITY := 14.0
## Scorched structure paint (NpcLook.STRUCTURE / RUIN family).
const CHUNK_COLORS := [Color("7A7F88"), Color("5E626A"), Color("5E5A58"), Color("44464C"), Color("8E939C")]
const EMBER := Color("FF7A3D")

## "tower", "gate" or "core".
var kind := "tower"
## True once the crumble finished (chunks at rest).
var settled := false
## Where every rubble piece rests once settled (the MultiMesh's transforms;
## kept here too because a headless MultiMesh stores none).
var pieces: Array[Transform3D] = []
var _t := 0.0
var _shell: Node3D
var _shell_drop := 4.0
var _tilt_axis := Vector3.RIGHT
var _tilt_max := 0.2
var _mm: MultiMesh
## Per moving chunk: [index, pos, vel, basis, spin_axis, spin_speed, size, rest_y, bounced].
var _flying: Array = []
var _smoke: Node3D
var _team_color := Color.WHITE
## True once the first chunk hit the ground (the settle clatter played).
var _landed := false

## How many structures have fallen (a TowerRuin looks for rubble when it changes).
static var fallen := 0

static var _chunk_mesh: Mesh
static var _chunk_mat: StandardMaterial3D
static var _scorch_mat: StandardMaterial3D


## The kind of rubble a unit leaves, or "" if it leaves none.
static func kind_of(u) -> String:
	if u is Tower:
		return "tower"
	if u is LaneGate:
		return "gate"
	if u is CoreStructure:
		return "core"
	return ""


## Crumbles structure `u` (still in the tree, about to be freed or hidden)
## into rubble under `world`. Returns the debris, or null if `u` leaves none.
## `held`: the copy stands there whole until release() (visuals/match_ending.gd).
static func crumble(world: Node, u, held := false) -> StructureDebris:
	var k := kind_of(u)
	if k == "" or world == null or not world.is_inside_tree() or not is_instance_valid(u) or not u.is_inside_tree():
		return null
	var pos: Vector3 = u.global_position
	pos.y = 0.0
	# A second fall on the same spot (a recaptured tower destroyed again)
	# replaces the old rubble.
	for d in world.get_tree().get_nodes_in_group("structure_debris"):
		if d is StructureDebris and Game.flat_dist(d.global_position, pos) < 1.0:
			d.queue_free()
	var d := StructureDebris.new()
	d.kind = k
	d.name = "StructureDebris"
	world.add_child(d)
	d.global_position = pos
	var pillars: Array = []
	if u.has_method("walk_circles"):
		for c in u.walk_circles():
			pillars.append(Vector3(c.x - pos.x, 0.0, c.y - pos.z))
	if pillars.is_empty():
		pillars.append(Vector3.ZERO)
	# Only maps with team systems leave a TowerRuin (the tutorial and
	# practice range have no map id and no ruins).
	var ruin_follows := k == "tower" and Game.map_id in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA]
	d._build(u, pillars, ruin_follows, u.team_color)
	# The copy takes its place (online the puppet lingers until the next
	# snapshot drops it; a core is only hidden).
	u.visible = false
	d._team_color = u.team_color
	if held:
		d.set_process(false)
	else:
		d._burst()
	return d


## Stops a structure that has only just begun to fall, whole again, until release().
func hold() -> void:
	if settled or _t > SHUDDER:
		return
	_t = 0.0
	if _shell != null:
		_shell.position = Vector3.ZERO
	set_process(false)


## Lets a held structure fall.
func release() -> void:
	if settled or is_processing():
		return
	set_process(true)
	_burst()


## The blast and the sound it begins to fall with.
func _burst() -> void:
	NpcFx.death(get_parent(), global_position, "tower", _team_color, 1.0 if kind != "core" else 1.6)
	Audio.play_at("world/rubble_crumble", global_position, 3.0 if kind == "core" else 0.0)


## Rebuild from a recorded death even when the structure is long gone.
## No death event, shell meshes, smoke or impact sounds on a seek.
static func restore(world: Node, desc: Dictionary) -> void:
	var d := StructureDebris.new()
	d.kind = desc.kind
	world.add_child(d)
	d.global_position = Vector3(desc.x, 0.0, desc.z)
	var pillars := [Vector3.ZERO]
	if d.kind == "gate":
		var side := Vector3.RIGHT.rotated(Vector3.UP, desc.get("rot", 0.0)) * LaneGate.PYLON_OFFSET
		pillars = [side, -side]
	var ruin := d.kind == "tower" and Game.map_id in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA]
	d._build(null, pillars, ruin, Game.team_color(desc.team))
	d._t = SETTLE_TIME
	d._finish()


## True while a structure near `pos` is still crumbling (a TowerRuin waits
## for the dust before showing its stump).
static func busy_near(tree: SceneTree, pos: Vector3, within := 1.0) -> bool:
	if tree == null:
		return false
	for d in tree.get_nodes_in_group("structure_debris"):
		if d is StructureDebris and d._t < SINK_TIME * 0.7 + SHUDDER and Game.flat_dist(d.global_position, pos) < within:
			return true
	return false


## True if rubble lies near `pos`.
static func any_near(tree: SceneTree, pos: Vector3, within := 1.0) -> bool:
	return tree.get_nodes_in_group("structure_debris").any(func(d) -> bool:
		return d is StructureDebris and not d.is_queued_for_deletion() and Game.flat_dist(d.global_position, pos) < within)


## Shows or hides the rubble near `pos` (a recaptured tower standing on its
## ruin hides it; the ruin emptying again shows it).
static func show_near(tree: SceneTree, pos: Vector3, shown: bool, within := 1.0) -> void:
	if tree == null:
		return
	for d in tree.get_nodes_in_group("structure_debris"):
		if not (d is StructureDebris) or Game.flat_dist(d.global_position, pos) >= within:
			continue
		if shown:
			if d.settled:
				d.visible = true
		else:
			# A fast recapture can beat the settle: finish it now, hidden.
			if not d.settled:
				d._finish()
			d.visible = false


func _ready() -> void:
	add_to_group("structure_debris")
	fallen += 1


func _build(u: Node3D, pillars: Array, ruin_follows: bool, team_color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x * 10.0), roundi(global_position.z * 10.0)))
	# The shell: a copy of every solid mesh the structure draws (skipping flat
	# rings, see-through domes and its range marker).
	_shell = Node3D.new()
	_shell.name = "Shell"
	add_child(_shell)
	# The debris node stays unrotated: shell parts and pillars are in
	# world-aligned offsets from the structure's foot.
	var inv := global_transform.affine_inverse()
	var skip = u.get("_range_ring") if u != null else null
	var top := 0.0
	var reach := 0.0
	for mi in (u.find_children("*", "MeshInstance3D", true, false) if u != null else []):
		if not _solid_part(mi, skip, u):
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mi.material_override
		copy.lod_bias = mi.lod_bias
		for s in mi.get_surface_override_material_count():
			copy.set_surface_override_material(s, mi.get_surface_override_material(s))
		copy.transform = inv * mi.global_transform
		_shell.add_child(copy)
		var box: AABB = copy.transform * mi.get_aabb()
		top = maxf(top, box.end.y)
		reach = maxf(reach, maxf(Vector2(box.position.x, box.position.z).length(), Vector2(box.end.x, box.end.z).length()))
	if top <= 0.0:
		top = 4.0
	reach = clampf(reach, 1.0, 4.0)
	_shell_drop = top * 1.05
	var a := rng.randf() * TAU
	_tilt_axis = Vector3(cos(a), 0.0, sin(a))
	_tilt_max = deg_to_rad(rng.randf_range(8.0, 16.0))
	# A burning tower goes on burning as it sinks, over the side it leans to.
	var damage := TowerDamage.of(u)
	if damage != null:
		damage.burn_on(_shell)
		if damage.lean_axis() != Vector3.ZERO:
			_tilt_axis = damage.lean_axis()

	_ensure_shared()
	var n_fly: int = {"tower": 16, "gate": 18, "core": 24}[kind]
	var n_stump := 0 if ruin_follows else 5 * pillars.size()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _chunk_mesh
	_mm.instance_count = n_fly + n_stump
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Rubble"
	mmi.multimesh = _mm
	mmi.material_override = _chunk_mat
	add_child(mmi)
	# Chunks start hidden until they break off.
	var scale_k := 1.0 if kind != "core" else 1.35
	var inner := 1.7 if ruin_follows else reach * 0.6
	for i in n_fly:
		var size := Vector3(rng.randf_range(0.3, 0.7), rng.randf_range(0.18, 0.42), rng.randf_range(0.25, 0.6)) * scale_k
		var pillar: Vector3 = pillars[i % pillars.size()]
		var start := pillar + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(top * 0.35, top * 0.95), rng.randf_range(-0.5, 0.5))
		var out := Vector3(cos(TAU * i / n_fly + rng.randf() * 0.5), 0.0, sin(TAU * i / n_fly + rng.randf() * 0.5))
		# Aim for a landing ring around the base: far enough out to clear a
		# ruin's stump, never far into the lane.
		var land_r := rng.randf_range(inner, inner + 1.6 * scale_k)
		var flight := sqrt(2.0 * start.y / GRAVITY) + 0.15
		var horiz := maxf(0.0, land_r - Vector2(start.x, start.z).dot(Vector2(out.x, out.z))) / flight
		var vel := out * horiz + Vector3(0, rng.randf_range(1.0, 3.0), 0)
		var basis := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		_mm.set_instance_color(i, CHUNK_COLORS[rng.randi() % CHUNK_COLORS.size()])
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), start))
		# Breaks off at a staggered moment during the sink (top pieces first).
		var delay := SHUDDER + rng.randf_range(0.0, 0.9)
		# A saved picture needs the resting ring directly, without a simulation.
		if u == null:
			start = pillar + out * land_r
			basis = Basis(Vector3.UP, basis.get_euler().y)
		_flying.append([i, start, vel, basis, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(),
			rng.randf_range(4.0, 10.0), size, size.y * 0.42, false, delay])
	# The stump: jagged broken pieces around each pillar's base, already
	# there under the shell, so it shows as the shell sinks past it.
	for j in n_stump:
		var i := n_fly + j
		var pillar: Vector3 = pillars[floori(j / 5.0)]
		var ang := TAU * (j % 5) / 5.0 + rng.randf() * 0.6
		var w := (0.55 if kind != "core" else 1.0) * rng.randf_range(0.8, 1.2)
		var h := rng.randf_range(0.5, 1.3) * (1.0 if kind != "core" else 1.5)
		var r := 0.0 if j % 5 == 0 else rng.randf_range(0.3, 0.55) * (1.0 if kind != "core" else 1.8)
		var p := pillar + Vector3(cos(ang) * r, h * 0.45, sin(ang) * r)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
		var xf := Transform3D(b.scaled(Vector3(w, h, w * rng.randf_range(0.7, 1.1))), p)
		_mm.set_instance_transform(i, xf)
		pieces.append(xf)
		_mm.set_instance_color(i, CHUNK_COLORS[(j + 2) % CHUNK_COLORS.size()].darkened(0.2))
	# Scorch mark on the ground.
	var scorch := MeshInstance3D.new()
	scorch.name = "Scorch"
	var plane := PlaneMesh.new()
	var sr := (inner + 1.8 * scale_k) * 2.0
	plane.size = Vector2(sr, sr)
	scorch.mesh = plane
	scorch.material_override = _scorch_mat
	scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scorch.position.y = 0.04
	add_child(scorch)
	if u == null:
		return
	# Smoke and embers while it settles (freed after).
	_smoke = Node3D.new()
	_smoke.name = "Smoke"
	add_child(_smoke)
	NpcFx.add_idle(_smoke, "tower", team_color)


## Whether `mi` is a solid body part of the structure worth copying.
static func _solid_part(mi: MeshInstance3D, skip, root: Node) -> bool:
	if mi.mesh == null:
		return false
	# Hidden parts (a shield, a range ring) are skipped, but not because the
	# structure itself is already hidden (online its death snapshot can land
	# before the death message).
	var n: Node = mi
	while n != null and n != root:
		if n is Node3D and not n.visible:
			return false
		n = n.get_parent()
	if skip is Node and is_instance_valid(skip) and (mi == skip or skip.is_ancestor_of(mi)):
		return false
	if mi.get_aabb().size.y < 0.15:
		return false  # flat rings, decals, range marks
	var m = mi.material_override
	if m is BaseMaterial3D and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if m is ShaderMaterial and m.shader == AbilityFx.BUBBLE_SHADER:
		return false  # an energy shield still fading out
	return true


static func _ensure_shared() -> void:
	if _chunk_mesh != null:
		return
	# A plain 12-triangle block with the ink outline: rubble stays on the map
	# all match, so every piece stays cheap (a whole tower's pile is a few
	# hundred triangles in one draw call).
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_chunk_mesh = box
	_chunk_mat = StandardMaterial3D.new()
	_chunk_mat.vertex_color_use_as_albedo = true
	_chunk_mat.roughness = 0.75
	_chunk_mat.metallic = 0.1
	ArtDirection.add_ink(_chunk_mat, 0.02)
	_scorch_mat = StandardMaterial3D.new()
	_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scorch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scorch_mat.albedo_color = Color(0.05, 0.045, 0.05, 0.7)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.75))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_scorch_mat.albedo_texture = tex


func _process(delta: float) -> void:
	_t += delta
	# The shell shudders, then tilts and sinks into the ground.
	if _shell != null:
		if _t < SHUDDER:
			var k := _t / SHUDDER
			_shell.position = Vector3(sin(_t * 70.0), 0.0, cos(_t * 57.0)) * 0.06 * k
		else:
			var s := clampf((_t - SHUDDER) / SINK_TIME, 0.0, 1.0)
			var e := s * s * (1.6 - 0.6 * s)
			_shell.position = Vector3(sin(_t * 40.0) * 0.04 * (1.0 - s), -_shell_drop * e, cos(_t * 33.0) * 0.04 * (1.0 - s))
			_shell.basis = Basis(_tilt_axis, _tilt_max * sqrt(s))
			if s >= 1.0:
				_shell.queue_free()
				_shell = null
	# Chunks break off, fly, bounce once and settle.
	var moving := false
	for c in _flying:
		if _t < c[9]:
			moving = true
			continue
		var pos: Vector3 = c[1]
		var vel: Vector3 = c[2]
		var rest: float = c[7]
		if pos.y <= rest and vel.length_squared() < 0.04:
			continue
		moving = true
		vel.y -= GRAVITY * delta
		pos += vel * delta
		var basis: Basis = c[3]
		if pos.y <= rest:
			pos.y = rest
			if not c[8]:
				c[8] = true
				if not _landed:
					_landed = true
					Audio.play_at("world/rubble_settle", global_position)
				vel = Vector3(vel.x * 0.35, -vel.y * 0.25, vel.z * 0.35)
				c[5] = float(c[5]) * 0.3
			else:
				vel = Vector3.ZERO
				# Lie flat-ish: keep the yaw, drop most of the roll.
				basis = Basis.from_euler(Vector3(basis.get_euler().x * 0.15, basis.get_euler().y, basis.get_euler().z * 0.15))
		else:
			basis = Basis(c[4], float(c[5]) * delta) * basis
		c[1] = pos
		c[2] = vel
		c[3] = basis
		_mm.set_instance_transform(c[0], Transform3D(basis.orthonormalized().scaled(c[6]), pos))
	if _t >= SETTLE_TIME or (not moving and _shell == null):
		_finish()


func _finish() -> void:
	for c in _flying:
		var basis: Basis = c[3]
		var pos: Vector3 = c[1]
		pos.y = c[7]
		var xf := Transform3D(basis.orthonormalized().scaled(c[6]), pos)
		_mm.set_instance_transform(c[0], xf)
		pieces.append(xf)
	_flying.clear()
	if _shell != null:
		_shell.queue_free()
		_shell = null
	# Embers die down a while after the dust settles.
	if _smoke != null:
		var sm := _smoke
		_smoke = null
		get_tree().create_timer(10.0, false).timeout.connect(sm.queue_free)
	settled = true
	set_process(false)
