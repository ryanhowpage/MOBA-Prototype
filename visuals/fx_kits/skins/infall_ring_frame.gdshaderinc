// What every look of Point Of No Return shares with the plain one
// (visuals/shaders/infall_ring.gdshader): the uniforms, the lit edge and where
// it flares, and the thin band outside it that shows whose ring it is.
// The mesh is a square in XZ, `size` meters from its middle to its side.

uniform vec4 deep : source_color = vec4(0.62, 0.22, 0.02, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.60, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform vec4 team_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float hostile = 0.0;
uniform float size = 6.0;
uniform float radius = 5.0;
// 0 to 1 as it opens and again, backward, as it closes.
uniform float open = 1.0;
// How much of its time is gone (0 to 1).
uniform float spent = 0.0;
// Where somebody crossed (radians) and how fresh that is (1 to 0).
uniform float flare_at = 0.0;
uniform float flare = 0.0;
// The form of a skin that has more than one.
uniform int form = 1;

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

float ink(float d, float w) {
	return 1.0 - smoothstep(w * 0.5, w, abs(d));
}

// The edge's light at `r` meters out, `a` radians round.
float edge_light(float r, float a, float edge, float wide) {
	float near = abs(mod(a - flare_at + PI, TAU) - PI);
	float burst = flare * exp(-near * near * 7.0);
	return exp(-pow(abs(r - edge) / (wide + 0.16 * burst) + 0.0001, 2.0)) * (1.25 + burst * 1.5);
}

float team_band(float r, float turn, float edge) {
	float teeth = step(0.45, fract(turn * floor(edge * 5.0)));
	return smoothstep(edge + 0.10, edge + 0.14, r) * (1.0 - smoothstep(edge + mix(0.19, 0.24 + 0.16 * teeth, hostile), edge + mix(0.22, 0.27 + 0.16 * teeth, hostile), r));
}

// The color and cover of a floor `under` (as dark as `dark`), `light` on it and
// the team's `band`.
vec4 finish(vec3 under, float dark, float light, float band) {
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.6, light));
	col = mix(col, hot.rgb, smoothstep(0.85, 1.7, light));
	float there = smoothstep(0.0, 0.15, open);
	float a = clamp(max(max(dark, min(light, 0.9)), band * 0.85) * there, 0.0, 0.95);
	return vec4((under * dark + col * min(light, 2.0) + team_color.rgb * band * 0.9) * there, a);
}
