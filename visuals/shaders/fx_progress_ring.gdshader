shader_type spatial;
// A segmented progress ring on a PlaneMesh (visuals/recall_fx.gd,
// visuals/teleport_marker.gd): a faint track all the way round, segments
// lighting up clockwise as `progress` goes from 0 to 1, and a bright head
// where the fill ends. Lit Hull look: mixed, not added, with a dark ink edge
// on both sides of the band so it reads on light lanes, and only the head
// bright enough to bloom.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 track_color : source_color = vec4(1.0);
uniform vec3 ink : source_color = vec3(0.03, 0.035, 0.05);
uniform float progress = 0.0;
uniform float radius = 0.85;
uniform float width = 0.07;
uniform float segments = 16.0;
uniform float alpha = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float off = abs(r - radius);
	float band = 1.0 - smoothstep(width * 0.5, width * 0.62, off);
	float edge = (1.0 - smoothstep(width * 0.62, width * 0.95, off)) * (1.0 - band);
	float f = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float seg = fract(f * segments);
	float gap = smoothstep(0.0, 0.1, seg) * (1.0 - smoothstep(0.9, 1.0, seg));
	float filled = step(f, progress);
	float head = exp(-abs(f - progress) * 50.0) * step(0.002, progress) * band;
	float fill = band * gap * filled;
	vec3 c = mix(ink, track_color.rgb * 0.6, band);
	c = mix(c, color.rgb * 1.15, fill);
	c += vec3(1.0) * head * 1.2;
	float a = max(max(band * 0.45, edge * 0.7), max(fill, head));
	ALBEDO = c;
	ALPHA = clamp(a * alpha, 0.0, 1.0);
}
