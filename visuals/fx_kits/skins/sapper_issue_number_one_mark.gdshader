shader_type spatial;
// What one of Issue Number One's blasts leaves on the deck
// (visuals/fx_kits/skins/sapper_issue_number_one.gd): paper with ink rays on
// it, and a line where the hit really ended. Form 1 is pencil, 2 has printed
// dots, 3 is in color. A full circle, or a wedge with its middle along +Z.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float half_angle = 3.15;
uniform float u = 0.0; // 0 to 1 over the mark's life
uniform int form = 1;
uniform vec4 edge : source_color = vec4(1.0, 0.45, 0.2, 1.0);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.08;
	float r = length(p);
	float a = atan(p.x, p.y);
	bool wedge = half_angle < 3.1;
	float side = wedge ? (half_angle - abs(a)) * r : 1.0;
	if (r > 1.0 || side < 0.0) {
		discard;
	}
	float px = max(fwidth(r), 0.002);
	// Ink rays: each its own width and length, pointed toward the middle.
	float n = 34.0;
	float k = floor((a / 6.2831853 + 0.5) * n);
	float along = fract((a / 6.2831853 + 0.5) * n) - 0.5;
	float from = 0.30 + 0.42 * hash(k + 3.0);
	float wide = (0.12 + 0.26 * hash(k)) * smoothstep(from, 1.0, r);
	float ray = (1.0 - smoothstep(wide - 0.05, wide + 0.05, abs(along))) * step(from, r) * step(0.25, hash(k + 9.0));
	// The jagged shape in the middle.
	float spikes = 0.34 + 0.16 * abs(fract(a * 1.75) - 0.5) * 2.0;
	float star = 1.0 - smoothstep(spikes - px, spikes + px, r);
	float star_line = 1.0 - smoothstep(0.012, 0.022, abs(r - spikes));
	vec3 paper = vec3(0.90, 0.88, 0.82);
	vec3 ink = form == 1 ? vec3(0.16, 0.16, 0.17) : vec3(0.02, 0.015, 0.03);
	vec3 col = paper;
	float cover = 0.55 * (1.0 - smoothstep(0.55, 0.95, r));
	if (form == 1) {
		// Hatching.
		float hatch = smoothstep(0.30, 0.42, abs(fract((p.x + p.y) * 9.0) - 0.5));
		col = mix(paper, vec3(0.45), hatch * 0.6 * (1.0 - star));
	} else {
		// Dots that shrink on their way out.
		vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 13.0;
		float dot_ = 1.0 - smoothstep(-0.08, 0.08, length(fract(g) - 0.5) - 0.44 * (1.0 - r));
		vec3 tint = form == 2 ? vec3(0.86, 0.50, 0.10) : vec3(0.95, 0.42, 0.02);
		col = mix(form == 2 ? paper : vec3(1.0, 0.74, 0.12), tint, dot_ * (1.0 - star));
		cover += form == 3 ? 0.25 : 0.1;
		if (form == 3) {
			col = mix(col, vec3(1.0, 0.95, 0.72), star);
		}
	}
	cover = max(cover, star * 0.9);
	float inked = max(ray, star_line);
	col = mix(col, ink, inked);
	cover = max(cover, inked * 0.92);
	float line = max(smoothstep(0.955, 0.965, r), wedge ? 1.0 - smoothstep(0.022, 0.03, side) : 0.0);
	float shown = 1.0 - smoothstep(0.35, 0.60, u);
	col = mix(col, edge.rgb * 1.3, line * shown);
	float fade = 1.0 - smoothstep(0.55, 1.0, u);
	ALBEDO = col;
	ALPHA = clamp(max(cover * fade, line * shown * 0.95), 0.0, 1.0);
}
