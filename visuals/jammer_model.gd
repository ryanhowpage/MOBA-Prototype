class_name JammerModel
extends Node3D
## The Jammer: a squat signal-jamming station each team places during
## Voyager select (data/jammer_rules.tres, entities/jammer.gd). Visual only:
## the entity owns the rules and calls set_state() every frame with what it
## knows, and play_captured() once when the enemy takes it.
##
## Look: a hexagonal plinth in the owner's team color, an armored housing
## with glowing vents, a mast with a turning dish, and a magenta jamming
## emitter that throws interference ripples across the capture ring. The
## ring fills clockwise in the capturing team's color and its rim flashes
## white while an owner contests it. Once captured the emitter dies, the
## dish droops and the station smokes; the body stays as a solid prop.

## The jamming signal's hue. Fixed for both teams so "a Jammer" reads at a
## glance; the plinth, vents and rim carry the owner's color.
const JAM := Color("FF3DD8")
const BODY_RADIUS := 1.2

var owner_color := Color.WHITE
var ring_radius := 6.0
var _active := false
var _captured := false
var _progress := 0.0
var _contested := false
var _capture_color := Color.WHITE
var _t := 0.0
var _down := 0.0

var _dish: Node3D
## The sculpted model's own moving parts (bare pivots; ObjectiveAnim moves them).
var _forks: Array[Node3D] = []  # left and right tine of the signal fork, hinged at the mast head
var _flaps: Array[Node3D] = []  # armor flap over each side's vents, hinged at its top edge
var _feed: Node3D  # the dish's feed horn, sliding along its own Z
var _emitter_mat: StandardMaterial3D
var _halo: MeshInstance3D
var _vent_mats: Array[StandardMaterial3D] = []
var _tip_mats: Array[StandardMaterial3D] = []
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _smoke: GPUParticles3D
var _sparks: GPUParticles3D


## Builds a Jammer for the team whose color is `owner`, with a capture ring
## of `radius` meters (JammerRules.ring_radius).
static func build(owner: Color, radius := 6.0) -> JammerModel:
	var m := JammerModel.new()
	m.name = "JammerModel"
	m.owner_color = owner
	m.ring_radius = radius
	m._assemble()
	return m


## Called by the entity each frame. `progress` is 0..1 capture progress,
## `capture_color` the capturing team's color, `contested` true while an
## owner Voyager stands in the ring.
func set_state(active: bool, progress: float, capture_color: Color, contested: bool) -> void:
	if _captured:
		return
	_active = active
	_progress = clampf(progress, 0.0, 1.0)
	_capture_color = capture_color
	_contested = contested


## The enemy captured it: power down for good.
func play_captured() -> void:
	if _captured:
		return
	_captured = true
	_active = false
	_progress = 1.0
	_down = 0.0
	_sparks.restart()
	_sparks.emitting = true
	_smoke.emitting = true


func is_captured() -> bool:
	return _captured


func _assemble() -> void:
	var hull := NpcModels._hull(DarkRelay.HULL, owner_color, 0.05, 2.0)
	var dark := NpcModels._hull(DarkRelay.VOID.lightened(0.06), owner_color, 0.04, 1.4)
	var body := NpcModels._pivot(self, "Body", Vector3.ZERO)
	# Plinth: hexagonal, two steps, owner-colored seam.
	NpcModels._mi(body, NpcModels._cyl(1.25, 1.35, 0.3, 6), dark, Vector3(0, 0.15, 0))
	NpcModels._mi(body, NpcModels._cyl(1.0, 1.1, 0.2, 6), hull, Vector3(0, 0.4, 0))
	NpcModels._mi(body, NpcModels._torus(1.08, 1.16), DarkRelay.glow_mat(owner_color, 2.0), Vector3(0, 0.31, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	# Housing: an armored box with three glowing vent slits a side.
	NpcModels._mi(body, NpcModels._box(1.2, 0.9, 1.2), hull, Vector3(0, 0.95, 0))
	NpcModels._mi(body, NpcModels._cyl(0.45, 0.75, 0.35, 6), dark, Vector3(0, 1.55, 0))
	for side in 4:
		var a := TAU * side / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		for i in 3:
			var vm := DarkRelay.glow_mat(owner_color, 2.2)
			_vent_mats.append(vm)
			var vent := NpcModels._mi(body, NpcModels._box(0.7, 0.06, 0.04), vm, out * 0.61 + Vector3(0, 0.75 + i * 0.16, 0))
			vent.rotation.y = a
	# Side prongs: three short antennas leaning out.
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var prong := NpcModels._pivot(body, "", Vector3(sin(a) * 0.55, 1.4, cos(a) * 0.55))
		prong.rotation = Vector3(cos(a) * 0.35, 0, -sin(a) * 0.35)
		NpcModels._mi(prong, NpcModels._cyl(0.02, 0.04, 0.9), dark, Vector3(0, 0.45, 0))
		var tm := DarkRelay.glow_mat(JAM, 3.0)
		_tip_mats.append(tm)
		NpcModels._mi(prong, NpcModels._sph(0.06), tm, Vector3(0, 0.92, 0))
	# Mast with crossbars.
	NpcModels._mi(body, NpcModels._cyl(0.07, 0.1, 1.8), hull, Vector3(0, 2.6, 0))
	for i in 2:
		NpcModels._mi(body, NpcModels._box(0.6 - i * 0.18, 0.05, 0.05), dark, Vector3(0, 2.2 + i * 0.5, 0))
	# Dish: turns slowly, tilted up, with a feed horn.
	_dish = NpcModels._pivot(body, "Dish", Vector3(0, 3.4, 0))
	var tilt := NpcModels._pivot(_dish, "", Vector3.ZERO)
	tilt.rotation_degrees.x = -35.0
	var bowl := NpcModels._mi(tilt, NpcModels._sph(0.55, true), hull, Vector3(0, 0, 0.05), Vector3(-90, 0, 0), Vector3(1, 0.35, 1))
	bowl.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	NpcModels._mi(tilt, NpcModels._torus(0.5, 0.56), DarkRelay.glow_mat(owner_color, 2.0), Vector3(0, 0, 0.12), Vector3(90, 0, 0))
	NpcModels._mi(tilt, NpcModels._cyl(0.015, 0.015, 0.5), dark, Vector3(0, 0, 0.35), Vector3(90, 0, 0))
	# Emitter: the jamming core on top, with a soft halo.
	_emitter_mat = DarkRelay.glow_mat(JAM, 4.0)
	NpcModels._mi(body, NpcModels._sph(0.2), _emitter_mat, Vector3(0, 3.95, 0))
	var hm := DarkRelay.glow_mat(JAM, 1.5)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = Color(JAM, 0.25)
	_halo = NpcModels._mi(body, NpcModels._sph(0.42), hm, Vector3(0, 3.95, 0))
	# Pivots for the animations. Keep them last: a node added in between
	# would shift the paths the sculpted meshes hang on.
	for s in [1.0, -1.0]:
		_forks.append(NpcModels._pivot(body, "ForkL" if s > 0.0 else "ForkR", Vector3(s * 0.2, 2.78, 0)))
	for side in 4:
		var hinge := NpcModels._pivot(body, "Flap%d" % side, Vector3(sin(TAU * side / 4.0) * 0.64, 1.28, cos(TAU * side / 4.0) * 0.64))
		hinge.rotation.y = TAU * side / 4.0
		_flaps.append(hinge)
	_feed = NpcModels._pivot(tilt, "Feed", Vector3(0, -0.12, 0.05))
	_build_particles()
	NpcLook.restyle(self, NpcLook.STRUCTURE, owner_color)
	NpcSculpt.apply(self, "jammer", NpcLook.STRUCTURE)
	ObjectiveAnim.attach(self, "jammer")
	# After the sculpt, so tuning the capture radius doesn't make the
	# sculpted meshes stale.
	_build_ring()


func _build_ring() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * ring_radius * 2.0
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = _ring_shader()
	_ring_mat.set_shader_parameter("owner_color", owner_color)
	_ring_mat.set_shader_parameter("jam_color", JAM)
	_ring_mat.set_shader_parameter("body_frac", BODY_RADIUS / ring_radius)
	_ring = MeshInstance3D.new()
	_ring.name = "CaptureRing"
	_ring.mesh = plane
	_ring.material_override = _ring_mat
	_ring.position.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _build_particles() -> void:
	_sparks = _burst(JAM, 40, 0.8, 7.0)
	_sparks.position.y = 3.6
	_sparks.one_shot = true
	_smoke = _burst(Color(0.25, 0.27, 0.33, 0.6), 18, 3.0, 1.2)
	_smoke.position.y = 1.7
	_smoke.amount_ratio = 1.0


func _burst(c: Color, amount: int, life: float, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -6.0 if speed > 3.0 else 0.6, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color = c
	p.process_material = pm
	var q: PrimitiveMesh
	if speed > 3.0:
		q = QuadMesh.new()
		(q as QuadMesh).size = Vector2.ONE * 0.08
	else:
		# Smoke puffs: soft low-poly balls rather than square quads.
		q = SphereMesh.new()
		(q as SphereMesh).radius = 0.28
		(q as SphereMesh).height = 0.56
		(q as SphereMesh).radial_segments = 8
		(q as SphereMesh).rings = 4
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if speed > 3.0:
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	if speed > 3.0:
		qm.emission_enabled = true
		qm.emission = c
		qm.emission_energy_multiplier = 3.0
	q.material = qm
	p.draw_pass_1 = q
	add_child(p)
	return p


func _process(delta: float) -> void:
	_t += delta
	var on := 1.0 if _active else 0.0
	if _captured:
		_down = minf(_down + delta / 1.5, 1.0)
		_dish.rotation.x = lerpf(0.0, 0.7, _ease(_down))
		_emitter_mat.emission_energy_multiplier = lerpf(4.0, 0.0, _down) * (0.5 + 0.5 * absf(sin(_t * 31.0)))
		_halo.visible = _down < 0.6
		var dead := DarkRelay.HULL_EDGE
		_emitter_mat.albedo_color = Color(JAM).lerp(dead, _down)
		_emitter_mat.emission = Color(JAM).lerp(dead, _down)
		for tm in _tip_mats:
			tm.albedo_color = Color(JAM).lerp(dead, _down)
			tm.emission_energy_multiplier = lerpf(3.0, 0.0, _down)
		for vm in _vent_mats:
			vm.emission_energy_multiplier = lerpf(2.2, 0.15, _down)
		_ring.visible = _down < 1.0
		_ring_mat.set_shader_parameter("fade", 1.0 - _down)
	else:
		_dish.rotation.y += delta * (0.9 if _active else 0.15)
		# Inactive: dim and slow. Active: flickering like a jammed signal.
		var flicker := 0.75 + 0.25 * sin(_t * 9.0) * sin(_t * 23.0)
		var e := lerpf(0.6, 4.0 * flicker, on)
		if _contested:
			e *= 0.6 + 0.4 * absf(sin(_t * 12.0))
		_emitter_mat.emission_energy_multiplier = e
		_halo.scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 4.0) * on)
		_halo.visible = _active
		for i in _vent_mats.size():
			_vent_mats[i].emission_energy_multiplier = lerpf(0.5, 1.6 + 0.8 * sin(_t * 3.0 + i), on)
		_ring.visible = _active
		_ring_mat.set_shader_parameter("fade", 1.0)
	_ring_mat.set_shader_parameter("progress", _progress)
	_ring_mat.set_shader_parameter("capture_color", _capture_color)
	_ring_mat.set_shader_parameter("contested", 1.0 if _contested else 0.0)
	_ring_mat.set_shader_parameter("ripples", on)
	_ring_mat.set_shader_parameter("time_s", _t)
	if _down >= 1.0:  # dead for good
		set_process(false)


func _ease(x: float) -> float:
	# Overshoots then settles, like a dish dropping on a broken hinge.
	return 1.0 - pow(1.0 - x, 3.0) + sin(x * PI) * 0.15


## Minimap mark: a hexagon in the owner's color with a magenta dot (live
## jammer), a progress arc in `capture_color` and a cross once captured.
static func draw_minimap(canvas: CanvasItem, pos: Vector2, owner: Color, progress: float,
		capture_color := Color.WHITE, captured := false) -> void:
	var pts := PackedVector2Array()
	for i in 7:
		var a := TAU * i / 6.0 + PI / 6.0
		pts.append(pos + Vector2(cos(a), sin(a)) * 6.0)
	canvas.draw_colored_polygon(pts, Color(owner.darkened(0.35), 0.95))
	canvas.draw_polyline(pts, Color(0, 0, 0), 1.0)
	if captured:
		canvas.draw_line(pos + Vector2(-3, -3), pos + Vector2(3, 3), Color(0.85, 0.85, 0.85), 1.5)
		canvas.draw_line(pos + Vector2(-3, 3), pos + Vector2(3, -3), Color(0.85, 0.85, 0.85), 1.5)
		return
	canvas.draw_circle(pos, 2.2, JAM)
	if progress > 0.0:
		canvas.draw_arc(pos, 8.5, -PI / 2.0, -PI / 2.0 + TAU * progress, 24, capture_color, 2.0)


static var _shader_cache: Shader


static func _ring_shader() -> Shader:
	if _shader_cache != null:
		return _shader_cache
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 owner_color : source_color;
uniform vec4 jam_color : source_color;
uniform vec4 capture_color : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float contested = 0.0;
uniform float ripples = 1.0;
uniform float fade = 1.0;
uniform float body_frac = 0.2;
uniform float time_s = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) { discard; }
	// Clockwise from the top of the screen (UV y runs down).
	float a = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float rim = smoothstep(0.93, 0.955, d) * (1.0 - smoothstep(0.985, 1.0, d));
	vec3 rim_col = owner_color.rgb;
	float rim_a = 0.85;
	if (contested > 0.5) {
		float flash = 0.5 + 0.5 * sin(time_s * 12.0);
		rim_col = mix(owner_color.rgb, vec3(1.0), flash);
	}
	// Tick marks every 30 degrees just inside the rim.
	float tick = step(0.985, cos(a * 6.2831853 * 12.0)) * smoothstep(0.86, 0.88, d) * (1.0 - step(0.93, d));
	// Interference: broken ripples running outward from the body.
	float wave = sin((d - time_s * 0.35) * 38.0) * 0.5 + 0.5;
	float broken = step(0.35, fract(sin(floor(a * 48.0) * 91.7 + floor(time_s * 6.0)) * 437.5));
	float rip = pow(wave, 6.0) * broken * smoothstep(body_frac, body_frac + 0.08, d) * (1.0 - smoothstep(0.8, 0.93, d)) * ripples;
	// Capture fill: a clockwise sector in the capturer's color.
	float fill = step(a, progress) * step(0.0001, progress) * (1.0 - step(0.93, d)) * smoothstep(body_frac, body_frac + 0.04, d);
	float edge = fill * smoothstep(0.88, 0.93, d);
	vec3 col = rim_col * rim + jam_color.rgb * rip + capture_color.rgb * (fill * 0.9 + edge) + owner_color.rgb * tick;
	float alpha = rim * rim_a + rip * 0.35 + fill * 0.32 + edge * 0.4 + tick * 0.5 + 0.06 * (1.0 - step(0.93, d));
	ALBEDO = col + vec3(0.02);
	ALPHA = clamp(alpha, 0.0, 1.0) * fade;
}
"""
	_shader_cache = s
	return s
