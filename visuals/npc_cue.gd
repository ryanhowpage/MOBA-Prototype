class_name NpcCue
extends RefCounted
## Ground cues for minions, monsters and structures in the Lit Hull look:
## no bare circles. Presentation only.
##
## - warning_*(): a move's wind-up. The danger area gets a faint floor, a
##   fill that sweeps from the center out to the rim as the move gets close
##   (so the timing reads), a toothed rim, and motes drawn in from the edge.
##   The impact itself stays AbilityFx.shock_ring plus the unit's burst.
## - marker(): a lasting marker (jungle camp spots, the Leviathan's arena
##   ring, a tower's reach): a soft glow toward the edge, a dashed edge that
##   crawls slowly, four chevron ticks pointing inward, and with `motes`
##   a few slow motes circling the rim. Same style as the ability markers
##   (visuals/ability_fx.gd).
##
## Meshes carry polar UVs (x: 0 center to 1 rim; y: 0..1 around, or across a
## cone), which the one shared shader reads.

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
// Warning fill reach, 0 to 1 over the wind-up. Below 0: a lasting marker.
uniform float progress = -1.0;
uniform float teeth = 24.0;
uniform float ticks = 4.0;
uniform float edge_alpha = 1.0;
uniform float glow_amount = 0.22;
void fragment() {
	float r = UV.x;
	float a = UV.y;
	float alpha;
	if (progress >= 0.0) {
		float fill = step(r, progress) * (0.14 + 0.2 * progress);
		float lead = smoothstep(0.07, 0.0, abs(r - progress)) * 0.55 * step(0.02, progress);
		float rim = smoothstep(0.93, 0.95, r);
		float tooth = step(0.5, fract(a * teeth)) * step(0.86, r) * step(r, 0.93);
		float streak = 0.07 * step(0.93, fract(a * teeth * 0.5 + r * 2.0 - TIME * 0.6)) * step(r, progress);
		alpha = 0.1 + fill + lead + rim * 0.8 + tooth * 0.55 + streak;
	} else {
		float edge = smoothstep(0.86, 0.92, r) * (1.0 - smoothstep(0.97, 1.0, r));
		float dash = 0.45 + 0.55 * step(0.42, fract(a * teeth - TIME * 0.12));
		float glow = smoothstep(0.5, 0.92, r) * glow_amount;
		float ta = fract(a * ticks + TIME * 0.02);
		float d = abs(ta - 0.5);
		float chev = (1.0 - smoothstep(0.02, 0.045, abs(r - (0.82 - d * 2.0)))) * step(d, 0.06);
		alpha = edge * dash * edge_alpha + glow + chev * 0.85;
	}
	ALBEDO = col.rgb;
	// *= keeps the node's own transparency, which RingFade and Tower fade.
	ALPHA *= clamp(alpha, 0.0, 1.0) * col.a;
}
"""

## Mote size cap (m), shared with the ability markers.
const MOTE_MAX := 0.45

static var _shader: Shader
static var _meshes := {}


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	return _shader


## A lasting marker of radius `r` around `parent`'s origin (local), in `col`.
## `motes` slow motes circle the rim (0 for none, as on tower reach rings
## shown all match long).
## `glow` is how much the inside brightens toward the edge (low for markers
## that stay up all match).
static func marker(parent: Node3D, r: float, col: Color, motes := 6, y := 0.03, glow := 0.22) -> MeshInstance3D:
	var mi := _decal(_disc(r, 0.12), col, -1.0, maxf(12.0, roundf(r * 5.0)))
	(mi.material_override as ShaderMaterial).set_shader_parameter("glow_amount", glow)
	mi.name = "CueMarker"
	mi.position.y = y
	parent.add_child(mi)
	if motes > 0 and Game.presentation:
		var p := NpcFx._emit(mi, {"pos": Vector3(0, 0.05, 0), "col": Color(col, 0.75), "amount": motes, "life": 3.0,
			"ring": [r * 0.92, r], "speed": 0.12, "dir": Vector3.UP, "spread": 10.0, "size": minf(0.2, MOTE_MAX),
			"damping": 0.0})
		p.tangential_accel_min = 0.35
		p.tangential_accel_max = 0.5
		p.name = "CueMotes"
	return mi


## Recolors a marker made by marker() (team change, overload).
static func set_marker_color(mi: MeshInstance3D, col: Color) -> void:
	if mi == null:
		return
	(mi.material_override as ShaderMaterial).set_shader_parameter("col", col)
	var p := mi.get_node_or_null("CueMotes") as CPUParticles3D
	if p != null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(col, 0.75))
		ramp.set_color(1, Color(col, 0.0))
		p.color_ramp = ramp


## A charge meter of radius `r` around `parent`'s origin (capture rings): the
## warning look held still, a toothed rim with a fill that set_meter() moves
## from the center out. Stays until freed.
static func meter(parent: Node3D, r: float, col: Color, y := 0.04) -> MeshInstance3D:
	var mi := _decal(_disc(r, 0.0), col, 0.0, maxf(16.0, roundf(r * 6.0)))
	mi.name = "CueMeter"
	mi.position.y = y
	parent.add_child(mi)
	return mi


## Moves a meter's fill to `progress` (0 to 1) and recolors it.
static func set_meter(mi: MeshInstance3D, progress: float, col: Color) -> void:
	if mi == null:
		return
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	mat.set_shader_parameter("col", col)


## A move's wind-up on a disc of radius `r` at world point `at`, for `dur`
## seconds, under `root` (Game.world). Frees itself when the move lands.
static func warning_disc(root: Node, at: Vector3, r: float, col: Color, dur: float, group := "") -> MeshInstance3D:
	return _warning(root, _disc(r, 0.0), at, 0.0, r, col, dur, group, maxf(16.0, roundf(r * 6.0)))


## A move's wind-up on a cone from `at` facing `yaw`, `length` m long and
## `angle_deg` wide.
static func warning_cone(root: Node, at: Vector3, yaw: float, length: float, angle_deg: float, col: Color, dur: float, group := "") -> MeshInstance3D:
	return _warning(root, _cone(length, angle_deg), at, yaw, length, col, dur, group, maxf(8.0, roundf(length * deg_to_rad(angle_deg) * 1.5)), angle_deg)


static func _warning(root: Node, mesh: Mesh, at: Vector3, yaw: float, r: float, col: Color, dur: float, group: String, teeth: float, cone_deg := 360.0) -> MeshInstance3D:
	var mi := _decal(mesh, Color(col, 0.85), 0.0, teeth)
	if group != "":
		mi.add_to_group(group)
	root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.06, at.z)
	mi.rotation.y = yaw
	dur = maxf(dur, 0.05)
	var mat := mi.material_override as ShaderMaterial
	# Motes drawn in from the rim over the wind-up (a disc); a cone gets
	# motes streaming outward along it instead, showing its push direction.
	if Game.presentation:
		var amount := clampi(int(r * 8.0), 10, 48)
		if cone_deg >= 359.0:
			NpcFx._emit(mi, {"pos": Vector3(0, 0.08, 0), "col": col.lightened(0.3), "amount": amount, "life": minf(dur, 0.9),
				"ring": [r * 0.9, r], "radial": -r * 2.2, "speed": 0.0, "size": minf(0.14, MOTE_MAX), "tex": "spark"})
		else:
			NpcFx._emit(mi, {"pos": Vector3(0, 0.15, r * 0.15), "col": col.lightened(0.3), "amount": amount, "life": minf(dur, 0.8),
				"dir": Vector3(0, 0, 1), "spread": cone_deg * 0.45, "speed": r * 1.4, "size": minf(0.12, MOTE_MAX), "tex": "spark"})
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)
	return mi


static func _decal(mesh: Mesh, col: Color, progress: float, teeth: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = shader()
	mat.set_shader_parameter("col", col)
	mat.set_shader_parameter("progress", progress)
	mat.set_shader_parameter("teeth", teeth)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat disc (or ring from `inner` share of the radius) with polar UVs.
static func _disc(r: float, inner: float) -> ArrayMesh:
	var key := "d%.2f|%.2f" % [r, inner]
	if not _meshes.has(key):
		_meshes[key] = _fan(r, inner, -PI, PI)
	return _meshes[key]


static func _cone(length: float, angle_deg: float) -> ArrayMesh:
	var key := "c%.2f|%.1f" % [length, angle_deg]
	if not _meshes.has(key):
		var half := deg_to_rad(angle_deg) * 0.5
		_meshes[key] = _fan(length, 0.0, -half, half)
	return _meshes[key]


static func _fan(r: float, inner: float, a0: float, a1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := clampi(int((a1 - a0) * r * 4.0), 16, 128)
	var rings := 6
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var b0 := lerpf(a0, a1, t0)
		var b1 := lerpf(a0, a1, t1)
		for j in rings:
			var u0 := lerpf(inner, 1.0, float(j) / rings)
			var u1 := lerpf(inner, 1.0, float(j + 1) / rings)
			var p00 := Vector3(sin(b0), 0, cos(b0)) * r * u0
			var p01 := Vector3(sin(b0), 0, cos(b0)) * r * u1
			var p10 := Vector3(sin(b1), 0, cos(b1)) * r * u0
			var p11 := Vector3(sin(b1), 0, cos(b1)) * r * u1
			for v in [[p00, u0, t0], [p11, u1, t1], [p01, u1, t0], [p00, u0, t0], [p10, u0, t1], [p11, u1, t1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
	return st.commit()
