shader_type spatial;
// Solid things that burst up out of the deck, stand, and sink away
// (visuals/rise_fx.gd): ice, broken plating, shield walls. Lit and opaque, so
// they catch the sun, throw shadows and get the ink outline like a model.
// INSTANCE_CUSTOM is (delay, life, -, -) in seconds.
render_mode cull_disabled;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker), so a piece passing
// in front of an allied Voyager doesn't set off its see-through-walls silhouette.
stencil_mode write, 1;

uniform vec4 low : source_color = vec4(0.3, 0.6, 0.8, 1.0);
uniform vec4 high : source_color = vec4(0.9, 1.0, 1.0, 1.0);
// Where up the piece the change from `low` to `high` starts: 0 blends all the
// way up (ice), 0.8 paints only a trim along the top (plating).
uniform float trim = 0.0;
// How much the tips and edges light themselves.
uniform float glow = 0.6;
uniform float rough = 0.35;
uniform float age = 0.0;

varying float up;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	// Out of the ground with a small overshoot, back into it at the end.
	float c = clamp(t / min(0.16, life * 0.3), 0.0, 1.0) - 1.0;
	float grown = 1.0 + 2.7 * c * c * c + 1.7 * c * c;
	float sink = 1.0 - smoothstep(life - min(0.25, life * 0.35), life, t);
	float width = min(grown * 1.3, 1.0) * sqrt(sink);
	grown *= sink;
	up = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX *= t > 0.0 ? vec3(width, grown, width) : vec3(0.0);
}

void fragment() {
	float lit = trim > 0.0 ? smoothstep(trim, trim + 0.03, up) : up;
	ALBEDO = mix(low.rgb, high.rgb, lit);
	ROUGHNESS = rough;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	EMISSION = high.rgb * glow * (trim > 0.0 ? lit : 0.25 * up * up + edge);
}
