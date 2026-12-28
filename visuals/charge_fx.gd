class_name ChargeFx
extends Node3D
## The charge indicator for a hold-to-charge ability (AbilityData.charge_time,
## Salvor's Reel In). Presentation only. FxDirector.dress_unit() gives one to
## every Voyager with such an ability.
##
## While the Voyager charges, a ring marks the ability's full reach on the
## ground (radius, 7 m for Reel In) and a second ring grows from the Voyager
## out to it as the charge fills, over the ability's ground pattern. Scrap
## motes are drawn inward the whole time. At a full charge the edge flashes
## and the rings pulse. Both rings carry the team band like any other zone:
## enemies see the thick hostile band. It works the same offline (the
## simulation's charge state) and online (the server's charge_start and
## charge_end events set a puppet's charging_key; our own NetChampion
## predicts it the moment the key goes down).
##
## A charge whose reach grows with it (AbilityData.charge_min_range, Shear's
## Molten Breach) draws an aim lane instead of rings: a faint strip out to
## the full reach, a bright strip that grows from the tap reach to it as the
## charge fills, a chevron at its tip and a tick at the tap reach. It points
## at our own cursor while we charge, and at the charge's aim point for
## everyone else (the server's charge_start carries it). Sparks spray back
## off the Voyager the whole time, thicker as it fills.

## Seconds the indicator takes to fade in or out.
const FADE := 0.12

var champ = null
var _key := ""
var _a: AbilityData = null
var _t := 0.0
var _fade := 0.0
var _full_flashed := false
var _built := false
var _built_form := 1
var _rec := {}
var _decal: ShaderMaterial
var _edge: ShaderMaterial
var _grow: ShaderMaterial
var _grow_mi: MeshInstance3D
var _edge_mi: MeshInstance3D
var _motes: CPUParticles3D
## What the Voyager's own kit shows while it charges (FxKit.charging).
var _props: Node3D
## Aim lane mode (charge_min_range > 0) and its parts.
var _lane := false
var _lane_root: Node3D
var _lane_full: MeshInstance3D
var _lane_fill: MeshInstance3D
var _lane_tip: MeshInstance3D
var _lane_tick: MeshInstance3D
var _lane_full_mat: StandardMaterial3D
var _lane_fill_mat: StandardMaterial3D
var _lane_tip_mat: StandardMaterial3D
var _lane_tick_mat: StandardMaterial3D
var _sparks: CPUParticles3D


## A ChargeFx for champion `c`, ready to add as its child.
static func for_champion(c) -> ChargeFx:
	var f := ChargeFx.new()
	f.name = "ChargeFx"
	f.champ = c
	return f


## True if `c` has an ability that charges while its key is held.
static func wanted(c) -> bool:
	var abil = c.get("abilities")
	if not (abil is Dictionary):
		return false
	for k in abil:
		if abil[k] is AbilityData and abil[k].is_charged():
			return true
	return false


func _ready() -> void:
	top_level = true
	visible = false


func _build() -> void:
	_built = true
	_built_form = champ.model.form if is_instance_valid(champ.get("model")) else 1
	_rec = FxCatalog.recipe(FxCatalog.key_for(champ, _a), "", champ)
	_props = Node3D.new()
	add_child(_props)
	var kit := FxKit.for_rec(_rec)
	if kit != null:
		kit.charging(self, _props, _rec)
	if min_range(_a) > 0.0:
		_build_lane()
		return
	_decal = AbilityFx.ground_decal(self, Vector3.ZERO, _rec, 1.0, AbilityFx.STUN_EDGE,
		_rec.ground if _rec.ground != "" else "vortex")
	AbilityFx.mark_zone(_decal, champ.team, _a)
	_decal.set_shader_parameter("spin", -1.5)
	_edge_mi = _ring_mesh()
	_edge = _edge_mi.material_override
	_edge.set_shader_parameter("color", AbilityFx.STUN_EDGE if AbilityFx.is_hostile(champ.team) else _rec.color)
	_edge.set_shader_parameter("width", 0.035)
	_edge.set_shader_parameter("radius", 0.97)
	_grow_mi = _ring_mesh()
	_grow = _grow_mi.material_override
	_grow.set_shader_parameter("color", _rec.accent)
	_grow.set_shader_parameter("width", 0.06)
	var s := AbilityFx.motif_spec(_rec, "aura", 1.0)
	s["amount"] = 28
	s["ring"] = [_a.radius * 0.85, _a.radius]
	s["radial"] = -_a.radius * 1.2
	s["dir"] = Vector3.UP
	s["speed"] = 0.3
	s["life"] = 0.7
	_motes = AbilityFx.particles(self, s)
	_motes.emitting = false


func _ring_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	mi.material_override = m
	mi.position = Vector3(0, 0.08, 0)
	add_child(mi)
	return mi


## 0 to 1: how full the charge showing now is.
func fraction() -> float:
	if _a == null:
		return 0.0
	# Offline (and on the server) the simulation counts the charge itself.
	if not champ.get("puppet"):
		return champ.charge_fraction()
	return _a.charge_fraction(_t)


## The tap reach of a charge whose reach grows with it (Molten Breach), 0
## for a plain charge. Read with get() so this works with or without the
## field in AbilityData.
static func min_range(a) -> float:
	if a == null:
		return 0.0
	var v = a.get("charge_min_range")
	return float(v) if v != null else 0.0


## The reach a charge `f` full gets to (lane mode).
func reach(f: float) -> float:
	var full: float = _a.cast_range
	return lerpf(minf(min_range(_a), full), full, clampf(f, 0.0, 1.0))


func _process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ):
		queue_free()
		return
	var key: String = champ.charging_key if champ.alive else ""
	var changed := key != _key
	var grew: bool = key != "" and _built and _rec.has("skin_form") and is_instance_valid(champ.get("model")) and champ.model.form != _built_form
	if changed or grew:
		if changed:
			_key = key
			_t = 0.0
			_full_flashed = false
		if key != "" and champ.abilities.has(key):
			var na: AbilityData = champ.abilities[key]
			if grew or (na != _a and _built and (min_range(na) > 0.0) != _lane):
				# The props bake in the form and the lane/ring geometry.
				for ch in get_children():
					ch.queue_free()
				_lane = false
				_built = false
			_a = na
			if not _built:
				_build()
	if _lane:
		_process_lane(delta)
		return
	if _key != "":
		_t += delta
	var on: bool = _key != "" and _a != null and champ.visible
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE)
	visible = _fade > 0.01 and _built
	if not visible:
		if _motes != null:
			_motes.emitting = false
		return
	global_position = Vector3(champ.global_position.x, 0.0, champ.global_position.z)
	var r: float = _a.radius
	scale = Vector3(r, 1.0, r)
	_props.scale = Vector3(1.0 / r, 1.0, 1.0 / r)
	var f := fraction()
	var pulse := 0.0
	if f >= 1.0:
		pulse = 0.5 + 0.5 * sin(_t * 18.0)
		if not _full_flashed and on:
			_full_flashed = true
			var root := AbilityFx.spawn_root(global_position, 0.45)
			if root != null:
				AbilityFx.shock_ring(root, Vector3.ZERO, _rec.accent, r, 0.35, 0.08)
	_decal.set_shader_parameter("fade", _fade * (0.25 + 0.45 * f))
	_edge.set_shader_parameter("alpha", _fade * (0.6 + 0.4 * pulse))
	_grow.set_shader_parameter("alpha", _fade * (0.9 + 0.1 * pulse))
	_grow.set_shader_parameter("radius", lerpf(0.08, 0.97, f))
	_grow.set_shader_parameter("width", lerpf(0.04, 0.09, f))
	_motes.scale = Vector3(1.0 / r, 1.0, 1.0 / r)
	_motes.emitting = on


# ------------------------------------------------------------ aim lane

func _flat_mat(col: Color, texture: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = col
	if texture != null:
		m.albedo_texture = texture
	return m


func _flat(size: Vector2, mat: StandardMaterial3D, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = y
	_lane_root.add_child(mi)
	return mi


func _build_lane() -> void:
	_lane = true
	var hostile := AbilityFx.is_hostile(champ.team)
	# As wide as what it hits (radius each side), and never narrower than
	# the seam it leaves (trail_width).
	var tw = _a.get("trail_width")
	var w: float = maxf(maxf(_a.radius * 2.0, 1.0), float(tw) if tw != null and float(_a.get("trail_duration")) > 0.0 else 0.0)
	var edge_col: Color = AbilityFx.STUN_EDGE if hostile else _rec.color
	_lane_root = Node3D.new()
	add_child(_lane_root)
	# The full reach: a faint streak (bright edges, soft fill).
	_lane_full_mat = _flat_mat(Color(edge_col, 0.3), AbilityFx.tex("streak"))
	_lane_full = _flat(Vector2(w, 1.0), _lane_full_mat, 0.06)
	# What the charge reaches now: brighter, in the ability's colors.
	_lane_fill_mat = _flat_mat(Color(_rec.accent.lerp(_rec.color, 0.4), 0.8), AbilityFx.tex("streak"))
	_lane_fill = _flat(Vector2(w * (0.9 if hostile else 0.8), 1.0), _lane_fill_mat, 0.08)
	# A chevron at the tip, pointing on.
	_lane_tip_mat = _flat_mat(Color(_rec.accent, 0.95), AbilityFx.tex("chevron"))
	_lane_tip = _flat(Vector2(w * 0.9, w * 0.9), _lane_tip_mat, 0.1)
	# A tick across the lane at the tap reach.
	_lane_tick_mat = _flat_mat(Color(edge_col, 0.6))
	_lane_tick = _flat(Vector2(w, 0.08), _lane_tick_mat, 0.07)
	# Sparks spraying back off the Voyager (the saw revving).
	var s := AbilityFx.motif_spec(_rec, "burst", 1.0)
	s.erase("once")
	s.erase("sphere")
	s["amount"] = 40
	s["box"] = Vector3(0.15, 0.1, 0.1)
	s["world"] = true
	s["spread"] = 35.0
	s["speed"] = 4.5
	s["life"] = 0.45
	_sparks = AbilityFx.particles(self, s)
	_sparks.emitting = false


## Where the lane points: our own cursor while we charge, else the charge's
## aim point, else the way the Voyager faces.
func _aim_dir() -> Vector3:
	var from := Vector3(champ.global_position.x, 0.0, champ.global_position.z)
	var to := from
	if champ == Game.player and is_inside_tree():
		var cam = get_viewport().get_camera_3d()
		if cam != null and cam.has_method("mouse_ground_point") and DisplayServer.get_name() != "headless":
			to = cam.mouse_ground_point()
	if Game.flat_dist(from, to) < 0.2:
		var cp = champ.get("charge_point")
		if cp is Vector3:
			to = cp
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if d.length() < 0.2:
		return Vector3(sin(champ.rotation.y), 0.0, cos(champ.rotation.y))
	return d.normalized()


func _process_lane(delta: float) -> void:
	if _key != "":
		_t += delta
	var on: bool = _key != "" and _a != null and champ.visible
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE)
	visible = _fade > 0.01 and _built
	if _sparks != null:
		_sparks.emitting = visible and on
	if not visible:
		return
	# Unturned: a top-level node keeps the turn its Voyager had when it
	# was added, and the lane turns itself.
	global_transform = Transform3D(Basis(), Vector3(champ.global_position.x, 0.0, champ.global_position.z))
	var dir := _aim_dir()
	_lane_root.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	var f := fraction()
	var full := reach(1.0)
	var now := reach(f)
	var pulse := 0.0
	if f >= 1.0:
		pulse = 0.5 + 0.5 * sin(_t * 18.0)
		if not _full_flashed and on:
			_full_flashed = true
			var root := AbilityFx.spawn_root(global_position + dir * full, 0.5)
			if root != null:
				AbilityFx.shock_ring(root, Vector3(0, 0.08, 0), _rec.accent, 1.2, 0.35, 0.08)
	# Planes run along local +Z from the Voyager; the streak's bright head
	# (texture v = 0) sits at the tip, which is the plane's -Z side, so
	# each plane is turned around (rotation PI) and pushed out.
	_lane_full.scale = Vector3(1.0, 1.0, full)
	_lane_full.position = Vector3(0.0, 0.06, full * 0.5)
	_lane_full.rotation.y = PI
	_lane_fill.scale = Vector3(1.0, 1.0, maxf(now, 0.05))
	_lane_fill.position = Vector3(0.0, 0.08, now * 0.5)
	_lane_fill.rotation.y = PI
	_lane_tip.position = Vector3(0.0, 0.1, now)
	_lane_tip.rotation.y = PI
	_lane_tick.position = Vector3(0.0, 0.07, reach(0.0))
	_lane_full_mat.albedo_color.a = _fade * 0.3
	_lane_fill_mat.albedo_color.a = _fade * (0.55 + 0.3 * f + 0.15 * pulse)
	_lane_tip_mat.albedo_color.a = _fade * (0.8 + 0.2 * pulse)
	_lane_tick_mat.albedo_color.a = _fade * 0.5 * (1.0 - f * 0.6)
	# Sparks fly back and up off the blade side, harder as the saw revs.
	if _sparks != null:
		var right := Vector3(dir.z, 0.0, -dir.x)
		_sparks.global_position = champ.global_position + Vector3(0, 0.9, 0) + dir * 0.5 - right * 0.3
		_sparks.direction = (-dir + Vector3(0, 1.1, 0)).normalized()
		_sparks.initial_velocity_min = 2.0 + 3.0 * f
		_sparks.initial_velocity_max = 3.5 + 5.0 * f
