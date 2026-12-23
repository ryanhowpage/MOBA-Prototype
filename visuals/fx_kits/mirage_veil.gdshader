shader_type spatial;
// Hot air for Mirage's effects (visuals/fx_kits/mirage.gd): a curtain of
// light standing in a ring, climbing and wavering the way a hot road does.
// INSTANCE_CUSTOM is (delay, life, seed, strength).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 low : source_color = vec4(1.0, 0.82, 0.58, 1.0);
uniform vec4 high : source_color = vec4(0.72, 0.48, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.88, 1.0);
uniform float age = 0.0;
// How many rays stand around the ring, and how fast they climb.
uniform float rays = 9.0;
uniform float speed = 1.0;
// The side nearest the camera is drawn this strongly, so it hides nobody.
uniform float near = 0.6;

varying float seed;
varying float power;
varying vec3 out_way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that closes on itself every `wrap` cells along x.
float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x),
			mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	float grow = clamp(t / min(0.3, life * 0.35), 0.0, 1.0);
	float gone = smoothstep(life - min(0.45, life * 0.5), life, t);
	power = INSTANCE_CUSTOM.w * smoothstep(0.0, 0.3, grow) * (1.0 - gone);
	out_way = normalize(mat3(MODEL_MATRIX) * vec3(VERTEX.x, 0.0, VERTEX.z));
	// It flares a little as it climbs, and sways.
	float y = VERTEX.y;
	float sway = 0.05 * y * sin(TIME * 3.1 * speed + y * 6.0 + atan(VERTEX.z, VERTEX.x) * 3.0 + seed * 20.0);
	VERTEX.xz *= 1.0 + 0.10 * y + sway;
	VERTEX.y *= 1.0 - (1.0 - grow) * (1.0 - grow) * (1.0 - grow) + 0.25 * gone;
}

void fragment() {
	if (power <= 0.0) {
		discard;
	}
	float y = 1.0 - UV.y;
	float t = TIME * speed;
	float x = UV.x * rays;
	// Sideways ripples climbing through the rays: that is what bends them.
	x += 0.55 * (noise(vec2(UV.x * rays, y * 5.0 - t * 2.6 + seed * 9.0), rays) - 0.5) + 0.12 * sin(y * 17.0 - t * 7.0 + seed * 8.0);
	float broad = noise(vec2(x, y * 0.9 - t * 0.9 + seed * 5.0), rays);
	float fine = noise(vec2(x * 3.0, y * 2.0 - t * 1.9 + seed * 3.0), rays * 3.0);
	float ray = pow(max(smoothstep(0.30, 0.78, broad * 0.7 + fine * 0.42), 0.00001), 1.4);
	float top = 0.55 + 0.45 * noise(vec2(UV.x * rays, t * 0.6 + seed * 4.0), rays);
	float fade = clamp(1.0 - y / top, 0.0, 1.0) * smoothstep(0.0, 0.2, y);
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float front = smoothstep(-0.2, 0.7, dot(normalize(out_way), normalize(vec3(to_camera.x, 0.0, to_camera.z))));
	float a = (0.20 + 1.9 * ray) * fade * power * mix(1.0, near, front);
	vec3 col = mix(low.rgb, high.rgb, smoothstep(0.05, 0.6, y));
	col = mix(col * 1.1, hot.rgb * 2.0, smoothstep(0.62, 1.0, ray) * (1.0 - 0.7 * y));
	ALBEDO = col * a * 1.15;
	ALPHA = clamp(a * 0.35, 0.0, 1.0);
}
