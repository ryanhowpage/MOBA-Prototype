shader_type spatial;
// Compactor's counters. `bar` 0: a ring on the ground that runs down from the
// top, over a thin ring in the team's color. `bar` 1: a toothed bar facing the
// camera that fills from both ends toward the middle.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 col : source_color = vec4(0.9, 0.9, 0.3, 1.0);
uniform vec4 back : source_color = vec4(0.4, 0.5, 0.9, 1.0);
uniform float fill = 1.0;
uniform float bar = 0.0;

void vertex() {
	if (bar > 0.5) {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec4 ink = vec4(0.03, 0.035, 0.05, 1.0);
	vec4 c = vec4(0.0);
	if (bar > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		// Teeth along the front of each half as they close.
		float tooth = abs(fract(UV.y * 2.0) - 0.5) * 0.14;
		float gap = 1.0 - fill;
		float edge = smoothstep(gap - 0.02, gap + 0.02, abs(p.x) + tooth);
		float frame = step(abs(p.x), 0.965) * step(abs(p.y), 0.72);
		c = mix(vec4(ink.rgb, 0.8), vec4(col.rgb, 1.0), edge * frame);
		c.a = mix(0.95, c.a, frame);
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.x, -p.y) / 6.2831853 + 0.5;
		float w = fwidth(r) * 1.2;
		float run = smoothstep(0.80 - w, 0.80, r) * (1.0 - smoothstep(0.91, 0.91 + w, r));
		float rim = smoothstep(0.75 - w, 0.75, r) * (1.0 - smoothstep(0.96, 0.96 + w, r));
		float team = smoothstep(0.965 - w, 0.965, r) * (1.0 - smoothstep(0.995, 0.995 + w, r));
		float on = step(a, fill);
		c = vec4(ink.rgb, 0.55 * rim);
		c = mix(c, vec4(col.rgb, 1.0), run * on);
		c = mix(c, vec4(back.rgb, 0.95), team);
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
