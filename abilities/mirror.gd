class_name Mirror
extends Node3D
## A hovering mirror a Voyager sets in the world (Photon's Place Mirror). It
## does nothing on its own: other systems ask it questions. Shared so any
## later Voyager can use mirrors too:
##   Mirror.of(caster)           the caster's standing mirrors, oldest first
##   Mirror.passed(caster, a, b) the caster's mirror nearest a line from a to b
##                               that the line passes within `reach` of
##   Mirror.nearest(caster, p)   the caster's mirror nearest point p
##   mirror.refresh()            restarts its timer (Lightstep)
## Each lives `duration` seconds. Online clients build it with visual_only
## from a "mirror" effect message; a refresh re-sends the same message (same
## mirror_id) and the client's copy restarts its timer instead of doubling.

## Every standing mirror, server and client (visual_only ones included).
static var all: Array = []
static var _next_id := 1

var caster = null
var team := 0
var duration := 8.0
## How close a line must pass the center to count as passing it.
var reach := 1.5
var fx_style := ""
var visual_only := false
## Server-unique id, sent online so a refresh finds the client's copy.
var mirror_id := 0
## Server: ids of the caster's mirrors that place() dropped to make room for
## this one. Sent online so clients drop exactly those copies (the server's
## order follows refreshes, so a client can't work it out on its own).
var evicted_ids: Array = []
var _time := 0.0
var _root: Node3D
var _panel: Node3D
var _glass: StandardMaterial3D
var _ring: MeshInstance3D
var _col := Color(1.0, 0.95, 0.66)
var _accent := Color.WHITE


func _enter_tree() -> void:
	if mirror_id == 0:
		mirror_id = _next_id
		_next_id += 1
	if not all.has(self):
		all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster):
		fx_style = FxCatalog.champion_id(caster) + ":Q"
	_build_visual()


func _process(delta: float) -> void:
	_time += delta
	if _panel != null:
		var focused: bool = caster != null and is_instance_valid(caster) and caster.get("mirror_focus_time") != null and caster.mirror_focus_time > 0.0
		_panel.rotation.y += delta * (2.4 if focused else 0.7)
		_panel.position.y = 1.35 + sin(_time * 2.2) * 0.08
		_glass.emission_energy_multiplier = (2.6 if focused else 1.2) + sin(_time * 5.0) * 0.15
		var left := time_left()
		if left < 1.0:
			# Flickers out in its last second so players can see it going.
			_root.visible = fmod(_time * 10.0, 1.0) > 0.35
	if _time >= duration:
		queue_free()


## Seconds left (for an online client that joins partway, and the HUD).
func time_left() -> float:
	return maxf(0.0, duration - _time)


## Restarts the timer. Online the server re-sends it so clients restart too.
func refresh() -> void:
	_time = 0.0
	if _root != null:
		_root.visible = true
	var parent := get_parent()
	if parent != null and not visual_only:
		# Re-entering the world makes the server describe it again.
		var pos := global_position
		parent.remove_child(self)
		parent.add_child(self)
		global_position = pos
	if AbilityFx.enabled():
		var root := AbilityFx.spawn_root(global_position, 0.6)
		if root != null:
			AbilityFx.nova(root, Vector3(0, 1.3, 0), _col, 1.2, 0.4)


## The point on the ground under the mirror.
func ground() -> Vector3:
	return Vector3(global_position.x, 0.0, global_position.z)


## Online client: frees the visual copies whose server mirrors were dropped
## (ids from a new mirror's "ev" list).
static func evict_visual(ids: Array) -> void:
	for id in ids:
		for m in all.duplicate():
			if is_instance_valid(m) and m.visual_only and m.mirror_id == int(id):
				m.queue_free()


# ------------------------------------------------------------ queries

## `c`'s standing mirrors (not visual copies), oldest first.
static func of(c) -> Array:
	var out := []
	for m in all:
		if is_instance_valid(m) and not m.is_queued_for_deletion() and m.caster == c and not m.visual_only:
			out.append(m)
	return out


## `c`'s mirror whose center the line from `a` to `b` passes within its reach
## (plus `extra`), the one nearest `a` first, or null. Ignores mirrors in
## `skip`.
static func passed(c, a: Vector3, b: Vector3, extra := 0.0, skip: Array = []):
	var best = null
	var best_t := INF
	for m in of(c):
		if skip.has(m):
			continue
		var p: Vector3 = m.ground()
		var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
		var len2 := maxf(ab.length_squared(), 0.0001)
		var t := clampf(ap.dot(ab) / len2, 0.0, 1.0)
		if (ap - ab * t).length() > m.reach + extra:
			continue
		if t < best_t:
			best_t = t
			best = m
	return best


## `c`'s mirror nearest `p` within `max_range` of the caster, or null.
static func nearest(c, p: Vector3, max_range := INF):
	var best = null
	var best_d := INF
	for m in of(c):
		if c != null and is_instance_valid(c) and Game.flat_dist(c.global_position, m.global_position) > max_range:
			continue
		var d := Game.flat_dist(m.global_position, p)
		if d < best_d:
			best_d = d
			best = m
	return best


## Sets a mirror for `c` at `pos`, removing its oldest past `max_count`.
static func place(c, pos: Vector3, life: float, max_count: int, style := "") -> Mirror:
	var mine := of(c)
	var evicted := []
	while mine.size() >= maxi(max_count, 1):
		var old = mine.pop_front()
		evicted.append(old.mirror_id)
		old.queue_free()
	var m := Mirror.new()
	m.caster = c
	m.team = c.team
	m.duration = life
	m.fx_style = style
	m.evicted_ids = evicted
	Game.world.add_child(m)
	m.global_position = Game.clamp_to_map(Vector3(pos.x, 0.0, pos.z))
	return m


## The client's copy of mirror `id`, or null.
## The visual copy (online client) with server id `id`, or null.
static func visual_by_id(id: int):
	for m in all:
		if is_instance_valid(m) and m.visual_only and not m.is_queued_for_deletion() and m.mirror_id == id:
			return m
	return null


static func by_id(id: int):
	for m in all:
		if is_instance_valid(m) and m.mirror_id == id:
			return m
	return null


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "mirror")
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	_root = Node3D.new()
	add_child(_root)
	var kit := FxKit.of(rec.key)
	if kit != null:
		kit.dress(self, _root, rec)
	# A pale ring on the ground in the team color, so both teams can read it.
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = reach - 0.06
	tm.outer_radius = reach + 0.06
	_ring.mesh = tm
	_ring.material_override = DarkRelay.glow_mat(tc, 1.6)
	_ring.position.y = 0.05
	_root.add_child(_ring)
	# A thin pylon of light holding the mirror up.
	var pylon := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.06
	cm.height = 1.0
	pylon.mesh = cm
	pylon.material_override = DarkRelay.glow_mat(_accent, 2.0)
	pylon.position.y = 0.5
	_root.add_child(pylon)
	# The mirror: a hexagonal pane in a bright frame, turning slowly.
	_panel = Node3D.new()
	_panel.position.y = 1.35
	_root.add_child(_panel)
	_glass = DarkRelay.glow_mat(_col, 1.2)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color.a = 0.55
	_glass.metallic = 1.0
	_glass.roughness = 0.05
	var pane := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.42
	pm.bottom_radius = 0.42
	pm.height = 0.03
	pm.radial_segments = 6
	pane.mesh = pm
	pane.material_override = _glass
	pane.rotation_degrees = Vector3(90, 0, 0)
	_panel.add_child(pane)
	var frame := MeshInstance3D.new()
	var fm := TorusMesh.new()
	fm.inner_radius = 0.42
	fm.outer_radius = 0.48
	fm.rings = 6
	fm.ring_segments = 4
	frame.mesh = fm
	frame.material_override = DarkRelay.glow_mat(_accent, 2.4)
	frame.rotation_degrees = Vector3(90, 0, 0)
	_panel.add_child(frame)
	# Team chip at the top so allies and enemies tell mirrors apart.
	var chip := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.12, 0.12)
	chip.mesh = bm
	chip.material_override = DarkRelay.glow_mat(tc, 3.0)
	chip.position.y = 0.55
	_panel.add_child(chip)
	_arrive_flash.call_deferred()


func _arrive_flash() -> void:
	if not is_inside_tree():
		return
	var root := AbilityFx.spawn_root(global_position, 0.6)
	if root != null:
		AbilityFx.flash(root, Vector3(0, 1.35, 0), _col, 1.2)
