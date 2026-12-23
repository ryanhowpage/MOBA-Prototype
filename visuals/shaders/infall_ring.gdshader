shader_type spatial;
// Point Of No Return (visuals/infall_fx.gd): a black floor inside a thin edge
// of orange light. Gas winds in from the edge and goes out before it reaches
// the middle. The edge flares where somebody crosses it.
// The mesh is a square in XZ, `size` meters from its middle to its side.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.62, 0.22, 0.02, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.60, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform vec4 team_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float hostile = 0.0;
uniform float size = 6.0;
uniform float radius = 5.0;
// 0 to 1 as it opens and again, backward, as it closes.
uniform float open = 1.0;
// Where somebody crossed (radians) and how fresh that is (1 to 0).
uniform float flare_at = 0.0;
uniform float flare = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, wrap);
	float b = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * size;
	float r = length(p);
	float a = atan(p.x, p.y);
	float edge = radius * open;
	float inside = 1.0 - smoothstep(edge - 0.06, edge, r);
	float turn = a / TAU + 0.5;
	float in_t = r / max(edge, 0.1);
	// Gas winding inward, quicker near the middle.
	float wind = turn - 0.55 * log(in_t + 0.12) - TIME * 0.10;
	float s = 0.6 * noise(vec2(wind * 9.0, r * 1.6 + TIME * 0.9), 9.0) + 0.4 * noise(vec2(wind * 22.0, r * 3.4 + TIME * 1.6), 22.0);
	float gas = smoothstep(0.50, 0.92, s) * smoothstep(0.30, 0.98, in_t) * inside;
	float near = abs(mod(a - flare_at + PI, TAU) - PI);
	float burst = flare * exp(-near * near * 7.0);
	float wide = 0.055 + 0.16 * burst;
	float rim = exp(-pow((r - edge) / wide, 2.0));
	float haze = exp(-max(edge - r, 0.0) * 2.2) * inside * 0.30;
	// Whose it is: a thin band outside the edge, thick with teeth when hostile.
	float teeth = step(0.45, fract(turn * floor(edge * 5.0)));
	float band = smoothstep(edge + 0.10, edge + 0.14, r) * (1.0 - smoothstep(edge + mix(0.19, 0.24 + 0.16 * teeth, hostile), edge + mix(0.22, 0.27 + 0.16 * teeth, hostile), r));
	float light = gas * 0.75 + haze + rim * (1.25 + burst * 1.5);
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.6, light));
	col = mix(col, hot.rgb, smoothstep(0.85, 1.7, light));
	float dark = inside * mix(0.88, 0.62, smoothstep(0.4, 1.0, in_t));
	float bright = min(light, 2.0);
	ALBEDO = col * bright + team_color.rgb * band * 0.9;
	ALPHA = clamp(max(max(dark, min(light, 0.9)), band * 0.85) * smoothstep(0.0, 0.15, open), 0.0, 0.95);
	ALBEDO *= smoothstep(0.0, 0.15, open);
	if (ALPHA < 0.01) {
		discard;
	}
}
