shader_type spatial;
// A strip on the deck (visuals/strip_fx.gd): its edge is its real size. The rim
// and the team band match the round zones (fx_ground_frame.gdshaderinc).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 size = vec2(2.0, 5.0);
uniform vec4 deep : source_color = vec4(0.3, 0.5, 0.0, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 1.0, 0.4, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(1.0);
uniform vec4 team_color : source_color = vec4(1.0);
uniform float hostile = 0.0;
// 0 thrust streaks, 1 molten metal.
uniform int pattern = 0;
// 0 solid, 1 hazard dashes, 2 slow dots.
uniform int rim_style = 0;
uniform float fade = 1.0;
// Molten metal: 1 fresh from the ladle, 0 crusted over.
uniform float heat = 1.0;

float line(float v, float w) {
	return 1.0 - smoothstep(0.0, w, abs(v));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * size;
	float side = min(at.x, size.x - at.x);
	float ends = min(at.y, size.y - at.y);
	float rim = min(side, ends);
	vec3 col;
	float alpha;
	if (pattern == 0) {
		// Exhaust streaks rushing along it, and arrowheads that show the way.
		float lane = floor(at.x * 5.0);
		float rush = fract(at.y * 0.35 - TIME * (2.2 + hash(vec2(lane, 1.0))) + hash(vec2(lane, 7.0)));
		float streak = line(fract(at.x * 5.0) - 0.5, 0.34) * pow(rush, 4.0);
		float bend = at.y - abs(at.x - size.x * 0.5) * -0.9;
		float head = line(fract(bend * 0.5 - TIME * 1.6) - 0.5, 0.09) * step(abs(at.x - size.x * 0.5), size.x * 0.32);
		float glow = clamp(streak * 0.8 + head * 0.7, 0.0, 1.0);
		col = mix(mid.rgb, hot.rgb, streak * 0.6);
		alpha = 0.10 + glow * 0.7;
	} else {
		// Slow metal: a bright body under crust that thickens as it cools.
		vec2 q = at * 1.7 + vec2(0.0, -TIME * 0.12);
		float n = noise(q) * 0.6 + noise(q * 2.3 + 4.0) * 0.4;
		float crust = smoothstep(0.62 - 0.42 * (1.0 - heat), 0.72 - 0.42 * (1.0 - heat), n);
		float seam = line(n - (0.62 - 0.42 * (1.0 - heat)), 0.09);
		col = mix(mix(mid.rgb, hot.rgb, 0.25 + 0.35 * sin(TIME * 2.0 + n * 9.0)), deep.rgb * 0.35, crust);
		col = mix(col, mid.rgb * 1.4, seam * 0.8);
		alpha = 0.94;
	}
	// The rim that says what it does, inside the team band.
	float run = side < ends ? at.y : at.x;
	float edge = smoothstep(0.16, 0.18, rim) * (1.0 - smoothstep(0.25, 0.27, rim));
	if (rim_style == 1) {
		edge *= step(0.45, fract(run * 1.4 + TIME * 0.6));
	} else if (rim_style == 2) {
		edge *= step(0.5, fract(run * 2.6 - TIME * 0.4));
	}
	float ink = smoothstep(0.12, 0.14, rim) * (1.0 - smoothstep(0.30, 0.34, rim)) * (1.0 - edge);
	col = mix(col, vec3(0.0), ink * 0.75);
	alpha = max(alpha, ink * 0.7);
	col = mix(col, edge_color.rgb * 1.4, edge);
	alpha = max(alpha, edge);
	float wide = hostile > 0.5 ? 0.12 : 0.07;
	float band = 1.0 - smoothstep(wide, wide + 0.02, rim);
	float tooth = hostile * step(abs(fract(run * 1.2) - 0.5) * 2.0, 1.0 - (rim - 0.1) / 0.18) * step(rim, 0.28);
	float whose = max(band, tooth) * (hostile > 0.5 ? 0.8 + 0.2 * sin(TIME * 7.0) : 0.6);
	col = mix(col, team_color.rgb * 1.2, whose);
	alpha = max(alpha, whose);
	ALBEDO = col;
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
