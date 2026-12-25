shader_type spatial;
// Sound and radio waves you can see (visuals/wave_fx.gd): a curtain of light
// standing on a circle, its top edge drawn by a waveform, that rolls outward.
// The mesh is a unit circle one unit tall (UV.x around, UV.y up). The
// instance's scale is the full radius; INSTANCE_CUSTOM is (delay, life, seed,
// height in m).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.4, 0.2, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 0.5, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// Its radius when it starts and when it ends, as a share of the full one.
uniform vec2 swell = vec2(0.1, 1.0);
// Waves around the circle, how fast they run, and how deep they cut (0 to 1).
uniform float waves = 14.0;
uniform float run = 1.2;
uniform float depth = 0.6;
// 0 is a clean tone, 1 a harsh, torn one.
uniform float harsh = 0.0;
// Above 0 it stands as this many bars, like a sound meter.
uniform float bars = 0.0;
// How far it stands off its foot (m), and how fast that climbs (m/s).
uniform float foot = 0.0;
uniform float climb = 0.0;
// How much of the curtain hangs under the bright edge.
uniform float veil = 0.8;
uniform float edge = 0.14;
uniform float strength = 1.0;

varying float up;
varying float shown;
varying float tall;

float hash(float p) {
	return fract(sin(p * 127.1 + 3.7) * 43758.5453);
}

float tone(float x, float t, float seed) {
	float clean = 0.5 + 0.5 * sin(6.2831853 * (x * waves - t * run)) * (0.75 + 0.25 * sin(6.2831853 * (x * 3.0 + t * 0.7 + seed)));
	float step_ = floor(x * waves * 4.0);
	float torn = mix(hash(step_ + floor(t * 22.0) * 7.0 + seed), hash(step_ + 1.0 + floor(t * 22.0) * 7.0 + seed), fract(x * waves * 4.0));
	return mix(clean, torn, harsh);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	up = clamp(t / life, 0.0, 1.0);
	shown = t > 0.0 && t < life ? 1.0 : 0.0;
	float size = mix(swell.x, swell.y, 1.0 - (1.0 - up)*(1.0 - up));
	float x = UV.x;
	if (bars > 0.0) {
		x = (floor(x * bars) + 0.5) / bars;
	}
	float h = mix(1.0, tone(x, max(t, 0.0), INSTANCE_CUSTOM.z), depth);
	vec3 way = mat3(MODEL_MATRIX) * vec3(VERTEX.x, 0.0, VERTEX.z);
	// Lower toward the camera, so it hides nobody inside.
	float near = max(normalize(way + vec3(1e-5)).z, 0.0);
	tall = INSTANCE_CUSTOM.w * h * (1.0 - 0.45 * near) * smoothstep(0.0, 0.1, t) * (1.0 - 0.5 * up);
	vec3 at = MODEL_MATRIX[3].xyz + way * size * shown;
	at.y += foot + climb * max(t, 0.0) + UV.y * tall;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (shown < 0.5) {
		discard;
	}
	float y = clamp(UV.y, 0.0, 1.0);
	// Meters under the top edge.
	float d = (1.0 - y) * max(tall, 0.001);
	float line = exp(-d * d / (edge * edge * 0.35));
	float halo = exp(-d / (edge * 3.0));
	float hang = y * sqrt(y) * veil;
	float a = line * 0.9 + halo * 0.45 + hang * 0.55;
	if (bars > 0.0) {
		float b = abs(fract(UV.x * bars) - 0.5) * 2.0;
		a *= 1.0 - smoothstep(0.55, 0.85, b);
	}
	a *= (1.0 - smoothstep(0.45, 1.0, up)) * strength * smoothstep(0.0, 0.06, y * max(tall, 0.001));
	vec3 col = mix(mix(deep.rgb, mid.rgb * 1.4, clamp(halo + hang * 0.5, 0.0, 1.0)), hot.rgb * 2.0, line * 0.75);
	ALBEDO = col * a;
	ALPHA = clamp(a * 0.7, 0.0, 1.0);
}
