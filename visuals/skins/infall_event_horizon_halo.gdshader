shader_type spatial;
// The disc's own light, bent up over (and under) Infall as it is round a black
// hole (Event Horizon, forms 2 and 3). A quad that always faces the viewer:
// with `full` 0 only the upper arc shows, with 1 the whole ring and the thin
// bright line inside it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.86, 0.56, 0.20, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.74, 1.0);
uniform float full = 0.0;
uniform float power = 1.0;
uniform float turn = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(vec2(mod(i.x, wrap), i.y)), hash(vec2(mod(i.x + 1.0, wrap), i.y)), f.x),
			mix(hash(vec2(mod(i.x, wrap), i.y + 1.0)), hash(vec2(mod(i.x + 1.0, wrap), i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p) + 0.0001;
	float a = atan(p.x, p.y);
	float up = p.y / r;
	// Thickest over her head, thinner at the sides, a little wider again below.
	float shown = mix(smoothstep(-0.10, 0.55, up), 0.40 + 0.60 * smoothstep(0.0, 1.0, abs(up)) * (up > 0.0 ? 1.0 : 0.62), full);
	float inner = 0.74;
	float wide = mix(0.13, 0.17, full) * (0.35 + 0.65 * shown);
	float x = (r - inner) / wide;
	float s = noise(vec2((a / TAU + 0.5) * 14.0 - turn * 0.9, x * 2.6), 14.0) * 0.6 + noise(vec2((a / TAU + 0.5) * 34.0 - turn * 1.7, x * 5.0), 34.0) * 0.4;
	float gas = smoothstep(0.0, 0.10, x) * exp(-max(x, 0.0) * 2.3) * (0.35 + 1.1 * s);
	float line = exp(-pow((r - inner - 0.004) / 0.011, 2.0)) * (0.55 + 0.45 * full);
	float light = (gas * 0.95 + line) * shown * max(power, 0.0);
	vec3 col = mix(deep.rgb, hot.rgb, smoothstep(0.12, 0.75, gas * shown + line));
	ALBEDO = col * light * 1.25;
	ALPHA = clamp(light * 0.55, 0.0, 0.8);
	if (light < 0.004) {
		discard;
	}
}
