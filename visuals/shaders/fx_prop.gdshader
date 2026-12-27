shader_type spatial;
// Painted solid props for ability effects (visuals/prop_fx.gd): a pizza, a
// playing card, a castle wall. COLOR.rgb is the paint and COLOR.a how much the
// part glows.
render_mode cull_disabled;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker), so a prop passing
// in front of an allied Voyager doesn't set off its see-through-walls silhouette.
stencil_mode write, 1;

uniform float glow = 1.6;
uniform float rough = 0.55;
uniform float metal = 0.0;

varying vec3 paint;

void vertex() {
	paint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal * (1.0 - COLOR.a);
	float edge = pow(clamp(1.0 - dot(n, VIEW), 0.0001, 1.0), 3.0);
	EMISSION = paint * (glow * COLOR.a + 0.10 + 0.35 * edge);
}
