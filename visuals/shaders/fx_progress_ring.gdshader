shader_type spatial;
// A segmented progress ring on a PlaneMesh (visuals/recall_fx.gd): a faint
// track all the way round, segments lighting up clockwise as `progress` goes
// from 0 to 1, and a bright head where the fill ends.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 track_color : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float radius = 0.85;
uniform float width = 0.07;
uniform float segments = 16.0;
uniform float alpha = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float band = 1.0 - smoothstep(width * 0.5, width, abs(r - radius));
	float f = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float seg = fract(f * segments);
	float gap = smoothstep(0.0, 0.1, seg) * (1.0 - smoothstep(0.9, 1.0, seg));
	float filled = step(f, progress);
	float head = exp(-abs(f - progress) * 50.0) * step(0.002, progress) * band;
	float track = band * 0.2;
	float fill = band * gap * filled;
	ALBEDO = track_color.rgb * track + color.rgb * 1.8 * fill + vec3(1.0) * head * 1.5;
	ALPHA = clamp((track + fill + head) * alpha, 0.0, 1.0);
}
