class_name RetrogradeFx
extends Node3D
## What Retrograde sees of time, and his ring in flight. One of these hangs on
## each Retrograde and draws, every frame, for the one viewer it is meant for:
##   him      the boot prints enemies left (Retraced Steps) and a faint copy of
##            himself where Take It Back would put him
##   an enemy a line along the way he could walk them back, while Walk It Back is
##            ready and he is within WARN meters
## His ring (RetrogradeKit.Ring) and the after-images his casts leave are made
## here too; the casts themselves are in visuals/fx_kits/retrograde.gd.
## Presentation only.

## Halo, body and heart of his light, and its solid parts.
const LIGHT := ["5B2FC4", "A97CFF", "F4ECFF"]
const VIOLET := Color("A97CFF")
const DEEP := Color("4A2E96")
const IVORY := Color("E8DFCA")
const BRASS := Color("C39A4A")

## An enemy sees his line from this close.
const WARN := 8.0
## Meters between two boot prints, and between two dashes of a path's band.
const STRIDE := 0.62
const DASH := 1.24
## Seconds between two redraws of the marks.
const REDRAW := 0.05
## The most marks drawn at once.
const MOST := 400
const HALO := preload("res://visuals/shaders/after_image.gdshader")
const MARKS := preload("res://visuals/shaders/retraced_steps.gdshader")

static var _meshes := {}

var kit
## Enemy -> their prints, oldest first: [spot, way, time, left or right].
var _prints := {}
## Enemy -> [the last step read, its time, meters since the last print].
var _read := {}
var _marks: MultiMeshInstance3D
var _copy: Echo
var _wait := 0.0
var _line := 0.0


# ------------------------------------------------------- what he and they see

func show_steps(delta: float) -> void:
	var c = kit.c
	var viewer = Game.player
	var mine: bool = is_instance_valid(viewer) and viewer == c
	_show_copy(delta, mine)
	if mine:
		_note_prints()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REDRAW
	var rows := []
	if mine:
		_print_rows(rows)
	else:
		_warn_rows(rows, viewer)
	_draw(rows)


## Reads each enemy's newest steps and leaves a print every STRIDE meters.
func _note_prints() -> void:
	var now := Game.match_time
	for u in kit.steps:
		if not is_instance_valid(u) or u.team == kit.c.team:
			continue
		var s = kit.steps[u]
		if not _read.has(u):
			_read[u] = [RetrogradeKit.GAP, -INF, 0.0]
			_prints[u] = []
		var r: Array = _read[u]
		var prints: Array = _prints[u]
		if s.when.is_empty():
			# Dead, or away through a gate: that path is gone.
			prints.clear()
			r[0] = RetrogradeKit.GAP
			continue
		var i: int = s.when.size() - 1
		while i > 0 and s.when[i - 1] > r[1]:
			i -= 1
		while i < s.when.size():
			var p: Vector3 = s.at[i]
			var t: float = s.when[i]
			i += 1
			if t <= r[1]:
				continue
			r[1] = t
			if p != RetrogradeKit.GAP and r[0] != RetrogradeKit.GAP:
				var from: Vector3 = r[0]
				var far: float = from.distance_to(p)
				var way: Vector3 = from.direction_to(p)
				var at: float = STRIDE - r[2]
				while at <= far:
					prints.append([from + way * at, way, t, prints.size() % 2 == 0 if prints.is_empty() else not prints[-1][3]])
					at += STRIDE
				r[2] = far - (at - STRIDE)
			r[0] = p
		while not prints.is_empty() and prints[0][2] < now - RetrogradeKit.KEEP:
			prints.pop_front()
	for u in _prints.keys():
		if not kit.steps.has(u):
			_prints.erase(u)
			_read.erase(u)


func _print_rows(rows: Array) -> void:
	var now := Game.match_time
	var back: float = kit.look_back()
	for u in kit.paths():
		var hot: bool = kit.primed.get(u, -1.0) >= now and kit.rested.get(u, -1.0) < now
		var side := false
		for p in _prints.get(u, []):
			var age: float = now - p[2]
			side = not side
			if age > back:
				continue
			var k := (0.45 + 0.55 * (1.0 - age / back)) * minf((back - age) / 0.4, 1.0) * (1.0 if hot else 0.72)
			var across: Vector3 = p[1].cross(Vector3.UP) * (0.21 if p[3] else -0.21)
			rows.append([_lay(p[0] + across, p[1], 0.36, 0.62), minf(k * 1.3, 1.0), 0.0])
			if p[3]:
				rows.append([_lay(p[0], p[1], kit.pnum("path_width"), DASH * 0.72), k * (0.8 if hot else 0.42), 1.0])


func _warn_rows(rows: Array, viewer) -> void:
	var on := _warns(viewer)
	_line = move_toward(_line, 1.0 if on else 0.0, REDRAW * 5.0)
	if not on:
		return
	var path: PackedVector3Array = kit.route(viewer, kit.threat, kit.c.abilities["R"].num("limit") if kit.c.abilities.has("R") else 25.0)
	if RetrogradeKit.length_of(path) < 0.8:
		return
	# From the far end, so the dashes stay put as they walk.
	path.reverse()
	var left := DASH * 0.5
	for i in range(path.size() - 1):
		var far := path[i].distance_to(path[i + 1])
		if far < 0.001:
			continue
		var way := path[i].direction_to(path[i + 1])
		while left <= far:
			rows.append([_lay(path[i] + way * left, way, 0.42, DASH * 0.66), 1.5 * _line, 1.0])
			left += DASH
		left -= far
	rows.append([_lay(path[0], Vector3.FORWARD, 1.6, 1.6), 1.2 * _line, 2.0])


## True while `viewer` must be told where he could send them.
func _warns(viewer) -> bool:
	var c = kit.c
	return is_instance_valid(viewer) and viewer is Champion and viewer.team != c.team and viewer.alive and c.alive and kit.threat > 0.0 \
			and AbilityFx.viewer_sees(c) and Game.flat_dist(c.global_position, viewer.global_position) <= WARN


static func _lay(at: Vector3, way: Vector3, wide: float, long: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis.from_scale(Vector3(wide, 1, long)), Vector3(at.x, 0.045, at.z))


func _draw(rows: Array) -> void:
	if _marks == null:
		if rows.is_empty():
			return
		_marks = MultiMeshInstance3D.new()
		_marks.top_level = true
		_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marks.custom_aabb = AABB(Vector3(-200, -1, -200), Vector3(400, 3, 400))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE
		mm.mesh = quad
		mm.instance_count = MOST
		_marks.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = MARKS
		_marks.material_override = mat
		add_child(_marks)
		_marks.global_transform = Transform3D.IDENTITY
	var n := mini(rows.size(), MOST)
	_marks.visible = n > 0
	_marks.multimesh.visible_instance_count = n
	for i in n:
		_marks.multimesh.set_instance_transform(i, rows[i][0])
		_marks.multimesh.set_instance_custom_data(i, Color(rows[i][1], rows[i][2], 0, 0))


## The copy of him that stands where Take It Back leads.
func _show_copy(delta: float, mine: bool) -> void:
	var c = kit.c
	var want := 0.0
	var spot := Vector3.ZERO
	if mine and c.alive and c.ability_rank("W") > 0:
		spot = kit.way_back()
		var ready: bool = c.cooldowns.get("W", 0.0) <= 0.0
		want = (0.62 if ready else 0.22) * clampf((Game.flat_dist(spot, c.global_position) - 0.5) / 1.2, 0.0, 1.0)
	if _copy == null or not is_instance_valid(_copy):
		if want <= 0.0:
			return
		_copy = echo(self, c, spot)
		if _copy == null:
			return
		_copy.power = 0.0
	var gone := _copy.global_position
	_copy.power = move_toward(_copy.power, want, delta * 2.5)
	if want > 0.0:
		var to := Vector3(spot.x, c.global_position.y, spot.z)
		# He may have jumped: then so does the copy.
		_copy.global_position = to if gone.distance_to(to) > 3.0 else gone.lerp(to, 1.0 - exp(-16.0 * delta))
		var way := gone.direction_to(_copy.global_position)
		if gone.distance_to(_copy.global_position) > 0.6 * delta:
			_copy.global_basis = Basis(Vector3.UP, lerp_angle(_copy.global_rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-10.0 * delta)))


# ------------------------------------------------------------- after-images

## A glass copy of a unit's body that moves as the body does. With `life` it
## fades away after that long, sliding from `from` to `to` over the last part.
class Echo extends Node3D:
	var unit
	var skin: MeshInstance3D
	var mat: ShaderMaterial
	var power := 1.0
	var life := INF
	var wait := 0.0
	var slide := INF
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(unit) or not unit.is_inside_tree():
			queue_free()
			return
		_t += delta
		var k := power
		if life < INF:
			var t := _t - wait
			if t >= life or not unit.alive:
				queue_free()
				return
			k *= smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(life * 0.55, life, t))
			if slide < INF:
				global_position = from.lerp(to, smoothstep(slide, life, t))
		visible = k > 0.01
		mat.set_shader_parameter("power", k)


## An after-image of `u` at `spot` under `root`, or null when it has no
## sculpted body to copy.
static func echo(root: Node3D, u, spot: Vector3, yaw := INF) -> Echo:
	if not AbilityFx._ok(u) or u.get("model") == null or u.model.get("sculpted") == null:
		return null
	var body: MeshInstance3D = u.model.sculpted.body
	var out := Echo.new()
	out.unit = u
	out.top_level = true
	root.add_child(out)
	out.global_transform = Transform3D(Basis(Vector3.UP, u.global_rotation.y if yaw == INF else yaw), Vector3(spot.x, u.global_position.y, spot.z))
	out.mat = ShaderMaterial.new()
	out.mat.shader = HALO
	out.mat.set_shader_parameter("body", Color("7A46F0"))
	out.mat.set_shader_parameter("rim", Color("D2BCFF"))
	out.skin = MeshInstance3D.new()
	out.skin.mesh = body.mesh
	out.skin.skin = body.skin
	out.skin.material_override = out.mat
	out.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(out.skin)
	out.skin.transform = Transform3D(u.global_basis.orthonormalized(), u.global_position).affine_inverse() * body.global_transform
	out.skin.skeleton = out.skin.get_path_to(u.model.sculpted.skeleton)
	return out


## `count` spots along `path` (first to last), each [where, which way it runs],
## evenly spread and not at the very ends.
static func along(path: PackedVector3Array, count: int) -> Array:
	var out := []
	var far := RetrogradeKit.length_of(path)
	for n in count:
		var left := far * (n + 0.5) / count
		for i in range(path.size() - 1):
			var d := path[i].distance_to(path[i + 1])
			if left <= d and d > 0.001:
				out.append([path[i].lerp(path[i + 1], left / d), path[i].direction_to(path[i + 1])])
				break
			left -= d
	return out


# ----------------------------------------------------------------- the ring

## A blade on the ring's rim: a hooked fin, one unit long along +Y.
static func fin() -> ArrayMesh:
	if not _meshes.has("fin"):
		_meshes["fin"] = RiseFx.cut("retrograde_fin", PackedVector2Array([Vector2(-0.42, 0), Vector2(-0.3, 0.45), Vector2(0.28, 1.0), Vector2(0.12, 0.4), Vector2(0.34, 0)]), 0.16, 0.3)
	return _meshes["fin"]


## His bladed ring, `r` wide, for Return Path: solid ivory with violet fins, a
## thin line in the thrower's team color, and the arc of light it drags. `zone`
## is the flight it is for. A higher tier skin with effects of its own can put
## something else in its place (FxKit.dress, `root` has the nodes Disc and
## Wake), but the team line stays where it is.
static func ring(r: float, team: int, zone = null) -> Node3D:
	var out := Node3D.new()
	out.name = "BladedRing"
	var disc := Node3D.new()
	disc.name = "Disc"
	disc.position.y = 0.95
	out.add_child(disc)
	var wake := Node3D.new()
	wake.name = "Wake"
	wake.position.y = 0.95
	out.add_child(wake)
	_torus(disc, r * 0.84, r * 0.9, Vector3(1, 1.0, 1), DarkRelay.glow_mat(Game.team_color(team), 1.6))
	if zone != null:
		var rec := FxCatalog.recipe("retrograde:Q", "", zone)
		if rec.has("skin") and FxKit.for_rec(rec).dress(zone, out, rec):
			out.set_meta("own", true)
			return out
	var ivory := _solid(IVORY, 0.35)
	_torus(disc, r * 0.68, r * 0.86, Vector3(1, 0.55, 1), ivory)
	_torus(disc, r * 0.62, r * 0.69, Vector3(1, 1.2, 1), DarkRelay.glow_mat(VIOLET, 2.4))
	var fins := _solid(DEEP, 0.7)
	for i in 8:
		var a := TAU * i / 8.0
		var f := MeshInstance3D.new()
		f.mesh = fin()
		f.material_override = fins
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r * 0.34, r * 0.3, r * 0.34)), Basis(Vector3.UP, a) * Vector3(0, 0, r * 0.82))
		disc.add_child(f)
	# The arc behind it: crescents that follow, wider and thinner.
	var arcs := []
	for i in 4:
		var s := r * (1.0 + 0.13 * i)
		arcs.append([Transform3D(Basis.from_scale(Vector3(s, 1, s * (1.0 + 0.25 * i))), Vector3(0, 0.02 * i, 0.0)), 0.0, 0.2 - 0.03 * i])
	StrandFx.up(wake, StrandFx.arc(2.5), LIGHT, arcs, 60.0, {"taper": 1.0, "beads": 2.0, "bead_speed": 6.0})
	RayFx.light(wake, LIGHT, [
		[Vector3(-r * 0.8, 0, 0.1), Vector3(r * 0.3, 0, 1.7), 0.3, 0.0],
		[Vector3(r * 0.8, 0, 0.1), Vector3(-r * 0.3, 0, 1.7), 0.3, 0.0],
	], 60.0, {"flow": 14.0, "foot": 0.05, "tip": 0.7, "taper": 0.7})
	return out


## One frame of that flight along `dir`. On its way home it spins the other
## way, tips over on its edge and burns brighter.
static func fly_ring(look: Node3D, delta: float, dir: Vector3, homing: bool) -> void:
	var disc: Node3D = look.get_node("Disc")
	var wake: Node3D = look.get_node("Wake")
	var turn: float = look.get_meta("turn", 0.0) + delta * (-24.0 if homing else 20.0)
	var tip: float = move_toward(look.get_meta("tip", 0.12), 0.5 if homing else 0.12, delta * 3.0)
	look.set_meta("turn", turn)
	look.set_meta("tip", tip)
	look.global_rotation = Vector3.ZERO
	var yaw := atan2(-dir.x, -dir.z)
	# At the turn the wake whips round instead of jumping.
	var was: float = wake.rotation.y if look.has_meta("flown") else yaw
	look.set_meta("flown", true)
	wake.rotation.y = lerp_angle(was, yaw, 1.0 - exp(-14.0 * delta))
	disc.basis = Basis(Vector3.UP, wake.rotation.y) * Basis(Vector3.BACK, tip) * Basis(Vector3.UP, turn)


## The end of the ring's flight: he catches it, or it breaks up where it is.
static func catch_ring(zone) -> void:
	var u = zone.caster
	var at: Vector3 = zone.global_position
	if not is_instance_valid(u) or not AbilityFx.viewer_sees(u) and Game.viewer_team() >= 0:
		return
	var home: bool = u.alive and Game.flat_dist(u.global_position, at) < u.radius + 1.0
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.0)
	if root == null:
		return
	if zone.look.has_meta("own"):
		# A skin's ring ends in its own way.
		var rec := FxCatalog.recipe("retrograde:Q", "", zone)
		FxKit.for_rec(rec).moment("ring_home" if home else "ring_lost", {}, u, null, root, rec)
		return
	if home:
		StrandFx.up(root, StrandFx.hoop(), LIGHT, [
			[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.95, 1, 0.95)), Vector3(0, 0.95, 0)), 0.0, 0.2],
			[Transform3D(Basis(Vector3.RIGHT, -0.2) * Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 1.15, 0)), 0.05, 0.14],
		], 0.35, {"swell": Vector2(1.3, 0.35), "taper": 0.0})
	TossFx.fling(root, fin(), DEEP, VIOLET, 3 if home else 8, Vector3(0, 0.95, 0), {"size": 0.2, "out": 2.2, "up": 2.4, "life": 0.6, "heat": 1.2, "metal": 0.4})


static func _solid(c: Color, glow: float) -> StandardMaterial3D:
	var m := DarkRelay.hull_mat(c)
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = glow
	return m


static func _torus(on: Node3D, inner: float, outer: float, shape: Vector3, mat: Material) -> void:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 40
	t.ring_segments = 8
	AbilityFx._mesh(on, t, mat, Vector3.ZERO, Vector3.ZERO).scale = shape
