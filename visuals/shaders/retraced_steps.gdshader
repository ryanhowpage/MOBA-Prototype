shader_type spatial;
// Marks on the deck along a path someone walked, all in one draw. Each piece
// is a flat 1 x 1 quad with -Z the way they went (visuals/retrograde_fx.gd).
// INSTANCE_CUSTOM: x how strong, y what it is (0 a boot print, 1 a dash of the
// path's band, 2 the ring at its end).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.6, 0.45, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(0.93, 0.88, 1.0, 1.0);

varying flat vec2 what;

void vertex() {
	what = INSTANCE_CUSTOM.xy;
}

float blob(vec2 p, vec2 at, vec2 size) {
	return length((p - at) / size) - 1.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape;
	float core;
	if (what.y < 0.5) {
		// A sole and a heel.
		float d = min(blob(p, vec2(0.0, -0.3), vec2(0.5, 0.52)), blob(p, vec2(0.0, 0.58), vec2(0.36, 0.26)));
		core = 1.0 - smoothstep(-0.12, 0.05, d);
		shape = max(core, 0.35 * (1.0 - smoothstep(0.0, 0.7, d)));
	} else if (what.y < 1.5) {
		// The band: bright along both sides, a little arrow of light inside.
		float side = smoothstep(0.55, 0.9, abs(p.x)) * (1.0 - smoothstep(0.92, 1.0, abs(p.x)));
		float ends = 1.0 - smoothstep(0.8, 1.0, abs(p.y));
		core = 0.0;
		shape = (0.22 * (1.0 - smoothstep(0.9, 1.0, abs(p.x))) + 0.6 * side) * ends;
	} else {
		float r = length(p);
		float a = atan(p.y, p.x) / 6.2831853;
		core = 1.0 - smoothstep(0.02, 0.06, abs(r - 0.86));
		float marks = step(abs(fract(a * 12.0 + 0.5) - 0.5), 0.09) * step(0.62, r) * step(r, 0.78);
		shape = max(max(core, marks), 0.18 * step(r, 0.86));
	}
	ALBEDO = mix(color.rgb, hot.rgb, core * 0.6) * 1.15;
	ALPHA = shape * what.x;
}
